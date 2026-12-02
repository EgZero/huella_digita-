import { useState } from 'react'
import { Bloque, Estado, Sello } from './ui'
import Grafico from './Grafico'
import { useDatos } from '../api'
import { EscenarioDef, Sens, Simulacion } from '../tipos'
import { COLOR, n0, n2 } from '../formato'

export default function VistaSimulador({ escenarios, inicial }: { escenarios: EscenarioDef[]; inicial: string }) {
  const [id, setId] = useState(inicial)
  const orig = escenarios.find(e => e.id === id)!
  const [mn, setMn] = useState<number | null>(null)   // null = umbral original
  const [mx, setMx] = useState<number | null>(null)
  const min = mn ?? orig.min_productividad_usd_t, max = mx ?? orig.max_co2_pc_t
  const sim = useDatos<Simulacion>('simulador', { escenario: id, min_prod: min, max_co2pc: max }, 120)
  const sens = useDatos<Sens[]>('sensibilidad', { escenario: id, max_co2pc: max }, 120)
  const cambiado = min !== orig.min_productividad_usd_t || max !== orig.max_co2_pc_t
  const restablecer = () => { setMn(null); setMx(null) }
  return (
    <Bloque id="simulador" titulo="Simulador: ¿y si cambio las exigencias de la regla?"
      pregunta="Los umbrales viajan como parámetros de consulta: la base de datos no se modifica. El resultado simulado se compara siempre con los umbrales originales del escenario."
      derecha={<button className="boton" onClick={restablecer} disabled={!cambiado}>Restablecer umbrales</button>}>
      <div className="grid lg:grid-cols-[300px_1fr] gap-6">
        <div className="space-y-5">
          <label className="block text-sm font-bold">Escenario a simular
            <select className="boton w-full mt-1 font-medium" value={id} onChange={e => { setId(e.target.value); restablecer() }}>
              {escenarios.map(e => <option key={e.id} value={e.id}>{e.orden}. {e.titulo}</option>)}</select></label>
          <label className="block text-sm font-bold">Productividad mínima: <span className="cifra text-cumple">{n0(min)} USD/t</span> <span className="text-gris font-medium">(original {n0(orig.min_productividad_usd_t)})</span>
            <input aria-label="Productividad mínima" type="range" min={0} max={12000} step={250} value={min} onChange={e => setMn(+e.target.value)} className="w-full accent-[#6d4adf]" /></label>
          <label className="block text-sm font-bold">CO₂ máximo por habitante: <span className="cifra text-cumple">{n2(max)} t</span> <span className="text-gris font-medium">(original {n2(orig.max_co2_pc_t)})</span>
            <input aria-label="CO2 máximo por habitante" type="range" min={0} max={6} step={0.1} value={max} onChange={e => setMx(+e.target.value)} className="w-full accent-[#6d4adf]" /></label>
          <Estado d={sim} alto={90}>{s => (
            <div className="grid grid-cols-3 gap-2 text-center">
              {[['Original', s.cumplen_original], ['Simulada', s.cumplen_simulado], ['Diferencia', s.diferencia]].map(([t, v]) => (
                <div key={t as string} className="rounded-xl border border-borde p-2"><div className="text-[10px] font-bold uppercase tracking-wider text-gris">{t}</div>
                  <div className="cifra text-2xl font-extrabold">{t === 'Diferencia' && (v as number) > 0 ? '+' : ''}{v}</div></div>))}
            </div>)}</Estado>
        </div>
        <div className="space-y-5 min-w-0">
          <Estado d={sim} alto={260}>{s => {
            const afectados = s.paises.filter(p => p.estado !== 'no cumple' || p.cumple_original)
            return <div className="max-h-[340px] overflow-auto border border-borde rounded-xl"><table className="w-full">
              <thead className="sticky top-0 bg-white"><tr><th>País</th><th>Productividad</th><th>CO₂ pc</th><th>Original</th><th>Simulada</th><th>Resultado</th></tr></thead>
              <tbody>{[...s.paises].sort((a, b) => b.productividad - a.productividad).map(p => <tr key={p.iso3}>
                <td className="font-semibold">{p.nombre}</td>
                <td className={`cifra ${p.falla_productividad ? 'text-falla font-bold' : ''}`}>{n0(p.productividad)}</td>
                <td className={`cifra ${p.falla_co2 ? 'text-falla font-bold' : ''}`}>{n2(p.co2_pc_t)}</td>
                <td>{p.cumple_original ? '✔' : '✖'}</td><td>{p.cumple ? '✔' : '✖'}</td>
                <td>{p.estado === 'ingresa' ? <Sello tipo="entra">Ingresa</Sello> : p.estado === 'sale' ? <Sello tipo="sale">Sale</Sello> : p.estado === 'se mantiene' ? <Sello tipo="cumple">Cumple</Sello> : <Sello tipo="falla">No cumple</Sello>}</td>
              </tr>)}</tbody></table>
              {s.cumplen_simulado === 0 && <p className="text-sm text-gris p-3">Con estos umbrales ningún país cumple la regla.</p>}
              <span className="sr-only">{afectados.length} países con cambio o cumplimiento</span></div>
          }}</Estado>
          <Estado d={sens} alto={200}>{d => (
            <Grafico descripcion="Países que cumplen según la productividad mínima" alto={230} opciones={{
              title: { text: `Países que cumplen según la productividad mínima (con CO₂ ≤ ${n2(max)} t)`, textStyle: { fontSize: 12, fontWeight: 600, color: COLOR.texto } },
              grid: { left: 8, right: 16, top: 62, bottom: 8, containLabel: true }, tooltip: { trigger: 'axis', formatter: (p: any) => `≥ ${n0(p[0].axisValue)} USD/t: <b>${p[0].data[1]}</b> países` },
              xAxis: { type: 'value', min: 0, max: 12000, name: 'USD/t', splitLine: { show: false } }, yAxis: { type: 'value', minInterval: 1, name: 'países', nameTextStyle: { align: 'left' }, splitLine: { lineStyle: { color: COLOR.eje } } },
              series: [{ type: 'line', step: 'start', symbol: 'none', itemStyle: { color: '#1e1b4b' }, areaStyle: { color: 'rgba(109,74,223,0.12)' }, data: d.map(x => [x.min_prod, x.cumplen]),
                markLine: { silent: true, symbol: 'none', label: { fontSize: 10 }, lineStyle: { type: 'dashed' }, data: [
                  { xAxis: min, lineStyle: { color: COLOR.cumple }, label: { formatter: `simulado ${n0(min)}`, position: 'insideEndTop' } },
                  { xAxis: orig.min_productividad_usd_t, lineStyle: { color: '#9a96a8' }, label: { formatter: `original ${n0(orig.min_productividad_usd_t)}`, position: 'insideStartBottom' } }] } }],
            }} />)}</Estado>
        </div>
      </div>
    </Bloque>
  )
}
