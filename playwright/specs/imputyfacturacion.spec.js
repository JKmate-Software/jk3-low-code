const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '1111111704-imputyfacturacion';

// Ajustar a un COD_CLIENTE real de la instancia DESARROLLO antes de correr este spec.
const COD_CLIENTE_TEST = 1;
const COD_CLIENTE_TEST_2 = 2;

async function abrirForm(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

// El alta de cliente real pasa por un modal de búsqueda (BrowsersJKMT sobre
// PROC_GET_CLIE_X_NOM_O_DOC_JK3, con varios radios de método de búsqueda) — no vale la pena
// automatizar ese flujo acá. En vez de eso, seteamos directo la variable global `codCliente` y
// llamamos a getCliente(), el mismo punto único de carga que usa la UI real una vez resuelta la
// búsqueda (mismo criterio que actualizacionImporteSolicitudesPlanes.spec.js usa para
// COD_CONTRATO_SS: bypass del browser, no del código de negocio).
async function seleccionarClienteDirecto(page, codCliente) {
  await page.evaluate((cod) => {
    window.codCliente = cod;
    window.getCliente();
  }, codCliente);
}

function contarFilas(page, idGrilla) {
  return page.locator(`#${idGrilla} tbody tr`).count();
}

test.describe('Panel Observaciones - observación de texto libre del comprobante (tarea JKmate #6026)', () => {
  test.beforeEach(async ({ page }) => {
    await abrirForm(page);
    await seleccionarClienteDirecto(page, COD_CLIENTE_TEST);
  });

  test('abrir el modal desde btnObservacionComprobante precarga el texto ya guardado en una carga posterior', async ({ page }) => {
    const boton = page.locator('#btnObservacionComprobante');
    const textarea = page.locator('#OBSERVACIONES');
    const modal = page.locator('#MODAL_MENSAJE');

    // Primera apertura: sin observación cargada todavía, el textarea viene vacío.
    await boton.click();
    await expect(modal).toBeVisible();
    await expect(textarea).toHaveValue('');

    const texto = 'Se factura con recargo por mora - test Playwright';
    await textarea.fill(texto);
    await page.locator('#btnGuardarMensaje').click();
    await expect(modal).toBeHidden();

    // Reabrir: debe precargar el texto ya guardado (permite editar).
    await boton.click();
    await expect(modal).toBeVisible();
    await expect(textarea).toHaveValue(texto);
  });

  test('guardar la observación del comprobante actualiza el preview y no inserta filas en las grillas de mensajes', async ({ page }) => {
    const filasClienteAntes = await contarFilas(page, 'GRILLA_MENSAJES');
    const filasPropuestaAntes = await contarFilas(page, 'GRILLA_PROPUESTA');

    const textoLargo = 'X'.repeat(150);
    await page.locator('#btnObservacionComprobante').click();
    await page.locator('#OBSERVACIONES').fill(textoLargo);
    await page.locator('#btnGuardarMensaje').click();
    await expect(page.locator('#MODAL_MENSAJE')).toBeHidden();

    // Preview truncado a 100 caracteres + elipsis (STATIC de este sistema renderiza como
    // <input readonly>, por eso se lee con toHaveValue y no con textContent).
    await expect(page.locator('#lblObservacionComprobante')).toHaveValue('X'.repeat(100) + '...');
    await expect(page.locator('#OBSERVACION_COMPROBANTE')).toHaveValue(textoLargo);

    expect(await contarFilas(page, 'GRILLA_MENSAJES')).toBe(filasClienteAntes);
    expect(await contarFilas(page, 'GRILLA_PROPUESTA')).toBe(filasPropuestaAntes);
  });

  test('guardar un mensaje de Cliente sigue llamando a PROC_AGREGAR_MENSAJE_JK3_FUT igual que antes', async ({ page }) => {
    await page.locator('#btnAgregarMensajeCli').click();
    await expect(page.locator('#MODAL_MENSAJE')).toBeVisible();
    await expect(page.locator('#FUENTE_HIDDEN')).toHaveValue('CLIENTES');

    await page.locator('#OBSERVACIONES').fill('Mensaje de cliente - test Playwright (no regresión)');

    const [response] = await Promise.all([
      page.waitForResponse((res) => {
        const postData = res.request().postData();
        return !!postData && postData.includes('_nombreMetodo_=PROC_AGREGAR_MENSAJE_JK3_FUT');
      }, { timeout: 15000 }),
      page.locator('#btnGuardarMensaje').click(),
    ]);

    expect(response.status()).toBe(200);
    await expect(page.locator('#MODAL_MENSAJE')).toBeHidden();
  });

  test('cambiar de cliente limpia el texto retenido y su preview', async ({ page }) => {
    await page.locator('#btnObservacionComprobante').click();
    await page.locator('#OBSERVACIONES').fill('Observación que debe perderse al cambiar de cliente');
    await page.locator('#btnGuardarMensaje').click();
    await expect(page.locator('#OBSERVACION_COMPROBANTE')).not.toHaveValue('');

    await seleccionarClienteDirecto(page, COD_CLIENTE_TEST_2);

    await expect(page.locator('#OBSERVACION_COMPROBANTE')).toHaveValue('');
    await expect(page.locator('#lblObservacionComprobante')).toHaveValue('');
  });

  test('cancelar el formulario limpia el texto retenido y su preview', async ({ page }) => {
    await page.locator('#btnObservacionComprobante').click();
    await page.locator('#OBSERVACIONES').fill('Observación que debe perderse al cancelar');
    await page.locator('#btnGuardarMensaje').click();
    await expect(page.locator('#OBSERVACION_COMPROBANTE')).not.toHaveValue('');

    // TODO verificar contra una corrida real: no se confirmó en vivo el nombre global exacto que
    // expone el runtime de JK3 para el evento de formulario FORM_ONCANCEL (no está wireado a un
    // <button> propio dentro de form.html de este formulario -- el botón "Cancelar" real vive en
    // el chrome del ABM, fuera de este HTML). Si `window.FORM_ONCANCEL` no existe en runtime,
    // ajustar a como el shell del ABM dispare ese evento (ver otro formulario que sí lo ejercite,
    // o preguntar al equipo).
    await page.evaluate(() => window.FORM_ONCANCEL());

    await expect(page.locator('#OBSERVACION_COMPROBANTE')).toHaveValue('');
    await expect(page.locator('#lblObservacionComprobante')).toHaveValue('');
  });
});
