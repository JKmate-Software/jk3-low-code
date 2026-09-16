const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '100384970-funeraria_egr_sto';

// Tarea JKmate #5996 / openspec change fl-usa-lote-egreso-stock-funeraria.
//
// funeraria_egr_sto lee COD_SERVICIO_SEPELIO de la sesion server-side
// (100384970-FORM_ONLOAD.js: WebserviceJKMT.Sesion.obtener("PCOD_SERVICIO_SEPELIO", ...)), no de la
// querystring -- hay que sembrarla contra /sesiones/guardarSesion antes de abrir el formulario
// (mismo mecanismo que usa crm_paso3.spec.js). El valor en si no importa: Get_Art_Ser_Sep_EGS se
// mockea, asi que no depende de que exista un servicio real con ese codigo.
const COD_SERVICIO_SEPELIO_TEST = '1';

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

async function sembrarSesion(page, baseUrl, index, valor) {
  await page.request.post(`${baseUrl}/sesiones/guardarSesion`, {
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    data: `index=${index}&data=${encodeURIComponent(valor)}&_external_=0`,
  });
}

const DEPOSITOS = [
  { COD_DEPOSITO: 10, DESCRIPCION: 'DEPOSITO CENTRAL' },
  { COD_DEPOSITO: 20, DESCRIPCION: 'DEPOSITO SECUNDARIO' },
];

function filaArticulo({ orden, codArticulo, usaLote }) {
  return {
    ORDEN: orden,
    COD_ARTICULO: codArticulo,
    DESC_ARTICULO: `Articulo de prueba ${orden}`,
    CANTIDAD: 1,
    MONTO: 100,
    DESCUENTO: 0,
    TOTAL: 100,
    ES_ADICIONAL: 0,
    COD_TALONARIO: 1,
    NRO_COMPROBANTE: '1',
    DEPOSITO: null,
    COD_DEPOSITO: null,
    LOTE_AUT: 0,
    // PROC_GET_ART_SERV_SEP_EG_ST devuelve USA_LOTE como SMALLINT (0/1) -- FORM_SCRIPTS.js lo
    // normaliza a boolean al armar la fila (resultados[idx].USA_LOTE = resultados[idx].USA_LOTE == 1).
    USA_LOTE: usaLote ? 1 : 0,
    SELECCIONADO: 0,
    LOTE: null,
    PRECIO_COSTO: '0,00',
  };
}

// Mockea toda la cadena de webservices que dispara cargarDatos() en el onload: la grilla de
// articulos (Get_Art_Ser_Sep_EGS, lo que importa para este spec) y sus vecinos (Get_Serv_Sep_Fecha,
// Get_Detalle_Ser_Sep, Get_Depositos_USU, PROC_GET_DEP_FIJO_EGR_FUN), que de otro modo pegarian
// contra datos reales de un COD_SERVICIO_SEPELIO inexistente.
async function mockearEgresoStock(page, filasArticulos) {
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();

    if (bodyIncluyeMetodo(postData, 'Get_Art_Ser_Sep_EGS')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: filasArticulos }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    if (bodyIncluyeMetodo(postData, 'Get_Depositos_USU')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: DEPOSITOS }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    if (bodyIncluyeMetodo(postData, 'Get_Serv_Sep_Fecha')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [{ COD_CLIENTE: 1, CLIENTE: 'CLIENTE DE PRUEBA' }] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    if (bodyIncluyeMetodo(postData, 'Get_Detalle_Ser_Sep')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [{ COD_SUCURSAL: 1, COD_EMPRESA: 1, COD_PLAN_VENTA_MODELO: null }] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    if (bodyIncluyeMetodo(postData, 'PROC_GET_DEP_FIJO_EGR_FUN')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });

  // El browser BuscarLoteArticxDeposito (BrowsersJKMT.Iniciar) no pega contra
  // /webservice/wsmetodo sino contra una API aparte (puerto propio de "browsers"). Si la búsqueda
  // no trae filas, la app muestra un diálogo informativo en vez del modal de selección -- se mockea
  // con una fila para poder verificar que el modal (#modal-brw-frm) efectivamente se abre.
  await page.route('**/api/browsers/buscar', async (route) => {
    await route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify({ resultado: { Table: [{ LOTE: 'LOTE-PRUEBA-1', STOCK: 10, PRECIO_COSTO_UNITARIO: 1, PRECIO_COSTO_UNITARIO_SF: 1 }] }, codError: 0, error: '', tipo: 'dataset' }),
    });
  });
}

async function abrirEgresoStockConFilas(page, filasArticulos) {
  await mockearEgresoStock(page, filasArticulos);
  const cfg = loadConfig(INSTANCIA);
  await sembrarSesion(page, cfg.baseUrl, 'PCOD_SERVICIO_SEPELIO', COD_SERVICIO_SEPELIO_TEST);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

test('articulo con USA_LOTE = true abre el browser BuscarLoteArticxDeposito al elegir deposito', async ({ page }) => {
  const fila = filaArticulo({ orden: 1, codArticulo: 'ART-LOTE-TRUE', usaLote: true });
  await abrirEgresoStockConFilas(page, [fila]);

  const ddlDep = page.locator('#ddlDep_1');
  await ddlDep.waitFor({ state: 'attached' });
  await ddlDep.selectOption('10');

  await expect(page.locator('#modal-brw-frm')).toBeVisible();
});

test('articulo con USA_LOTE = false NO abre el browser BuscarLoteArticxDeposito al elegir deposito', async ({ page }) => {
  const fila = filaArticulo({ orden: 2, codArticulo: 'ART-LOTE-FALSE', usaLote: false });
  await abrirEgresoStockConFilas(page, [fila]);

  const ddlDep = page.locator('#ddlDep_2');
  await ddlDep.waitFor({ state: 'attached' });

  // Sin USA_LOTE, cambioDeposito sigue el flujo normal: en vez de abrir el browser, vuelve a pedir
  // Get_Depositos_USU para refrescar la grilla -- esperamos esa respuesta como señal determinística
  // de que continuarCambioDeposito(null) ya corrió, en vez de un timeout fijo para "no aparecio".
  await Promise.all([
    page.waitForResponse((resp) => bodyIncluyeMetodo(resp.request().postData(), 'Get_Depositos_USU')),
    ddlDep.selectOption('10'),
  ]);

  await expect(page.locator('#modal-brw-frm')).not.toBeVisible();
});
