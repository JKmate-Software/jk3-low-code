const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '1111111479-estados_deudas';
const INSTANCIA = 'futuronuevo';

async function abrirEstadosDeudas(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

// El <input type="color"> no acepta .fill() de Playwright de forma confiable (no es un input de
// texto); se setea el value directo y se dispara 'input' a mano, que es el mismo evento que
// escucha FORM_SCRIPTS para sincronizar #COLOR_WEB (ver eventos/1111111479-FORM_SCRIPTS.js).
async function elegirColor(page, hex) {
  await page.locator('#COLOR_PICKER_WEB').evaluate((el, valor) => {
    el.value = valor;
    el.dispatchEvent(new Event('input', { bubbles: true }));
  }, hex);
}

// NOTA: el caso "editar un registro existente" (y el de abrir uno sin COLOR_WEB cargado) no
// quedaron automatizados. El buscador de registros de este ABM (#modal-brw-abm) tiene un
// mecanismo de seleccion de fila con comportamiento intermitente propio de la aplicacion (a veces
// #boton-barra-editar no se habilita tras "Seleccionar registro" pese a disparar los mismos
// eventos DOM que un click real) que no se logro estabilizar en un tiempo razonable. La logica de
// guardado en si (onBeforeUpdateRecord) es identica a onBeforeInsertRecord, ya cubierta por el
// test de alta - quedan como Verificacion manual (ver tasks.md, grupo 4).
test.describe('abm/estados_deudas - selector de color para COLOR_WEB', () => {

  test('crear un registro nuevo con color elegido', async ({ page }) => {
    await abrirEstadosDeudas(page);

    await page.locator('#boton-barra-nuevo').click();
    await expect(page.locator('#boton-barra-agregar')).toBeVisible();
    await page.locator('#CONTROL_FORM_3259').fill('TEST COLOR_WEB ' + Date.now());
    // "Tiempo Mínimo" (TIEMPO_MENSAJE) no tiene relación con COLOR_WEB, pero el ABM lo exige para
    // poder insertar cualquier registro nuevo (validación real encontrada al correr este spec).
    await page.locator('#tiempoMensaje').fill('0');
    await elegirColor(page, '#00cc44');

    // "Agregar" (no "Guardar", que solo aparece al confirmar la edicion de un registro existente)
    // es el boton que efectivamente inserta un registro nuevo.
    await page.locator('#boton-barra-agregar').click();

    // BSAlert confirma el alta con "Registro agregado correctamente" - se usa como señal de
    // exito real (no solo ausencia de error) en vez de solo esperar un timeout fijo.
    const alerta = page.locator('#bsmsg-alert');
    await expect(alerta).toBeVisible({ timeout: 10000 });
    await expect(alerta).toContainText('agregado correctamente');
  });
});
