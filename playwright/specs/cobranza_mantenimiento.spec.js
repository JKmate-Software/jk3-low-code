const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '111741702-cobranza_mantenimiento';

async function abrirForm(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

// Sucursal/Cobrador son SELECT AJAX (cJKSelect / SelectJKMT): el <select>/hidden input original
// (#ID) guarda el valor real que lee el JS del botón, pero la UI visible/interactiva es un grupo
// de controles con sufijos fijos generados por el widget: _JKSEARCH (input de búsqueda),
// _JKBTNCARET (abre el listado completo), _JKMENU (<ul> de resultados, <li><a id="#{ID}_ITEMID_{codigo}">).
function ajaxSelect(page, id) {
  return {
    search: page.locator(`#${id}_JKSEARCH`),
    caret: page.locator(`#${id}_JKBTNCARET`),
    menu: page.locator(`#${id}_JKMENU`),
    hidden: page.locator(`#${id}`),
    item: (codigo) => page.locator(`#${id}_ITEMID_${codigo}`),
  };
}

test('los controles de filtro (Periodo/Sucursal/Cobrador) y el botón de generar reporte están presentes y aceptan valores', async ({ page }) => {
  await abrirForm(page);

  const fechaDesde = page.locator('#FLTR_COBRANZA_MTTO_FECHA_DESDE');
  const fechaHasta = page.locator('#FLTR_COBRANZA_MTTO_FECHA_HASTA');
  const sucursal = ajaxSelect(page, 'FLTR_COBRANZA_MTTO_SUCURSAL');
  const cobrador = ajaxSelect(page, 'FLTR_COBRANZA_MTTO_COBRADOR');
  const boton = page.locator('#BTN_COBRANZA_MTTO_GENERAR_REPORTE');

  await expect(fechaDesde).toBeVisible();
  await expect(fechaHasta).toBeVisible();
  await expect(sucursal.search).toBeVisible();
  await expect(cobrador.search).toBeVisible();
  await expect(boton).toBeVisible();
  await expect(boton).toBeEnabled();

  // INPUT DATE2 es un datepicker (Bootstrap/Tempus Dominus): no acepta texto tipeado directo
  // (`.fill()` lo resetea a la fecha de hoy) -- hay que elegir el día haciendo click en el
  // calendario emergente (celdas `[data-action="selectDay"]`, dentro del mes ya visible).
  await fechaDesde.click();
  await page.locator('[data-action="selectDay"][data-day="05/09/2026"]').first().click();
  await expect(fechaDesde).toHaveValue('05/09/2026');

  await fechaHasta.click();
  await page.locator('[data-action="selectDay"][data-day="20/09/2026"]').first().click();
  await expect(fechaHasta).toHaveValue('20/09/2026');

  // Sucursal y Cobrador son opcionales: por defecto, sin selección, no llevan valor.
  await expect(sucursal.hidden).toHaveValue('');
  await expect(cobrador.hidden).toHaveValue('');

  // Sucursal acepta una selección real desde su listado (PROC_GET_SUCURSALES) -- código 14 = ASUNCION.
  await sucursal.caret.click();
  await expect(sucursal.item(14)).toBeVisible();
  await sucursal.item(14).click();
  await expect(sucursal.hidden).toHaveValue('14');
  await expect(sucursal.search).toHaveValue('ASUNCION');

  // Cobrador sigue opcional e independiente: no se vio afectado por elegir Sucursal.
  await expect(cobrador.hidden).toHaveValue('');
});

test('generar el reporte sin Fecha Desde/Hasta muestra la validación y no invoca el reporte', async ({ page }) => {
  await abrirForm(page);

  await page.locator('#BTN_COBRANZA_MTTO_GENERAR_REPORTE').click();

  const alerta = page.locator('#bsmsg-alert');
  await expect(alerta).toBeVisible();
  await expect(alerta.locator('.bsmsg-mensaje')).toContainText('Debe indicar Fecha Desde y Fecha Hasta');
});

// El botón dispara ReporteJKMT.stimulsoft(..., modal=false): el reporte se abre en una pestaña
// nueva (window.open), y es esa pestaña -no la principal- la que efectivamente llama al
// webservice PROC_LIST_COBROS_MANTENIMIENTO para traer los datos a mostrar.
function esperarRespuestaListado(popup) {
  return popup.waitForResponse((res) => {
    const postData = res.request().postData();
    return !!postData
      && postData.includes('_nombreMetodo_=PROC_LIST_COBROS_MANTENIMIENTO')
      && res.status() === 200;
  }, { timeout: 60000 });
}

async function generarReporte(page) {
  const [popup] = await Promise.all([
    page.waitForEvent('popup', { timeout: 60000 }),
    page.click('#BTN_COBRANZA_MTTO_GENERAR_REPORTE'),
  ]);
  const response = await esperarRespuestaListado(popup);
  const json = await response.json();
  return json?.resultado?.Table ?? [];
}

async function elegirPeriodoSeptiembre2026(page) {
  const fechaDesde = page.locator('#FLTR_COBRANZA_MTTO_FECHA_DESDE');
  const fechaHasta = page.locator('#FLTR_COBRANZA_MTTO_FECHA_HASTA');

  await fechaDesde.click();
  await page.locator('[data-action="selectDay"][data-day="01/09/2026"]').first().click();
  await fechaHasta.click();
  await page.locator('[data-action="selectDay"][data-day="30/09/2026"]').first().click();
}

test('sin filtro de Cobrador, el webservice PROC_LIST_COBROS_MANTENIMIENTO devuelve solo filas de Caja/Otros', async ({ page }) => {
  await abrirForm(page);
  await elegirPeriodoSeptiembre2026(page);

  const filas = await generarReporte(page);

  expect(filas.length).toBeGreaterThan(0);
  for (const fila of filas) {
    expect(fila.COBRADOR).toBe('Caja y otros');
  }
});

test('filtrando por un Cobrador puntual, todas las filas devueltas son de ese Cobrador y ninguna aparece duplicada por comprobante', async ({ page }) => {
  await abrirForm(page);
  await elegirPeriodoSeptiembre2026(page);

  // No hardcodeamos código/nombre de Cobrador: tomamos el primero real que ofrezca el propio
  // listado (PROC_GET_COBRADORES) para no atar el test a datos de un cliente/instancia puntual.
  const cobrador = ajaxSelect(page, 'FLTR_COBRANZA_MTTO_COBRADOR');
  await cobrador.caret.click();
  const primerItem = cobrador.menu.locator('a').first();
  await expect(primerItem).toBeVisible();
  const nombreCobrador = (await primerItem.textContent()).trim();
  await primerItem.click();
  await expect(cobrador.hidden).not.toHaveValue('');

  const filas = await generarReporte(page);

  test.skip(filas.length === 0,
    `El Cobrador "${nombreCobrador}" no tiene cobros en el período 01/09/2026-30/09/2026 en esta instancia - no hay datos para ejercitar el escenario.`);

  for (const fila of filas) {
    expect(fila.COBRADOR).toBe(nombreCobrador);
  }

  const comprobantes = filas.map((f) => f.NRO_COMPROBANTE);
  expect(new Set(comprobantes).size).toBe(comprobantes.length);
});

// Importes formateados según el país (FORMATO_IMPORTES_CON_SEP): prefijo, separador de miles y
// decimal variables, pero cantidad de decimales fija. Quedarse solo con los dígitos da el importe
// en la unidad mínima (ej. centavos), comparable entre filas y total sin conocer los separadores.
function importeEnUnidadMinima(fmt) {
  return Number(String(fmt ?? '').replace(/\D/g, '') || 0);
}

test('filtrando por una Sucursal, ninguna fila se duplica y la suma de filas coincide con la totalización', async ({ page }) => {
  await abrirForm(page);
  await elegirPeriodoSeptiembre2026(page);

  // Sucursal = donde se cobró (TIPOS_COMPROBANTES.COD_SUCURSAL). Tomamos la primera sucursal real
  // del listado (PROC_GET_SUCURSALES) para no atar el test a los códigos de un cliente puntual.
  const sucursal = ajaxSelect(page, 'FLTR_COBRANZA_MTTO_SUCURSAL');
  await sucursal.caret.click();
  const primerItem = sucursal.menu.locator('a').first();
  await expect(primerItem).toBeVisible();
  const nombreSucursal = (await primerItem.textContent()).trim();
  await primerItem.click();
  await expect(sucursal.hidden).not.toHaveValue('');

  const filas = await generarReporte(page);

  test.skip(filas.length === 0,
    `La Sucursal "${nombreSucursal}" no tiene cobros en el período 01/09/2026-30/09/2026 en esta instancia - no hay datos para ejercitar el escenario.`);

  for (const fila of filas) {
    expect(fila.SUCURSAL).toBe(nombreSucursal);
  }

  // Un comprobante que paga cuotas de dos contratos sale en una fila por contrato: la clave única
  // es comprobante + propuesta, no solo el comprobante.
  const claves = filas.map((f) => `${f.NRO_COMPROBANTE}|${f.PROPUESTA}`);
  expect(new Set(claves).size).toBe(claves.length);

  const sumaFilas = filas.reduce((acc, f) => acc + importeEnUnidadMinima(f.TOTAL_FMT), 0);
  expect(sumaFilas).toBe(importeEnUnidadMinima(filas[0].TOTALIZADO_TOTAL_FMT));
});
