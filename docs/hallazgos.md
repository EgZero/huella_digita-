# Hallazgos y acción recomendada
Fuente: dashboard Huella LatAm sobre PostgreSQL; escenario Base, sin filtros, ventana 2018-2022. Análisis descriptivo, sin causalidad.

## Hallazgo 1 · Seis países cumplen la regla y cuatro son centroamericanos
- **Situación**: cumplen 6 de 17 países (35,3 %).
- **Sustento**: KPI «Cumplen la regla», barras ordenadas y barras apiladas por subregión.
- **Valores**: Costa Rica 9.534, Uruguay 9.476, Panamá 8.339, El Salvador 7.918, Paraguay 7.685 y Guatemala 7.250 USD/t, todos con ≤ 2,41 t por habitante. Centroamérica: 4 de 6 países cumplen; Sudamérica: 2 de 10.
- **Escenario y filtros**: Base, sin filtros (SQL V1–V6, V16).
- **Limitaciones**: 17 países; promedio de 5 años; umbrales supuestos.

## Hallazgo 2 · La productividad separa más que el tope de emisiones
- **Situación**: Colombia (6.896 USD/t; 1,94 t) y Brasil (6.440 USD/t; 2,28 t) cumplen el tope de emisiones pero no el mínimo de productividad; Chile (4,40 t) y México (3,62 t) superan además el tope de emisiones.
- **Sustento**: dispersión (zona objetivo), simulador y tabla de detalle.
- **Valores**: con 6.000 USD/t como mínimo el número de países que cumplen pasa de 6 a 8 (SQL V13). En el escenario 2, Panamá cae del 3.º al 10.º puesto y Brasil sube del 8.º al 3.º: el total se mantiene en 6 pero cambia quién cumple.
- **Limitaciones**: el escenario 2 es una alteración artificial; PIB en USD de 2011.

## Acción recomendada
- **Qué**: tomar a Costa Rica, Uruguay y Panamá como referentes de buenas prácticas y enfocar el apoyo técnico en Colombia y Brasil, que ya cumplen el tope de emisiones y están a menos de 1.000 USD/t de la meta.
- **Quién**: equipo técnico del programa regional de eficiencia energética.
- **Evidencia**: productividad y emisiones 2018-2022 (Base), dispersión, simulador (V13) y tabla de detalle.
- **Cautela**: el PIB por tonelada no explica *por qué* un país es eficiente (composición económica, matriz energética); conviene complementarlo con datos sectoriales.
