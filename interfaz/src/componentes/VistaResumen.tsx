import { Bloque, Cifra, Estado } from './ui'
import Grafico from './Grafico'
import { useDatos } from '../api'
import { Barra, Composicion, EscenarioDef, Filtros, Indicadores, Pais, Serie } from '../tipos'
import { COLOR, PALETA_LINEAS, millones, n0, n1, n2, pct } from '../formato'

const P = (f: Filtros) => ({ escenario: f.escenario, subregion: f.subregion, poblacion: f.poblacion })
const MARGEN = { left: 8, right: 20, top: 30, bottom: 8, containLabel: true }
const REJILLA = { lineStyle: { color: COLOR.eje } }

export function Situacion({ f, esc }: { f: Filtros; esc: EscenarioDef }) {
  const r = useDatos<Pais[]>('paises', P(f))
  return (
    <Estado d={r} alto={80}>{ps => {
      const ok = ps.filter(p => p.cumple)
      return (
        <div role="status" className="tarjeta p-5 border-l-[6px]" style={{ borderLeftColor: ok.length ? COLOR.cumple : COLOR.falla }}>
          <p className="text-xl font-extrabold leading-snug">
            {ps.length === 0 ? 'No hay países en la selección.' : ok.length === 0 ? 'Ningún país cumple la regla en esta selección.'
              : <>{ok.length} de {ps.length} países cumplen la regla: <span className="text-cumple">{ok.slice(0, 6).map(p => p.nombre).join(', ')}{ok.length > 6 ? '…' : ''}</span>.</>}
          </p>
          <p className="text-sm text-gris mt-1">
            Regla del escenario: productividad del carbono ≥ {n0(esc.min_productividad_usd_t)} USD por t de CO₂ <b>y</b> emisiones ≤ {n1(esc.max_co2_pc_t)} t por habitante
            (promedio {esc.ventana_ini}–{esc.ventana_fin}).
            {ps.length > 0 && ok.length < ps.length && <> Mayor brecha: <b className="text-[#a85d12]">{ps.filter(p => !p.cumple).sort((a, b) => a.productividad - b.productividad)[0].nombre}</b> (la productividad más baja).</>}
          </p>
        </div>)
    }}</Estado>
  )
}

export function Cifras({ f }: { f: Filtros }) {
  const r = useDatos<Indicadores>('indicadores', P(f))
  return (
    <Estado d={r} alto={90}>{k => (
      <div className="grid grid-cols-2 md:grid-cols-4 gap-3">
        <Cifra etiqueta="Países evaluados" valor={n0(k.paises)} nota="Con PIB y CO₂ en el periodo" />
        <Cifra etiqueta="Cumplen la regla" valor={n0(k.cumplen)} tono={k.cumplen ? 'bien' : 'mal'} nota="Productividad y emisiones" />
        <Cifra etiqueta="Cumplimiento" valor={n1(k.cumplimiento_pct)} unidad="%" tono={k.cumplimiento_pct ? 'bien' : 'mal'} nota="Cumplen / evaluados" />
        <Cifra etiqueta="CO₂ anual total" valor={n1(k.co2_mt_total)} unidad="Mt" nota="Suma de promedios anuales" />
        <Cifra etiqueta="Productividad media" valor={n0(k.productividad_media)} unidad="USD/t" nota="PIB por tonelada de CO₂; mayor es mejor" />
        <Cifra etiqueta="CO₂ per cápita medio" valor={n2(k.co2_pc_medio)} unidad="t/hab" nota="Menor es mejor" />
        <Cifra etiqueta="Variación vs base" valor={pct(k.variacion_prod_vs_base_pct)} tono={k.variacion_prod_vs_base_pct && k.variacion_prod_vs_base_pct < 0 ? 'mal' : undefined} nota="Productividad media frente al escenario base" />
      </div>)}</Estado>
  )
}

export function Ranking({ f, esc, abrir }: { f: Filtros; esc: EscenarioDef; abrir: (iso: string) => void }) {
  const r = useDatos<Pais[]>('paises', P(f))
  return (
    <Bloque id="ranking" titulo="¿Qué países son más eficientes?" pregunta="Barras ordenadas por productividad del carbono: comparan entidades con una sola medida. Violeta cumple la regla, ámbar no. La línea marca el mínimo. Clic en una barra para ver su detalle.">
      <Estado d={r} alto={380} vacio={d => d.length === 0}>{ps => {
        const orden = [...ps].sort((a, b) => a.productividad - b.productividad)
        return <Grafico descripcion="Productividad del carbono por país" alto={Math.max(240, orden.length * 26 + 50)} alClic={p => abrir(orden[p.dataIndex].iso3)} opciones={{
          grid: { ...MARGEN, right: 56, bottom: 34 },
          tooltip: { formatter: (p: any) => { const c = orden[p.dataIndex]; return `<b>${c.nombre}</b> · puesto ${c.posicion}<br/>${n0(c.productividad)} USD/t · ${n2(c.co2_pc_t)} t/hab<br/>${c.cumple ? 'Cumple la regla' : 'No cumple'}` } },
          xAxis: { type: 'value', name: 'USD de PIB por tonelada de CO₂', nameLocation: 'middle', nameGap: 26, splitLine: REJILLA },
          yAxis: { type: 'category', data: orden.map(c => c.nombre), axisTick: { show: false }, axisLabel: { fontSize: 11 } },
          series: [{ type: 'bar', barWidth: 14, itemStyle: { borderRadius: [0, 6, 6, 0] }, label: { show: true, position: 'right', fontSize: 10, formatter: (p: any) => n0(p.value) },
            data: orden.map(c => ({ value: c.productividad, itemStyle: { color: c.cumple ? COLOR.cumple : COLOR.falla } })),
            markLine: { silent: true, symbol: 'none', lineStyle: { color: '#23212f', type: 'dashed' }, label: { formatter: `mín ${n0(esc.min_productividad_usd_t)}`, fontSize: 10 }, data: [{ xAxis: esc.min_productividad_usd_t }] } }],
        }} />
      }}</Estado>
    </Bloque>
  )
}

export function Dispersion({ f, esc }: { f: Filtros; esc: EscenarioDef }) {
  const r = useDatos<Pais[]>('paises', P(f))
  return (
    <Bloque id="dispersion" titulo="¿Quién logra poco CO₂ y mucho PIB a la vez?" pregunta="Dispersión: relaciona productividad (x) y emisiones por habitante (y). El tamaño es la población. El rectángulo violeta es la zona que cumple la regla.">
      <Estado d={r} alto={380} vacio={d => d.length === 0}>{ps => (
        <Grafico descripcion="Productividad frente a emisiones per cápita" alto={420} opciones={{
          grid: { left: 8, right: 24, top: 36, bottom: 34, containLabel: true },
          tooltip: { formatter: (p: any) => `<b>${p.data[3]}</b><br/>${n0(p.data[0])} USD/t · ${n2(p.data[1])} t/hab<br/>Población ${millones(p.data[2])}` },
          xAxis: { type: 'value', name: 'Productividad (USD/t CO₂)', nameLocation: 'middle', nameGap: 26, splitLine: REJILLA },
          yAxis: { type: 'value', name: 't CO₂ por habitante', nameTextStyle: { align: 'left' }, splitLine: REJILLA },
          series: [{ type: 'scatter', symbolSize: (v: number[]) => 8 + Math.sqrt(v[2] / 1e6) * 2.4,
            data: ps.map(p => ({ value: [p.productividad, p.co2_pc_t, p.poblacion, p.nombre, p.iso3], itemStyle: { color: p.cumple ? COLOR.cumple : COLOR.falla, opacity: 0.85 } })),
            label: { show: true, formatter: (p: any) => p.data.value[4], fontSize: 9, position: 'top', color: '#23212f' },
            markArea: { silent: true, itemStyle: { color: 'rgba(109,74,223,0.07)' }, data: [[{ xAxis: esc.min_productividad_usd_t, yAxis: 0 }, { xAxis: 'max', yAxis: esc.max_co2_pc_t }]] } }],
        }} />)}</Estado>
    </Bloque>
  )
}

export function Tendencia({ f, esc }: { f: Filtros; esc: EscenarioDef }) {
  const r = useDatos<Serie>('serie', P(f))
  return (
    <Bloque id="tendencia" titulo="¿Cómo evolucionó el CO₂ por habitante?" pregunta="Líneas anuales 1990-2022 (datos históricos reales). Se muestran los 6 países mejor ubicados de la selección; la línea punteada es el promedio de todos los filtrados. La franja es la ventana de evaluación.">
      <Estado d={r} alto={320} vacio={d => d.paises.length === 0}>{s => {
        const codigos = [...new Set(s.paises.map(p => p.iso3))]
        const anios = s.promedio.map(p => p.anio)
        return <Grafico descripcion="Emisiones per cápita por año" alto={340} opciones={{
          grid: { left: 8, right: 16, top: 54, bottom: 8, containLabel: true }, legend: { top: 0, type: 'scroll' },
          tooltip: { trigger: 'axis', valueFormatter: (v: number) => n2(v) + ' t/hab' },
          xAxis: { type: 'category', data: anios, boundaryGap: false }, yAxis: { type: 'value', name: 't/hab', nameTextStyle: { align: 'left' }, splitLine: REJILLA },
          series: [...codigos.map((c, i) => ({ name: s.paises.find(p => p.iso3 === c)!.nombre, type: 'line', symbol: 'none', lineStyle: { width: 2.4 }, itemStyle: { color: PALETA_LINEAS[i % 8] },
            data: anios.map(a => s.paises.find(p => p.iso3 === c && p.anio === a)?.valor ?? null),
            ...(i === 0 ? { markArea: { silent: true, itemStyle: { color: 'rgba(30,27,75,0.06)' }, data: [[{ xAxis: esc.ventana_ini }, { xAxis: esc.ventana_fin }]] } } : {}) })),
            { name: 'Promedio de la selección', type: 'line', symbol: 'none', lineStyle: { width: 2, type: 'dashed', color: '#23212f' }, itemStyle: { color: '#23212f' }, data: s.promedio.map(p => p.valor) }],
        }} />
      }}</Estado>
    </Bloque>
  )
}

export function Composicion_({ f }: { f: Filtros }) {
  const r = useDatos<Composicion[]>('composicion', P(f))
  return (
    <Bloque id="composicion" titulo="¿Cómo se reparten los países que cumplen?" pregunta="Barras apiladas por subregión: composición de cada grupo entre los que cumplen y los que no.">
      <Estado d={r} alto={300} vacio={d => d.length === 0}>{c => (
        <Grafico descripcion="Países que cumplen y no cumplen por subregión" alto={300} opciones={{
          grid: { ...MARGEN, top: 44 }, legend: { top: 0 }, tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' } },
          xAxis: { type: 'category', data: c.map(x => x.subregion) }, yAxis: { type: 'value', name: 'países', minInterval: 1, splitLine: REJILLA },
          series: [{ name: 'Cumplen', type: 'bar', stack: 'a', barMaxWidth: 54, itemStyle: { color: COLOR.cumple }, data: c.map(x => x.cumplen) },
                   { name: 'No cumplen', type: 'bar', stack: 'a', barMaxWidth: 54, itemStyle: { color: COLOR.falla }, data: c.map(x => x.no_cumplen) }],
        }} />)}</Estado>
    </Bloque>
  )
}

export function Histograma({ f }: { f: Filtros }) {
  const r = useDatos<Barra[]>('distribucion', P(f))
  return (
    <Bloque id="distribucion" titulo="¿Cómo se distribuye la productividad?" pregunta="Histograma en tramos de 1 000 USD/t: muestra si los países se agrupan o se dispersan y en qué tramo empiezan a cumplir.">
      <Estado d={r} alto={300} vacio={d => d.length === 0}>{b => (
        <Grafico descripcion="Histograma de productividad" alto={300} opciones={{
          grid: { ...MARGEN, top: 44 }, legend: { top: 0 }, tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' } },
          xAxis: { type: 'category', data: b.map(x => `${x.desde / 1000}-${x.hasta / 1000}k`), name: 'USD/t', nameLocation: 'middle', nameGap: 26 },
          yAxis: { type: 'value', name: 'países', minInterval: 1, splitLine: REJILLA },
          series: [{ name: 'Cumplen', type: 'bar', stack: 'h', itemStyle: { color: COLOR.cumple }, data: b.map(x => x.cumplen) },
                   { name: 'No cumplen', type: 'bar', stack: 'h', itemStyle: { color: COLOR.falla }, data: b.map(x => x.paises - x.cumplen) }],
        }} />)}</Estado>
    </Bloque>
  )
}
