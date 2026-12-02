import { ReactNode } from 'react'
import { Datos } from '../api'

export function Bloque({ titulo, pregunta, children, derecha, id }: { titulo: string; pregunta?: string; children: ReactNode; derecha?: ReactNode; id?: string }) {
  return (
    <section id={id} className="tarjeta p-5">
      <header className="flex items-start justify-between gap-3 mb-3">
        <div><h2 className="font-extrabold text-base">{titulo}</h2>{pregunta && <p className="text-xs text-gris mt-1 max-w-2xl leading-relaxed">{pregunta}</p>}</div>
        {derecha}
      </header>
      {children}
    </section>
  )
}

export function Cifra({ etiqueta, valor, unidad, nota, tono }: { etiqueta: string; valor: string; unidad?: string; nota?: string; tono?: 'bien' | 'mal' }) {
  const color = tono === 'bien' ? 'text-cumple' : tono === 'mal' ? 'text-falla' : 'text-tinta'
  return (
    <div className="tarjeta px-4 py-3" title={nota}>
      <div className="text-[10px] font-bold uppercase tracking-widest text-gris">{etiqueta}</div>
      <div className={`cifra text-[28px] leading-tight font-extrabold mt-0.5 ${color}`}>{valor}<span className="text-xs font-semibold text-gris ml-1">{unidad}</span></div>
      {nota && <div className="text-[11px] text-gris leading-snug">{nota}</div>}
    </div>
  )
}

type Tipo = 'cumple' | 'falla' | 'entra' | 'sale' | 'neutro'
export function Sello({ tipo, children }: { tipo: Tipo; children: ReactNode }) {
  const c = { cumple: 'bg-cumple/10 text-cumple', falla: 'bg-falla/15 text-[#a85d12]', entra: 'bg-entra/10 text-entra', sale: 'bg-sale/10 text-sale', neutro: 'bg-black/5 text-gris' }[tipo]
  return <span className={`inline-block px-2 py-0.5 rounded-md text-[11px] font-bold ${c}`}>{children}</span>
}

export const Esqueleto = ({ alto = 200 }: { alto?: number }) => <div role="status" aria-label="Cargando" className="animate-pulse rounded-xl bg-black/5" style={{ height: alto }} />

export function Aviso({ mensaje, reintentar }: { mensaje: string; reintentar?: () => void }) {
  return (
    <div role="alert" className="rounded-xl border border-sale/30 bg-sale/5 p-4 text-sm">
      <b className="text-sale">No se pudo cargar la información.</b> <span className="text-gris">{mensaje}</span>
      {reintentar && <button className="boton ml-3" onClick={reintentar}>Reintentar</button>}
    </div>
  )
}

export const Vacio = ({ children }: { children: ReactNode }) => <div className="rounded-xl border border-dashed border-borde bg-arena/60 p-6 text-center text-sm text-gris">{children}</div>

/** Resuelve los estados de un recurso: carga, error, vacío o contenido. */
export function Estado<T>({ d, alto = 200, vacio, children }: { d: Datos<T>; alto?: number; vacio?: (v: T) => boolean; children: (v: T) => ReactNode }) {
  if (d.error) return <Aviso mensaje={d.error} reintentar={d.reintentar} />
  if (!d.valor) return <Esqueleto alto={alto} />
  if (vacio?.(d.valor)) return <Vacio>No hay resultados con la selección actual. Quite algún filtro o pulse «Limpiar filtros».</Vacio>
  return <div className={d.cargando ? 'opacity-60 transition-opacity' : 'transition-opacity'}>{children(d.valor)}</div>
}
