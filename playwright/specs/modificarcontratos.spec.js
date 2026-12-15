const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '100841137-modificarcontratos';

// Contrato de prueba: debe tener al menos un adherente ya cargado en GRILLABENEFICIARIOS
// (100841717), y al menos un plan adicional individual (panelPlanesIndividuales, 100841737)
// y uno grupal (panelPlanesGrupales, 100841755) disponibles para agregar. Se toma de
// credenciales.porFormulario["100841137-modificarcontratos"].COD_CONFIGURACION en
// playwright/local/DESARROLLO.json (override opcional: env var COD_CONFIGURACION_TEST).
function obtenerCodConfiguracionTest() {
  if (process.env.COD_CONFIGURACION_TEST) return process.env.COD_CONFIGURACION_TEST;

  const config = loadConfig(INSTANCIA);
  const override = config.credenciales?.porFormulario?.[FORMULARIO];
  return override?.COD_CONFIGURACION || '';
}

const COD_CONFIGURACION_TEST = obtenerCodConfiguracionTest();

test.beforeEach(async ({ page }) => {
  test.skip(!COD_CONFIGURACION_TEST, `Falta COD_CONFIGURACION en playwright/local/${INSTANCIA}.json (credenciales.porFormulario["${FORMULARIO}"]), o la env var COD_CONFIGURACION_TEST`);

  await abrirFormulario({
    page,
    instancia: INSTANCIA,
    formulario: `${FORMULARIO}?cod_configuracion=${COD_CONFIGURACION_TEST}`,
  });
});

test('carga los paneles de planes adicionales y un monto de cotizacion inicial', async ({ page }) => {
  await expect(page.locator('#panelPlanesGrupales .card-header')).toHaveText('Planes adicionales grupales');
  await expect(page.locator('#panelPlanesIndividuales .card-header')).toHaveText('Planes adicionales por persona');
  await expect(page.locator('#montocotizacion')).not.toHaveText('');
});

test('agregar un plan adicional individual dispara el recalculo del monto y confirma con el nombre del plan y del beneficiario', async ({ page }) => {
  // Elegimos un checkbox que HOY no esté tildado (plan todavía no asociado a ese
  // beneficiario), para ejercitar la rama de alta de clickPlanAdicInd().
  const checkboxDisponible = page.locator('#tablaPlanesIndividuales tbody input[type=checkbox]:not(:checked)').first();
  const filaDelCheckbox = checkboxDisponible.locator('xpath=ancestor::tr[1]');
  const nombrePlan = (await filaDelCheckbox.locator('td').first().innerText()).trim();

  // No validamos el valor del monto en sí — hay planes de prueba con precio $0/diferido a
  // propósito (promos, prepagos), y $0 es un resultado tan válido como cualquier otro. Lo que
  // valida el fix es que, tras el alta, clickPlanAdicInd() dispare el recálculo llamando a
  // JKMT_EVAL_CONFIG (vía sincronizarContrato -> servicioExpresiones) — más allá de qué precio
  // devuelva.
  const esperaRecalculo = page.waitForResponse(res => res.url().includes('/webservice/wsmetodo')
    && res.status() === 200
    && res.text().then(t => t.includes('NUEVO_IMPORTE')).catch(() => false));

  await checkboxDisponible.click();

  await esperaRecalculo;

  const mensajeConfirmacion = page.locator('#bsmsg-alert .bsmsg-mensaje');
  await expect(mensajeConfirmacion).toContainText(nombrePlan);
});

test('agregar un plan adicional grupal confirma con el nombre del plan agregado', async ({ page }) => {
  await page.locator('#btnDropdownAgregarPlanGrupal button').click();

  const opciones = page.locator('#planesGrupales a.dropdown-item');
  // ws_crm_listar_planes_grupales_adicionales_disponib puede no devolver candidatos si el
  // contrato de prueba ya tiene asociados todos los planes grupales disponibles para su
  // tipo de plan — no es un caso que este test pueda forzar, así que lo salteamos.
  const hayOpciones = await opciones.count().then(n => n > 0).catch(() => false)
    || await opciones.first().waitFor({ state: 'attached', timeout: 5000 }).then(() => true).catch(() => false);
  test.skip(!hayOpciones, 'El contrato de prueba no tiene planes adicionales grupales disponibles para agregar (dropdown vacío)');

  const primeraOpcion = opciones.first();
  const nombrePlan = (await primeraOpcion.innerText()).trim();
  await primeraOpcion.click();

  const mensajeConfirmacion = page.locator('#bsmsg-alert .bsmsg-mensaje');
  await expect(mensajeConfirmacion).toContainText(nombrePlan);
});
