import { Bloque } from './ui'

/** Hallazgos redactados con el escenario Base, sin filtros (ver docs/hallazgos.md). Son descriptivos. */
export default function Hallazgos() {
  return (
    <Bloque id="hallazgos" titulo="Hallazgos y acción recomendada" pregunta="Escenario Base, sin filtros, ventana 2018-2022. Análisis descriptivo: no se atribuye causalidad.">
      <div className="grid md:grid-cols-3 gap-4 text-sm leading-relaxed">
        <article className="rounded-xl border border-borde p-4"><h3 className="font-extrabold mb-1">1 · Seis países cumplen, y cuatro son centroamericanos</h3>
          <p>De 17 países, 6 cumplen (35,3 %): Costa Rica, Uruguay, Panamá, El Salvador, Paraguay y Guatemala. Cuatro están en Centroamérica (4 de 6 de la subregión) y dos en Sudamérica (2 de 10).</p></article>
        <article className="rounded-xl border border-borde p-4"><h3 className="font-extrabold mb-1">2 · La productividad separa más que las emisiones</h3>
          <p>Colombia (6 896 USD/t, 1,94 t) y Brasil (6 440 USD/t, 2,28 t) cumplen el tope de emisiones pero quedan por debajo de 7 000 USD/t. Con 6 000 USD/t en el simulador, la selección pasa de 6 a 8 países. Chile (4,40 t) y México (3,62 t) superan además el tope de emisiones.</p></article>
        <article className="rounded-xl border border-cumple/40 bg-cumple/5 p-4"><h3 className="font-extrabold mb-1">Acción recomendada</h3>
          <p>Un equipo regional de eficiencia energética podría tomar a Costa Rica, Uruguay y Panamá como referentes de buenas prácticas y centrar el apoyo técnico en Colombia y Brasil, que ya cumplen el tope de emisiones y están a menos de 1 000 USD/t de la meta.</p></article>
      </div>
      <p className="text-xs text-gris mt-3"><b>Limitaciones:</b> PIB en USD internacionales de 2011 (Our World in Data); solo 17 países con datos completos; un promedio de 5 años oculta shocks puntuales (p. ej. 2020); umbrales de 7 000 USD/t y 2,5 t son supuestos académicos; las emisiones no incluyen cambio de uso del suelo.</p>
    </Bloque>
  )
}
