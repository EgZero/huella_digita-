import { useState } from 'react'
import { Bloque, Estado, Sello } from './ui'
import Grafico from './Grafico'
import { useDatos } from '../api'
import { Contraste, EscenarioDef } from '../tipos'
import { COLOR, n0, n2 } from '../formato'

export default function VistaEscenarios({ escenarios }: { escenarios: EscenarioDef[] }) {
  const variantes = escenarios.filter(e => e.id !== 'base')
  const [v, setV] = useState(variantes[0].id)
  const [soloCambios, setSoloCambios] = useState(true)
  const r = useDatos<Contraste>('contraste', { base: 'base', variante: v })
  return (
    <Bloque id="contraste" titulo="Contraste de escenarios: base frente a variante"
      pregunta="Los escenarios son variantes independientes de los mismos datos, no periodos: nunca se suman. Cada país se compara con su propio valor en el escenario base."
      derecha={<div className="flex gap-1.5 flex-wrap justify-end" role="group" aria-label="Variante">{variantes.map(e =>
        <button key={e.id} className="etiqueta" aria-pressed={v === e.id} onClick={() => setV(e.id)}>{e.titulo}</button>)}</div>}>
      <Estado d={r} alto={360}>{c => {
        const tocados = c.paises.filter(p => p.ingresa || p.sale || p.cambia_posicion)
        const filas = soloCambios ? tocados : c.paises
        const dup = c.conteo.find(x => x.escenario === c.variante.id)
        return <>
          <div className={`rounded-xl p-4 text-sm mb-4 ${c.resumen.decision_conservada ? 'bg-cumple/10' : 'bg-falla/10'}`}>
            <b>{c.variante.titulo}.</b>{' '}
            {c.resumen.decision_conservada ? 'La decisión se conserva: ningún país ingresa, sale ni cambia de posición.' : <>
              Ingresan: <b className="text-entra">{c.resumen.ingresan.join(', ') || 'ninguno'}</b> · Salen: <b className="text-sale">{c.resumen.salen.join(', ') || 'ninguno'}</b> ·
              Cambian de puesto: <b>{c.resumen.cambian_posicion.length}</b> países.</>}
            <div className="text-xs text-gris mt-1">{c.variante.detalle}</div>
          </div>
          {dup && dup.duplicadas > 0 && (
            <div className="rounded-xl border border-borde p-4 text-sm mb-4">
              <b>Limpieza de duplicados:</b> la fuente A trae {dup.filas_crudas} filas, de las cuales {dup.duplicadas} repetidas
              ({c.duplicados.map(d => `${d.iso3} ${d.anio}`).join(', ')}). Tras la limpieza quedan {dup.filas_limpias} filas, igual que en el escenario base, y los resultados no cambian.
            </div>)}
          <div className="grid xl:grid-cols-[1fr_1.2fr] gap-5">
            <Grafico descripcion="Productividad base frente a variante de los países afectados" alto={Math.max(240, filas.length * 34 + 60)} opciones={{
              grid: { left: 8, right: 56, top: 34, bottom: 8, containLabel: true }, legend: { top: 0 }, tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' }, valueFormatter: (x: number) => n0(x) + ' USD/t' },
              xAxis: { type: 'value', splitLine: { lineStyle: { color: COLOR.eje } } }, yAxis: { type: 'category', data: filas.map(p => p.nombre), inverse: true },
              series: [{ name: 'Base', type: 'bar', barGap: '10%', itemStyle: { color: '#c9c3b5' }, data: filas.map(p => p.base.productividad) },
                       { name: c.variante.titulo, type: 'bar', itemStyle: { color: '#1e1b4b' }, data: filas.map(p => p.variante.productividad),
                         label: { show: filas.length <= 8, position: 'right', fontSize: 10, formatter: (q: any) => n0(q.value) } }] }} />
            <div className="overflow-x-auto">
              <label className="text-xs text-gris flex items-center gap-2 mb-2"><input type="checkbox" checked={soloCambios} onChange={e => setSoloCambios(e.target.checked)} /> Mostrar solo países afectados ({tocados.length} de {c.paises.length})</label>
              {filas.length === 0 ? <p className="text-sm text-gris p-3">Ningún país cambia: los 17 países conservan valores y posiciones.</p> :
                <table className="w-full"><thead><tr><th>País</th><th>Productividad (USD/t)</th><th>CO₂ pc (t)</th><th>Puesto</th><th>Estado</th></tr></thead>
                  <tbody>{filas.map(p => <tr key={p.iso3}>
                    <td className="font-semibold">{p.nombre}</td>
                    <td className="cifra">{n0(p.base.productividad)} → <b>{n0(p.variante.productividad)}</b></td>
                    <td className="cifra">{n2(p.base.co2_pc_t)} → <b>{n2(p.variante.co2_pc_t)}</b></td>
                    <td className="cifra">{p.base.posicion}.º → <b>{p.variante.posicion}.º</b> <span className={p.delta_posicion > 0 ? 'text-entra' : 'text-sale'}>{p.delta_posicion > 0 ? '▲' : p.delta_posicion < 0 ? '▼' : ''}</span></td>
                    <td>{p.ingresa ? <Sello tipo="entra">Ingresa</Sello> : p.sale ? <Sello tipo="sale">Sale</Sello> : p.cambia_posicion ? <Sello tipo="falla">Cambia puesto</Sello> : <Sello tipo="neutro">Sin cambio</Sello>}</td>
                  </tr>)}</tbody></table>}
            </div>
          </div>
        </>
      }}</Estado>
    </Bloque>
  )
}
