import { useEffect, useRef } from 'react'
import * as echarts from 'echarts/core'
import { BarChart, LineChart, ScatterChart } from 'echarts/charts'
import { GridComponent, TooltipComponent, LegendComponent, MarkLineComponent, MarkAreaComponent, TitleComponent } from 'echarts/components'
import { CanvasRenderer } from 'echarts/renderers'
echarts.use([BarChart, LineChart, ScatterChart, GridComponent, TooltipComponent, LegendComponent, MarkLineComponent, MarkAreaComponent, TitleComponent, CanvasRenderer])

/** Contenedor de Apache ECharts: se ajusta al ancho y reporta el clic sobre un elemento. */
export default function Grafico({ opciones, alto = 300, alClic, descripcion }: { opciones: object; alto?: number; alClic?: (p: any) => void; descripcion: string }) {
  const caja = useRef<HTMLDivElement>(null)
  const motor = useRef<echarts.ECharts | null>(null)
  const clic = useRef(alClic); clic.current = alClic
  useEffect(() => {
    const g = echarts.init(caja.current!); motor.current = g
    g.on('click', p => clic.current?.(p))
    const ro = new ResizeObserver(() => g.resize()); ro.observe(caja.current!)
    return () => { ro.disconnect(); g.dispose() }
  }, [])
  useEffect(() => { motor.current?.setOption({ textStyle: { fontFamily: 'Manrope, system-ui' }, animationDuration: 250, ...opciones }, true) }, [opciones])
  return <div ref={caja} role="img" aria-label={descripcion} style={{ height: alto, width: '100%' }} />
}
