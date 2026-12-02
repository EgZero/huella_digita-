# Huella LatAm · Eficiencia de carbono en América Latina (Reto BI)

Aplicación web de inteligencia de negocios que responde: **¿qué países de Centroamérica, Sudamérica y México generan más riqueza por tonelada de CO₂ y cuáles conviene tomar como referentes?** Integra dos fuentes públicas (CSV de Our World in Data y JSON de `mledoze/countries`) en PostgreSQL y las expone en un dashboard interactivo.

![Resumen](capturas/01_resumen_base.png)

## Problema, audiencia y objetivo
- **Audiencia**: equipo técnico de un programa regional de eficiencia energética. **Alcance**: táctico, revisión anual.
- **Regla**: un país cumple si productividad del carbono ≥ 7.000 USD/t y emisiones ≤ 2,5 t/hab (promedio 2018-2022).
- Diseño, preguntas de negocio y escenarios: [docs/diseno.md](docs/diseno.md).

## Tecnologías
PostgreSQL 16 · FastAPI + psycopg2 · React 18 + TypeScript + Vite + Tailwind CSS · Apache ECharts · Docker Compose (opcional). Sin Power BI, Streamlit ni plataformas similares.

## Arquitectura
```
Navegador (React + ECharts) ──/api──▶ FastAPI ──psycopg2──▶ PostgreSQL
                                        ▲ .env (solo servidor)
```
Los umbrales del simulador son parámetros de consulta: los datos nunca se modifican.

## Instalación y ejecución
Requisitos: Python 3.10+, Node 18+, PostgreSQL 14+ (o Docker).
```bash
cp .env.example .env                    # edite PGPASSWORD; PGPORT=5433 si usa docker-compose
docker compose up -d bd                 # opcional
python -m venv .venv && source .venv/bin/activate     # Windows: .venv\Scripts\Activate.ps1
pip install -r requirements.txt
```
### Inicializar la base de datos (elija una)
```bash
python -m servidor.carga                # A) reconstruye esquema y carga los 3 escenarios desde datos/
createdb huella_latam && psql -d huella_latam -f database/datos.sql    # B) restaura el respaldo
```
### Ejecutar
```bash
uvicorn servidor.main:app --port 8001   # API: http://localhost:8001/docs
cd interfaz && npm install && npm run dev    # http://localhost:5173
```
### Regenerar los datos (opcional, requiere Internet)
```bash
python etl/descargar_datos.py && python etl/generar_variantes.py
```
### Verificar
```bash
psql -d huella_latam -f database/validaciones.sql      # 17 validaciones SQL
python -m servidor.verificar_api                       # API vs SQL, 105 combinaciones
node interfaz/e2e/probar_interfaz.cjs capturas         # 19 pruebas de interfaz (requiere playwright)
```

## Funcionalidades
- Conexión real a PostgreSQL desde el servidor; botón «Recargar datos» y «última carga».
- 7 KPI; 5 gráficos (barras ordenadas, dispersión, líneas anuales, barras apiladas, histograma); tabla ordenable con búsqueda.
- Filtros: escenario, subregión y tamaño de población; clic en un país para ver su ficha anual (drill-down) y volver (roll-up).
- Contraste de escenarios: qué países ingresan, salen o cambian de puesto; limpieza de duplicados visible.
- Simulador con dos umbrales independientes, comparación original/simulado, curva de sensibilidad y restablecer.
- Estados de carga, error y sin resultados; diseño responsive.

## Documentación complementaria
[Diseño](docs/diseno.md) · [Wireframe](docs/wireframe.png) · [KPI](docs/indicadores.md) · [Validaciones](docs/validaciones.md) · [Hallazgos](docs/hallazgos.md) · [Guion del video](docs/guion_video.md)

## Fuentes y limitaciones
- Our World in Data, `owid/co2-data` (CC BY) y `mledoze/countries` (ODbL), descargados desde GitHub.
- 17 países con datos completos; PIB en USD internacionales de 2011; las emisiones excluyen cambio de uso del suelo; umbrales supuestos.
