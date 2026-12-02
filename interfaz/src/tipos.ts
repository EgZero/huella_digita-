export interface EscenarioDef { id: string; titulo: string; detalle: string; orden: number; min_productividad_usd_t: number; max_co2_pc_t: number; ventana_ini: number; ventana_fin: number; archivo_a: string; archivo_b: string }
export interface Catalogo { escenarios: EscenarioDef[]; subregiones: string[]; clases: string[]; anios: { desde: number; hasta: number }; ultima_carga: { momento: string; origen: string; detalle: string } | null }
export interface Indicadores { paises: number; cumplen: number; cumplimiento_pct: number | null; co2_mt_total: number | null; productividad_media: number | null; co2_pc_medio: number | null; variacion_prod_vs_base_pct: number | null }
export interface Pais { iso3: string; nombre: string; subregion: string; area_km2: number; co2_pc_t: number; productividad: number; co2_mt: number; poblacion: number; clase_pob: string; cumple: boolean; posicion: number }
export interface Serie { paises: { iso3: string; nombre: string; anio: number; valor: number }[]; promedio: { anio: number; valor: number }[] }
export interface Composicion { subregion: string; cumplen: number; no_cumplen: number }
export interface Barra { desde: number; hasta: number; paises: number; cumplen: number }
export interface PaisSim extends Pais { cumple_original: boolean; estado: 'ingresa' | 'sale' | 'se mantiene' | 'no cumple'; falla_productividad: boolean; falla_co2: boolean }
export interface Simulacion { cumplen_original: number; cumplen_simulado: number; diferencia: number; original: { min_prod: number; max_co2pc: number }; simulado: { min_prod: number; max_co2pc: number }; paises: PaisSim[] }
export interface Sens { min_prod: number; cumplen: number }
interface Lado { productividad: number; co2_pc_t: number; posicion: number; cumple: boolean }
export interface FilaContraste { iso3: string; nombre: string; base: Lado; variante: Lado; delta_productividad: number; delta_co2_pc: number; delta_posicion: number; ingresa: boolean; sale: boolean; cambia_posicion: boolean }
export interface Contraste { base: EscenarioDef; variante: EscenarioDef; paises: FilaContraste[]; conteo: { escenario: string; filas_crudas: number; filas_limpias: number; duplicadas: number }[]; duplicados: { iso3: string; anio: number }[]; resumen: { ingresan: string[]; salen: string[]; cambian_posicion: string[]; decision_conservada: boolean } }
export interface Detalle { perfil: Pais; pais: { capital: string; area_km2: number; sin_litoral: boolean }; anios: { anio: number; poblacion: number; pib: number; co2_mt: number; co2_pc_t: number; productividad: number; es_duplicado: boolean }[]; ventana: [number, number] }
export interface Filtros { escenario: string; subregion: string[]; poblacion: string[] }
