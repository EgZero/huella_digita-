import { useMemo, useState } from 'react'
import { Bloque, Estado, Sello } from './ui'
import Grafico from './Grafico'
import { useDatos } from '../api'
import { Detalle, EscenarioDef, Filtros, Pais } from '../tipos'
import { COLOR, millones, n0, n1, n2 } from '../formato'

type Clave = 'posicion' | 'nombre' | 'subregion' | 'poblacion' | 'co2_pc_t' | 'productividad'

export default function VistaDetalle({ f, esc, sel, elegir }: { f: Filtros; esc: EscenarioDef; sel: string | null; elegir: (iso: string | null) => void }) {
  const r = useDatos<Pais[]>('paises', { escenario: f.escenario, subregion: f.subregion, poblacion: f.poblacion })
  const [orden, setOrden] = useState<{ k: Clave; asc: boolean }>({ k: 'posicion', asc: true })
  const [texto, setTexto] = useState('')
  const filas = useMemo(() => {
    const d = (r.valor ?? []).filter(p => p.nombre.toLowerCase().includes(texto.toLowerCase()))
    return d.sort((a, b) => { const x = a[orden.k], y = b[orden.k]; const c = typeof x === 'string' ? x.localeCompare(y as string) : (x as number) - (y as number); return orden.asc ? c : -c })
  }, [r.valor, orden, texto])
  const Th = ({ k, t }: { k: Clave; t: string }) => (
    <th><button className="uppercase font-bold tracking-wider" onClick={() => setOrden(o => ({ k, asc: o.k === k ? !o.asc : true }))}>{t}{orden.k === k ? (orden.asc ? ' ▲' : ' ▼') : ''}</button></th>)
  return (
    <div className="space-y-5">
      <Bloque id="tabla" titulo="Tabla de detalle y prioridad"
        pregunta="Una fila por país evaluado, con los valores de sus indicadores y su clasificación. Ordene con los encabezados; clic en una fila para ver su historia año por año (drill-down)."
        derecha={sel && <button className="boton boton-fuerte" onClick={() => elegir(null)}>← Todos los países</button>}>
        <input className="boton w-full sm:w-64 mb-3 font-medium" placeholder="Buscar país…" value={texto} onChange={e => setTexto(e.target.value)} aria-label="Buscar país" />
        <Estado d={r} alto={320} vacio={d => d.length === 0}>{() => (
          <div className="overflow-x-auto max-h-[460px] overflow-y-auto border border-borde rounded-xl"><table className="w-full">
            <thead className="sticky top-0 bg-white"><tr><Th k="posicion" t="Puesto" /><Th k="nombre" t="País" /><Th k="subregion" t="Subregión" /><Th k="poblacion" t="Población" /><Th k="productividad" t="USD/t CO₂" /><Th k="co2_pc_t" t="t CO₂/hab" /><th>Clasificación</th></tr></thead>
            <tbody>{filas.map(p => <tr key={p.iso3} tabIndex={0} aria-selected={sel === p.iso3} onClick={() => elegir(p.iso3)} onKeyDown={e => e.key === 'Enter' && elegir(p.iso3)}
              className={`cursor-pointer hover:bg-arena ${sel === p.iso3 ? 'bg-cumple/5' : ''}`}>
              <td className="cifra font-bold">{p.posicion}</td><td className="font-semibold">{p.nombre}</td><td className="text-gris">{p.subregion}</td><td className="cifra">{millones(p.poblacion)}</td>
              <td className="cifra">{n0(p.productividad)}</td><td className="cifra">{n2(p.co2_pc_t)}</td>
              <td>{p.cumple ? <Sello tipo="cumple">Cumple</Sello> : <Sello tipo="falla">No cumple</Sello>} <span className="text-[11px] text-gris">{p.productividad < esc.min_productividad_usd_t ? 'productividad baja ' : ''}{p.co2_pc_t > esc.max_co2_pc_t ? 'emisiones altas' : ''}</span></td></tr>)}</tbody>
          </table></div>)}</Estado>
      </Bloque>
      {sel && <Ficha escenario={f.escenario} iso={sel} esc={esc} />}
    </div>
  )
}

function Ficha({ escenario, iso, esc }: { escenario: string; iso: string; esc: EscenarioDef }) {
  const r = useDatos<Detalle>(`detalle/${iso}`, { escenario })
  return (
    <Estado d={r} alto={400}>{d => {
      const an = d.anios.filter(a => !a.es_duplicado)
      return (
        <Bloque id="ficha" titulo={`${d.perfil.nombre} · puesto ${d.perfil.posicion} de 17`} pregunta={`${d.perfil.subregion} · capital ${d.pais.capital} · ${n0(d.pais.area_km2)} km²${d.pais.sin_litoral ? ' · sin litoral' : ''}. Franja sombreada: ventana de evaluación ${d.ventana[0]}–${d.ventana[1]}.`}
          derecha={d.perfil.cumple ? <Sello tipo="cumple">Cumple la regla</Sello> : <Sello tipo="falla">No cumple</Sello>}>
          <div className="grid lg:grid-cols-2 gap-5 mb-5">
            {[{ t: 'Productividad del carbono (USD/t)', k: 'productividad' as const, u: esc.min_productividad_usd_t, c: COLOR.cumple }, { t: 'CO₂ por habitante (t)', k: 'co2_pc_t' as const, u: esc.max_co2_pc_t, c: COLOR.falla }].map(g => (
              <Grafico key={g.k} descripcion={g.t} alto={250} opciones={{
                title: { text: g.t, textStyle: { fontSize: 12, fontWeight: 700, color: COLOR.texto } }, grid: { left: 8, right: 16, top: 44, bottom: 8, containLabel: true },
                tooltip: { trigger: 'axis', valueFormatter: (v: number) => n2(v) }, xAxis: { type: 'category', data: an.map(a => a.anio), boundaryGap: false },
                yAxis: { type: 'value', scale: true, splitLine: { lineStyle: { color: COLOR.eje } } },
                series: [{ type: 'line', symbol: 'none', lineStyle: { width: 2.6, color: g.c }, itemStyle: { color: g.c }, data: an.map(a => a[g.k]),
                  markArea: { silent: true, itemStyle: { color: 'rgba(30,27,75,0.06)' }, data: [[{ xAxis: d.ventana[0] }, { xAxis: d.ventana[1] }]] },
                  markLine: { silent: true, symbol: 'none', lineStyle: { type: 'dashed', color: '#23212f' }, label: { fontSize: 10, formatter: `umbral ${n1(g.u)}` }, data: [{ yAxis: g.u }] } }] }} />))}
          </div>
          <div className="max-h-72 overflow-auto border border-borde rounded-xl"><table className="w-full">
            <thead className="sticky top-0 bg-white"><tr><th>Año</th><th>Población</th><th>PIB (USD 2011)</th><th>CO₂ (Mt)</th><th>t/hab</th><th>USD/t</th></tr></thead>
            <tbody>{[...d.anios].reverse().map((a, i) => <tr key={i} className={a.es_duplicado ? 'bg-falla/10' : ''}>
              <td className="cifra font-semibold">{a.anio}{a.es_duplicado && <Sello tipo="falla">duplicada</Sello>}</td><td className="cifra">{millones(a.poblacion)}</td>
              <td className="cifra">{n1(a.pib / 1e9)} mil M</td><td className="cifra">{n1(a.co2_mt)}</td><td className="cifra">{n2(a.co2_pc_t)}</td><td className="cifra">{n0(a.productividad)}</td></tr>)}</tbody></table></div>
        </Bloque>)
    }}</Estado>
  )
}
