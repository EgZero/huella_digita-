-- Validaciones SQL independientes. Recalculan desde emision_anual con DISTINCT (sin usar las vistas
-- del dashboard) salvo V12, que compara ranking_pais del ETL contra v_perfil_pais.
-- Ejecutar:  psql -d huella_latam -f database/validaciones.sql
WITH ref AS (   -- perfil recalculado a mano para cada escenario (ventana 2018-2022, duplicados eliminados por DISTINCT)
  SELECT escenario, iso3, AVG(co2_pc_t) AS pc, SUM(pib) / (SUM(co2_mt) * 1e6) AS prod, AVG(co2_mt) AS mt, AVG(poblacion) AS pob
  FROM (SELECT DISTINCT escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t FROM emision_anual WHERE anio BETWEEN 2018 AND 2022) t
  GROUP BY escenario, iso3),
reg AS (SELECT r.*, (prod >= 7000 AND pc <= 2.5) AS cumple, RANK() OVER (PARTITION BY escenario ORDER BY prod DESC) AS pos FROM ref r),
v1  AS (SELECT 'V1' id, 'KPI países evaluados (base)' cond, '17' esp, COUNT(*)::text obs FROM reg WHERE escenario='base'),
v2  AS (SELECT 'V2','KPI países que cumplen (base): productividad ≥ 7000 y CO2 pc ≤ 2.5','6',COUNT(*)::text FROM reg WHERE escenario='base' AND cumple),
v3  AS (SELECT 'V3','KPI cumplimiento % (base)','35.3',ROUND(100.0*COUNT(*) FILTER (WHERE cumple)/COUNT(*),1)::text FROM reg WHERE escenario='base'),
v4  AS (SELECT 'V4','KPI CO2 anual total, Mt (base)','1595.9',ROUND(SUM(mt)::numeric,1)::text FROM reg WHERE escenario='base'),
v5  AS (SELECT 'V5','KPI productividad media, USD/t (base)','6063',ROUND(AVG(prod)::numeric,0)::text FROM reg WHERE escenario='base'),
v6  AS (SELECT 'V6','KPI CO2 per cápita medio, t (base)','2.18',ROUND(AVG(pc)::numeric,2)::text FROM reg WHERE escenario='base'),
v7  AS (SELECT 'V7','Escenario 2: salen / ingresan vs base','PAN/BRA',
         (SELECT string_agg(b.iso3,',') FROM reg b JOIN reg a USING (iso3) WHERE b.escenario='base' AND a.escenario='alteracion' AND b.cumple AND NOT a.cumple)
         || '/' || (SELECT string_agg(b.iso3,',') FROM reg b JOIN reg a USING (iso3) WHERE b.escenario='base' AND a.escenario='alteracion' AND NOT b.cumple AND a.cumple)),
v8  AS (SELECT 'V8','Escenario 2: posición de Brasil y Panamá','BRA 3, PAN 10',
         (SELECT 'BRA ' || pos FROM reg WHERE escenario='alteracion' AND iso3='BRA') || ', ' || (SELECT 'PAN ' || pos FROM reg WHERE escenario='alteracion' AND iso3='PAN')),
v9  AS (SELECT 'V9','Escenario 2: variación de la productividad media vs base (%)','-1.2',
         ROUND(100*(AVG(prod) FILTER (WHERE escenario='alteracion')/AVG(prod) FILTER (WHERE escenario='base')-1)::numeric,1)::text FROM reg),
v10 AS (SELECT 'V10','Escenario 3: filas crudas / limpias / duplicadas','563/561/2',
         COUNT(*)::text || '/' || COUNT(*) FILTER (WHERE NOT es_duplicado) || '/' || COUNT(*) FILTER (WHERE es_duplicado) FROM emision_anual WHERE escenario='duplicado'),
v11 AS (SELECT 'V11','Escenario 3 idéntico a base (países con diferencias en producto, CO2 pc o clasificación)','0',COUNT(*)::text FROM reg b JOIN reg d USING (iso3)
         WHERE b.escenario='base' AND d.escenario='duplicado' AND (abs(b.prod-d.prod)>1e-6 OR abs(b.pc-d.pc)>1e-9 OR b.cumple<>d.cumple OR b.pos<>d.pos)),
v12 AS (SELECT 'V12','ranking_pais (ETL) vs v_perfil_pais (diferencias)','0',COUNT(*)::text FROM ranking_pais r JOIN v_perfil_pais v USING (escenario,iso3)
         WHERE abs(r.productividad_usd_t-v.productividad_usd_t)>1e-6 OR abs(r.co2_pc_prom_t-v.co2_pc_prom_t)>1e-9 OR r.cumple<>v.cumple OR r.posicion<>v.posicion),
v13 AS (SELECT 'V13','Simulador base: mín 6000 USD/t, máx 2.5 t','BRA,COL,CRI,GTM,PAN,PRY,SLV,URY',string_agg(iso3,',' ORDER BY iso3) FROM reg WHERE escenario='base' AND prod>=6000 AND pc<=2.5),
v14 AS (SELECT 'V14','Simulador base: mín 9000 USD/t, máx 2.5 t','CRI,URY',string_agg(iso3,',' ORDER BY iso3) FROM reg WHERE escenario='base' AND prod>=9000 AND pc<=2.5),
v15 AS (SELECT 'V15','Selección sin resultados: mín 12000 USD/t','0',COUNT(*)::text FROM reg WHERE escenario='base' AND prod>=12000 AND pc<=2.5),
v16 AS (SELECT 'V16','Filtro Centroamérica (base): países / cumplen','6/4',COUNT(*)::text || '/' || COUNT(*) FILTER (WHERE cumple)
         FROM reg JOIN pais p USING (iso3) WHERE escenario='base' AND p.subregion='Centroamérica'),
v17 AS (SELECT 'V17','Filtro población pequeña (<10 M, base): países','6',COUNT(*)::text FROM reg WHERE escenario='base' AND pob < 10e6)
SELECT id, cond AS condicion, esp AS esperado, obs AS observado, (esp = obs) AS ok FROM (
  SELECT * FROM v1 UNION ALL SELECT * FROM v2 UNION ALL SELECT * FROM v3 UNION ALL SELECT * FROM v4 UNION ALL SELECT * FROM v5
  UNION ALL SELECT * FROM v6 UNION ALL SELECT * FROM v7 UNION ALL SELECT * FROM v8 UNION ALL SELECT * FROM v9 UNION ALL SELECT * FROM v10
  UNION ALL SELECT * FROM v11 UNION ALL SELECT * FROM v12 UNION ALL SELECT * FROM v13 UNION ALL SELECT * FROM v14
  UNION ALL SELECT * FROM v15 UNION ALL SELECT * FROM v16 UNION ALL SELECT * FROM v17) t
ORDER BY length(id), id;
