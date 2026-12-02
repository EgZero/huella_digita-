"""
Genera las dos variantes de prueba a partir de datos/crudo (originales intactos).

  alteracion : cambia valores de entrada de dos países en la ventana 2018-2022
               · Panamá  : CO2 x1.6  (debería salir de la selección)
               · Brasil  : PIB x1.3  (debería entrar a la selección)
  duplicado  : repite dos filas país-año (Costa Rica 2022 y Uruguay 2021);
               la limpieza por clave (iso, año) debe descartarlas sin cambiar resultados.
"""
import csv
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1] / "datos"
VENTANA = range(2018, 2023)


def leer():
    with open(RAIZ / "crudo/emisiones_latam.csv", encoding="utf-8") as fh:
        r = csv.DictReader(fh)
        return r.fieldnames, list(r)


def escribir(ruta, campos, filas):
    ruta.parent.mkdir(parents=True, exist_ok=True)
    with open(ruta, "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=campos)
        w.writeheader(); w.writerows(filas)


def main():
    campos, filas = leer()
    alt = []
    for f in filas:
        f = dict(f)
        if int(f["year"]) in VENTANA and f["iso_code"] == "PAN":
            f["co2"] = f"{float(f['co2']) * 1.6:.3f}"; f["co2_per_capita"] = f"{float(f['co2_per_capita']) * 1.6:.3f}"
        if int(f["year"]) in VENTANA and f["iso_code"] == "BRA":
            f["gdp"] = f"{float(f['gdp']) * 1.3:.0f}"
        alt.append(f)
    escribir(RAIZ / "pruebas/alteracion/emisiones_latam_alterado.csv", campos, alt)

    dup = []
    for f in filas:
        dup.append(f)
        if (f["iso_code"], f["year"]) in {("CRI", "2022"), ("URY", "2021")}:
            dup.append(dict(f))
    escribir(RAIZ / "pruebas/duplicado/emisiones_latam_duplicado.csv", campos, dup)
    print(len(filas), len(alt), len(dup))


if __name__ == "__main__":
    main()
