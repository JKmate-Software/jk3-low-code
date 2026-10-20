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

test('ninguna card de tipo de reclamo muestra el texto "undefined" (OBSERVACIONES sin cargar)', async ({ page }) => {
  await abrirFormulario({
    page,
    instancia: 'DESARROLLO',
    formulario: '1002011566-ingreso_reclamo',
  });

  const asistente = page.locator('#asistente');
  await expect(asistente).toBeAttached();

  // Mismo criterio de espera que el test anterior: cards de "tipo" pintadas por FORM_ONLOAD.
  await expect(asistente.locator('> div').first()).toBeAttached({ timeout: 15000 });

  // Los 3 tipos actuales (Gestión Ticket, Mis Pagos, Mis Facturas) tienen OBSERVACIONES en null
  // en TIPOS_CATEGORIAS_MENSAJES — el guard `resultados[i].OBSERVACIONES || ''` en
  // crearListadoTiposReclamos no debe dejar pasar el string "undefined" a la card.
  await expect(asistente).not.toContainText('undefined');
});

test('ninguna card de tipo de reclamo muestra el icono roto (ICONO sin cargar)', async ({ page }) => {
  await abrirFormulario({
    page,
    instancia: 'DESARROLLO',
    formulario: '1002011566-ingreso_reclamo',
  });

  const asistente = page.locator('#asistente');
  await expect(asistente).toBeAttached();

  // Mismo criterio de espera que los tests anteriores: cards de "tipo" pintadas por FORM_ONLOAD.
  await expect(asistente.locator('> div').first()).toBeAttached({ timeout: 15000 });

  // Los 3 tipos actuales no tienen ICONO cargado en TIPOS_CATEGORIAS_MENSAJES — el guard
  // `icono ? "<img ...>" : ""` en crearListadoTiposReclamos no debe emitir ningún <img> con
  // src vacío o apuntando a "/null"/"/undefined" (ícono roto del navegador).
  const imgs = asistente.locator('img');
  const cantidadImgs = await imgs.count();
  for (let i = 0; i < cantidadImgs; i++) {
    const src = await imgs.nth(i).getAttribute('src');
    expect(src, `img #${i} src="${src}"`).not.toBeNull();
    expect(src).not.toBe('');
    expect(src).not.toMatch(/\/(null|undefined)$/);
  }
});
