"""
Transformación, integración y carga en PostgreSQL (offline, desde datos/).

Pasos: leer A (CSV) y B (JSON) -> limpiar duplicados por clave (iso3, año) -> agregar A por país en la
ventana 2018-2022 -> unir con B (relación 1:1 tras agregar) -> aplicar la regla -> cargar.
Regla: productividad del carbono >= 7000 USD/t  y  CO2 per cápita medio <= 2.5 t.
Uso:  python -m servidor.carga
"""
import csv, json, os
from pathlib import Path
from psycopg2.extras import execute_values

MIN_PRODUCTIVIDAD = 7000.0
MAX_CO2_PC = 2.5
VENTANA = (2018, 2022)
RAIZ = Path(__file__).resolve().parents[1]
SUBREGION = {"Central America": "Centroamérica", "South America": "Sudamérica", "MEX": "México"}

ESCENARIOS = [
    ("base", "Base", "Fuentes originales y regla inicial.", 1, "crudo/emisiones_latam.csv"),
    ("alteracion", "Cambio que altera la decisión",
     "Panamá con 60 % más CO2 y Brasil con 30 % más PIB en 2018-2022 (copia modificada de la fuente A).", 2,
     "pruebas/alteracion/emisiones_latam_alterado.csv"),
    ("duplicado", "Cambio que conserva la decisión",
     "Dos filas repetidas (Costa Rica 2022 y Uruguay 2021) en la fuente A; la limpieza las descarta.", 3,
     "pruebas/duplicado/emisiones_latam_duplicado.csv"),
]


def _num(v):
    return float(v) if v not in ("", None) else None


def datos_dir() -> Path:
    return Path(os.getenv("DATA_DIR", RAIZ / "datos"))


def leer_a(ruta: Path):
    with open(ruta, encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def procesar(filas):
    """Marca duplicados y calcula el perfil por país en la ventana."""
    vistos, marcadas = set(), []
    for f in filas:
        clave = (f["iso_code"], f["year"])
        marcadas.append((f, clave in vistos))
        vistos.add(clave)
    perfil = {}
    for f, dup in marcadas:
        a = int(f["year"])
        if dup or not VENTANA[0] <= a <= VENTANA[1]:
            continue
        p = perfil.setdefault(f["iso_code"], dict(pc=[], pib=0.0, co2=0.0))
        if _num(f["co2_per_capita"]) is not None:
            p["pc"].append(_num(f["co2_per_capita"]))
        if _num(f["gdp"]) is not None and _num(f["co2"]) is not None:
            p["pib"] += _num(f["gdp"]); p["co2"] += _num(f["co2"])
    res = []
    for iso, p in perfil.items():
        if not p["pc"] or not p["co2"]:
            continue
        pc = sum(p["pc"]) / len(p["pc"]); prod = p["pib"] / (p["co2"] * 1e6)
        res.append([iso, pc, prod, prod >= MIN_PRODUCTIVIDAD and pc <= MAX_CO2_PC])
    res.sort(key=lambda r: -r[2])
    for i, r in enumerate(res, 1):
        r.append(i)
    return marcadas, res


def ejecutar(con, origen="cli"):
    raiz = datos_dir()
    paises = json.loads((raiz / "crudo/paises_latam.json").read_text(encoding="utf-8"))
    esquema = (RAIZ / "database/esquema.sql").read_text(encoding="utf-8")
    resumen = []
    with con.cursor() as cur:
        cur.execute(esquema)
        execute_values(cur, "INSERT INTO pais VALUES %s", [
            (p["cca3"], p["translations"]["spa"]["common"], SUBREGION[p["cca3"] if p["cca3"] == "MEX" else p["subregion"]],
             p["area"], (p["capital"] or [None])[0], p["landlocked"], p["latlng"][0], p["latlng"][1]) for p in paises])
        for esc, titulo, detalle, orden, archivo in ESCENARIOS:
            cur.execute("INSERT INTO escenario_def VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s)",
                        (esc, titulo, detalle, orden, MIN_PRODUCTIVIDAD, MAX_CO2_PC, VENTANA[0], VENTANA[1],
                         Path(archivo).name, "paises_latam.json"))
            marcadas, ranking = procesar(leer_a(raiz / archivo))
            execute_values(cur, "INSERT INTO emision_anual (escenario,iso3,anio,poblacion,pib,co2_mt,co2_pc_t,es_duplicado) VALUES %s",
                [(esc, f["iso_code"], int(f["year"]), _num(f["population"]), _num(f["gdp"]), _num(f["co2"]),
                  _num(f["co2_per_capita"]), dup) for f, dup in marcadas])
            execute_values(cur, "INSERT INTO ranking_pais VALUES %s", [(esc, *r) for r in ranking])
            resumen.append(f"{esc}: {len(marcadas)} filas A, {len(ranking)} países, {sum(r[3] for r in ranking)} cumplen")
        cur.execute("INSERT INTO bitacora_carga (origen, detalle) VALUES (%s,%s)", (origen, "; ".join(resumen)))
    con.commit()
    return resumen


if __name__ == "__main__":
    from .conexion import abrir
    c = abrir()
    try:
        print("\n".join(ejecutar(c)))
    finally:
        c.close()
