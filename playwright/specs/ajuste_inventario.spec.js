const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

test.describe('AjusteInventario - validación de fecha de stock obligatoria', () => {
  test('bloquea el ajuste sin fecha de stock y no llama al webservice', async ({ page }) => {
    await abrirFormulario({
      page,
      instancia: 'DESARROLLO',
      formulario: '1111210209-AjusteInventario',
    });

    let llamoWebservice = false;
    page.on('request', (request) => {
      if (request.method() === 'POST' && request.postDataJSON) {
        const data = request.postDataJSON();
        if (data && data._nombreMetodo_ === 'PROC_GEN_COMP_AJUSTE_STOCK') {
          llamoWebservice = true;
        }
      }
    });

    await page.selectOption('#DDListTiposComprobantes', { index: 1 });
    // TODO: filtrar/cargar artículos en GRID_ARTICULOS y seleccionar al menos una fila
    // (depende de datos de la instancia - completar antes de correr el spec).
    await page.fill('#txtFechaStock', '');

    page.once('dialog', (dialog) => dialog.accept());
    await page.click('#CONTROL_FORM_111121270');

    await expect(page.getByText('Favor indicar la fecha de stock')).toBeVisible();
    expect(llamoWebservice).toBe(false);
  });

  test('genera el ajuste con la fecha de stock completa', async ({ page }) => {
    await abrirFormulario({
      page,
      instancia: 'DESARROLLO',
      formulario: '1111210209-AjusteInventario',
    });

    let paramFecha = null;
    page.on('request', (request) => {
      if (request.method() === 'POST' && request.postDataJSON) {
        const data = request.postDataJSON();
        if (data && data._nombreMetodo_ === 'PROC_GEN_COMP_AJUSTE_STOCK') {
          paramFecha = data.FECHA;
        }
      }
    });

    await page.selectOption('#DDListTiposComprobantes', { index: 1 });
    // TODO: filtrar/cargar artículos en GRID_ARTICULOS y seleccionar al menos una fila
    // (depende de datos de la instancia - completar antes de correr el spec).
    await page.fill('#txtFechaStock', '01/01/2026');

    page.once('dialog', (dialog) => dialog.accept());
    await page.click('#CONTROL_FORM_111121270');

    await expect(page.getByText('El proceso fue realizado con éxito')).toBeVisible();
    expect(paramFecha).toBe('2026-01-01');
    expect(paramFecha).not.toBe('Invalid date');
  });
});
