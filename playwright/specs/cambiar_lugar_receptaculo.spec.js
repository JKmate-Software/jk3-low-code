const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '111741458-cambiar_lugar_receptaculo';

// Datos reales de DESARROLLO (FUTURO64NUEVO.FDB), relevados con query_database de solo lectura.
// La parcela del ticket (80871) no existe en esta base; se usa una equivalente.
// Parcela 94378049: 3 niveles x 6 lugares, todos ocupados, 3 inhumaciones activas (FERETRO, 6 lugares):
//   1823 METERNICHT MARIA LUJAN (nro 1802) -> nivel 1, lugares 1-6
//   1815 BAEZ DE NOBILE SOFIA IDELINA (nro 1795) -> nivel 2, lugares 1-6
//   1811 BOGADO DE METERNICHT IGNACIA BERLAMINA (nro 1791) -> nivel 3, lugares 1-6
// Parcela 94413561: una sola inhumacion activa, 2072 AYALA HERMENEGILDO.
// Receptaculo 5 = URNA X 1 L (1 lugar).
const PARCELA_VARIOS = 94378049;
const PARCELA_UNICO = 94413561;
const RECEPTACULO_1_LUGAR = { cod: 5, nombre: 'URNA X 1 L' };

// El frame abm/frame_buscadorpropuestas queda fuera de alcance: se simula su callback con la misma
// forma de datos que devuelve (COD_PARCELA siempre, COD_INHUMACION solo en busqueda por nombre).
async function buscar(page, resultados) {
  await page.evaluate((r) => BuscadorPropuestas_Callback(r), resultados);
}

async function abrir(page) {
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
  await page.evaluate(() => {
    // BSAlert abre un modal que bloquea la pantalla; se registra el mensaje sin mostrarlo.
    window.__alertas = [];
    window.BSAlert = function (mensaje) { window.__alertas.push(String(mensaje)); };
    $('#BUSCAR_LUGAR_DISPONIBLE').prop('checked', false);
  });
}

async function seleccionarInhumacion(page, cod, nombre) {
  await page.evaluate(([c, n]) => JKSelectInstances['selInhumacion'].selectItem(c, n), [cod, nombre]);
}

async function fijar(page, { nivel, pos }) {
  await page.evaluate(([rec, n, p]) => {
    JKSelectInstances['selReceptaculo'].selectItem(rec.cod, rec.nombre);
    $('#selNivel').val(String(n));
    $('#selPos').val(String(p));
  }, [RECEPTACULO_1_LUGAR, nivel, pos]);
  await page.locator('#btnFijar').click();
  await page.waitForFunction(() => $('#FILTRO_HIDDEN').val() !== '' || window.__alertas.length > 0);
}

test.describe('Cambio Receptaculo y Lugar de Inhumacion - selector de inhumado', () => {
  test.beforeEach(async ({ page }) => {
    await abrir(page);
  });

  test('busqueda sin inhumacion puntual: selector sin seleccion, filtrado por la parcela', async ({ page }) => {
    await buscar(page, { COD_PARCELA: PARCELA_VARIOS });

    await expect(page.locator('#COD_INHUMACION_HIDDEN')).toHaveValue('');
    await expect(page.locator('#selInhumacion_JKSEARCH')).toHaveValue('');
    const filtros = await page.evaluate(() => JKSelectInstances['selInhumacion'].filtros);
    expect(filtros).toEqual({ COD_PARCELA_ENTRADA: PARCELA_VARIOS });

    await page.locator('#selInhumacion_JKBTNCARET').click();
    const opciones = page.locator('#selInhumacion_JKMENU li a');
    await expect(opciones).toHaveCount(3);
    await expect(opciones).toContainText([
      'BOGADO DE METERNICHT IGNACIA BERLAMINA',
      'BAEZ DE NOBILE SOFIA IDELINA',
      'METERNICHT MARIA LUJAN',
    ]);
  });

  test('busqueda por nombre: preselecciona y carga datos de esa inhumacion', async ({ page }) => {
    await buscar(page, { COD_PARCELA: PARCELA_VARIOS, COD_INHUMACION: 1815 });

    await expect(page.locator('#COD_INHUMACION_HIDDEN')).toHaveValue('1815');
    await expect(page.locator('#selInhumacion_JKSEARCH')).toHaveValue(/^BAEZ DE NOBILE SOFIA IDELINA\s*$/);
    await expect(page.locator('#nroInhumacion')).toHaveValue('1795');
    await expect(page.locator('#nomInhumado')).toHaveValue(/^BAEZ DE NOBILE SOFIA IDELINA\s*$/);
    await expect(page.locator('#selReceptaculo')).toHaveValue('2');
    await expect(page.locator('#selNivel')).toHaveValue('2');
    await expect(page.locator('#selPos')).toHaveValue('1');
    await expect(page.locator('#datosParcela td', { hasText: 'Esta Inhumacion' })).toHaveCount(6);
    await expect(page.locator('td[class="1-2"]')).toHaveText('Esta Inhumacion');
  });

  test('parcela con una sola inhumacion activa: se autoselecciona', async ({ page }) => {
    await buscar(page, { COD_PARCELA: PARCELA_UNICO });

    await expect(page.locator('#COD_INHUMACION_HIDDEN')).toHaveValue('2072');
    await expect(page.locator('#nomInhumado')).toHaveValue('AYALA HERMENEGILDO');
  });

  test('cambiar de inhumado recarga cabecera, nivel/posicion y mapa', async ({ page }) => {
    await buscar(page, { COD_PARCELA: PARCELA_VARIOS, COD_INHUMACION: 1811 });
    await expect(page.locator('#selNivel')).toHaveValue('3');

    await seleccionarInhumacion(page, 1823, 'METERNICHT MARIA LUJAN');

    await expect(page.locator('#COD_INHUMACION_HIDDEN')).toHaveValue('1823');
    await expect(page.locator('#nroInhumacion')).toHaveValue('1802');
    await expect(page.locator('#selNivel')).toHaveValue('1');
    await expect(page.locator('td[class="1-1"]')).toHaveText('Esta Inhumacion');
    await expect(page.locator('td[class="1-3"]')).not.toHaveText('Esta Inhumacion');
  });

  test('busquedas repetidas no duplican opciones de Nivel/Pos', async ({ page }) => {
    for (let i = 0; i < 3; i++) {
      await buscar(page, { COD_PARCELA: PARCELA_VARIOS, COD_INHUMACION: 1811 });
    }

    await expect(page.locator('#selNivel option')).toHaveCount(3);
    await expect(page.locator('#selPos option')).toHaveCount(6);
    await expect(page.locator('#selNivel')).toHaveValue('3');
    await expect(page.locator('#selPos')).toHaveValue('1');
  });

  test('Fijar en el mismo lugar con receptaculo mas chico no da error', async ({ page }) => {
    await buscar(page, { COD_PARCELA: PARCELA_VARIOS, COD_INHUMACION: 1811 });

    await fijar(page, { nivel: 3, pos: 1 });

    expect(await page.evaluate(() => window.__alertas)).toEqual([]);
    await expect(page.locator('#FILTRO_HIDDEN')).not.toHaveValue('');
    await expect(page.locator('td[class="1-3"]')).toHaveCSS('background-color', 'rgb(55, 131, 196)');
  });

  test('Fijar sigue rechazando lugares ocupados por otra inhumacion', async ({ page }) => {
    await buscar(page, { COD_PARCELA: PARCELA_VARIOS, COD_INHUMACION: 1811 });

    // Nivel 2 / posicion 1 la ocupa 1815 (BAEZ DE NOBILE).
    await fijar(page, { nivel: 2, pos: 1 });

    expect(await page.evaluate(() => window.__alertas)).toEqual([
      'No se encontraron lugares disponibles para el receptáculo seleccionado.',
    ]);
    await expect(page.locator('#FILTRO_HIDDEN')).toHaveValue('');
  });

  test('Limpiar vacia selector, filtro de parcela y COD_INHUMACION_HIDDEN', async ({ page }) => {
    await buscar(page, { COD_PARCELA: PARCELA_VARIOS, COD_INHUMACION: 1815 });

    await page.evaluate(() => LimpiarDatos_Callback());

    await expect(page.locator('#COD_INHUMACION_HIDDEN')).toHaveValue('');
    await expect(page.locator('#selInhumacion')).toHaveValue('');
    await expect(page.locator('#selInhumacion_JKSEARCH')).toHaveValue('');
    expect(await page.evaluate(() => JKSelectInstances['selInhumacion'].filtros)).toEqual({});
    await expect(page.locator('#nroInhumacion')).toHaveValue('');
    await expect(page.locator('#selNivel option')).toHaveCount(0);
    await expect(page.locator('#datosParcela')).toHaveText('');
  });
});
