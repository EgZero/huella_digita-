import { useEffect, useRef, useState } from 'react'

export type Parametros = Record<string, string | number | undefined | null | string[]>

export function cadena(p: Parametros): string {
  const u = new URLSearchParams()
  Object.entries(p).forEach(([k, v]) => {
    if (v === undefined || v === null || v === '') return
    Array.isArray(v) ? v.forEach(x => u.append(k, x)) : u.set(k, String(v))
  })
  return u.toString()
}

async function pedir<T>(ruta: string, p: Parametros, senal?: AbortSignal): Promise<T> {
  const r = await fetch(`/api/${ruta}?${cadena(p)}`, { signal: senal })
  if (!r.ok) {
    const cuerpo = await r.json().catch(() => ({}))
    throw new Error(`${r.status} ${cuerpo.detail ?? r.statusText}`)
  }
  return r.json()
}

export async function enviar(ruta: string): Promise<unknown> {
  const r = await fetch(`/api/${ruta}`, { method: 'POST' })
  if (!r.ok) throw new Error(`${r.status} ${r.statusText}`)
  return r.json()
}

export interface Datos<T> { valor: T | null; cargando: boolean; error: string | null; reintentar: () => void }

/** Pide un recurso al servidor; descarta respuestas viejas y expone estado de carga/error. */
export function useDatos<T>(ruta: string, params: Parametros, espera = 0): Datos<T> {
  const [est, setEst] = useState<{ valor: T | null; cargando: boolean; error: string | null }>({ valor: null, cargando: true, error: null })
  const [vuelta, setVuelta] = useState(0)
  const clave = `${ruta}?${cadena(params)}`
  const ultima = useRef(clave)
  useEffect(() => {
    const ac = new AbortController()
    ultima.current = clave
    setEst(e => ({ ...e, cargando: true, error: null }))
    const t = setTimeout(() => {
      pedir<T>(ruta, params, ac.signal)
        .then(valor => setEst({ valor, cargando: false, error: null }))
        .catch(e => { if (e.name !== 'AbortError') setEst({ valor: null, cargando: false, error: String(e.message ?? e) }) })
    }, espera)
    return () => { clearTimeout(t); ac.abort() }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [clave, vuelta])
  return { ...est, reintentar: () => setVuelta(v => v + 1) }
}
