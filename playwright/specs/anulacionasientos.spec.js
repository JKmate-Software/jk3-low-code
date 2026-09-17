const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '1000810197-anulacionasientos';

// Datos reales de DESARROLLO (openspec/changes/amo-anulacionasientos-columna-modulo, tarea
// JKmate #6037). Ejercicio "EJERCICIO 2019" (COD_DATO_EJERCICIO 32, empresa FUTURO S.A. /
// COD_EMPRESA 23, la empresa principal de la instancia).
//
// - Asiento CODIGO 1421 (COD_ASIENTO_CONTABLE 6540): originado en MOVIMIENTOS_FONDOS,
//   MODULO 'MOD_VENTAS', comprobante 'F-0002-00024305'. Este asiento tiene 2 filas reales en
//   MOVIMIENTOS_FONDOS para el mismo COD_ASIENTO_CONTABLE/NRO_COMPROBANTE/TOTAL (mismo MODULO
//   en ambas) -- es el caso real que protege la Decision 1 de design.md: sin el
//   COALESCE(MIN(...)) del subselect, un JOIN directo en la rama "por comprobante" del UNION
//   fanoutearia a 2 filas en vez de 1.
// - Asiento CODIGO 1 (COD_ASIENTO_CONTABLE 4510, "Apertura - EJERCICIO 2019"): sin registro en
//   MOVIMIENTOS_FONDOS ni ASIENTOS_MODULOS -- caso "cargado a mano en contabilidad".
const EJERCICIO_LABEL = 'EJERCICIO 2019';
const CODIGO_FONDOS = '1421';
const MODULO_FONDOS = 'MOD_VENTAS';
const CODIGO_MANUAL = '1';
const COMPROBANTE_FONDOS = { empresa: 'F', punto: '0002', valor: '00024305' };

function filasGrilla(page) {
  return page.locator('#gridasientos tbody tr');
}

// Los <th> del thead son estaticos (vienen de la compilacion, no de la busqueda) y traen
// data-CAMPO -- mas confiable que matchear por texto visible (evita mojibake de acentos y no
// depende del TITULO exacto).
async function campos(page) {
  return page.locator('#gridasientos thead th').evaluateAll(
    (ths) => ths.map((th) => th.getAttribute('data-CAMPO'))
  );
}

// Espera a que la PRIMERA fila de la grilla corresponda al codigo de asiento buscado -- un
// simple "hay alguna fila" no alcanza: mientras la respuesta AJAX de la busqueda nueva todavia
// no llego, la grilla sigue mostrando las filas de la busqueda anterior (no se vacia antes de
// pedir los datos nuevos), y leer el DOM en ese instante da una carrera contra el repintado.
async function esperarFilaConCodigo(page, idxCodigo, codigo) {
  await page.waitForFunction(
    ({ idxCodigo, codigo }) => {
      const fila = document.querySelector('#gridasientos tbody tr');
      if (!fila) return false;
      const celda = fila.querySelectorAll('td')[idxCodigo];
      return !!celda && celda.innerText.trim() === codigo;
    },
    { idxCodigo, codigo },
    { timeout: 15000 }
  );
}

// #cejercicio es un SELECT AJAX: en runtime el framework lo reemplaza por un widget
// jkselect.js (el <select> original queda oculto como <input type="hidden">, y aparece un
// <input type="text" id="cejercicio_JKSEARCH"> que dispara una busqueda con menu
// <ul id="cejercicio_JKMENU">) -- mismo patron que userAjax/sucursalAjax en
// consultas_reversiones.spec.js. Seleccionar un item dispara CEJERCICIO_ONSELECTITEM ->
// setearFechasEjercicios, que autocompleta Fecha Desde/Hasta con el rango del ejercicio via
// un webservice. El campo de busqueda queda disabled apenas se elige un item, asi que se
// llama una sola vez por test (no hace falta cambiar de ejercicio entre busquedas).
async function seleccionarEjercicio(page) {
  await page.locator('#cejercicio_JKSEARCH').pressSequentially(EJERCICIO_LABEL, { delay: 50 });

  // Debounce de la busqueda AJAX del widget (ver comentario de seleccionarJKSelect en
  // consultas_reversiones.spec.js) -- sin este colchon, la opcion puede resolverse desde un
  // render anterior todavia oculto en vez del menu ya repintado con el resultado actual.
  await page.waitForTimeout(400);

  const opcion = page.locator('#cejercicio_JKMENU li a').filter({ hasText: EJERCICIO_LABEL });
  await opcion.first().waitFor({ state: 'visible', timeout: 10000 });
  await opcion.first().click();

  await expect(page.locator('#cfecdesde')).not.toHaveValue('');
}

async function buscarPorCodigo(page, idxCodigo, codigo) {
  await page.locator('#cnrodesde').fill(codigo);
  await page.locator('#cnrohasta').fill(codigo);
  await page.locator('#bactualizar').click();
  await esperarFilaConCodigo(page, idxCodigo, codigo);
}

async function buscarPorComprobante(page, idxCodigo, codigoEsperado, comprobante) {
  // El <label> bootstrap (custom-control-label) se superpone visualmente al checkbox real y
  // intercepta el click de Playwright -- clickear el label (misma semantica, for="ccomprobante").
  await page.locator('label[for="ccomprobante"]').click();
  await page.locator('#NRO_COMPROBANTE_EMPRESA_NRO_COMPROBANTE').fill(comprobante.empresa);
  await page.locator('#NRO_COMPROBANTE_PUNTO_NRO_COMPROBANTE').fill(comprobante.punto);
  await page.locator('#NRO_COMPROBANTE_VALOR_NRO_COMPROBANTE').fill(comprobante.valor);
  await page.locator('#bactualizar').click();
  await esperarFilaConCodigo(page, idxCodigo, codigoEsperado);
}

test.describe('anulacionasientos', () => {

  test('la columna Modulo aparece en la grilla, entre Nro comprobante y Debe', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
    const camposGrilla = await campos(page);
    const idxCodigo = camposGrilla.indexOf('CODIGO_ASIENTO');

    await seleccionarEjercicio(page);
    await buscarPorCodigo(page, idxCodigo, CODIGO_FONDOS);

    const idxNroComprobante = camposGrilla.indexOf('NRO_COMPROBANTE');
    const idxModulo = camposGrilla.indexOf('MODULO');
    const idxDebe = camposGrilla.indexOf('DEBE');

    expect(idxNroComprobante).toBeGreaterThan(-1);
    expect(idxModulo).toBe(idxNroComprobante + 1);
    expect(idxModulo).toBeLessThan(idxDebe);
  });

  test('asiento originado en movimiento de fondos muestra su Modulo; asiento cargado a mano queda vacio', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
    const camposGrilla = await campos(page);
    const idxCodigo = camposGrilla.indexOf('CODIGO_ASIENTO');
    const idxModulo = camposGrilla.indexOf('MODULO');

    await seleccionarEjercicio(page);

    await buscarPorCodigo(page, idxCodigo, CODIGO_FONDOS);
    let celdas = await filasGrilla(page).first().locator('td').allInnerTexts();
    expect(celdas[idxModulo].trim()).toBe(MODULO_FONDOS);

    await buscarPorCodigo(page, idxCodigo, CODIGO_MANUAL);
    celdas = await filasGrilla(page).first().locator('td').allInnerTexts();
    expect(celdas[idxModulo].trim()).toBe('');
  });

  test('busqueda por comprobante de un asiento con multiples registros de fondos no duplica filas', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
    const camposGrilla = await campos(page);
    const idxCodigo = camposGrilla.indexOf('CODIGO_ASIENTO');
    const idxModulo = camposGrilla.indexOf('MODULO');

    await seleccionarEjercicio(page);
    await buscarPorComprobante(page, idxCodigo, CODIGO_FONDOS, COMPROBANTE_FONDOS);

    // COD_ASIENTO_CONTABLE 6540 tiene 2 filas fisicas en MOVIMIENTOS_FONDOS para este mismo
    // comprobante (mismo MODULO en ambas) -- antes de este change el UNION ya las
    // deduplicaba a 1 sola fila (FECHA/CODIGO/DESCRIPCION/TOTAL/NRO_COMPROBANTE identicos).
    // Verifica que la columna MODULO nueva no rompe esa deduplicacion.
    await expect(filasGrilla(page)).toHaveCount(1);

    const celdas = await filasGrilla(page).first().locator('td').allInnerTexts();
    expect(celdas[idxModulo].trim()).toBe(MODULO_FONDOS);
  });

});
