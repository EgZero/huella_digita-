"""Contrasta /api/simulador con SQL independiente sobre ranking_pais.  Uso (API en :8001): python -m servidor.verificar_api"""
import itertools, json, sys, urllib.request
from .conexion import abrir

API = "http://localhost:8001"
leer = lambda ruta: json.load(urllib.request.urlopen(API + ruta))
con = abrir(); cur = con.cursor(); fallos = total = 0
for esc, mn, mx in itertools.product(["base", "alteracion", "duplicado"], [0, 3000, 5000, 6000, 7000, 9000, 12000], [0.5, 1.5, 2.5, 4, 10]):
    api = sorted(p["iso3"] for p in leer(f"/api/simulador?escenario={esc}&min_prod={mn}&max_co2pc={mx}")["paises"] if p["cumple"])
    cur.execute("SELECT iso3 FROM ranking_pais WHERE escenario=%s AND productividad_usd_t>=%s AND co2_pc_prom_t<=%s ORDER BY iso3", (esc, mn, mx))
    sql = [r[0] for r in cur.fetchall()]
    total += 1; fallos += api != sql
    if api != sql or (esc, mn, mx) in [("base", 6000, 2.5), ("base", 9000, 2.5), ("alteracion", 7000, 2.5), ("base", 12000, 2.5)]:
        print(f"{esc:11}{mn:>7}{mx:>6}  API={','.join(api) or '(vacío)':<34} SQL={','.join(sql) or '(vacío)':<34}{'OK' if api == sql else 'FALLA'}")
print(f"\nCombinaciones probadas: {total} · fallos: {fallos}")
sys.exit(1 if fallos else 0)
