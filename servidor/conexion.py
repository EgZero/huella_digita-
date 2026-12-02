"""Acceso a PostgreSQL: las credenciales se leen solo de variables de entorno / .env."""
import os
from contextlib import contextmanager
from pathlib import Path
import psycopg2
from psycopg2.extras import RealDictCursor
from psycopg2.pool import ThreadedConnectionPool

try:
    from dotenv import load_dotenv
    for candidato in (Path(__file__).resolve().parents[1] / ".env", Path(".env")):
        if candidato.exists():
            load_dotenv(candidato)
            break
except ImportError:
    pass

_pool = None


def _parametros():
    faltan = [k for k in ("PGHOST", "PGDATABASE", "PGUSER", "PGPASSWORD") if not os.getenv(k)]
    if faltan:
        raise RuntimeError("Faltan variables de entorno: " + ", ".join(faltan))
    return dict(host=os.environ["PGHOST"], port=int(os.getenv("PGPORT", "5432")), dbname=os.environ["PGDATABASE"],
                user=os.environ["PGUSER"], password=os.environ["PGPASSWORD"], connect_timeout=10)


def abrir():
    """Conexión simple (la usa la carga ETL)."""
    return psycopg2.connect(**_parametros())


@contextmanager
def cursor():
    global _pool
    if _pool is None:
        _pool = ThreadedConnectionPool(1, 8, **_parametros())
    con = _pool.getconn()
    try:
        with con.cursor(cursor_factory=RealDictCursor) as cur:
            yield cur
    except Exception:
        con.rollback()
        raise
    finally:
        _pool.putconn(con)
