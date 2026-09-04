const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '111741693-consultas_reversiones';

// Rango de fechas amplio, elegido a partir de los datos reales de la instancia
// DESARROLLO (16038 reversiones entre 1899-12-30 y 2026-07-28) para garantizar
// resultados sin depender de una fecha puntual.
const FECHA_DESDE_AMPLIA = '2000-01-01';
const FECHA_HASTA_AMPLIA = '2026-12-31';

async function completarFechas(page, desde, hasta) {
  await page.locator('#FechDesde').fill(desde);
  await page.locator('#FechHasta').fill(hasta);
}

// userAjax/sucursalAjax son reemplazados en runtime por el widget jkselect.js:
// el <select> original queda oculto como <input type="hidden">, y aparece un
// <input type="text" id="{id}_JKSEARCH"> que dispara una busqueda AJAX (con
// debounce de 300ms) al tipear, mostrando resultados en <ul id="{id}_JKMENU">.
// pressSequentially (no fill) es necesario para disparar los handlers keyup
// reales de los que depende la busqueda.
async function seleccionarJKSelect(page, id, texto) {
  await page.locator(`#${id}_JKSEARCH`).pressSequentially(texto, { delay: 50 });

  const opcion = page
    .locator(`#${id}_JKMENU li a`)
    .filter({ hasText: texto });

  await opcion.first().waitFor({ state: 'visible', timeout: 10000 });
  await opcion.first().click();
}

function filasGrilla(page) {
  return page.locator('#grillita tbody tr');
}

test.describe('consultas_reversiones', () => {

  test('consultar sin Usuario ni Sucursal completos no bloquea y trae resultados', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });

    await completarFechas(page, FECHA_DESDE_AMPLIA, FECHA_HASTA_AMPLIA);

    await page.locator('#btnConsultar').click();

    // No debe aparecer ningun BSAlert bloqueante por Usuario/Sucursal vacios.
    await page.waitForFunction(
      () => document.querySelectorAll('#grillita tbody tr').length > 0,
      null,
      { timeout: 15000 }
    );

    await expect(page.locator('#bsmsg-alert')).not.toBeVisible();
    await expect(filasGrilla(page).first()).toBeVisible();
  });

  test('consultar con Usuario que coincide como creador del movimiento (no solo usuario de caja)', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });

    await completarFechas(page, FECHA_DESDE_AMPLIA, FECHA_HASTA_AMPLIA);

    // Dato real de DESARROLLO: el movimiento 1075048443 tiene COD_USUARIO_CREO
    // = GMIERS pero COD_USUARIO (caja) = CAJA ADM SERVICIOS (usuarios distintos).
    await seleccionarJKSelect(page, 'userAjax', 'GMIERS');

    await page.locator('#btnConsultar').click();

    await page.waitForFunction(
      () => document.querySelectorAll('#grillita tbody tr').length > 0,
      null,
      { timeout: 15000 }
    );

    await expect(page.locator('#bsmsg-alert')).not.toBeVisible();

    // El SP matchea GMIERS tanto si es usuario de caja como si es quien creo el
    // movimiento: alguna fila debe mostrar "GMIERS" en la columna Usuario o
    // Usuario caja.
    await expect(
      filasGrilla(page).filter({ hasText: 'GMIERS' }).first()
    ).toBeVisible();
  });

  test('consultar con Sucursal informada no devuelve reversiones de otra sucursal', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });

    await completarFechas(page, FECHA_DESDE_AMPLIA, FECHA_HASTA_AMPLIA);

    await seleccionarJKSelect(page, 'sucursalAjax', 'ASUNCION');

    await page.locator('#btnConsultar').click();
    // Esperar a que termine el POST del webservice (y el subsiguiente
    // renderizado de la grilla/alerta) antes de leer el DOM — un timeout fijo
    // es una carrera real contra ese renderizado asincrono.
    await page.waitForLoadState('networkidle');

    // No hay BSAlert de VALIDACION por tener Sucursal informada (a diferencia
    // de fecha_desde/fecha_hasta vacios). Puede aparecer el aviso normal "No
    // se encontraron movimientos de reversion" si, como es el caso real en
    // DESARROLLO, ninguna reversion tiene esa sucursal resuelta - eso es
    // comportamiento esperado, no un bloqueo de validacion.
    const alerta = page.locator('#bsmsg-alert');
    if (await alerta.isVisible()) {
      await expect(alerta.locator('.bsmsg-mensaje')).not.toContainText(
        'sucursal',
        { ignoreCase: true }
      );
    }

    // NOTA: en DESARROLLO, COD_SUCURSAL esta poblado en solo ~3.5% de
    // COMPROBANTES y en 0 reversiones de la muestra relevada — por eso esta
    // asercion no puede probar un caso positivo con datos reales; solo
    // confirma que el filtro no devuelve filas de otra sucursal (o que la
    // grilla queda vacia, mostrando el placeholder de DataTables, que es el
    // resultado esperado dada la escasez de datos de sucursal en esta base).
    //
    // El redibujado de la grilla (DataTables) queda un instante detras de
    // "networkidle" (limpia la fila antes de insertar el placeholder o los
    // datos reales) - esperar a que la primera fila tenga contenido evita leer
    // ese estado transitorio vacio.
    const filas = filasGrilla(page);
    await page.waitForFunction(() => {
      const primera = document.querySelector('#grillita tbody tr');
      return !!primera && primera.innerText.trim().length > 0;
    }, null, { timeout: 15000 });
    const primeraFilaTexto = (await filas.first().innerText()).toLowerCase();
    const sinResultados = primeraFilaTexto.includes('disponible en esta tabla');

    if (!sinResultados) {
      const cantidadFilas = await filas.count();
      for (let i = 0; i < cantidadFilas; i++) {
        await expect(filas.nth(i)).toContainText('ASUNCION');
      }
    }
  });

  test('la columna Sucursal aparece en la grilla de resultados', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });

    await expect(
      page.locator('#grillita thead th', { hasText: 'Sucursal' })
    ).toBeVisible();
  });

  test('Imprimir seleccion sin fila seleccionada muestra aviso y no dispara el webservice', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });

    let seLlamoWebservice = false;
    await page.route('**/*PROC_GET_FORMATO_COMPROBANTE*', (route) => {
      seLlamoWebservice = true;
      route.continue();
    });

    await page.locator('#btnImprimirSeleccion').click();

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    await expect(page.locator('#bsmsg-alert .bsmsg-mensaje')).toContainText(
      'seleccion'
    );

    expect(seLlamoWebservice).toBe(false);
  });

  test('Ver movimiento original sin fila seleccionada muestra aviso', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });

    await page.locator('#btnVerMovimientoOriginal').click();

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    await expect(page.locator('#bsmsg-alert .bsmsg-mensaje')).toContainText(
      'seleccion'
    );
  });

  // Sustituye la verificacion manual con "Claude in Chrome" prevista en la
  // task 5.2 (no disponible en esta sesion) por un flujo E2E equivalente con
  // Playwright: reversion real de DESARROLLO (COD_MOVIMIENTO_FONDO 1075048443,
  // comprobante R-0001-00013845), cuyo movimiento original confirmado por SQL
  // es COD_MOVIMIENTO_FONDO 1075048441 (comprobante 0-0014-20211208). Ambos
  // botones muestran el reporte Stimulsoft (distinto COD_MOVIMIENTO_FONDO cada
  // uno) - "Ver movimiento original" ya no navega a ver_movimientos_fondos.
  test('flujo completo con una fila real: Imprimir seleccion y Ver movimiento original abren cada uno el reporte puntual correspondiente', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });

    await completarFechas(page, FECHA_DESDE_AMPLIA, FECHA_HASTA_AMPLIA);
    await seleccionarJKSelect(page, 'userAjax', 'GMIERS');
    await page.locator('#btnConsultar').click();

    // DataTables pagina de a 10 por defecto y el filtro por GMIERS trae 22
    // resultados — subir a 100 por pagina para que la fila buscada este
    // siempre visible sin depender del orden.
    await page
      .getByRole('combobox', { name: /Mostrar registros/i })
      .selectOption('100');

    const fila = filasGrilla(page).filter({ hasText: '00013845' });
    await expect(fila.first()).toBeVisible();

    // Selecciona la fila haciendo clic en la celda SEL (columna checkbox de
    // DataTables Select, clase "select-checkbox" en la primera columna).
    await fila.first().locator('td').first().click();

    const [popupReporte] = await Promise.all([
      page.waitForEvent('popup'),
      page.locator('#btnImprimirSeleccion').click(),
    ]);
    await popupReporte.waitForLoadState();

    expect(popupReporte.url()).toContain('/stimulsoft/previsualizar');
    expect(popupReporte.url()).toContain('COD_MOVIMIENTO_FONDO_ENTRADA=1075048443');
    await popupReporte.close();

    const [popupOriginal] = await Promise.all([
      page.waitForEvent('popup'),
      page.locator('#btnVerMovimientoOriginal').click(),
    ]);
    await popupOriginal.waitForLoadState();

    expect(popupOriginal.url()).toContain('/stimulsoft/previsualizar');
    expect(popupOriginal.url()).toContain('COD_MOVIMIENTO_FONDO_ENTRADA=1075048441');
    await popupOriginal.close();
  });

});
