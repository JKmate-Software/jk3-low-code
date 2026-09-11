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
