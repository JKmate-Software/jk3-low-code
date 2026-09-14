const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

test('el asistente de categorias de reclamo tiene el gutter de espaciado y no rompe el layout de 3 columnas', async ({ page }) => {
  await abrirFormulario({
    page,
    instancia: 'DESARROLLO',
    formulario: '1002011566-ingreso_reclamo',
  });

  const asistente = page.locator('#asistente');
  await expect(asistente).toBeAttached();

  // Espera a que FORM_ONLOAD termine de pintar las cards de "tipo de reclamo" (primer nivel,
  // siempre disponible via TIPOS_CATEGORIAS_MENSAJES, sin necesidad de click previo).
  await expect(asistente.locator('> div').first()).toBeAttached({ timeout: 15000 });

  // El contenedor tiene el gutter de Bootstrap agregado por este change.
  await expect(asistente).toHaveClass(/\bg-3\b/);

  // Cada card sigue siendo col-md-4 (el espaciado no se agregó como margen individual por
  // card, que hubiera roto la cuenta de 3 por fila = 12 columnas).
  const cards = asistente.locator('> div');
  const cantidad = await cards.count();
  expect(cantidad).toBeGreaterThan(0);
  for (let i = 0; i < cantidad; i++) {
    await expect(cards.nth(i)).toHaveClass(/\bcol-md-4\b/);
  }
});
