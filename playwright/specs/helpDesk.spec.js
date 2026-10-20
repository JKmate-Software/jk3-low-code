const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1125813947-helpDesk';

// Fixtures creados por db-scripts/helpDesk/aplicados/20260907-fixtures-testing-versionado.sql:
// - 'test-articulo-multiples-versiones': v1 y v2 Publicado, v3 Borrador (AUDIENCIA=2, ambas).
// - 'test-articulo-version-unica': 1 sola version Publicado.
// Fixture agregado por db-scripts/helpDesk/aplicados/20260909-actualizar-fixture-warning-caso-real.sql:
// - 'test-articulo-multiples-versiones' v4 Publicado: advertencia "[!WARNING]" aplanada sin
//   <blockquote> (marcador ">" guardado como entidad "&gt;"), caso real confirmado en produccion.
// Fixture agregado por db-scripts/helpDesk/aplicados/20260910-agregar-fixture-version-sin-nota.sql:
// - 'test-articulo-multiples-versiones' v5 Publicado, NOTAS_VERSION nula: al ser la version con
//   NRO_VERSION mas alto en estado Publicado, pasa a ser la version "por defecto" (sin ?version=
//   en la URL) -- ver HD_GET_ARTICULO_xSLUG. Usada para validar que #versionNotaWrapper queda
//   oculto cuando la version seleccionada no tiene nota.
const SLUG_MULTIPLES_VERSIONES = 'test-articulo-multiples-versiones';
const SLUG_VERSION_UNICA = 'test-articulo-version-unica';

// Fixtures creados por db-scripts/helpDesk/aplicados/20261015-fixtures-testing-articulos-xproceso.sql:
// - COD_PROCESO_SISTEMA 1002011566 (ingreso_reclamo): 1 solo articulo publicado ('test-articulo-proceso-unico').
// - COD_PROCESO_SISTEMA 170421171 (emisionreclamo): 2 articulos publicados ('test-articulo-proceso-multiple-a'/'-b').
// - COD_PROCESO_SISTEMA 1125813947 (helpDesk, el propio formulario): sin articulos asociados a proposito.
const COD_PROCESO_UN_ARTICULO = 1002011566;
const COD_PROCESO_MULTIPLES_ARTICULOS = 170421171;
const COD_PROCESO_SIN_ARTICULOS = 1125813947;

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

async function abrirPorProceso(page, codProcesoSistema) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  const { baseUrl } = loadConfig(INSTANCIA);
  const params = new URLSearchParams({ codProcesoSistema: String(codProcesoSistema) });
  await page.goto(`${baseUrl}/abm/helpDesk?${params.toString()}`, { waitUntil: 'networkidle' });
}

test.describe('helpDesk - selector de version', () => {
  test('con 2+ versiones publicadas, el selector aparece, cambiar de version actualiza contenido y URL, y atras vuelve a la version previa', async ({ page }) => {
    await abrirArticulo(page, SLUG_MULTIPLES_VERSIONES);

    const selector = page.locator('#versionSelector');
    await expect(selector).toBeVisible();
    await expect(page.locator('#versionSelector option')).toHaveCount(4); // audiencia Cliente: v1, v2, v4 y v5 (Publicado)

    // Sin parametro de version, se muestra la ultima Publicado (v5).
    await expect(page.locator('#articulo-container')).toContainText('Version sin nota');

    await selector.selectOption('1');
    await expect(page).toHaveURL(/version=1/);
    await expect(page.locator('#articulo-container')).toContainText('articulo de prueba para validar el selector');
    await expect(page.locator('#articulo-container')).not.toContainText('Version sin nota');

    await page.goBack();
    await expect(page).not.toHaveURL(/version=1/);
    await expect(page.locator('#articulo-container')).toContainText('Version sin nota');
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
    await expect(page.locator('#versionSelector option')).toHaveCount(5); // v1, v2, v3 (Borrador), v4 y v5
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

test.describe('helpDesk - nota de la version seleccionada', () => {
  test('version seleccionada con NOTAS_VERSION: #versionNotaWrapper se muestra con el texto completo de la nota', async ({ page }) => {
    await abrirArticulo(page, SLUG_MULTIPLES_VERSIONES, { version: 1 });

    const notaWrapper = page.locator('#versionNotaWrapper');
    await expect(notaWrapper).toBeVisible();
    await expect(notaWrapper).toContainText('Nota de esta versión');
    await expect(notaWrapper).toContainText('Version inicial de prueba');
  });

  test('version seleccionada sin NOTAS_VERSION: #versionNotaWrapper no se muestra', async ({ page }) => {
    await abrirArticulo(page, SLUG_MULTIPLES_VERSIONES, { version: 5 });

    await expect(page.locator('#articulo-container')).toContainText('Version sin nota');
    await expect(page.locator('#versionNotaWrapper')).toBeHidden();
  });

  test('cambiar de version desde el selector actualiza la nota mostrada', async ({ page }) => {
    await abrirArticulo(page, SLUG_MULTIPLES_VERSIONES, { version: 5 });

    const selector = page.locator('#versionSelector');
    const notaWrapper = page.locator('#versionNotaWrapper');

    // v5 (version inicial de esta prueba) no tiene NOTAS_VERSION.
    await expect(notaWrapper).toBeHidden();

    // Cambiar a v2, que si tiene NOTAS_VERSION, muestra el recuadro con su texto.
    await selector.selectOption('2');
    await expect(notaWrapper).toBeVisible();
    await expect(notaWrapper).toContainText('Agrega ejemplos y advertencia');

    // Volver a v5 oculta el recuadro de nuevo.
    await selector.selectOption('5');
    await expect(notaWrapper).toBeHidden();
  });
});

test.describe('helpDesk - render de Markdown', () => {
  test('una advertencia ">[!WARNING]" dentro de un blockquote se renderiza con la clase articulo-warning, y el TOC lista los headings h2/h3', async ({ page }) => {
    await abrirArticulo(page, SLUG_MULTIPLES_VERSIONES, { version: 2 });

    const warning = page.locator('.articulo-warning');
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

  test('una advertencia "[!WARNING]" aplanada sin blockquote (marcador ">" ya guardado como entidad "&gt;", caso real de produccion) tambien se renderiza con la clase articulo-warning', async ({ page }) => {
    await abrirArticulo(page, SLUG_MULTIPLES_VERSIONES, { version: 4 });

    const warning = page.locator('.articulo-warning');
    await expect(warning).toBeVisible();
    await expect(warning).toContainText('Atención');
    await expect(warning).toContainText('El usuario debe tener los permisos necesarios.');
    // No debe quedar ni la sintaxis del admonition ni el marcador ">" suelto (literal o "&gt;").
    await expect(warning).not.toContainText('[!WARNING]');
    await expect(warning).not.toContainText('>');

    // El parrafo posterior al bloque de advertencia sigue renderizando sin regresiones.
    await expect(page.locator('#articulo-container')).toContainText('Este párrafo debería seguir renderizando con normalidad');
  });
});

test.describe('helpDesk - apertura de articulo(s) por codProcesoSistema', () => {
  test('con un solo articulo asociado, redirige directo a la vista de articulo sin listado intermedio', async ({ page }) => {
    await abrirPorProceso(page, COD_PROCESO_UN_ARTICULO);

    await expect(page).toHaveURL(/view=articulo/);
    await expect(page).toHaveURL(/slug=test-articulo-proceso-unico/);
    await expect(page.locator('#articuloView')).toBeVisible();
    await expect(page.locator('#categoriaView')).toBeHidden();
    await expect(page.locator('#articulo-container')).toContainText('Articulo unico de proceso');
  });

  test('con multiples articulos asociados, muestra un listado con una tarjeta por articulo', async ({ page }) => {
    await abrirPorProceso(page, COD_PROCESO_MULTIPLES_ARTICULOS);

    await expect(page.locator('#categoriaView')).toBeVisible();
    await expect(page.locator('#articuloView')).toBeHidden();
    await expect(page.locator('#subcategoriasList')).toBeHidden();
    await expect(page.locator('#catTitle')).toContainText('Artículos relacionados');

    const items = page.locator('#articulosList .articulo-item');
    await expect(items).toHaveCount(2);
    await expect(items.nth(0)).toContainText('Articulo proceso multiple A');
    await expect(items.nth(1)).toContainText('Articulo proceso multiple B');
  });

  test('sin articulos asociados al proceso, muestra un estado vacio sin error de consola ni vista en blanco', async ({ page }) => {
    const erroresConsola = [];
    page.on('pageerror', (err) => erroresConsola.push(err));

    await abrirPorProceso(page, COD_PROCESO_SIN_ARTICULOS);

    await expect(page.locator('#categoriaView')).toBeVisible();
    await expect(page.locator('#articulosList')).toContainText('No hay artículos de ayuda para este proceso todavía');
    expect(erroresConsola).toHaveLength(0);
  });
});
