"""Capa analítica: consultas parametrizadas sobre PostgreSQL."""
from .conexion import cursor

# Perfil por país con umbrales como parámetros (el simulador no guarda nada)
PERFIL = """
WITH d AS (SELECT * FROM escenario_def WHERE id = %(e)s),
agg AS (
  SELECT p.iso3, p.nombre, p.subregion, p.area_km2,
         AVG(x.co2_pc_t) AS pc, SUM(x.pib) / (SUM(x.co2_mt) * 1e6) AS prod,
         AVG(x.co2_mt) AS mt, AVG(x.poblacion) AS pob
  FROM d JOIN v_emision_limpia x ON x.escenario = d.id AND x.anio BETWEEN d.ventana_ini AND d.ventana_fin
         JOIN pais p ON p.iso3 = x.iso3
  GROUP BY p.iso3, p.nombre, p.subregion, p.area_km2)
SELECT iso3, nombre, subregion, area_km2::float AS area_km2, pc::float AS co2_pc_t, prod::float AS productividad,
       mt::float AS co2_mt, pob::float AS poblacion,
       CASE WHEN pob < 10e6 THEN 'Pequeño (<10 M)' WHEN pob < 50e6 THEN 'Mediano (10-50 M)' ELSE 'Grande (≥50 M)' END AS clase_pob,
       (prod >= %(min)s AND pc <= %(max)s) AS cumple,
       (ROW_NUMBER() OVER (ORDER BY prod DESC))::int AS posicion
FROM agg
"""
CLASES = ["Pequeño (<10 M)", "Mediano (10-50 M)", "Grande (≥50 M)"]


def escenarios():
    with cursor() as c:
        c.execute("SELECT * FROM escenario_def ORDER BY orden")
        return c.fetchall()


def escenario(e):
    with cursor() as c:
        c.execute("SELECT * FROM escenario_def WHERE id=%s", (e,))
        return c.fetchone()


def _perfil(e, mn, mx):
    with cursor() as c:
        c.execute(PERFIL + " ORDER BY posicion", dict(e=e, min=mn, max=mx))
        return c.fetchall()


def perfil(e, sub=None, clase=None, mn=None, mx=None):
    """Perfiles filtrados; la posición se calcula antes de filtrar (ranking regional)."""
    d = escenario(e)
    rows = _perfil(e, d["min_productividad_usd_t"] if mn is None else mn, d["max_co2_pc_t"] if mx is None else mx)
    return [r for r in rows if (not sub or r["subregion"] in sub) and (not clase or r["clase_pob"] in clase)]


def catalogo():
    with cursor() as c:
        c.execute("SELECT DISTINCT subregion FROM pais ORDER BY 1"); sub = [r["subregion"] for r in c.fetchall()]
        c.execute("SELECT MIN(anio)::int AS desde, MAX(anio)::int AS hasta FROM emision_anual"); anios = c.fetchone()
        c.execute("SELECT momento, origen, detalle FROM bitacora_carga ORDER BY id DESC LIMIT 1"); ult = c.fetchone()
    return dict(escenarios=escenarios(), subregiones=sub, clases=CLASES, anios=anios, ultima_carga=ult)


def _prom(xs):
    xs = [x for x in xs if x is not None]
    return sum(xs) / len(xs) if xs else None


def indicadores(e, sub, clase):
    d = escenario(e)
    rows = perfil(e, sub, clase)
    base = perfil("base", sub, clase, d["min_productividad_usd_t"], d["max_co2_pc_t"])
    n, ok = len(rows), sum(r["cumple"] for r in rows)
    prod, prod_b = _prom([r["productividad"] for r in rows]), _prom([r["productividad"] for r in base])
    return dict(paises=n, cumplen=ok, cumplimiento_pct=round(100 * ok / n, 1) if n else None,
                co2_mt_total=round(sum(r["co2_mt"] for r in rows), 1) if n else None,
                productividad_media=round(prod) if prod is not None else None,
                co2_pc_medio=round(_prom([r["co2_pc_t"] for r in rows]), 2) if n else None,
                variacion_prod_vs_base_pct=round(100 * (prod - prod_b) / prod_b, 1) if prod and prod_b else None)


def serie(e, sub, clase, iso3, limite=6):
    """CO2 per cápita por año de los países filtrados (los de mejor posición, o los indicados) + promedio."""
    rows = perfil(e, sub, clase)
    elegidos = [r["iso3"] for r in rows if (not iso3 or r["iso3"] in iso3)][: (len(iso3) if iso3 else limite)]
    if not rows:
        return dict(paises=[], promedio=[])
    with cursor() as c:
        c.execute("""SELECT x.iso3, p.nombre, x.anio::int AS anio, x.co2_pc_t::float AS valor
                     FROM v_emision_limpia x JOIN pais p USING (iso3)
                     WHERE x.escenario=%s AND x.iso3 = ANY(%s) ORDER BY x.iso3, x.anio""", (e, elegidos))
        pts = c.fetchall()
        c.execute("""SELECT anio::int AS anio, AVG(co2_pc_t)::float AS valor FROM v_emision_limpia
                     WHERE escenario=%s AND iso3 = ANY(%s) GROUP BY anio ORDER BY anio""", (e, [r["iso3"] for r in rows]))
        prom = c.fetchall()
    return dict(paises=pts, promedio=prom)


def composicion(e, sub, clase):
    rows = perfil(e, sub, clase)
    out = {}
    for r in rows:
        o = out.setdefault(r["subregion"], dict(subregion=r["subregion"], cumplen=0, no_cumplen=0))
        o["cumplen" if r["cumple"] else "no_cumplen"] += 1
    return list(out.values())


def distribucion(e, sub, clase, ancho=1000):
    rows = perfil(e, sub, clase)
    cuentas = {}
    for r in rows:
        k = int(r["productividad"] // ancho) * ancho
        o = cuentas.setdefault(k, dict(desde=k, hasta=k + ancho, paises=0, cumplen=0))
        o["paises"] += 1; o["cumplen"] += r["cumple"]
    if not cuentas:
        return []
    return [cuentas.get(k, dict(desde=k, hasta=k + ancho, paises=0, cumplen=0)) for k in range(min(cuentas), max(cuentas) + ancho, ancho)]


def simulador(e, mn, mx):
    d = escenario(e)
    orig = {r["iso3"]: r for r in _perfil(e, d["min_productividad_usd_t"], d["max_co2_pc_t"])}
    out = []
    for r in _perfil(e, mn, mx):
        o = orig[r["iso3"]]
        estado = ("ingresa" if r["cumple"] and not o["cumple"] else "sale" if o["cumple"] and not r["cumple"]
                  else "se mantiene" if r["cumple"] else "no cumple")
        out.append({**r, "cumple_original": o["cumple"], "estado": estado,
                    "falla_productividad": r["productividad"] < mn, "falla_co2": r["co2_pc_t"] > mx})
    a, b = sum(r["cumple_original"] for r in out), sum(r["cumple"] for r in out)
    return dict(escenario=e, original=dict(min_prod=d["min_productividad_usd_t"], max_co2pc=d["max_co2_pc_t"]),
                simulado=dict(min_prod=mn, max_co2pc=mx), cumplen_original=a, cumplen_simulado=b, diferencia=b - a, paises=out)


def sensibilidad(e, mx, paso=500, tope=12000):
    rows = _perfil(e, 0, mx)
    return [dict(min_prod=m, cumplen=sum(1 for r in rows if r["productividad"] >= m and r["co2_pc_t"] <= mx)) for m in range(0, tope + 1, paso)]


def contraste(base, variante):
    eb, ev = escenario(base), escenario(variante)
    if not eb or not ev:
        return None
    rb = {r["iso3"]: r for r in _perfil(base, eb["min_productividad_usd_t"], eb["max_co2_pc_t"])}
    rv = {r["iso3"]: r for r in _perfil(variante, ev["min_productividad_usd_t"], ev["max_co2_pc_t"])}
    filas = []
    for k, b in rb.items():
        v = rv[k]
        filas.append(dict(iso3=k, nombre=b["nombre"],
            base=dict(productividad=b["productividad"], co2_pc_t=b["co2_pc_t"], posicion=b["posicion"], cumple=b["cumple"]),
            variante=dict(productividad=v["productividad"], co2_pc_t=v["co2_pc_t"], posicion=v["posicion"], cumple=v["cumple"]),
            delta_productividad=v["productividad"] - b["productividad"], delta_co2_pc=v["co2_pc_t"] - b["co2_pc_t"],
            delta_posicion=b["posicion"] - v["posicion"], ingresa=v["cumple"] and not b["cumple"], sale=b["cumple"] and not v["cumple"],
            cambia_posicion=b["posicion"] != v["posicion"]))
    with cursor() as c:
        c.execute("""SELECT escenario, COUNT(*)::int AS filas_crudas, COUNT(*) FILTER (WHERE NOT es_duplicado)::int AS filas_limpias,
                     COUNT(*) FILTER (WHERE es_duplicado)::int AS duplicadas FROM emision_anual WHERE escenario = ANY(%s) GROUP BY 1""",
                  ([base, variante],))
        conteo = c.fetchall()
        c.execute("""SELECT iso3, anio::int AS anio FROM emision_anual WHERE escenario=%s AND es_duplicado ORDER BY 1,2""", (variante,))
        dups = c.fetchall()
    return dict(base=eb, variante=ev, paises=filas, conteo=conteo, duplicados=dups,
                resumen=dict(ingresan=[f["nombre"] for f in filas if f["ingresa"]], salen=[f["nombre"] for f in filas if f["sale"]],
                             cambian_posicion=[f["nombre"] for f in filas if f["cambia_posicion"]],
                             decision_conservada=not any(f["ingresa"] or f["sale"] or f["cambia_posicion"] for f in filas)))


def detalle(e, iso3):
    d = escenario(e)
    fila = next((r for r in _perfil(e, d["min_productividad_usd_t"], d["max_co2_pc_t"]) if r["iso3"] == iso3), None)
    if not fila:
        return None
    with cursor() as c:
        c.execute("""SELECT anio::int AS anio, poblacion::float AS poblacion, pib::float AS pib, co2_mt::float AS co2_mt,
                            co2_pc_t::float AS co2_pc_t, (pib / (co2_mt * 1e6))::float AS productividad, es_duplicado
                     FROM emision_anual WHERE escenario=%s AND iso3=%s ORDER BY anio, id""", (e, iso3))
        años = c.fetchall()
        c.execute("SELECT * FROM pais WHERE iso3=%s", (iso3,)); pais = c.fetchone()
    return dict(perfil=fila, pais=pais, anios=años, ventana=[d["ventana_ini"], d["ventana_fin"]])
