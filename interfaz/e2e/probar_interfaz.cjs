// Pruebas de interfaz con Playwright.  Uso: node e2e/probar_interfaz.cjs ../capturas   (interfaz en :5173/5174, API en :8001)
const { chromium } = require('playwright')
const salida = process.argv[2] || '../capturas'
const URL = process.env.URL || 'http://127.0.0.1:5173'
const res = []
const ok = (id, cond, esperado, observado) => { res.push({ id, esperado, observado: String(observado), ok: !!cond }); console.log(cond ? 'OK   ' : 'FALLA', id, '|', esperado, '|', observado) }
const limpio = s => s.replace(/\s+/g, ' ').trim()

;(async () => {
  const b = await chromium.launch(); const errs = []
  const ctx = await b.newContext({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2 }); const p = await ctx.newPage()
  p.on('console', m => m.type() === 'error' && errs.push(m.text())); p.on('pageerror', e => errs.push(String(e)))
  const cifras = async () => (await p.locator('.tarjeta .cifra.text-\\[28px\\]').allInnerTexts()).map(limpio)
  const cuerpo = async () => limpio(await p.locator('body').innerText())
  const abrir = async () => { await p.goto(URL); await p.waitForSelector('text=Mayor brecha'); await p.waitForTimeout(1500) }

  await abrir()
  ok('U1', /6 de 17 países cumplen la regla/.test(await cuerpo()), 'Situación: 6 de 17 países cumplen', (await cuerpo()).match(/\d+ de \d+ países cumplen/)?.[0])
  const k = await cifras()
  ok('U2', k.join('|').replace(/ /g, '') === '17|6|35,3%|1.595,9Mt|6.063USD/t|2,18t/hab|0,0%', 'KPI base = 17|6|35,3 %|1.595,9 Mt|6.063 USD/t|2,18 t/hab|0,0 %', k.join('|'))
  ok('U3', await p.locator('canvas').count() >= 5, '≥5 gráficos (canvas)', await p.locator('canvas').count())
  await p.screenshot({ path: `${salida}/01_resumen_base.png`, fullPage: true })

  // Filtros de la barra lateral (slice / dice)
  await p.click('aside button:has-text("Centroamérica")'); await p.waitForTimeout(900)
  let k2 = await cifras(); ok('U4', k2[0] === '6' && k2[1] === '4', 'Filtro Centroamérica: 6 evaluados, 4 cumplen (SQL V16)', k2.slice(0, 2).join('/'))
  await p.click('aside button:has-text("Limpiar filtros")'); await p.waitForTimeout(600)
  await p.click('aside button:has-text("Pequeño")'); await p.waitForTimeout(900)
  k2 = await cifras(); ok('U5', k2[0] === '6', 'Filtro población pequeña: 6 países (SQL V17)', k2[0])
  await p.click('aside button:has-text("México")'); await p.waitForTimeout(1000)
  ok('U6', /No hay resultados con la selección actual/.test(await cuerpo()), 'Pequeño + México → estado sin resultados', 'mensaje vacío')
  await p.screenshot({ path: `${salida}/02_estado_vacio.png`, fullPage: false })
  await p.click('aside button:has-text("Limpiar filtros")'); await p.waitForTimeout(700)

  // Escenario 2 desde la barra lateral
  await p.click('aside label:has-text("Cambio que altera")'); await p.waitForTimeout(1000)
  k2 = await cifras(); ok('U7', k2[6] === '-1,2 %', 'Escenario 2: variación de productividad media −1,2 % (SQL V9)', k2[6])
  await p.click('nav button:has-text("Escenarios")'); await p.waitForSelector('text=Ingresan'); await p.waitForTimeout(1000)
  let t = await cuerpo(); ok('U8', /Ingresan: Brasil · Salen: Panamá/.test(t), 'Contraste: ingresa Brasil, sale Panamá (SQL V7)', (t.match(/Ingresan:[^·]*· Salen: \S+/) || [''])[0])
  await p.screenshot({ path: `${salida}/03_contraste_alteracion.png`, fullPage: true })
  await p.click('#contraste button:has-text("conserva")'); await p.waitForSelector('text=Limpieza de duplicados'); await p.waitForTimeout(700)
  t = await cuerpo(); ok('U9', /La decisión se conserva/.test(t) && /563 filas, de las cuales 2 repetidas/.test(t) && /quedan 561 filas/.test(t), 'Escenario 3: 563 → 561 filas y decisión conservada (SQL V10-V11)', /563 filas/.test(t))
  await p.screenshot({ path: `${salida}/04_contraste_duplicado.png`, fullPage: true })

  // Simulador
  await p.click('aside label:has-text("Base")'); await p.click('nav button:has-text("Simulador")'); await p.waitForSelector('#simulador'); await p.waitForTimeout(900)
  const fijar = (i, v) => p.locator('#simulador input[type=range]').nth(i).evaluate((el, v) => { Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set.call(el, v); el.dispatchEvent(new Event('input', { bubbles: true })) }, v)
  await fijar(0, '6000'); await p.waitForTimeout(1200)
  let s = limpio(await p.locator('#simulador').innerText()); ok('U10', /ORIGINAL 6 SIMULADA 8 DIFERENCIA \+2/.test(s), 'Simulador base 6000 USD/t: original 6, simulada 8, +2 (SQL V13)', (s.match(/ORIGINAL.{0,34}/) || [''])[0])
  await p.screenshot({ path: `${salida}/05_simulador.png`, fullPage: true })
  await fijar(0, '12000'); await p.waitForTimeout(1100)
  ok('U11', /ningún país cumple/.test(limpio(await p.locator('#simulador').innerText())), 'Simulador 12000 USD/t → ningún país cumple (SQL V15)', 'mensaje vacío')
  await p.click('#simulador button:has-text("Restablecer umbrales")'); await p.waitForTimeout(900)
  s = limpio(await p.locator('#simulador').innerText()); ok('U12', /Productividad mínima: 7\.000 USD\/t/.test(s) && /ORIGINAL 6 SIMULADA 6 DIFERENCIA 0/.test(s), 'Restablecer vuelve a 7.000 USD/t y diferencia 0', 'ok')

  // Drill-down y roll-up
  await p.click('nav button:has-text("Países")'); await p.waitForSelector('#tabla tbody tr'); await p.click('#tabla tr:has-text("Ecuador")'); await p.waitForSelector('#ficha'); await p.waitForTimeout(1200)
  t = await cuerpo(); ok('U13', /Ecuador · puesto 12 de 17/.test(t), 'Drill-down: Ecuador puesto 12 de 17', (t.match(/Ecuador · puesto \d+ de 17/) || [''])[0])
  ok('U14', (await p.locator('#ficha tbody tr').count()) === 33, 'Ficha con 33 años (1990-2022)', await p.locator('#ficha tbody tr').count())
  await p.screenshot({ path: `${salida}/06_detalle_pais.png`, fullPage: true })
  await p.click('button:has-text("← Todos los países")'); await p.waitForTimeout(500); ok('U15', (await p.locator('#ficha').count()) === 0, 'Roll-up: vuelve a la lista de países', 'ok')
  await p.click('#tabla th button:has-text("USD/t CO₂")'); await p.waitForTimeout(300)
  ok('U16', limpio(await p.locator('#tabla tbody tr').first().innerText()).includes('Costa Rica') === false, 'Ordenar por productividad ascendente cambia la primera fila', limpio(await p.locator('#tabla tbody tr').first().innerText()).slice(0, 25))

  // Error de API
  const p2 = await ctx.newPage(); await p2.route('**/api/indicadores*', r => r.fulfill({ status: 500, body: '{"detail":"fallo simulado"}', contentType: 'application/json' }))
  await p2.goto(URL); await p2.waitForSelector('text=No se pudo cargar'); ok('U17', (await p2.locator('[role=alert] button:has-text("Reintentar")').count()) > 0, 'Error de API → mensaje con botón Reintentar', 'visible')
  await p2.screenshot({ path: `${salida}/07_estado_error.png` }); await p2.close()

  // Móvil
  const m = await b.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2 }); const pm = await m.newPage()
  await pm.goto(URL); await pm.waitForSelector('text=Mayor brecha'); await pm.waitForTimeout(1500)
  const ancho = await pm.evaluate(() => document.documentElement.scrollWidth); ok('U18', ancho <= 392, 'Móvil 390 px sin scroll horizontal', ancho)
  await pm.screenshot({ path: `${salida}/08_movil.png` })
  ok('U19', errs.filter(e => !/fonts\.g|ERR_TUNNEL|favicon/.test(e)).length === 0, 'Sin errores de consola', errs.join(' | ').slice(0, 200) || 'ninguno')
  await b.close()
  require('fs').writeFileSync(`${salida}/../docs/resultados_interfaz.json`, JSON.stringify(res, null, 1))
  process.exit(res.every(r => r.ok) ? 0 : 1)
})()
