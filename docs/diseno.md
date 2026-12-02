# Diseño · Huella LatAm

## 1. Definición previa
| Elemento | Definición |
|---|---|
| **Audiencia** | Equipo técnico de un programa regional de eficiencia energética (analistas de política climática y cooperación). |
| **Decisión** | ¿Qué países de Centroamérica, Sudamérica y México tomar como referentes de eficiencia del carbono y en cuáles concentrar apoyo técnico? |
| **Alcance** | Táctico (priorización de países para el siguiente ciclo del programa). |
| **Frecuencia** | Revisión anual al publicarse nuevos datos de emisiones y PIB; consulta puntual del simulador al discutir umbrales. |
| **Regla de decisión** | Un país cumple si su **productividad del carbono ≥ 7 000 USD por t de CO₂** y sus **emisiones ≤ 2,5 t por habitante** (promedios 2018-2022). |
| **Indicador de prioridad** | Productividad del carbono = ΣPIB / ΣCO₂ en la ventana. Se ordena de mayor a menor. |

### Preguntas de negocio
1. ¿Qué países cumplen la regla y cuál es su orden de eficiencia? (barras ordenadas, tabla)
2. ¿Cómo se relacionan productividad y emisiones por habitante, y cómo evolucionaron las emisiones desde 1990? (dispersión, líneas)
3. ¿Cómo se reparten los países que cumplen por subregión y cómo se distribuye la productividad? (barras apiladas, histograma)
4. ¿Qué cambia si cambian los datos de entrada o la regla? (contraste de escenarios, simulador)

## 2. Datos y granularidad
| Objeto | Grano | Fuente |
|---|---|---|
| `pais` | 1 fila por país (17) | **B**: JSON `mledoze/countries` (subregión, superficie, capital, coordenadas) |
| `emision_anual` | país × año × escenario (561 filas por escenario; 563 con duplicados) | **A**: CSV `owid/co2-data` (población, PIB, CO₂, CO₂ per cápita), 1990-2022 |
| `ranking_pais` | país × escenario (resultado del ETL) | Derivada: agregación de A en 2018-2022 unida con B |
| `v_emision_limpia`, `v_perfil_pais`, `v_resumen_escenario` | vistas | Recalculan métricas desde el grano fino |
| `escenario_def`, `bitacora_carga` | metadatos | Umbrales originales, archivos usados, última carga |

**Integración**: la fuente A tiene varias filas por país y se agrega antes del JOIN con B (relación 1:1 por código ISO-3). Se descartan duplicados por clave (ISO-3, año).

**Alcance de los datos**: 22 países de Centroamérica, Sudamérica y México en la fuente B; 17 tienen PIB y CO₂ en la fuente A (quedan fuera Belice, Guyana, Surinam, Guayana Francesa y Malvinas).

## 3. Escenarios
| Escenario | Qué cambia | Resultado esperado |
|---|---|---|
| 1 · Base | Fuentes originales | 6 de 17 países cumplen |
| 2 · Cambio que altera la decisión | Panamá +60 % de CO₂ y Brasil +30 % de PIB (2018-2022) en una copia de A | Sale Panamá, ingresa Brasil; el total sigue en 6 |
| 3 · Cambio que conserva la decisión | Dos filas repetidas (Costa Rica 2022, Uruguay 2021) | Limpieza descarta 2 filas; resultados idénticos a la base |

## 4. Stack y justificación
| Capa | Elección | Motivo |
|---|---|---|
| Base de datos | PostgreSQL 16 | Obligatorio; ventanas y agregaciones en SQL |
| Servidor | FastAPI + psycopg2 | Validación de parámetros, documentación automática en `/docs`, credenciales solo en el servidor |
| Interfaz | React + TypeScript + Vite + Tailwind + Apache ECharts | Componentes reutilizables y gráficos personalizados sin plataformas BI |
| Despliegue | Docker Compose (PostgreSQL) + uvicorn + Vite | Reproducible; PostgreSQL en el puerto 5433 |

## 5. Arquitectura
```
Navegador (React + ECharts) ──/api──▶ FastAPI (consultas.py) ──psycopg2──▶ PostgreSQL
                                          ▲ .env solo en el servidor
POST /api/recarga ──▶ carga.py reconstruye la BD desde datos/ (idempotente)
```
Los umbrales del simulador son **parámetros de consulta**; nunca se escriben en la base.

## 6. Interacción y operaciones OLAP
| Interacción | Operación |
|---|---|
| Escenario (barra lateral) | Slice por escenario |
| Subregión + tamaño de población | Dice (subcubo subregión × clase) |
| Clic en un país → ficha anual | Drill-down (región → país → año) |
| «← Todos los países» / «Limpiar filtros» | Roll-up |
| Contraste base vs variante | Slices paralelos (no se suman) |

## 7. Diseño visual
Barra lateral oscura con filtros siempre visibles; pestañas para separar Resumen, Escenarios, Simulador y Países. Color con significado fijo: **violeta = cumple**, **ámbar = no cumple**, **cian = ingresa**, **rosa = sale**. Wireframe: `docs/wireframe.png`.

## 8. Limitaciones
- 17 entidades; PIB en USD internacionales de 2011; las emisiones excluyen cambio de uso del suelo.
- El promedio de 5 años (incluye 2020) suaviza shocks; la regla y sus umbrales son supuestos académicos.
- La serie 1990-2022 es histórica real; el escenario 2 es una alteración artificial, no un dato real.
