const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-scrollbar-vertical-topbar-portal (ver openspec/changes/
// ba-scrollbar-vertical-topbar-portal, capability
// portal_de_tickets/scroll-contenido-bajo-topbar). El scroll vertical nativo pasa a ser el de
// `.contenido` (plantilla.css), no el de `html`/`body`, para que `.top-bar` quede siempre completa
// y nunca sea atravesada por la scrollbar. misTareas (tablero kanban con contenido real que suele
// superar el alto de viewport) sirve como formulario representativo de la plantilla compartida
// "Portal de Tickets".
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421183-misTareas';

test('el scroll vertical real es de .contenido, no de html/body, y .top-bar permanece completa', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const medidas = await page.evaluate(() => {
    const contenido = document.querySelector('.contenido');
    return {
      bodyScrollable: document.body.scrollHeight - document.body.clientHeight,
      documentScrollable: document.documentElement.scrollHeight - document.documentElement.clientHeight,
      contenidoScrollable: contenido ? contenido.scrollHeight - contenido.clientHeight : null,
      bodyOverflowY: getComputedStyle(document.body).overflowY,
      contenidoOverflowY: contenido ? getComputedStyle(contenido).overflowY : null,
    };
  });

  // html/body no generan su propio scroll de documento (ver plantilla.css, html/body
  // height:100%+overflow:hidden) -- si hay contenido de sobra, el que scrollea es .contenido.
  // Tolerancia de 1px: scrollHeight/clientHeight redondean a entero y con devicePixelRatio
  // fraccionario pueden diferir en 1px sin que el body sea realmente scrolleable (overflow:hidden
  // ya lo impide funcionalmente, verificado arriba).
  expect(medidas.bodyOverflowY).toBe('hidden');
  expect(medidas.bodyScrollable).toBeLessThanOrEqual(1);
  expect(medidas.documentScrollable).toBeLessThanOrEqual(1);
  expect(medidas.contenidoOverflowY).toBe('auto');

  const topBar = page.locator('nav.top-bar');
  await expect(topBar).toBeVisible();
  const cajaAntes = await topBar.boundingBox();

  // Fuerza scroll en .contenido (independientemente de si el tablero real tiene hoy contenido de
  // sobra) para verificar que, si lo hay, es el elemento que efectivamente se mueve.
  await page.evaluate(() => {
    const contenido = document.querySelector('.contenido');
    contenido.scrollTop = contenido.scrollHeight;
  });

  const scrollTopFinal = await page.evaluate(() => document.querySelector('.contenido').scrollTop);
  const bodyScrollTopFinal = await page.evaluate(() => document.body.scrollTop || window.scrollY);

  expect(bodyScrollTopFinal).toBe(0);
  if (medidas.contenidoScrollable > 0) {
    expect(scrollTopFinal).toBeGreaterThan(0);
  }

  // .top-bar conserva posición y alto tras el scroll -- la scrollbar nunca la atraviesa.
  const cajaDespues = await topBar.boundingBox();
  expect(cajaDespues.y).toBe(cajaAntes.y);
  expect(cajaDespues.height).toBe(cajaAntes.height);
  await expect(topBar).toBeVisible();
});
