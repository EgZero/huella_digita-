import { useState } from 'react'
import { enviar, useDatos } from './api'
import { Aviso, Esqueleto } from './componentes/ui'
import { Cifras, Composicion_, Dispersion, Histograma, Ranking, Situacion, Tendencia } from './componentes/VistaResumen'
import VistaEscenarios from './componentes/VistaEscenarios'
import VistaSimulador from './componentes/VistaSimulador'
import VistaDetalle from './componentes/VistaDetalle'
import Hallazgos from './componentes/Hallazgos'
import { Catalogo, Filtros } from './tipos'
import { fechaHora } from './formato'

const INICIO: Filtros = { escenario: 'base', subregion: [], poblacion: [] }
const PESTAÑAS = [['resumen', 'Resumen'], ['escenarios', 'Escenarios'], ['simulador', 'Simulador'], ['detalle', 'Países']] as const
type Pestaña = typeof PESTAÑAS[number][0]

export default function App() {
  const cat = useDatos<Catalogo>('catalogo', {})
  const [f, setF] = useState<Filtros>(INICIO)
  const [vista, setVista] = useState<Pestaña>('resumen')
  const [pais, setPais] = useState<string | null>(null)
  const [recarga, setRecarga] = useState<'libre' | 'trabajando' | 'error'>('libre')

  if (cat.error) return <div className="p-6 max-w-xl mx-auto"><Aviso mensaje={cat.error} reintentar={cat.reintentar} /></div>
  if (!cat.valor) return <div className="p-6 max-w-5xl mx-auto"><Esqueleto alto={520} /></div>
  const c = cat.valor
  const esc = c.escenarios.find(e => e.id === f.escenario)!
  const alternar = (k: 'subregion' | 'poblacion', v: string) => setF(s => ({ ...s, [k]: s[k].includes(v) ? s[k].filter(x => x !== v) : [...s[k], v] }))
  const hayFiltros = f.escenario !== 'base' || f.subregion.length + f.poblacion.length > 0
  const limpiar = () => { setF(INICIO); setPais(null) }
  const abrirPais = (iso: string | null) => { setPais(iso); if (iso) setVista('detalle') }
  const actualizar = async () => { setRecarga('trabajando'); try { await enviar('recarga'); cat.reintentar(); setRecarga('libre') } catch { setRecarga('error') } }

  return (
    <div className="min-h-screen lg:flex">
      <aside className="lg:w-72 lg:min-h-screen lg:sticky lg:top-0 lg:self-start bg-noche text-white p-5 space-y-6 shrink-0" aria-label="Filtros">
        <div>
          <h1 className="text-2xl font-extrabold tracking-tight">Huella <span className="text-[#b9a6ff]">LatAm</span></h1>
          <p className="text-xs text-white/70 mt-1 leading-relaxed">¿Qué países de América Latina usan mejor el carbono para generar riqueza?</p>
        </div>
        <fieldset><legend className="text-[10px] font-bold uppercase tracking-widest text-white/60 mb-2">Escenario</legend>
          <div className="space-y-1.5">{c.escenarios.map(e => (
            <label key={e.id} className={`flex gap-2 items-start rounded-xl px-3 py-2 cursor-pointer text-sm border ${f.escenario === e.id ? 'bg-white/15 border-white/40' : 'border-white/10 hover:bg-white/5'}`}>
              <input type="radio" name="esc" className="mt-1 accent-[#b9a6ff]" checked={f.escenario === e.id} onChange={() => setF(s => ({ ...s, escenario: e.id }))} />
              <span><b>{e.orden}. {e.titulo}</b></span></label>))}</div></fieldset>
        <fieldset><legend className="text-[10px] font-bold uppercase tracking-widest text-white/60 mb-2">Subregión</legend>
          <div className="flex flex-wrap gap-1.5">{c.subregiones.map(s => <button key={s} className="etiqueta !text-tinta" aria-pressed={f.subregion.includes(s)} onClick={() => alternar('subregion', s)}>{s}</button>)}</div></fieldset>
        <fieldset><legend className="text-[10px] font-bold uppercase tracking-widest text-white/60 mb-2">Tamaño de población</legend>
          <div className="flex flex-wrap gap-1.5">{c.clases.map(s => <button key={s} className="etiqueta !text-tinta" aria-pressed={f.poblacion.includes(s)} onClick={() => alternar('poblacion', s)}>{s}</button>)}</div></fieldset>
        <button className="boton w-full !text-tinta" onClick={limpiar} disabled={!hayFiltros && !pais}>Limpiar filtros</button>
        <div className="text-[11px] text-white/60 leading-relaxed border-t border-white/10 pt-4">
          Datos: Our World in Data (CO₂, PIB, población) y mledoze/countries, vía PostgreSQL. Periodo evaluado {esc.ventana_ini}–{esc.ventana_fin}; serie {c.anios.desde}–{c.anios.hasta}.
          <div className="mt-2">Última carga: <b className="text-white">{c.ultima_carga ? fechaHora(c.ultima_carga.momento) : '—'}</b></div>
          <button className="mt-2 px-2 py-1 rounded-lg border border-white/30 hover:bg-white/10 disabled:opacity-50" onClick={actualizar} disabled={recarga === 'trabajando'}>{recarga === 'trabajando' ? 'Recargando…' : 'Recargar datos'}</button>
          {recarga === 'error' && <div className="text-[#ffb4c8] mt-1">No se pudo recargar.</div>}
        </div>
      </aside>

      <div className="flex-1 min-w-0">
        <div className="bg-white/80 backdrop-blur border-b border-borde px-5 py-3 md:sticky top-0 z-20 flex flex-wrap items-center gap-x-6 gap-y-2">
          <nav className="flex gap-1 flex-wrap" aria-label="Vistas">{PESTAÑAS.map(([k, t]) => (
            <button key={k} onClick={() => setVista(k)} aria-current={vista === k} className={`px-3.5 py-1.5 rounded-xl text-sm font-bold ${vista === k ? 'bg-noche text-white' : 'text-gris hover:bg-black/5'}`}>{t}</button>))}</nav>
          <p className="text-xs text-gris">Activo: <b className="text-tinta">{esc.titulo}</b> · Subregión: <b className="text-tinta">{f.subregion.join(', ') || 'todas'}</b> · Población: <b className="text-tinta">{f.poblacion.join(', ') || 'todas'}</b>{pais && <> · País: <b className="text-tinta">{pais}</b></>}</p>
        </div>

        <main className="p-5 space-y-5 max-w-[1280px]">
          {vista === 'resumen' && <>
            <Situacion f={f} esc={esc} />
            <Cifras f={f} />
            <div className="grid xl:grid-cols-2 gap-5">
              <Ranking f={f} esc={esc} abrir={abrirPais} />
              <Dispersion f={f} esc={esc} />
            </div>
            <Tendencia f={f} esc={esc} />
            <div className="grid xl:grid-cols-2 gap-5"><Composicion_ f={f} /><Histograma f={f} /></div>
            <Hallazgos />
          </>}
          {vista === 'escenarios' && <VistaEscenarios escenarios={c.escenarios} />}
          {vista === 'simulador' && <VistaSimulador escenarios={c.escenarios} inicial={f.escenario} key={f.escenario} />}
          {vista === 'detalle' && <VistaDetalle f={f} esc={esc} sel={pais} elegir={setPais} />}
        </main>
      </div>
    </div>
  )
}
