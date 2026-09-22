const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '1002011687-tipos_contratos';
const INSTANCIA = 'futuronuevo';

async function abrirTiposContratos(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

// El <input type="color"> no acepta .fill() de Playwright de forma confiable (no es un input de
// texto); se setea el value directo y se dispara 'input' a mano, que es el mismo evento que
// escucha FORM_SCRIPTS para sincronizar #COLOR_WEB (ver eventos/1002011687-FORM_SCRIPTS.js).
async function elegirColor(page, hex) {
  await page.locator('#COLOR_PICKER_WEB').evaluate((el, valor) => {
    el.value = valor;
    el.dispatchEvent(new Event('input', { bubbles: true }));
  }, hex);
}

// NOTA: a diferencia de estados_deudas, completar un alta valida de TIPOS_CONTRATOS por UI exige
// tambien "Periodo Amortización" (SELECT AJAX cuyas opciones nunca cargan en esta instancia) y
// posiblemente mas campos obligatorios sin relacion con COLOR_WEB - impracticable de automatizar
// en un tiempo razonable. Este test verifica el binding real del colorpicker (mismo codigo ya
// probado end-to-end, insercion incluida, en estados_deudas-color-web.spec.js) sin depender de
// completar el resto del formulario. La persistencia real en TIPOS_CONTRATOS queda como
// Verificacion manual (ver tasks.md, grupo 4), igual que el caso "editar un registro existente".
test.describe('abm/tipos_contratos - selector de color para COLOR_WEB', () => {

  test('elegir un color en un registro nuevo actualiza el campo hidden COLOR_WEB', async ({ page }) => {
    await abrirTiposContratos(page);

    await page.locator('#boton-barra-nuevo').click();
    await expect(page.locator('#boton-barra-agregar')).toBeVisible();

    await elegirColor(page, '#8844cc');
    await expect(page.locator('#COLOR_WEB')).toHaveValue('8844cc');
  });
});
