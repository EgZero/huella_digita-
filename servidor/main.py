"""API REST de Huella LatAm. El navegador nunca ve credenciales ni habla con PostgreSQL."""
import os
from typing import List, Optional
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from . import carga, consultas as q
from .conexion import abrir, cursor

app = FastAPI(title="Huella LatAm · API", version="1.0")
app.add_middleware(CORSMiddleware, allow_origins=os.getenv("CORS_ORIGINS", "http://localhost:5173").split(","),
                   allow_methods=["GET", "POST"], allow_headers=["*"])

ESC = Query("base", pattern="^[a-z_]+$")
SUB = Query(None, description="Subregiones (repetible)")
CLA = Query(None, description="Clases de población (repetible)")


def _validar(e):
    if not q.escenario(e):
        raise HTTPException(404, f"Escenario desconocido: {e}")


@app.get("/api/salud")
def salud():
    with cursor() as c:
        c.execute("SELECT 1")
    return {"estado": "ok", "bd": "conectada"}


@app.get("/api/catalogo")
def catalogo():
    return q.catalogo()


@app.get("/api/indicadores")
def indicadores(escenario: str = ESC, subregion: Optional[List[str]] = SUB, poblacion: Optional[List[str]] = CLA):
    _validar(escenario); return q.indicadores(escenario, subregion, poblacion)


@app.get("/api/paises")
def paises(escenario: str = ESC, subregion: Optional[List[str]] = SUB, poblacion: Optional[List[str]] = CLA):
    _validar(escenario); return q.perfil(escenario, subregion, poblacion)


@app.get("/api/serie")
def serie(escenario: str = ESC, subregion: Optional[List[str]] = SUB, poblacion: Optional[List[str]] = CLA,
          iso3: Optional[List[str]] = Query(None, max_length=3)):
    _validar(escenario); return q.serie(escenario, subregion, poblacion, iso3)


@app.get("/api/composicion")
def composicion(escenario: str = ESC, subregion: Optional[List[str]] = SUB, poblacion: Optional[List[str]] = CLA):
    _validar(escenario); return q.composicion(escenario, subregion, poblacion)


@app.get("/api/distribucion")
def distribucion(escenario: str = ESC, subregion: Optional[List[str]] = SUB, poblacion: Optional[List[str]] = CLA):
    _validar(escenario); return q.distribucion(escenario, subregion, poblacion)


@app.get("/api/simulador")
def simulador(escenario: str = ESC, min_prod: float = Query(7000, ge=0, le=100000), max_co2pc: float = Query(2.5, ge=0, le=100)):
    _validar(escenario); return q.simulador(escenario, min_prod, max_co2pc)


@app.get("/api/sensibilidad")
def sensibilidad(escenario: str = ESC, max_co2pc: float = Query(2.5, ge=0, le=100)):
    _validar(escenario); return q.sensibilidad(escenario, max_co2pc)


@app.get("/api/contraste")
def contraste(base: str = Query("base", pattern="^[a-z_]+$"), variante: str = Query("alteracion", pattern="^[a-z_]+$")):
    r = q.contraste(base, variante)
    if r is None:
        raise HTTPException(404, "Escenario desconocido")
    return r


@app.get("/api/detalle/{iso3}")
def detalle(iso3: str, escenario: str = ESC):
    _validar(escenario)
    r = q.detalle(escenario, iso3.upper()[:3])
    if r is None:
        raise HTTPException(404, "País no encontrado")
    return r


@app.post("/api/recarga")
def recarga():
    """Vuelve a cargar PostgreSQL desde datos/ (idempotente)."""
    con = abrir()
    try:
        return {"recargado": carga.ejecutar(con, origen="api")}
    finally:
        con.close()
