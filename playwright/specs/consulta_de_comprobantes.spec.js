const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const CAMPOS_ESTADISTICAS = [
  'GenerarFE', 'GenerarNC', 'GenerarND', 'GenerarDS', 'GenerarNS',
  'PendientesFE', 'PendientesNC', 'PendientesND', 'PendientesDS', 'PendientesNS',
  'MinimoFE', 'MinimoNC', 'MinimoND',
];

test('el boton Refrescar del tab Estadisticas repuebla las estadisticas sin recargar el formulario', async ({ page }) => {
  await abrirFormulario({
    page,
    instancia: 'DESARROLLO',
    formulario: '1112514029-consulta_de_comprobantes',
  });

  await page.getByRole('tab', { name: 'Estadisticas' }).click();

  for (const id of CAMPOS_ESTADISTICAS) {
    await expect(page.locator(`#${id}`)).toBeVisible();
  }

  await expect(page.getByRole('button', { name: 'Refrescar' })).toBeVisible();

  // Marca en el contexto de la pagina: si sobrevive al click, no hubo recarga completa
  // (no depende de que el webservice devuelva datos, solo de que no se dispare FORM_ONLOAD de nuevo).
  await page.evaluate(() => { window.__marcaSinRecarga = 'presente'; });

  await page.getByRole('button', { name: 'Refrescar' }).click();
  await page.waitForTimeout(500);

  expect(await page.evaluate(() => window.__marcaSinRecarga)).toBe('presente');

  // Los otros controles del formulario (grillas, filtros, botones de Devueltos) siguen
  // presentes en el DOM (aunque ocultos por estar en otro tab, no destruidos por el clic).
  await expect(page.locator('#G_COMPROBANTES')).toBeAttached();
  await expect(page.locator('#Btn_regenerar')).toBeAttached();
  await expect(page.locator('#btnRegenerarTodos')).toBeAttached();
  await expect(page.locator('#btnExportar')).toBeAttached();

  for (const id of CAMPOS_ESTADISTICAS) {
    await expect(page.locator(`#${id}`)).toBeVisible();
  }
});

test('los paneles de estadisticas quedan alineados en una fila propia debajo del boton Refrescar', async ({ page }) => {
  await abrirFormulario({
    page,
    instancia: 'DESARROLLO',
    formulario: '1112514029-consulta_de_comprobantes',
  });

  await page.getByRole('tab', { name: 'Estadisticas' }).click();

  const boton = page.locator('#btnRefrescarEstadisticas');
  const panelGenerar = page.locator('#CONTROL_FORM_111747477');
  const panelPresentar = page.locator('#CONTROL_FORM_111747469');
  const panelMinimos = page.locator('#CONTROL_FORM_111747473');

  await expect(boton).toBeVisible();
  await expect(panelGenerar).toBeVisible();
  await expect(panelPresentar).toBeVisible();
  await expect(panelMinimos).toBeVisible();

  const [botonBox, generarBox, presentarBox, minimosBox] = await Promise.all([
    boton.boundingBox(),
    panelGenerar.boundingBox(),
    panelPresentar.boundingBox(),
    panelMinimos.boundingBox(),
  ]);

  const TOLERANCIA_PX = 5;

  expect(Math.abs(generarBox.y - presentarBox.y)).toBeLessThanOrEqual(TOLERANCIA_PX);
  expect(Math.abs(generarBox.y - minimosBox.y)).toBeLessThanOrEqual(TOLERANCIA_PX);

  expect(generarBox.y).toBeGreaterThan(botonBox.y + botonBox.height - TOLERANCIA_PX);
});
