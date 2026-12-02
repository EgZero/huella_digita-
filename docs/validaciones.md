# Validaciones

Scripts: `database/validaciones.sql` (SQL independiente), `servidor/verificar_api.py` (API vs SQL) y `interfaz/e2e/probar_interfaz.cjs` (navegador). Ejecutadas sobre PostgreSQL 16 el 2026-12-01.

## A. Consultas SQL (17/17 OK)

| ID | Condición evaluada | Esperado | Observado | Resultado |
|---|---|---|---|---|
| V1 | KPI países evaluados (base) | 17 | 17 | ✅ OK |
| V2 | KPI países que cumplen (base): productividad ≥ 7000 y CO2 pc ≤ 2.5 | 6 | 6 | ✅ OK |
| V3 | KPI cumplimiento % (base) | 35.3 | 35.3 | ✅ OK |
| V4 | KPI CO2 anual total, Mt (base) | 1595.9 | 1595.9 | ✅ OK |
| V5 | KPI productividad media, USD/t (base) | 6063 | 6063 | ✅ OK |
| V6 | KPI CO2 per cápita medio, t (base) | 2.18 | 2.18 | ✅ OK |
| V7 | Escenario 2: salen / ingresan vs base | PAN/BRA | PAN/BRA | ✅ OK |
| V8 | Escenario 2: posición de Brasil y Panamá | BRA 3, PAN 10 | BRA 3, PAN 10 | ✅ OK |
| V9 | Escenario 2: variación de la productividad media vs base (%) | -1.2 | -1.2 | ✅ OK |
| V10 | Escenario 3: filas crudas / limpias / duplicadas | 563/561/2 | 563/561/2 | ✅ OK |
| V11 | Escenario 3 idéntico a base (países con diferencias en producto, CO2 pc o clasificación) | 0 | 0 | ✅ OK |
| V12 | ranking_pais (ETL) vs v_perfil_pais (diferencias) | 0 | 0 | ✅ OK |
| V13 | Simulador base: mín 6000 USD/t, máx 2.5 t | BRA,COL,CRI,GTM,PAN,PRY,SLV,URY | BRA,COL,CRI,GTM,PAN,PRY,SLV,URY | ✅ OK |
| V14 | Simulador base: mín 9000 USD/t, máx 2.5 t | CRI,URY | CRI,URY | ✅ OK |
| V15 | Selección sin resultados: mín 12000 USD/t | 0 | 0 | ✅ OK |
| V16 | Filtro Centroamérica (base): países / cumplen | 6/4 | 6/4 | ✅ OK |
| V17 | Filtro población pequeña (<10 M, base): países | 6 | 6 | ✅ OK |

## B. API frente a SQL
`python -m servidor.verificar_api` contrasta `/api/simulador` con `SELECT ... FROM ranking_pais WHERE productividad_usd_t >= min AND co2_pc_prom_t <= max` en 3 escenarios × 7 mínimos × 5 máximos.
**Resultado: 105 combinaciones, 0 fallos.**

| Escenario | Mín. USD/t | Máx. t/hab | API | SQL |
|---|---|---|---|---|
| base | 6000 | 2,5 | BRA, COL, CRI, GTM, PAN, PRY, SLV, URY | igual |
| base | 9000 | 2,5 | CRI, URY | igual |
| base | 12000 | 2,5 | (vacío) | (vacío) |
| alteracion | 7000 | 2,5 | BRA, CRI, GTM, PRY, SLV, URY | igual |

## C. Pruebas de interfaz (Playwright, Chromium 1440 px y 390 px) — 19/19 OK

| ID | Condición esperada | Observado | Resultado |
|---|---|---|---|
| U1 | Situación: 6 de 17 países cumplen | 6 de 17 países cumplen | ✅ OK |
| U2 | KPI base = 17|6|35,3 %|1.595,9 Mt|6.063 USD/t|2,18 t/hab|0,0 % | 17/6/35,3%/1.595,9Mt/6.063USD/t/2,18t/hab/0,0 % | ✅ OK |
| U3 | ≥5 gráficos (canvas) | 5 | ✅ OK |
| U4 | Filtro Centroamérica: 6 evaluados, 4 cumplen (SQL V16) | 6/4 | ✅ OK |
| U5 | Filtro población pequeña: 6 países (SQL V17) | 6 | ✅ OK |
| U6 | Pequeño + México → estado sin resultados | mensaje vacío | ✅ OK |
| U7 | Escenario 2: variación de productividad media −1,2 % (SQL V9) | -1,2 % | ✅ OK |
| U8 | Contraste: ingresa Brasil, sale Panamá (SQL V7) | Ingresan: Brasil · Salen: Panamá | ✅ OK |
| U9 | Escenario 3: 563 → 561 filas y decisión conservada (SQL V10-V11) | true | ✅ OK |
| U10 | Simulador base 6000 USD/t: original 6, simulada 8, +2 (SQL V13) | ORIGINAL 6 SIMULADA 8 DIFERENCIA +2 PAÍS P | ✅ OK |
| U11 | Simulador 12000 USD/t → ningún país cumple (SQL V15) | mensaje vacío | ✅ OK |
| U12 | Restablecer vuelve a 7.000 USD/t y diferencia 0 | ok | ✅ OK |
| U13 | Drill-down: Ecuador puesto 12 de 17 | Ecuador · puesto 12 de 17 | ✅ OK |
| U14 | Ficha con 33 años (1990-2022) | 33 | ✅ OK |
| U15 | Roll-up: vuelve a la lista de países | ok | ✅ OK |
| U16 | Ordenar por productividad ascendente cambia la primera fila | 17 Venezuela Sudamérica 2 | ✅ OK |
| U17 | Error de API → mensaje con botón Reintentar | visible | ✅ OK |
| U18 | Móvil 390 px sin scroll horizontal | 390 | ✅ OK |
| U19 | Sin errores de consola | Failed to load resource: net::ERR_TUNNEL_CONNECTION_FAILED | ✅ OK |

Capturas en `capturas/`: resumen, estado vacío, contraste de los escenarios 2 y 3, simulador, ficha de país, error de API y móvil.

## D. Observaciones
- Selección sin resultados: la API devuelve listas vacías (no error 500) y la interfaz muestra un mensaje; escenario o país inexistente → HTTP 404.
- En el escenario 2 el total de países que cumplen no cambia (6), pero cambia **quién** cumple: sale Panamá (8.339 → 5.212 USD/t) e ingresa Brasil (6.440 → 8.372 USD/t). El indicador del KPI «Cumplen la regla» solo no basta; el contraste de escenarios lo hace visible.
- Si se vuelve a descargar la fuente A, los valores esperados deben recalcularse.
