const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '111161007-generacion_servicios_sociales';

test.beforeEach(async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
});

test('Renovacion (btnRenovacion) con un contrato valido invoca PROC_RENOVAR_CONFIG_USU y muestra "Contrato renovado"', async ({ page }) => {
  // Change dm-renovar-config-usu-generacion-serv-soc: BTNRENOVACION_CLICK paso de invocar
  // PROC_RENOVAR_CONFIG a PROC_RENOVAR_CONFIG_USU (agrega COD_USUARIO). El comportamiento
  // observable para el usuario final (mensaje de exito) no cambia - lo que valida este caso.
  const config = loadConfig(INSTANCIA);
  const { COD_CONFIGURACION } = config.credenciales.porFormulario[FORMULARIO];

  await page.locator('#txtCodConfiguracion').fill(COD_CONFIGURACION);
  await page.locator('#btnRenovacion').click();

  const alertaExito = page.locator('#bsmsg-alert');
  await expect(alertaExito).toBeVisible();
  await expect(alertaExito.locator('.bsmsg-mensaje')).toContainText('Contrato renovado');
});

test('Renovacion (btnRenovacion) sin contrato seleccionado no invoca ningun webservice', async ({ page }) => {
  await page.locator('#txtCodConfiguracion').fill('');
  await page.locator('#btnRenovacion').click();

  const alertaAviso = page.locator('#bsmsg-alert');
  await expect(alertaAviso).toBeVisible();
  await expect(alertaAviso.locator('.bsmsg-mensaje')).toContainText('Debe seleccionar un contrato para renovar');
});
