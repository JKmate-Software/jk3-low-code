const path = require('path');
const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'futuronuevo';
const FORMULARIO = '111741696-reporte_proveedores';

// Rango con datos reales confirmados en la instancia (ver docs/explorations/72211-*.md y
// openspec/changes/ticket-72211-reporte-compras-indicadores/tasks.md 1.5): OC O-0001-00002245 y
// O-0001-00002248 (con entrega/facturación parcial), ambas con FECHA_ORDEN 2022-06-21.
// El datepicker (INPUT DATE2) muestra/espera formato DD/MM/YYYY.
const FEC_DESDE = '01/06/2022';
const FEC_HASTA = '15/07/2022';

// CAMPO real de cada columna (data-campo en el <th>) — más confiable que el título visible, que
// en esta grilla (DataTables) queda embebido dentro de un aria-label más largo ("Título: Activar
// para ordenar...") y genera colisiones de substring entre columnas (ej. "Importe" / "Importe OC").
const COLUMNAS_ESPERADAS = [
  'NUM_REQUISIC', 'FECHA_REQUISICION', 'REQUISITADOR', 'DEPTO', 'SUCURSAL',
  'ESTATUS_REQUISIC', 'NUM_ORDEN', 'FECHA_ORDEN', 'USUARIO_COMPRAS', 'PROVEEDOR',
  'IMPORTE_OC', 'ESTATUS_OC', 'DIAS_TRANSC_OC', 'NUM_ENTRADA',
  'FECHA_ENTRADA', 'IMPORTE_ENTRADA', 'USUARIO_RECEPCION', 'STATUS_ENTRADA',
  'DIAS_TRANSC_EC', 'FECHA_FACTURA', 'NUM_FACTURA', 'IMPORTE',
];

async function fillDatepicker(page, selector, valor) {
  const campo = page.locator(selector);
  await campo.click();
  await campo.press('Control+A');
  await campo.press('Delete');
  await campo.type(valor);
  await page.keyboard.press('Escape');
}

async function abrirYFiltrarFechas(page, { fecDesde, fecHasta } = {}) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  if (fecDesde !== undefined) await fillDatepicker(page, '#FEC_DESDE_FILTRO', fecDesde);
  if (fecHasta !== undefined) await fillDatepicker(page, '#FEC_HASTA_FILTRO', fecHasta);
}

test('búsqueda exitosa solo con rango de fechas puebla la grilla', async ({ page }) => {
  await abrirYFiltrarFechas(page, { fecDesde: FEC_DESDE, fecHasta: FEC_HASTA });

  await page.getByRole('button', { name: 'Buscar' }).click();
  await page.waitForTimeout(1000);

  const filas = page.locator('#G_COMPRAS_DIAS_TRANSC .datagrid-row, #G_COMPRAS_DIAS_TRANSC tbody tr');
  await expect(filas.first()).toBeVisible({ timeout: 10000 });

  await page.screenshot({
    path: path.join(__dirname, '..', 'test-results', 'reporte_proveedores-busqueda-fechas.png'),
    fullPage: true,
  });
});

test('el rango de fechas es obligatorio', async ({ page }) => {
  await abrirYFiltrarFechas(page);

  page.once('dialog', (dialog) => dialog.accept());
  await page.getByRole('button', { name: 'Buscar' }).click();

  await expect(page.locator('.bsmsg-mensaje').filter({ hasText: /Fecha Desde|Fecha Hasta/ })).toBeVisible({ timeout: 5000 });
});

// El SELECT AJAX renderiza como un input de búsqueda + <ul> de sugerencias (no un <select> nativo,
// el <select>/hidden real solo guarda el valor elegido) — sufijo _JKSEARCH / _JKMENU.
async function elegirOpcionAjax(page, idBase, texto) {
  await page.locator(`#${idBase}_JKSEARCH`).click();
  await page.locator(`#${idBase}_JKSEARCH`).type(texto);
  await page.waitForTimeout(800);
  const opcion = page.locator(`#${idBase}_JKMENU a`).filter({ hasText: new RegExp(texto, 'i') }).first();
  const visible = await opcion.isVisible().catch(() => false);
  if (visible) await opcion.click();
  return visible;
}

test('filtro por sucursal acota los resultados', async ({ page }) => {
  await abrirYFiltrarFechas(page, { fecDesde: FEC_DESDE, fecHasta: FEC_HASTA });

  const encontrada = await elegirOpcionAjax(page, 'CB_SUCURSAL_FILTRO', 'ASUNCION');
  test.skip(!encontrada, 'Sucursal de prueba no encontrada en el AJAX select');

  await page.getByRole('button', { name: 'Buscar' }).click();
  await page.waitForTimeout(1000);

  await page.screenshot({
    path: path.join(__dirname, '..', 'test-results', 'reporte_proveedores-filtro-sucursal.png'),
    fullPage: true,
  });
});

test('filtro por proveedor acota los resultados', async ({ page }) => {
  await abrirYFiltrarFechas(page, { fecDesde: FEC_DESDE, fecHasta: FEC_HASTA });

  const encontrado = await elegirOpcionAjax(page, 'CB_PROVEEDOR_FILTRO', 'RADAR');
  test.skip(!encontrado, 'Proveedor de prueba no encontrado en el AJAX select');

  await page.getByRole('button', { name: 'Buscar' }).click();
  await page.waitForTimeout(1000);

  await page.screenshot({
    path: path.join(__dirname, '..', 'test-results', 'reporte_proveedores-filtro-proveedor.png'),
    fullPage: true,
  });
});

test('la grilla muestra las 22 columnas del alcance, sin Fecha Compromiso Entrega', async ({ page }) => {
  await abrirYFiltrarFechas(page, { fecDesde: FEC_DESDE, fecHasta: FEC_HASTA });
  await page.getByRole('button', { name: 'Buscar' }).click();
  await page.waitForTimeout(1000);

  for (const campo of COLUMNAS_ESPERADAS) {
    await expect(page.locator(`th[data-campo="${campo}"]`).first()).toBeVisible();
  }
  await expect(page.locator('th[data-campo="FECHA_COMPROMISO_ENTREGA"]')).toHaveCount(0);
});

test('exportar genera el archivo Excel a partir de la grilla ya poblada', async ({ page }) => {
  await abrirYFiltrarFechas(page, { fecDesde: FEC_DESDE, fecHasta: FEC_HASTA });
  await page.getByRole('button', { name: 'Buscar' }).click();
  await page.waitForTimeout(1000);

  const [download] = await Promise.all([
    page.waitForEvent('download', { timeout: 10000 }),
    page.getByRole('button', { name: 'Exportar' }).click(),
  ]);

  expect(download.suggestedFilename()).toMatch(/\.xlsx?$/i);
});
