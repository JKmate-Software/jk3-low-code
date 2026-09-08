const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1125813947-helpDesk';

// Fixtures creados por db-scripts/helpDesk/aplicados/20260907-fixtures-testing-versionado.sql:
// - 'test-articulo-multiples-versiones': v1 y v2 Publicado, v3 Borrador (AUDIENCIA=2, ambas).
// - 'test-articulo-version-unica': 1 sola version Publicado.
const SLUG_MULTIPLES_VERSIONES = 'test-articulo-multiples-versiones';
const SLUG_VERSION_UNICA = 'test-articulo-version-unica';

// El portal resuelve la audiencia (Cliente=0/Dev=1) leyendo window.PORTAL_AUDIENCIA (o
// document.body.dataset.audiencia) en resolverAudienciaSegura(), sin que este formulario
// tenga ningun mecanismo propio de login/permiso para simularla de otra forma. Forzarla via
// addInitScript ejercita el mismo camino de codigo que un valor inyectado por la plantilla
// del portal segun el usuario real, sin depender de una configuracion de permisos puntual.
async function forzarAudienciaDev(page) {
  await page.addInitScript(() => { window.PORTAL_AUDIENCIA = 1; });
}

async function abrirArticulo(page, slug, { version } = {}) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  const { baseUrl } = loadConfig(INSTANCIA);
  const params = new URLSearchParams({ view: 'articulo', slug });
  if (version !== undefined) params.set('version', String(version));
  await page.goto(`${baseUrl}/abm/helpDesk?${params.toString()}`, { waitUntil: 'networkidle' });
}

test.describe('helpDesk - selector de version', () => {
  test('con 2+ versiones publicadas, el selector aparece, cambiar de version actualiza contenido y URL, y atras vuelve a la version previa', async ({ page }) => {
    await abrirArticulo(page, SLUG_MULTIPLES_VERSIONES);

    const selector = page.locator('#versionSelector');
    await expect(selector).toBeVisible();
    await expect(page.locator('#versionSelector option')).toHaveCount(2); // audiencia Cliente: solo v1 y v2 (Publicado)

    // Sin parametro de version, se muestra la ultima Publicado (v2).
    await expect(page.locator('#articulo-container')).toContainText('segunda version publicada');
    await expect(page.locator('.edjs-warning')).toBeVisible();

    await selector.selectOption('1');
    await expect(page).toHaveURL(/version=1/);
    await expect(page.locator('#articulo-container')).toContainText('articulo de prueba para validar el selector');
    await expect(page.locator('#articulo-container')).not.toContainText('segunda version publicada');

    await page.goBack();
    await expect(page).not.toHaveURL(/version=1/);
    await expect(page.locator('#articulo-container')).toContainText('segunda version publicada');
  });

  test('con una sola version publicada, el selector no aparece', async ({ page }) => {
    await abrirArticulo(page, SLUG_VERSION_UNICA);

    await expect(page.locator('#articulo-container')).toContainText('Articulo con una sola version');
    await expect(page.locator('#versionSelector')).not.toBeVisible();
  });

  test('audiencia Dev ve la version Borrador en el selector con indicador, y al elegirla se muestra un badge de Borrador', async ({ page }) => {
    await forzarAudienciaDev(page);
    await abrirArticulo(page, SLUG_MULTIPLES_VERSIONES);

    const selector = page.locator('#versionSelector');
    await expect(page.locator('#versionSelector option')).toHaveCount(3);
    await expect(page.locator('#versionSelector option[value="3"]')).toContainText('Borrador');

    await selector.selectOption('3');
    await expect(page.locator('#articulo-container')).toContainText('Borrador en progreso');
    await expect(page.locator('#articulo-badges')).toContainText('Borrador');
  });

  test('audiencia Cliente no ve la version Borrador aunque se fuerce por URL', async ({ page }) => {
    await abrirArticulo(page, SLUG_MULTIPLES_VERSIONES, { version: 3 });

    await expect(page.locator('#articulo-container')).toContainText('Artículo no encontrado');
  });
});

test.describe('helpDesk - render de Markdown', () => {
  test('una advertencia ">[!WARNING]" se renderiza con la clase edjs-warning, y el TOC lista los headings h2/h3', async ({ page }) => {
    await abrirArticulo(page, SLUG_MULTIPLES_VERSIONES, { version: 2 });

    const warning = page.locator('.edjs-warning');
    await expect(warning).toBeVisible();
    await expect(warning).toContainText('validar el mapeo a la clase edjs-warning');
    // La sintaxis del admonition no debe quedar como texto sin procesar.
    await expect(page.locator('#articulo-container')).not.toContainText('[!WARNING]');

    const toc = page.locator('#toc a');
    await expect(toc).toHaveCount(3);
    await expect(toc.nth(0)).toHaveText('Que es este articulo (v2)');
    await expect(toc.nth(1)).toHaveText('Paso 1: Login');
    await expect(toc.nth(2)).toHaveText('Paso 2: Navegacion');
  });
});
