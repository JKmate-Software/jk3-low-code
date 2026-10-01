const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

// Change dm-cotizacion-adicionales-eliminar-plan-individual.
// Datos de DESARROLLO relevados antes de escribir el spec (CONFIG_CLIENTE_SERV_ADIC_TEMP):
//   - 651925: 3 integrantes (ORDEN 1, 2, 3 -> COD_CLIENTE 425206, 425231, 425241), cada uno con el
//     plan 50 en ORDEN_DET_CFG = 1.
//   - 651904: un integrante (ORDEN 1 -> COD_CLIENTE 425226) con 3 planes: 46, 50 y 68
//     (ORDEN_DET_CFG 1, 2, 3).
// Cada test quita un plan y lo vuelve a agregar al final, para dejar la configuración como estaba.
const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '111741664-crm_cotizacion_adicionales';

// Los tests modifican y restauran las mismas configuraciones: no pueden correr en paralelo.
test.describe.configure({ mode: 'serial' });

async function abrirCotizacion(page, codConfiguracion) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  const { baseUrl } = loadConfig(INSTANCIA);
  await page.goto(`${baseUrl}/abm/crm_cotizacion_adicionales?cod_configuracion=${codConfiguracion}`,
    { waitUntil: 'networkidle' });
}

function checkboxPlan(page, codPlan, codCliente, orden) {
  return page.locator(`#planIndiv-${codPlan}-${codCliente}-${orden}`);
}

// Tras un alta/baja el formulario deshabilita los checkboxes hasta terminar de refrescar.
async function esperarFinOperacion(page, codPlan, codCliente, orden) {
  await expect(checkboxPlan(page, codPlan, codCliente, orden)).toBeEnabled({ timeout: 20000 });
  await page.waitForLoadState('networkidle');
}

test('quitar el plan de la segunda persona lo elimina sin afectar a las demás', async ({ page }) => {
  await abrirCotizacion(page, 651925);

  const persona1 = checkboxPlan(page, 50, 425206, 1);
  const persona2 = checkboxPlan(page, 50, 425231, 2);
  const persona3 = checkboxPlan(page, 50, 425241, 3);

  await expect(persona1).toBeChecked({ timeout: 20000 });
  await expect(persona2).toBeChecked();
  await expect(persona3).toBeChecked();
  await expect(persona2).toHaveAttribute('data-orden-plan', '1');

  await persona2.click();
  await esperarFinOperacion(page, 50, 425231, 2);

  await expect(persona2).not.toBeChecked();
  await expect(persona2).not.toHaveAttribute('data-orden-plan', /.*/);
  await expect(persona1).toBeChecked();
  await expect(persona3).toBeChecked();

  // Se recarga para confirmar que la baja quedó persistida y no es solo estado de pantalla.
  await page.reload({ waitUntil: 'networkidle' });
  await expect(persona1).toBeChecked({ timeout: 20000 });
  await expect(persona2).not.toBeChecked();

  // Restaurar.
  await persona2.click();
  await esperarFinOperacion(page, 50, 425231, 2);
  await expect(persona2).toBeChecked();
});

test('quitar el plan de la persona 1 no afecta el de la persona 2', async ({ page }) => {
  await abrirCotizacion(page, 651925);

  const persona1 = checkboxPlan(page, 50, 425206, 1);
  const persona2 = checkboxPlan(page, 50, 425231, 2);

  await expect(persona1).toBeChecked({ timeout: 20000 });
  await expect(persona2).toBeChecked();

  await persona1.click();
  await esperarFinOperacion(page, 50, 425206, 1);

  await expect(persona1).not.toBeChecked();
  await expect(persona2).toBeChecked();
  await expect(persona2).toHaveAttribute('data-orden-plan', '1');

  // Restaurar.
  await persona1.click();
  await esperarFinOperacion(page, 50, 425206, 1);
  await expect(persona1).toBeChecked();
});

test('integrante con 3 planes: se muestran todos y se quita solo el tercero', async ({ page }) => {
  await abrirCotizacion(page, 651904);

  const plan46 = checkboxPlan(page, 46, 425226, 1);
  const plan50 = checkboxPlan(page, 50, 425226, 1);
  const plan68 = checkboxPlan(page, 68, 425226, 1);

  await expect(plan46).toBeChecked({ timeout: 20000 });
  await expect(plan50).toBeChecked();
  await expect(plan68).toBeChecked();
  await expect(plan68).toHaveAttribute('data-orden-plan', '3');

  await plan68.click();
  await esperarFinOperacion(page, 68, 425226, 1);

  await expect(plan68).not.toBeChecked();
  await expect(plan46).toBeChecked();
  await expect(plan50).toBeChecked();
  await expect(plan46).toHaveAttribute('data-orden-plan', '1');
  await expect(plan50).toHaveAttribute('data-orden-plan', '2');

  // Restaurar.
  await plan68.click();
  await esperarFinOperacion(page, 68, 425226, 1);
  await expect(plan68).toBeChecked();
  await expect(plan68).toHaveAttribute('data-orden-plan', '3');
});
