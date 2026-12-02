"""
Extracción: descarga dos fuentes públicas desde GitHub y deja en datos/crudo solo lo necesario.

  Fuente A (CSV)  : owid/co2-data  -> una fila por país y año (varias filas por país)
  Fuente B (JSON) : mledoze/countries -> una fila por país (subregión, superficie, capital...)

Ámbito: Centroamérica, Sudamérica y México. Uso:  python etl/descargar_datos.py
"""
import csv, io, json, sys, urllib.request
from pathlib import Path

URL_A = "https://raw.githubusercontent.com/owid/co2-data/master/owid-co2-data.csv"
URL_B = "https://raw.githubusercontent.com/mledoze/countries/master/countries.json"
SALIDA = Path(__file__).resolve().parents[1] / "datos" / "crudo"
COLUMNAS_A = ["country", "year", "iso_code", "population", "gdp", "co2", "co2_per_capita"]
ANIO_MIN, ANIO_MAX = 1990, 2022   # el PIB de la fuente A termina en 2022


def bajar(url: str) -> bytes:
    with urllib.request.urlopen(url, timeout=120) as r:
        return r.read()


def main() -> None:
    SALIDA.mkdir(parents=True, exist_ok=True)
    paises = json.loads(bajar(URL_B).decode("utf-8"))
    ambito = [p for p in paises if p["subregion"] in ("South America", "Central America") or p["cca3"] == "MEX"]
    codigos = {p["cca3"] for p in ambito}

    filas = csv.DictReader(io.StringIO(bajar(URL_A).decode("utf-8")))
    elegidas = [f for f in filas if f["iso_code"] in codigos and ANIO_MIN <= int(f["year"]) <= ANIO_MAX]
    # Solo países con datos de PIB y CO2 en el periodo (los demás no se pueden evaluar)
    con_datos = {f["iso_code"] for f in elegidas if f["gdp"] and f["co2"]}
    elegidas = [f for f in elegidas if f["iso_code"] in con_datos]
    ambito = [p for p in ambito if p["cca3"] in con_datos]

    with open(SALIDA / "emisiones_latam.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=COLUMNAS_A)
        w.writeheader()
        for f in elegidas:
            w.writerow({c: f[c] for c in COLUMNAS_A})
    claves = ["name", "translations", "cca2", "cca3", "region", "subregion", "capital", "area", "landlocked", "latlng"]
    (SALIDA / "paises_latam.json").write_text(
        json.dumps([{k: ({"spa": p[k]["spa"]} if k == "translations" else p[k]) for k in claves} for p in ambito], ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"A: {len(elegidas)} filas país-año · B: {len(ambito)} países")


if __name__ == "__main__":
    sys.exit(main())
