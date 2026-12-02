const f = (d: number) => new Intl.NumberFormat('es-EC', { minimumFractionDigits: d, maximumFractionDigits: d })
export const n0 = (x?: number | null) => x == null ? '—' : f(0).format(x)
export const n1 = (x?: number | null) => x == null ? '—' : f(1).format(x)
export const n2 = (x?: number | null) => x == null ? '—' : f(2).format(x)
export const pct = (x?: number | null) => x == null ? '—' : `${x > 0 ? '+' : ''}${f(1).format(x)} %`
export const millones = (x: number) => `${f(1).format(x / 1e6)} M`
export const fechaHora = (iso: string) => new Date(iso).toLocaleString('es-EC', { dateStyle: 'medium', timeStyle: 'short' })
export const COLOR = { cumple: '#6d4adf', falla: '#d9822b', entra: '#0f9fb0', sale: '#d6336c', eje: '#ebe7dc', texto: '#6b6880' }
export const PALETA_LINEAS = ['#6d4adf', '#0f9fb0', '#d9822b', '#d6336c', '#2f7d4f', '#3b5bdb', '#8a5a2b', '#7a7a7a']
export const ISO_A_NOMBRE_CORTO = (nombre: string) => nombre.replace('Dominican Republic', 'Rep. Dominicana')
