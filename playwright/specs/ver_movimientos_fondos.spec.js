const path = require('path');
const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

test('carga el formulario con sus filtros principales', async ({ page }) => {
  await abrirFormulario({
    page,
    instancia: 'DESARROLLO',
    formulario: '100841265-ver_movimientos_fondos',
  });

  await expect(page.getByRole('link', { name: 'Formulario Ver Movimientos de Fondos' })).toBeVisible();
  await expect(page.getByText('Filtros para búsqueda de comprobante')).toBeVisible();
  await expect(page.getByRole('button', { name: 'Buscar' })).toBeVisible();

  await page.screenshot({
    path: path.join(__dirname, '..', 'test-results', 'ver_movimientos_fondos-final.png'),
    fullPage: true,
  });
});
