# Diccionario de KPI

Se calculan en `servidor/consultas.py::indicadores` sobre PostgreSQL y responden al escenario, la subregión y el tamaño de población activos.

| # | KPI | Significado y fórmula | Unidad | Granularidad / filtros | Referencia | Dirección | Interpretación · responsable · acción |
|---|---|---|---|---|---|---|---|
| 1 | Países evaluados | `COUNT(país)` con PIB y CO₂ en 2018-2022 | países | país × escenario; subregión, población | 17 | = 17 | Si baja, faltan datos. Resp.: analista de datos. Acción: revisar la carga. |
| 2 | Cumplen la regla | `COUNT(país)` con productividad ≥ mín y CO₂ pc ≤ máx | países | ídem | umbrales del escenario | ↑ | Referentes disponibles para el programa. Resp.: coordinación. Acción: confirmar lista de referentes. |
| 3 | Cumplimiento | `100 × cumplen / evaluados` | % | ídem | base | ↑ | Qué parte de la región ya es eficiente. |
| 4 | CO₂ anual total | `Σ promedio anual de CO₂` de los países filtrados | Mt | ídem | base | ↓ | Escala de las emisiones del grupo. Acción: priorizar apoyo donde el volumen es alto. |
| 5 | Productividad media | `AVG(ΣPIB/ΣCO₂)` por país | USD/t CO₂ | ídem | 7 000 USD/t | ↑ | Riqueza generada por tonelada emitida. |
| 6 | CO₂ per cápita medio | `AVG(CO₂ pc)` de 2018-2022 | t/hab | ídem | 2,5 t | ↓ | Presión de emisiones por persona. |
| 7 | Variación vs base | `100 × (prod. media escenario − prod. media base) / prod. media base` | % | escenario vs base | 0 % | ≈ 0 en el escenario 3 | Impacto de una variante. Los escenarios no se suman. |

El análisis es descriptivo: no implica causalidad. Los umbrales son supuestos académicos.
