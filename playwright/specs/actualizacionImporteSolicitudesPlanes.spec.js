const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '1115810223-actualizacionImporteSolicitudesPlanes';

// Caso de prueba real relevado con una query de solo lectura contra la base DESARROLLO (ver change
// fix-plan-masivo-reset-otros-beneficiarios): COD_CONFIGURACION 42963 / COD_CONTRATO_SS 10
// ("PARTICULAR", contrato activo, FECHA_BAJA null), con 10 beneficiarios, todos en el plan BASICO
// (COD_PLAN_SERVICIO_SOCIAL 23). Cambiamos 2 de ellos al plan CLASICA (18) - el bug original hacia
// que PROC_ACT_PLAN_MASIVO_SS solo dejara aplicado el plan nuevo al ultimo beneficiario procesado
// por el loop, el resto volvia a quedar con el plan anterior.
// Si estos datos ya no existen en la instancia al correr el spec, reemplazar por otro
// COD_CONTRATO_SS/COD_CONFIGURACION con >=2 beneficiarios y por los nombres de esos beneficiarios
// (ver query de ejemplo en la seccion "Corrección del stored procedure" del proposal del change).
const COD_CONTRATO_SS_TEST = '10';
const COD_CONFIGURACION_TEST = '42963';
const PLAN_ACTUAL = 'BASICO';
const PLAN_NUEVO = 'CLASICA';
const BENEFICIARIO_1 = 'AGUSTIN ALONZO M.';
const BENEFICIARIO_2 = 'ALONZO B LIZ GABRIELA';

// El pipeline de preparacion de tablas temporales (Actualizar con Filtros / Traer datos /
// Recalcular valores) ejecuta varios stored procedures reales en cadena contra la base - en la
// instancia DESARROLLO se observo que puede tardar mas de un minuto por paso.
test.setTimeout(300_000);

async function confirmarModal(page) {
  const modal = page.locator('#bsmsg-confirm');
  await expect(modal).toBeVisible({ timeout: 30_000 });
  await modal.getByRole('button', { name: 'Si', exact: true }).click();
}

async function esperarAlertaYCerrar(page, textoEsperado, timeout = 60_000) {
  const mensaje = page.locator('#bsmsg-alert .bsmsg-mensaje');
  await expect(mensaje).toContainText(textoEsperado, { timeout });
  await page.keyboard.press('Escape');
  await expect(page.locator('#bsmsg-alert')).toBeHidden();
}

test.beforeEach(async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
});

test('cambio de plan masivo aplica a todos los beneficiarios seleccionados y el recalculo de valores refleja el plan nuevo', async ({ page }) => {
  // COD_CONTRATO_SS es un campo oculto que la UI normalmente llena via el browser
  // BROWSER_LIST_CONTRATOS_SS_X_CODENTIDAD (BrowsersJKMT) - lo seteamos directo para no depender de
  // la busqueda del browser, igual que hace el evento BROWSER_CONTRATO_ONSELECTITEM.
  await page.evaluate((cod) => {
    document.getElementById('COD_CONTRATO_SS').value = cod;
  }, COD_CONTRATO_SS_TEST);
  await page.fill('#codConfigDesde', COD_CONFIGURACION_TEST);
  await page.fill('#codConfigHasta', COD_CONFIGURACION_TEST);

  await page.click('#btnActualizarConFiltros');
  await confirmarModal(page);

  // El flujo de preparacion (ACT_TABLA_TEMP_EXP_SERV_SOC -> PROC_LIMPIAR_TEMP_VAR_SERV_SOC ->
  // LLENAR_TABLA_TEMP_VAR_SS_JK3 -> ACT_TODAS_VAR_SS_CONFIG/PLAN/CLI -> PROC_ACT_DATOS_TEMP_VAR_CONFIG)
  // termina disparando un click automatico en "Traer datos" (ver FORM_SCRIPTS.js), que abre otro
  // confirm - hay que responderlo tambien antes de que la grilla se llene.
  await confirmarModal(page);
  await esperarAlertaYCerrar(page, 'Datos cargados en la grilla', 240_000);

  const fila1 = page.locator('#GRILLA_DATOS_PLANES tbody tr', { hasText: BENEFICIARIO_1 });
  const fila2 = page.locator('#GRILLA_DATOS_PLANES tbody tr', { hasText: BENEFICIARIO_2 });
  await expect(fila1).toHaveCount(1);
  await expect(fila2).toHaveCount(1);
  // Estado de partida: ambos beneficiarios en el plan actual (antes del cambio masivo).
  await expect(fila1).toContainText(PLAN_ACTUAL);
  await expect(fila2).toContainText(PLAN_ACTUAL);

  await fila1.locator('input[type=checkbox]').check();
  await fila2.locator('input[type=checkbox]').check();

  await page.selectOption('#selCambiarPlan', { label: PLAN_NUEVO });
  await page.click('#btnCambiarPlan');
  await esperarAlertaYCerrar(page, 'Cambio realizado con exito', 30_000);

  // El propio mensaje de exito indica que hay que volver a traer datos para ver el plan nuevo
  // reflejado en la grilla.
  await page.click('#btnTraerDatos');
  await confirmarModal(page);
  await esperarAlertaYCerrar(page, 'Datos cargados en la grilla', 240_000);

  // Este es el caso que reproduce el bug original: ambos beneficiarios deben quedar con el plan
  // nuevo, no solo el ultimo procesado por el loop del stored procedure PROC_ACT_PLAN_MASIVO_SS.
  await expect(fila1).toContainText(PLAN_NUEVO);
  await expect(fila2).toContainText(PLAN_NUEVO);

  // Columna "NUEVO IMPORTE" (CAMPO=IMPORTE_NUEVO): 3ra columna visible de la grilla segun el orden
  // real relevado en el formulario (SEL, IMPORTE, NUEVO IMPORTE, NOMBRE PLAN, NUEVO PLAN, ...) - si
  // el layout de columnas cambia, ajustar el indice.
  const COL_IMPORTE_NUEVO = 2;
  const importeNuevoAntes1 = (await fila1.locator('td').nth(COL_IMPORTE_NUEVO).innerText()).trim();
  const importeNuevoAntes2 = (await fila2.locator('td').nth(COL_IMPORTE_NUEVO).innerText()).trim();

  // Recalcular valores: el importe nuevo debe recalcularse usando la expresion del plan nuevo para
  // AMBOS beneficiarios, no solo el ultimo procesado por el cambio de plan masivo.
  await page.click('#btnRecalcularValoresAfiliados');
  await esperarAlertaYCerrar(page, 'Calculos realizados con exito', 240_000);
  // btnRecalcularValoresAfiliados dispara su propio $("#btnTraerDatos").click() al terminar (ver
  // recalcularValores() en FORM_SCRIPTS.js), que vuelve a pedir confirmacion y a recargar la grilla.
  await confirmarModal(page);
  await esperarAlertaYCerrar(page, 'Datos cargados en la grilla', 240_000);

  const importeNuevoDespues1 = (await fila1.locator('td').nth(COL_IMPORTE_NUEVO).innerText()).trim();
  const importeNuevoDespues2 = (await fila2.locator('td').nth(COL_IMPORTE_NUEVO).innerText()).trim();

  // No comparamos contra un valor fijo (depende de la expresion del plan y variables del cliente en
  // el momento de la corrida, igual criterio que modificarcontratos.spec.js) - lo que valida el fix
  // es que el recalculo efectivamente corrio para ambos beneficiarios (el importe nuevo cambia
  // respecto del valor que tenian antes de recalcular), no solo para uno.
  expect(importeNuevoDespues1).not.toBe('');
  expect(importeNuevoDespues2).not.toBe('');
  expect(importeNuevoDespues1).not.toBe(importeNuevoAntes1);
  expect(importeNuevoDespues2).not.toBe(importeNuevoAntes2);
});
