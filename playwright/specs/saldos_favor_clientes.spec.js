const fs = require('fs');
const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '111741628-saldos_favor_clientes';

// Día con datos reales en DESARROLLO que cubre los tres casos de ESTADO_CLIENTE
// (openspec/changes/rg-saldos-favor-estado-cliente/tasks.md 3.1): 13 filas.
const FECHA = '09/12/2021';
const ESPERADOS = {
  57944: 'ACTIVO',    // una sola solicitud activa
  187599: 'ACTIVO',   // una solicitud activa y otra no
  265415: 'INACTIVO', // única solicitud en estado no activo
  437123: '',         // sin solicitudes de servicios sociales
};
const CLAVES_EXCLUIDAS = ['MOTIVO_USO', 'RECEPTOR', 'EQUIPO_VENTA', 'EXPEDIENTE', 'TIPO_COMPROBANTE'];

// Rango con datos reales en DESARROLLO para VENCIMIENTO (openspec/changes/rg-saldos-favor-vencimiento-solicitud
// tasks.md 4.1): 4 filas, todas del cliente 470589 (2 solicitudes activas del mismo tipo, "prueba 1").
const RANGO_VTO = { desde: '18/10/2024', hasta: '23/10/2024' };
const FILAS_VTO = 4;
const CLIENTE_VTO = '470589';
const VTO_ESPERADO = 'prueba 1';

async function abrirConFechas(page, desde = FECHA, hasta = FECHA) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  // Los eventos leen $("#fechaDesde").val() / $("#fechaHasta").val() en DD/MM/YYYY.
  await page.evaluate(([d, h]) => {
    $('#fechaDesde').val(d);
    $('#fechaHasta').val(h);
  }, [desde, hasta]);
}

async function exportar(page) {
  const erroresPagina = [];
  page.on('pageerror', (e) => erroresPagina.push(e.message));
  page.on('dialog', (d) => { erroresPagina.push(`dialog: ${d.message()}`); d.dismiss(); });
  const [download] = await Promise.all([
    page.waitForEvent('download', { timeout: 45000 }).catch((e) => {
      throw new Error(`Sin descarga. Errores de página: ${JSON.stringify(erroresPagina)} (${e.message})`);
    }),
    page.locator('#btnExportar').click(),
  ]);
  expect(download.suggestedFilename()).toBe('saldos_favor_clientes.xlsx');
  return leerExcel(page, download);
}

// Parsea el .xlsx descargado con la misma SheetJS (window.XLSX) que usa generateAsExcel.
async function leerExcel(page, download) {
  const base64 = fs.readFileSync(await download.path()).toString('base64');
  return page.evaluate((b64) => {
    const wb = XLSX.read(b64, { type: 'base64' });
    const ws = wb.Sheets[wb.SheetNames[0]];
    return {
      encabezados: XLSX.utils.sheet_to_json(ws, { header: 1 })[0],
      filas: XLSX.utils.sheet_to_json(ws, { defval: '' }),
    };
  }, base64);
}

test('el Excel incluye ESTADO_CLIENTE junto a CLIENTE con ACTIVO / INACTIVO / vacío', async ({ page }) => {
  test.setTimeout(90000);
  await abrirConFechas(page);

  const { encabezados, filas } = await exportar(page);

  expect(filas).toHaveLength(13);
  expect(encabezados.indexOf('ESTADO_CLIENTE')).toBe(encabezados.indexOf('CLIENTE') + 1);
  for (const clave of CLAVES_EXCLUIDAS) expect(encabezados).not.toContain(clave);

  for (const [codCliente, estado] of Object.entries(ESPERADOS)) {
    const delCliente = filas.filter((f) => String(f.COD_CLIENTE) === codCliente);
    expect(delCliente.length, `filas de ${codCliente}`).toBeGreaterThan(0);
    for (const fila of delCliente) expect(fila.ESTADO_CLIENTE, `cliente ${codCliente}`).toBe(estado);
  }
});

test('el Excel incluye VENCIMIENTO junto a ESTADO_CLIENTE, un registro por saldo', async ({ page }) => {
  test.setTimeout(90000);
  await abrirConFechas(page, RANGO_VTO.desde, RANGO_VTO.hasta);

  const { encabezados, filas } = await exportar(page);

  expect(filas).toHaveLength(FILAS_VTO);
  expect(encabezados.indexOf('VENCIMIENTO')).toBe(encabezados.indexOf('ESTADO_CLIENTE') + 1);
  for (const clave of CLAVES_EXCLUIDAS) expect(encabezados).not.toContain(clave);

  const delCliente = filas.filter((f) => String(f.COD_CLIENTE) === CLIENTE_VTO);
  expect(delCliente).toHaveLength(FILAS_VTO);
  for (const fila of delCliente) expect(fila.VENCIMIENTO).toBe(VTO_ESPERADO);
});

test('la grilla de consulta suma solo Vencimiento, después de Documento', async ({ page }) => {
  await abrirConFechas(page, RANGO_VTO.desde, RANGO_VTO.hasta);
  await page.locator('#btnConsultar').click();

  const filas = page.locator('#grillaSaldos tbody tr');
  await expect(filas.first()).toBeVisible({ timeout: 15000 });
  await expect(page.locator('#grillaSaldos th[data-campo="ESTADO_CLIENTE"]')).toHaveCount(0);
  await expect(page.locator('#grillaSaldos')).not.toContainText('ESTADO_CLIENTE');

  const campos = await page.locator('#grillaSaldos thead th').evaluateAll(
    (ths) => ths.map((th) => th.getAttribute('data-campo') || ''));
  const iVto = campos.indexOf('VENCIMIENTO');
  expect(iVto, `columnas: ${campos.join(',')}`).toBe(campos.indexOf('NRO_DOCUMENTO') + 1);

  await expect(filas).toHaveCount(FILAS_VTO);
  const valores = await filas.evaluateAll(
    (trs, i) => trs.map((tr) => (tr.querySelectorAll('td')[i]?.textContent || '').trim()), iVto);
  for (const v of valores) expect(v).toBe(VTO_ESPERADO);
});
