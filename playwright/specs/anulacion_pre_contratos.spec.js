const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '111161043-anulacion_pre_contratos';

// Change openspec/changes/dm-tarea-6120-anulacion-precontratos-filtro-coordinador (tarea JKmate
// #6120). Datos reales de DESARROLLO:
// - Sucursal ASUNCION (COD_SUCURSAL 14).
// - Coordinador ALFREDO GARRONE (COD_VENDEDOR 1073741880): jefe del equipo de VENDEDORONLINE
//   (COD_VENDEDOR 1000000), que tiene ~91 precontratos validados pendientes en ASUNCION con
//   fecha <= 2026-08-11 -- la fecha por defecto (fin del mes anterior) los incluye.
// - VEND CORPORATIVO 1 (COD_VENDEDOR 1073742373): otro coordinador, usado para comprobar que el
//   Vendedor tiene prioridad sobre el Coordinador.
const SUCURSAL = { label: 'ASUNCION', cod: '14' };
const COORDINADOR = { label: 'ALFREDO GARRONE', cod: '1073741880' };
const OTRO_COORDINADOR = { label: 'VEND CORPORATIVO 1', cod: '1073742373' };
const VENDEDOR = { label: 'VENDEDORONLINE', cod: '1000000' };
const METODO = 'PROC_PRE_CONTRATOS_A_ANULAR';

// SELECT AJAX -> widget jkselect.js (mismo patron que consultas_reversiones.spec.js).
async function seleccionarJKSelect(page, id, texto) {
  await page.locator(`#${id}_JKSEARCH`).pressSequentially(texto, { delay: 50 });
  // Debounce de la busqueda AJAX del widget (ver anulacionasientos.spec.js).
  await page.waitForTimeout(400);
  const opcion = page.locator(`#${id}_JKMENU li a`).filter({ hasText: texto });
  await opcion.first().waitFor({ state: 'visible', timeout: 10000 });
  await opcion.first().click();
}

function esLlamadaBusqueda(request) {
  return request.method() === 'POST'
    && /wsmetodo/i.test(request.url())
    && new URLSearchParams(request.postData() || '').get('_nombreMetodo_') === METODO;
}

// Clickea Buscar y devuelve los parametros enviados a PROC_PRE_CONTRATOS_A_ANULAR.
async function buscar(page) {
  const [request] = await Promise.all([
    page.waitForRequest(esLlamadaBusqueda, { timeout: 15000 }),
    page.locator('#BTN_BUSCAR').click(),
  ]);
  return new URLSearchParams(request.postData() || '');
}

async function esperarFilas(page) {
  await page.waitForFunction(
    () => document.querySelectorAll('#GRILLA_CONTRATOS tbody tr').length > 0,
    null,
    { timeout: 20000 }
  );
}

function ultimoDiaMesAnterior() {
  const hoy = new Date();
  const fin = new Date(hoy.getFullYear(), hoy.getMonth(), 0);
  const dd = String(fin.getDate()).padStart(2, '0');
  const mm = String(fin.getMonth() + 1).padStart(2, '0');
  return `${dd}/${mm}/${fin.getFullYear()}`;
}

test.describe('anulacion_pre_contratos', () => {

  test('la fecha por defecto es el ultimo dia del mes anterior', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
    await expect(page.locator('#FECHA')).toHaveValue(ultimoDiaMesAnterior());
  });

  test('buscar sin sucursal avisa y no llama al webservice', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });

    let llamo = false;
    page.on('request', (r) => { if (esLlamadaBusqueda(r)) llamo = true; });

    await page.locator('#BTN_BUSCAR').click();

    const alerta = page.locator('#bsmsg-alert .bsmsg-mensaje');
    await expect(alerta).toBeVisible();
    await expect(alerta).toContainText('sucursal');
    await page.waitForTimeout(1000);
    expect(llamo).toBe(false);
  });

  test('buscar con fecha invalida avisa y no llama al webservice', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
    await seleccionarJKSelect(page, 'SUCURSAL', SUCURSAL.label);
    await page.locator('#FECHA').evaluate((el) => { el.value = '30/02/2026'; });

    let llamo = false;
    page.on('request', (r) => { if (esLlamadaBusqueda(r)) llamo = true; });

    await page.locator('#BTN_BUSCAR').click();

    const alerta = page.locator('#bsmsg-alert .bsmsg-mensaje');
    await expect(alerta).toBeVisible();
    await expect(alerta).toContainText('fecha');
    await page.waitForTimeout(1000);
    expect(llamo).toBe(false);
  });

  test('solo coordinador: envia el jefe en COD_VENDEDOR_ING y llena la grilla sin error', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
    await seleccionarJKSelect(page, 'SUCURSAL', SUCURSAL.label);
    await seleccionarJKSelect(page, 'COORDINADORES', COORDINADOR.label);
    await page.locator('label[for="CONTRATO_VALIDADO"]').click();

    const params = await buscar(page);
    expect(params.get('COD_SUCURSAL')).toBe(SUCURSAL.cod);
    expect(params.get('COD_VENDEDOR_ING')).toBe(COORDINADOR.cod);

    await esperarFilas(page);
    await expect(page.locator('#bsmsg-alert')).not.toBeVisible();
  });

  test('ni vendedor ni coordinador: COD_VENDEDOR_ING viaja vacio y llena la grilla sin error', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
    await seleccionarJKSelect(page, 'SUCURSAL', SUCURSAL.label);
    await page.locator('label[for="CONTRATO_VALIDADO"]').click();

    const params = await buscar(page);
    expect(params.get('COD_SUCURSAL')).toBe(SUCURSAL.cod);
    expect(params.get('COD_VENDEDOR_ING') || '').toBe('');

    await esperarFilas(page);
    await expect(page.locator('#bsmsg-alert')).not.toBeVisible();
  });

  test('vendedor elegido tiene prioridad sobre el coordinador', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
    await seleccionarJKSelect(page, 'SUCURSAL', SUCURSAL.label);
    await seleccionarJKSelect(page, 'COORDINADORES', OTRO_COORDINADOR.label);
    await seleccionarJKSelect(page, 'VENDEDOR', VENDEDOR.label);
    await page.locator('label[for="CONTRATO_VALIDADO"]').click();

    const params = await buscar(page);
    expect(params.get('COD_VENDEDOR_ING')).toBe(VENDEDOR.cod);

    await esperarFilas(page);
    await expect(page.locator('#bsmsg-alert')).not.toBeVisible();
  });


  test('grilla: Comercializadora con su titulo y a continuacion la columna Sucursal', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });

    // Los <th> vienen de la compilacion y traen data-CAMPO (ver anulacionasientos.spec.js).
    const ths = await page.locator('#GRILLA_CONTRATOS thead th').evaluateAll(
      (els) => els.map((th) => ({ campo: th.getAttribute('data-CAMPO'), titulo: th.innerText.trim() }))
    );
    const idxComer = ths.findIndex((t) => t.campo === 'COMERCIALIZADORA');
    expect(idxComer).toBeGreaterThan(-1);
    expect(ths[idxComer].titulo).toBe('Comercializadora');
    expect(ths[idxComer + 1]).toEqual({ campo: 'NOMBRE_SUCURSAL', titulo: 'Sucursal' });
    expect(ths.some((t) => t.titulo === 'Sucursales')).toBe(false);

    await seleccionarJKSelect(page, 'SUCURSAL', SUCURSAL.label);
    await page.locator('label[for="CONTRATO_VALIDADO"]').click();
    await buscar(page);
    await esperarFilas(page);

    const celdas = await page.locator('#GRILLA_CONTRATOS tbody tr').first().locator('td').allInnerTexts();
    expect(celdas[idxComer + 1].trim()).toBe(SUCURSAL.label);
  });

});
