const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '1111111647-proveedores';

// Proveedor de prueba con adjuntos ya cargados en PROVEEDORES_ESCANEOS (confirmado via
// query_database antes de escribir este spec: COD_PROVEEDOR 1073741828, ORDEN 2 y 4). No se
// crea data nueva - se reusa un proveedor ya presente en la instancia. La RUTA de la primera
// fila es un valor de prueba, no una URL navegable - asi que el test no puede esperar una
// pestaña real via window.open; en su lugar intercepta la llamada a window.open para verificar
// con qué ruta se invoca.
const COD_PROVEEDOR_TEST = 1073741828;
const RUTA_ARCHIVO_TEST = 'asdasdasdasd';

// El ABM identifica modo Consulta/Browse con estado=1 y modo Edicion con estado=3 (confirmado
// contra la URL real que arma la app al abrir un proveedor existente: /abm/proveedores?estado=
// <estado>&clave=<COD_PROVEEDOR>&_external_=&browser-sel=<COD_PROVEEDOR>). No hay, dentro de
// este repo, un flujo de UI (buscar + seleccionar + alternar modo) para llegar a esa misma
// pantalla por navegacion - se abre la ficha directo por URL en vez de simular esos clicks.
async function abrirFichaEnEstado(page, estado) {
  // Reemplaza window.open por un espia antes de que cargue cualquier script de la pagina -
  // verDocumento() hace window.open(ruta, '_blank') con un path/valor que no siempre es una
  // URL real navegable.
  await page.addInitScript(() => {
    window.__aperturas = [];
    window.open = (url) => {
      window.__aperturas.push(url);
      return null;
    };
  });

  const config = loadConfig(INSTANCIA);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const esperaEscaneos = page.waitForResponse(
    (res) => (res.request().postData() || '').includes('get_proveedores_escaneos'),
  );
  await page.goto(
    `${config.baseUrl}/abm/proveedores?estado=${estado}&clave=${COD_PROVEEDOR_TEST}` +
      `&_external_=&browser-sel=${COD_PROVEEDOR_TEST}`,
    { waitUntil: 'networkidle' },
  );
  await esperaEscaneos;

  await page.locator('#TAB_CONTROL_FORM_100846379').click();
  await expect(page.locator('#GRILLA_ESCANEOS table tbody tr').first()).toBeVisible();
}

test('en modo Consulta, Ver documento invoca la apertura del adjunto y Eliminar fila/edicion quedan bloqueados', async ({ page }) => {
  await abrirFichaEnEstado(page, 1);

  const fila = page.locator('#GRILLA_ESCANEOS table tbody tr').first();

  // Si el icono #eye quedara bloqueado por pointer-events (el bug original), Playwright no
  // puede clickearlo - las comprobaciones de accionabilidad esperan a que reciba eventos y
  // terminan en timeout, lo que ya alcanza para detectar una regresion.
  await fila.locator('#eye').click();
  await expect.poll(() => page.evaluate(() => window.__aperturas)).toContain(RUTA_ARCHIVO_TEST);

  await expect(fila.locator('#minus')).toHaveCSS('pointer-events', 'none');
  await expect(fila.locator('input, select, textarea').first()).toHaveCSS('pointer-events', 'none');

  // Mismo tono que un boton Bootstrap deshabilitado (ej. "Cargar" en modo Consulta), para no
  // confundir al usuario haciendole creer que el boton sigue activo.
  await expect(fila.locator('#minus')).toHaveCSS('opacity', '0.65');
});

test('en modo Consulta, click en Eliminar fila no dispara la confirmacion de borrado', async ({ page }) => {
  await abrirFichaEnEstado(page, 1);

  const fila = page.locator('#GRILLA_ESCANEOS table tbody tr').first();

  // pointer-events: none impide que Playwright complete el click (falla la comprobacion de
  // accionabilidad "receives events") - se usa un timeout corto porque el fallo es lo esperado.
  await expect(fila.locator('#minus').click({ timeout: 3000 })).rejects.toThrow();
  await expect(page.locator('#bsmsg-confirm')).not.toBeVisible();
});

test('en modo Consulta, el combo Tipo de documento no abre el desplegable', async ({ page }) => {
  await abrirFichaEnEstado(page, 1);

  // El combo no es un <select> nativo, es un widget de busqueda (input + botones
  // JKBTNCARET/JKBTNCLEAN) - bloquear pointer-events del <button> es lo que evita abrirlo.
  const caret = page.locator('#GRILLA_ESCANEOS table tbody tr').first().locator('[id$="_JKBTNCARET"]');
  await expect(caret).toHaveCSS('pointer-events', 'none');
  await expect(caret.click({ timeout: 3000 })).rejects.toThrow();
});

test('en modo Edicion, Ver documento sigue funcionando igual que antes del cambio, y el combo Tipo de documento se puede abrir', async ({ page }) => {
  await abrirFichaEnEstado(page, 3);

  const fila = page.locator('#GRILLA_ESCANEOS table tbody tr').first();

  await fila.locator('#eye').click();
  await expect.poll(() => page.evaluate(() => window.__aperturas)).toContain(RUTA_ARCHIVO_TEST);

  await expect(fila.locator('#minus')).toHaveCSS('opacity', '1');

  const caret = fila.locator('[id$="_JKBTNCARET"]');
  const caretId = await caret.getAttribute('id');
  const menuId = caretId.replace('_JKBTNCARET', '_JKMENU');
  await caret.click();
  await expect(page.locator(`#${menuId}`)).toBeVisible();
});
