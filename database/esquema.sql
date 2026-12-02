-- Esquema analítico · Huella LatAm (eficiencia de carbono en 17 países)
DROP VIEW  IF EXISTS v_resumen_escenario, v_perfil_pais, v_emision_limpia CASCADE;
DROP TABLE IF EXISTS bitacora_carga, ranking_pais, emision_anual, pais, escenario_def CASCADE;

-- Una fila por escenario; los umbrales son los de la regla original
CREATE TABLE escenario_def (
  id                       TEXT PRIMARY KEY,
  titulo                   TEXT NOT NULL,
  detalle                  TEXT NOT NULL,
  orden                    SMALLINT NOT NULL,
  min_productividad_usd_t  DOUBLE PRECISION NOT NULL,
  max_co2_pc_t             DOUBLE PRECISION NOT NULL,
  ventana_ini              SMALLINT NOT NULL,
  ventana_fin              SMALLINT NOT NULL,
  archivo_a                TEXT NOT NULL,
  archivo_b                TEXT NOT NULL
);

-- Fuente B (JSON): una fila por país
CREATE TABLE pais (
  iso3        CHAR(3) PRIMARY KEY,
  nombre      TEXT NOT NULL,
  subregion   TEXT NOT NULL,
  area_km2    DOUBLE PRECISION,
  capital     TEXT,
  sin_litoral BOOLEAN,
  lat         DOUBLE PRECISION,
  lon         DOUBLE PRECISION
);

-- Fuente A (CSV): una fila por país, año y escenario (los duplicados quedan marcados)
CREATE TABLE emision_anual (
  id           SERIAL PRIMARY KEY,
  escenario    TEXT NOT NULL REFERENCES escenario_def(id),
  iso3         CHAR(3) NOT NULL REFERENCES pais(iso3),
  anio         SMALLINT NOT NULL,
  poblacion    DOUBLE PRECISION,
  pib          DOUBLE PRECISION,           -- USD internacionales de 2011
  co2_mt       DOUBLE PRECISION,           -- millones de toneladas
  co2_pc_t     DOUBLE PRECISION,           -- toneladas por habitante
  es_duplicado BOOLEAN NOT NULL DEFAULT FALSE
);
CREATE INDEX ix_emision_esc_pais ON emision_anual (escenario, iso3, anio);

-- Resultado del ETL: una fila por país y escenario (ventana 2018-2022)
CREATE TABLE ranking_pais (
  escenario           TEXT REFERENCES escenario_def(id),
  iso3                CHAR(3) REFERENCES pais(iso3),
  co2_pc_prom_t       DOUBLE PRECISION,
  productividad_usd_t DOUBLE PRECISION,
  cumple              BOOLEAN,
  posicion            SMALLINT,
  PRIMARY KEY (escenario, iso3)
);

CREATE TABLE bitacora_carga (
  id SERIAL PRIMARY KEY, momento TIMESTAMPTZ NOT NULL DEFAULT now(), origen TEXT NOT NULL, detalle TEXT
);

CREATE VIEW v_emision_limpia AS SELECT * FROM emision_anual WHERE NOT es_duplicado;

-- Perfil por país recalculado desde el grano país-año (independiente de ranking_pais)
CREATE VIEW v_perfil_pais AS
SELECT d.id AS escenario, p.iso3, p.nombre, p.subregion,
       AVG(e.co2_pc_t)                          AS co2_pc_prom_t,
       SUM(e.pib) / (SUM(e.co2_mt) * 1e6)       AS productividad_usd_t,
       AVG(e.co2_mt)                            AS co2_mt_anual,
       AVG(e.poblacion)                         AS poblacion_prom,
       (SUM(e.pib) / (SUM(e.co2_mt) * 1e6) >= d.min_productividad_usd_t
          AND AVG(e.co2_pc_t) <= d.max_co2_pc_t) AS cumple,
       ROW_NUMBER() OVER (PARTITION BY d.id ORDER BY SUM(e.pib) / SUM(e.co2_mt) DESC) AS posicion
FROM escenario_def d
JOIN v_emision_limpia e ON e.escenario = d.id AND e.anio BETWEEN d.ventana_ini AND d.ventana_fin
JOIN pais p ON p.iso3 = e.iso3
GROUP BY d.id, d.min_productividad_usd_t, d.max_co2_pc_t, p.iso3, p.nombre, p.subregion;

CREATE VIEW v_resumen_escenario AS
SELECT escenario, COUNT(*) AS paises, COUNT(*) FILTER (WHERE cumple) AS cumplen,
       ROUND(100.0 * COUNT(*) FILTER (WHERE cumple) / COUNT(*), 1) AS cumplimiento_pct,
       ROUND(AVG(productividad_usd_t)::numeric, 0) AS productividad_media,
       ROUND(AVG(co2_pc_prom_t)::numeric, 3) AS co2_pc_medio
FROM v_perfil_pais GROUP BY escenario;
