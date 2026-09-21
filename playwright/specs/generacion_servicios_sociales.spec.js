const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '111161007-generacion_servicios_sociales';

test.beforeEach(async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
});

test('Renovacion (btnRenovacion) con un contrato valido invoca PROC_RENOVAR_CONFIG_USU y luego GenerarCertificado', async ({ page }) => {
  // Change dm-simular-generar-certificado-post-renovacion: BTNRENOVACION_CLICK ya no muestra
  // "Contrato renovado" - en su lugar invoca GenerarCertificado(true) tras el exito de
  // PROC_RENOVAR_CONFIG_USU, que termina mostrando este mensaje combinado (si la configuracion no
  // queda en estado de baja).
  const config = loadConfig(INSTANCIA);
  const { COD_CONFIGURACION } = config.credenciales.porFormulario[FORMULARIO];

  await page.locator('#txtCodConfiguracion').fill(COD_CONFIGURACION);
  await page.locator('#btnRenovacion').click();

  const alertaExito = page.locator('#bsmsg-alert');
  await expect(alertaExito).toBeVisible();
  await expect(alertaExito.locator('.bsmsg-mensaje')).toContainText(
    `Solicitud ${COD_CONFIGURACION} renovada, los datos se grabaron con éxito`
  );
});

test('Renovacion (btnRenovacion) sin contrato seleccionado no invoca ningun webservice', async ({ page }) => {
  await page.locator('#txtCodConfiguracion').fill('');
  await page.locator('#btnRenovacion').click();

  const alertaAviso = page.locator('#bsmsg-alert');
  await expect(alertaAviso).toBeVisible();
  await expect(alertaAviso.locator('.bsmsg-mensaje')).toContainText('Debe seleccionar un contrato para renovar');
});

test('btnRenovacion muestra la nueva etiqueta "Generar Certificado con Renovacion"', async ({ page }) => {
  // Change dm-reubicar-controles-datos-contratos-servicios-sociales: el label paso de
  // "Renovacion" a "Generar Certificado con Renovacion" (mismo ID y evento, solo cambia el texto).
  await expect(page.locator('#btnRenovacion')).toContainText('Generar Certificado con Renovaci');
});

test('Los controles de renovacion quedan visibles junto con "Generar Certificado" al cargar un contrato', async ({ page }) => {
  // Change dm-reubicar-controles-datos-contratos-servicios-sociales: FECHA_PROXIMA_RENOVACION,
  // FECHA_ULTIMA_RENOVACION y btnRenovacion se movieron de la pestaña "Datos Contratos" a un DIV
  // a nivel raiz (CONTROL_FORM_1117412256), junto al boton "Generar Certificado". La visibilidad
  // real no depende de ninguna pestaña sino de ocultarMostrarControles() (FORM_SCRIPTS.js): oculta
  // todo el bloque principal hasta que se carga un cliente/contrato existente. Se agrego el DIV
  // nuevo a ese mismo toggle para no perder ese comportamiento tras la reubicacion; este test usa
  // el mismo flujo que el primer test de este spec (cargar un COD_CONFIGURACION valido) para
  // dejar el formulario en el estado "mostrado".
  const config = loadConfig(INSTANCIA);
  const { COD_CONFIGURACION } = config.credenciales.porFormulario[FORMULARIO];
  await page.locator('#txtCodConfiguracion').fill(COD_CONFIGURACION);

  await expect(page.locator('#FECHA_PROXIMA_RENOVACION')).toBeVisible();
  await expect(page.locator('#FECHA_ULTIMA_RENOVACION')).toBeVisible();
  await expect(page.locator('#btnRenovacion')).toBeVisible();
  await expect(page.locator('#CONTROL_FORM_111121519')).toBeVisible();
});
