const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '1111210224-ConsultaCaja';

// Usuario real de DESARROLLO dado de baja (FECHA_BAJA = 2005-12-25), util para
// probar el universo ampliado de busqueda cuando "Incluir usuarios dados de baja"
// esta tildado.
const ALIAS_USUARIO_BAJA = 'JMOREL';

// Cb_Usuario es un SELECT AJAX (jkselect.js): el <select> original queda oculto y
// aparece un <input type="text" id="{id}_JKSEARCH"> que dispara busqueda AJAX al
// tipear, con resultados en <ul id="{id}_JKMENU"> (mismo widget que
// playwright/specs/consultas_reversiones.spec.js).
async function seleccionarJKSelect(page, id, texto) {
  await page.locator(`#${id}_JKSEARCH`).pressSequentially(texto, { delay: 50 });

  const opcion = page.locator(`#${id}_JKMENU li a`).filter({ hasText: texto });
  await opcion.first().waitFor({ state: 'visible', timeout: 10000 });
  await opcion.first().click();
}

async function buscarEnJKSelect(page, id, texto) {
  await page.locator(`#${id}_JKSEARCH`).fill('');
  await page.locator(`#${id}_JKSEARCH`).pressSequentially(texto, { delay: 50 });
  await page.waitForTimeout(500); // debounce del buscador AJAX
}

test.describe('ConsultaCaja - incluir usuarios dados de baja', () => {

  test('usuario sin permiso VER_TODAS_CAJAS no ve el checkbox y el combo queda deshabilitado en su propio usuario', async ({ page }) => {
    await abrirFormulario({
      page,
      instancia: 'DESARROLLO',
      formulario: FORMULARIO,
      escenario: 'sinPermiso',
    });

    await expect(page.locator('#Chk_IncluirBajas')).toBeHidden();
    await expect(page.locator('#Cb_Usuario_JKSEARCH')).toBeDisabled();
    // Preseleccionado en su propio usuario: el input de busqueda no queda vacio.
    await expect(page.locator('#Cb_Usuario_JKSEARCH')).not.toHaveValue('');
  });

  test('usuario con permiso ve el checkbox destildado y el combo solo lista usuarios activos', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });

    await expect(page.locator('#Chk_IncluirBajas')).toBeVisible();
    await expect(page.locator('#Chk_IncluirBajas')).not.toBeChecked();

    await buscarEnJKSelect(page, 'Cb_Usuario', ALIAS_USUARIO_BAJA);
    await expect(
      page.locator('#Cb_Usuario_JKMENU li a').filter({ hasText: ALIAS_USUARIO_BAJA })
    ).toHaveCount(0);
  });

  test('tildar el checkbox permite seleccionar un usuario de baja y trae sus cajas al presionar Actualizar', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });

    await page.locator('#Chk_IncluirBajas').check();
    await seleccionarJKSelect(page, 'Cb_Usuario', ALIAS_USUARIO_BAJA);

    await page.locator('#CONTROL_FORM_111121581').click(); // boton "Actualizar"
    await page.waitForLoadState('networkidle');

    // No debe aparecer ningun BSAlert bloqueante ("Favor Seleccionar un Usuario").
    await expect(page.locator('#bsmsg-alert')).not.toBeVisible();
  });

  test('destildar el checkbox con un usuario de baja seleccionado limpia la seleccion', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });

    await page.locator('#Chk_IncluirBajas').check();
    await seleccionarJKSelect(page, 'Cb_Usuario', ALIAS_USUARIO_BAJA);
    await expect(page.locator('#Cb_Usuario_JKSEARCH')).toHaveValue(
      new RegExp(ALIAS_USUARIO_BAJA, 'i')
    );

    await page.locator('#Chk_IncluirBajas').uncheck();

    await expect(page.locator('#Cb_Usuario_JKSEARCH')).toHaveValue('');
  });
});
