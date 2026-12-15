// Spec puntual de 1111210210-EmisionChequera (reemplaza al ritual genérico para este formulario).
//
// Paso previo que el genérico no puede inferir: elegir un "Periódo Emisión". El check "Por Cobrador"
// carga los cobradores del período elegido y, sin período, se destilda solo y pide elegirlo
// (change fl-emision-chequera-ordenar-pantalla). El combo es un SELECT AJAX de JK3: el valor va en el hidden
// #ddlcodPerEmision y las opciones se traen al abrir el menú con el botón de la flecha.

const { test } = require('@playwright/test');

const { smokeFormulario, describir } = require('../helpers/smoke');

const FORMULARIO = '1111210210-EmisionChequera';

async function elegirPrimerPeriodo(page) {
  const combo = page.locator('#ddlcodPerEmision');
  await page.locator('#ddlcodPerEmision_JKBTNCARET').click();
  const primero = page.locator('#ddlcodPerEmision_JKMENU li a').first();
  await primero.waitFor({ state: 'visible', timeout: 15000 });
  await primero.click();
  await test.expect(combo).not.toHaveValue('', { timeout: 5000 });
}

test(`${FORMULARIO} abre y sus controles responden (con período elegido)`, async ({ page }) => {
  const conteos = await smokeFormulario({
    page,
    formulario: FORMULARIO,
    pasoPrevio: elegirPrimerPeriodo,
  });
  test.info().annotations.push({ type: 'controles', description: describir(conteos) });
});
