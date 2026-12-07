const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '1115810223-actualizacionImporteSolicitudesPlanes';

// Caso de prueba real relevado con una query de solo lectura contra la base DESARROLLO (ver change
// fix-plan-masivo-reset-otros-beneficiarios): COD_CONFIGURACION 42963 / COD_CONTRATO_SS 10
// ("PARTICULAR", contrato activo, FECHA_BAJA null), con 10 beneficiarios, todos en el plan BASICO
// (COD_PLAN_SERVICIO_SOCIAL 23). Cambiamos 2 de ellos al plan CLASICA (18) - el bug original hacia
// que PROC_ACT_PLAN_MASIVO_SS solo dejara aplicado el plan nuevo al ultimo beneficiario procesado
// por el loop, el resto volvia a quedar con el plan anterior.
// Si estos datos ya no existen en la instancia al correr el spec, reemplazar por otro
// COD_CONTRATO_SS/COD_CONFIGURACION con >=2 beneficiarios y por los nombres de esos beneficiarios
// (ver query de ejemplo en la seccion "Corrección del stored procedure" del proposal del change).
const COD_CONTRATO_SS_TEST = '10';
const COD_CONFIGURACION_TEST = '42963';
const PLAN_ACTUAL = 'BASICO';
const PLAN_NUEVO = 'CLASICA';
const BENEFICIARIO_1 = 'AGUSTIN ALONZO M.';
const BENEFICIARIO_2 = 'ALONZO B LIZ GABRIELA';

// El pipeline de preparacion de tablas temporales (Actualizar con Filtros / Traer datos /
// Recalcular valores) ejecuta varios stored procedures reales en cadena contra la base - en la
// instancia DESARROLLO se observo que puede tardar mas de un minuto por paso.
test.setTimeout(300_000);

async function confirmarModal(page) {
  const modal = page.locator('#bsmsg-confirm');
  await expect(modal).toBeVisible({ timeout: 30_000 });
  await modal.getByRole('button', { name: 'Si', exact: true }).click();
}

async function esperarAlertaYCerrar(page, textoEsperado, timeout = 60_000) {
  const mensaje = page.locator('#bsmsg-alert .bsmsg-mensaje');
  await expect(mensaje).toContainText(textoEsperado, { timeout });
  await page.keyboard.press('Escape');
  await expect(page.locator('#bsmsg-alert')).toBeHidden();
}

test.beforeEach(async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
});

test('cambio de plan masivo aplica a todos los beneficiarios seleccionados y el recalculo de valores refleja el plan nuevo', async ({ page }) => {
  // COD_CONTRATO_SS es un campo oculto que la UI normalmente llena via el browser
  // BROWSER_LIST_CONTRATOS_SS_X_CODENTIDAD (BrowsersJKMT) - lo seteamos directo para no depender de
  // la busqueda del browser, igual que hace el evento BROWSER_CONTRATO_ONSELECTITEM.
  await page.evaluate((cod) => {
    document.getElementById('COD_CONTRATO_SS').value = cod;
  }, COD_CONTRATO_SS_TEST);
  await page.fill('#codConfigDesde', COD_CONFIGURACION_TEST);
  await page.fill('#codConfigHasta', COD_CONFIGURACION_TEST);

  await page.click('#btnActualizarConFiltros');
  await confirmarModal(page);

  // El flujo de preparacion (ACT_TABLA_TEMP_EXP_SERV_SOC -> PROC_LIMPIAR_TEMP_VAR_SERV_SOC ->
  // LLENAR_TABLA_TEMP_VAR_SS_JK3 -> ACT_TODAS_VAR_SS_CONFIG/PLAN/CLI -> PROC_ACT_DATOS_TEMP_VAR_CONFIG)
  // termina disparando un click automatico en "Traer datos" (ver FORM_SCRIPTS.js), que abre otro
  // confirm - hay que responderlo tambien antes de que la grilla se llene.
  await confirmarModal(page);
  // Change dm-traer-datos-indicador-carga: el overlay #spinner cubre la pantalla mientras corre
  // PROC_GET_VARIABLES_SERV_SOC y se oculta recien cuando la grilla termino de cargarse.
  await expect(page.locator('#spinner')).toBeVisible();
  await esperarAlertaYCerrar(page, 'Datos cargados en la grilla', 240_000);
  await expect(page.locator('#spinner')).toBeHidden();

  const fila1 = page.locator('#GRILLA_DATOS_PLANES tbody tr', { hasText: BENEFICIARIO_1 });
  const fila2 = page.locator('#GRILLA_DATOS_PLANES tbody tr', { hasText: BENEFICIARIO_2 });
  await expect(fila1).toHaveCount(1);
  await expect(fila2).toHaveCount(1);
  // Estado de partida: ambos beneficiarios en el plan actual (antes del cambio masivo).
  await expect(fila1).toContainText(PLAN_ACTUAL);
  await expect(fila2).toContainText(PLAN_ACTUAL);

  await fila1.locator('input[type=checkbox]').check();
  await fila2.locator('input[type=checkbox]').check();

  await page.selectOption('#selCambiarPlan', { label: PLAN_NUEVO });
  await page.click('#btnCambiarPlan');
  await esperarAlertaYCerrar(page, 'Cambio realizado con exito', 30_000);

  // El propio mensaje de exito indica que hay que volver a traer datos para ver el plan nuevo
  // reflejado en la grilla.
  await page.click('#btnTraerDatos');
  await confirmarModal(page);
  await esperarAlertaYCerrar(page, 'Datos cargados en la grilla', 240_000);

  // Este es el caso que reproduce el bug original: ambos beneficiarios deben quedar con el plan
  // nuevo, no solo el ultimo procesado por el loop del stored procedure PROC_ACT_PLAN_MASIVO_SS.
  await expect(fila1).toContainText(PLAN_NUEVO);
  await expect(fila2).toContainText(PLAN_NUEVO);

  // Change dm-perf-seleccionar-items-grilla-planes: seleccionarItems() marca de una sola vez las filas
  // con SELECCION = 1 (las dos tildadas antes del cambio de plan) - deben verse seleccionadas tras la carga.
  await expect(fila1).toHaveClass(/selected/);
  await expect(fila2).toHaveClass(/selected/);

  // Columna "NUEVO IMPORTE" (CAMPO=IMPORTE_NUEVO): 3ra columna visible de la grilla segun el orden
  // real relevado en el formulario (SEL, IMPORTE, NUEVO IMPORTE, NOMBRE PLAN, NUEVO PLAN, ...) - si
  // el layout de columnas cambia, ajustar el indice.
  const COL_IMPORTE_NUEVO = 2;
  const importeNuevoAntes1 = (await fila1.locator('td').nth(COL_IMPORTE_NUEVO).innerText()).trim();
  const importeNuevoAntes2 = (await fila2.locator('td').nth(COL_IMPORTE_NUEVO).innerText()).trim();

  // Recalcular valores: el importe nuevo debe recalcularse usando la expresion del plan nuevo para
  // AMBOS beneficiarios, no solo el ultimo procesado por el cambio de plan masivo.
  // Change dm-fix-contador-recalcular-valores-afiliados: registramos cada valor que toma #cantRegistros
  // durante el recalculo para validar que nunca supera #totalRegistros (antes quedaba fijo en el paso
  // de 500 porque recalcularValores() leia un #pasoCalculoPrecio inexistente).
  await page.evaluate(() => {
    window.__excesosContador = [];
    new MutationObserver(() => {
      const cant = Number($('#cantRegistros').text());
      const total = Number($('#totalRegistros').text());
      if (total > 0 && cant > total) window.__excesosContador.push(`${cant} de ${total}`);
    }).observe($('#cantRegistros')[0], { childList: true, characterData: true, subtree: true });
  });
  await page.click('#btnRecalcularValoresAfiliados');
  await esperarAlertaYCerrar(page, 'Calculos realizados con exito', 240_000);
  expect(await page.evaluate(() => window.__excesosContador)).toEqual([]);
  await expect(page.locator('#cantRegistros')).toHaveText(await page.locator('#totalRegistros').innerText());
  // btnRecalcularValoresAfiliados dispara su propio $("#btnTraerDatos").click() al terminar (ver
  // recalcularValores() en FORM_SCRIPTS.js), que vuelve a pedir confirmacion y a recargar la grilla.
  await confirmarModal(page);
  await esperarAlertaYCerrar(page, 'Datos cargados en la grilla', 240_000);

  const importeNuevoDespues1 = (await fila1.locator('td').nth(COL_IMPORTE_NUEVO).innerText()).trim();
  const importeNuevoDespues2 = (await fila2.locator('td').nth(COL_IMPORTE_NUEVO).innerText()).trim();

  // No comparamos contra un valor fijo (depende de la expresion del plan y variables del cliente en
  // el momento de la corrida, igual criterio que modificarcontratos.spec.js) - lo que valida el fix
  // es que el recalculo efectivamente corrio para ambos beneficiarios (el importe nuevo cambia
  // respecto del valor que tenian antes de recalcular), no solo para uno.
  expect(importeNuevoDespues1).not.toBe('');
  expect(importeNuevoDespues2).not.toBe('');
  expect(importeNuevoDespues1).not.toBe(importeNuevoAntes1);
  expect(importeNuevoDespues2).not.toBe(importeNuevoAntes2);
});

// Caso de prueba real relevado con una query de solo lectura contra la base DESARROLLO (change
// dm-analisis-actimpsolplanes-campos-faltantes): COD_CONFIGURACION 624522 (cliente FLEITA CRISTALDO
// ANGEL DAVID, NRO_DOCUMENTO 6610302), con un descuento vigente en DESCUENTOS_FIJOS_CUOTAS_PERIOD
// (TIPO_DESCUENTO "Porcentaje", DESCUENTO 20, rango de vigencia que cubre CURRENT_DATE) y sin
// ninguna fila en CONFIG_CUOTA_PER_RENOVA (no tuvo renovaciones ejecutadas) - un solo registro real
// cubre las dos condiciones que pide tasks.md 4.1/4.2 (contrato con descuento configurado, y
// contrato sin renovación previa registrada).
// Si este dato ya no existe en la instancia al correr el spec, reemplazar por otro
// COD_CONFIGURACION con un descuento vigente en DESCUENTOS_FIJOS_CUOTAS_PERIOD (ver query de
// ejemplo en la sección "Impact" del proposal del change).
const COD_CONFIGURACION_ANALISIS_TEST = '624522';

// Índices de columna (0-based) dentro de <td> de una fila de GRILLA_ANALISIS, según el orden real
// relevado en form.json al momento de este change (columna 0 = checkbox de selección) - si el
// layout de columnas de esta grilla cambia, ajustar los índices.
const COL_ANALISIS = {
  PORC_VARIACION_GRAL: 21,
  IMPORTE_CON_DESC: 22,
  IMPORTE_NUEVO_DESC: 23,
  IMPORTE_DESCUENTO: 24,
  IMPORTE_DESCUENTO_NUEVO: 25,
  FECHA_RENOVACION: 26,
  FECHA_PROXIMA_RENOVACION: 27,
  FECHA_ULTIMA_RENOVACION: 28,
};

test('el modal de Análisis muestra la variación neta de descuento y las fechas de renovación de un contrato con descuento configurado', async ({ page }) => {
  await page.fill('#codConfigDesde', COD_CONFIGURACION_ANALISIS_TEST);
  await page.fill('#codConfigHasta', COD_CONFIGURACION_ANALISIS_TEST);

  await page.click('#btnAnalisis');

  const modal = page.locator('#modalAnalisis');
  await expect(modal).toBeVisible({ timeout: 30_000 });

  const fila = page.locator('#GRILLA_ANALISIS tbody tr', { hasText: COD_CONFIGURACION_ANALISIS_TEST });
  await expect(fila).toHaveCount(1, { timeout: 60_000 });

  // Contrato con descuento configurado (Requirement: "La grilla de análisis muestra la variación e
  // importes netos de descuento"): las 5 columnas de variación/importes netos de descuento no deben
  // quedar vacías. No comparamos contra un valor fijo (depende de variables del cliente en el
  // momento de la corrida, igual criterio que el test de arriba) - lo que valida el caso es que el
  // webservice efectivamente devuelve y la grilla efectivamente muestra estos campos.
  await expect(fila.locator('td').nth(COL_ANALISIS.PORC_VARIACION_GRAL)).not.toHaveText('');
  await expect(fila.locator('td').nth(COL_ANALISIS.IMPORTE_CON_DESC)).not.toHaveText('');
  await expect(fila.locator('td').nth(COL_ANALISIS.IMPORTE_NUEVO_DESC)).not.toHaveText('');
  await expect(fila.locator('td').nth(COL_ANALISIS.IMPORTE_DESCUENTO)).not.toHaveText('');
  await expect(fila.locator('td').nth(COL_ANALISIS.IMPORTE_DESCUENTO_NUEVO)).not.toHaveText('');

  // Contrato sin renovación previa registrada (Requirement: "La grilla de análisis muestra las
  // fechas de renovación del contrato"): FECHA_RENOVACION debe mostrarse vacía, sin que el
  // formateo de fecha del evento BTNANALISIS_CLICK rompa el llenado de la grilla.
  await expect(fila.locator('td').nth(COL_ANALISIS.FECHA_RENOVACION)).toHaveText('');

  // FECHA_PROXIMA_RENOVACION y FECHA_ULTIMA_RENOVACION sí tienen valor para este contrato (columnas
  // FECHA_PROXIMA_RENOVACION/FECHA_ULTIMA_RENOVACION de CONFIG_CUOTAS_PERIODICAS) - confirmamos que
  // se muestran formateadas DD/MM/YYYY y no como fecha ISO cruda ni vacías.
  const fechaProximaRenovacion = (await fila.locator('td').nth(COL_ANALISIS.FECHA_PROXIMA_RENOVACION).innerText()).trim();
  const fechaUltimaRenovacion = (await fila.locator('td').nth(COL_ANALISIS.FECHA_ULTIMA_RENOVACION).innerText()).trim();
  expect(fechaProximaRenovacion).toMatch(/^\d{2}\/\d{2}\/\d{4}$/);
  expect(fechaUltimaRenovacion).toMatch(/^\d{2}\/\d{2}\/\d{4}$/);
});

// Change dm-importar-csv-config-actualizacion-importes-planes: modal de importación de un CSV de
// números de configuración (botón btnImportarCsvConfig, junto a btnActualizarConFiltros/
// btnTraerDatos). Estos 3 casos cubren solo la previsualización 100% client-side (lectura del
// archivo, parseo, habilitación/deshabilitación del botón de confirmación) - la persistencia real
// contra PROC_LLENAR_TABLA_TEMP_FILTRO y su efecto en LLENAR_TABLA_TEMP_VAR_SS_JK3 (tasks.md
// 5.1-5.5) se cubre con Claude in Chrome/verificación manual, no acá, para no depender de estado
// de base en un test automatizado.
function csvFile(contenido) {
  return { name: 'configs.csv', mimeType: 'text/csv', buffer: Buffer.from(contenido, 'utf-8') };
}

// El DataGrid (basado en DataTables) inyecta una fila propia con clase "dataTables_empty" cuando no
// hay datos ("No data available in table") - hay que excluirla para contar filas reales.
function filasReales(page, idGrilla) {
  return page.locator(`#${idGrilla} tbody tr`).filter({ hasNot: page.locator('td.dataTables_empty') });
}

test('el modal de importación de CSV abre vacío y con el botón de confirmación deshabilitado', async ({ page }) => {
  await page.click('#btnImportarCsvConfig');

  const modal = page.locator('#modalImportarCsvConfig');
  await expect(modal).toBeVisible({ timeout: 30_000 });
  await expect(filasReales(page, 'GRILLA_PREVIEW_CSV_CONFIG')).toHaveCount(0);
  await expect(page.locator('#btnConfirmarCsvConfig')).toBeDisabled();
});

test('importar un CSV válido previsualiza cada número de configuración y habilita la confirmación', async ({ page }) => {
  await page.click('#btnImportarCsvConfig');
  await expect(page.locator('#modalImportarCsvConfig')).toBeVisible({ timeout: 30_000 });

  // Línea vacía al final incluida a propósito - debe descartarse sin generar una fila extra.
  await page.setInputFiles('#inputCsvConfig', csvFile('111\n222\n333\n'));

  const filas = filasReales(page, 'GRILLA_PREVIEW_CSV_CONFIG');
  await expect(filas).toHaveCount(3);
  await expect(filas.nth(0)).toContainText('111');
  await expect(filas.nth(1)).toContainText('222');
  await expect(filas.nth(2)).toContainText('333');
  await expect(page.locator('#btnConfirmarCsvConfig')).toBeEnabled();
});

test('importar un CSV sin líneas válidas avisa y mantiene la confirmación deshabilitada', async ({ page }) => {
  await page.click('#btnImportarCsvConfig');
  await expect(page.locator('#modalImportarCsvConfig')).toBeVisible({ timeout: 30_000 });

  await page.setInputFiles('#inputCsvConfig', csvFile('\n   \n\n'));

  await esperarAlertaYCerrar(page, /no se encontraron/i, 30_000);
  await expect(filasReales(page, 'GRILLA_PREVIEW_CSV_CONFIG')).toHaveCount(0);
  await expect(page.locator('#btnConfirmarCsvConfig')).toBeDisabled();
});

// Change dm-importar-csv-config-actualizacion-importes-planes (ajuste posterior): reabrir el modal
// deja de resetear el estado - solo btnLimpiarCsvConfig lo hace.
test('reabrir el modal de importación conserva la previsualización anterior', async ({ page }) => {
  await page.click('#btnImportarCsvConfig');
  await expect(page.locator('#modalImportarCsvConfig')).toBeVisible({ timeout: 30_000 });
  await page.setInputFiles('#inputCsvConfig', csvFile('111\n222\n'));
  await expect(filasReales(page, 'GRILLA_PREVIEW_CSV_CONFIG')).toHaveCount(2);

  // Cerrar el modal con el botón de cierre (no con btnLimpiarCsvConfig) y volver a abrirlo.
  await page.locator('#modalImportarCsvConfig .close').click();
  await expect(page.locator('#modalImportarCsvConfig')).toBeHidden();
  await page.click('#btnImportarCsvConfig');
  await expect(page.locator('#modalImportarCsvConfig')).toBeVisible({ timeout: 30_000 });

  const filas = filasReales(page, 'GRILLA_PREVIEW_CSV_CONFIG');
  await expect(filas).toHaveCount(2);
  await expect(filas.nth(0)).toContainText('111');
  await expect(filas.nth(1)).toContainText('222');
  await expect(page.locator('#btnConfirmarCsvConfig')).toBeEnabled();
});

test('btnLimpiarCsvConfig vacía la grilla y deshabilita la confirmación', async ({ page }) => {
  await page.click('#btnImportarCsvConfig');
  await expect(page.locator('#modalImportarCsvConfig')).toBeVisible({ timeout: 30_000 });
  await page.setInputFiles('#inputCsvConfig', csvFile('111\n222\n'));
  await expect(filasReales(page, 'GRILLA_PREVIEW_CSV_CONFIG')).toHaveCount(2);
  await expect(page.locator('#btnConfirmarCsvConfig')).toBeEnabled();

  await page.click('#btnLimpiarCsvConfig');

  await expect(filasReales(page, 'GRILLA_PREVIEW_CSV_CONFIG')).toHaveCount(0);
  await expect(page.locator('#btnConfirmarCsvConfig')).toBeDisabled();
  await expect(page.locator('#inputCsvConfig')).toHaveValue('');
});

// Change dm-traer-datos-indicador-carga: si PROC_GET_VARIABLES_SERV_SOC falla, btnTraerDatos tiene que
// ocultar el overlay, avisar con BSAlert y dejar el formulario listo para reintentar sin recargar.
// La falla se simula con page.route (codError != 0 hace que WebserviceJKMT invoque el callback de
// error) y la precondicion "tabla preparada" se setea directo en #estadoProceso, para no depender
// del pipeline real de preparacion, que tarda varios minutos.
test('si falla PROC_GET_VARIABLES_SERV_SOC, btnTraerDatos oculta el overlay, avisa el error y permite reintentar', async ({ page }) => {
  let llamadas = 0;
  let liberarRespuesta;
  const respuestaLiberada = new Promise((resolve) => { liberarRespuesta = resolve; });
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (postData && postData.includes('_nombreMetodo_=PROC_GET_VARIABLES_SERV_SOC')) {
      llamadas++;
      // Retenemos la respuesta para poder verificar el estado "consulta en curso".
      await respuestaLiberada;
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [] }, codError: 1, error: 'Error simulado de prueba', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });

  await page.evaluate(() => {
    $('#estadoProceso').html('<h3 class="text-center">Preparado para traer datos...</h3>');
  });

  await page.click('#btnTraerDatos');
  await confirmarModal(page);

  // Consulta en curso: overlay visible, texto corregido y el boton no recibe un segundo click.
  await expect(page.locator('#spinner')).toBeVisible();
  await expect(page.locator('#estadoProceso h3')).toHaveText('Trayendo datos...');
  await expect(page.click('#btnTraerDatos', { timeout: 2_000 })).rejects.toThrow();

  liberarRespuesta();
  await esperarAlertaYCerrar(page, 'Error simulado de prueba', 30_000);
  await expect(page.locator('#spinner')).toBeHidden();
  await expect(page.locator('#estadoProceso h3')).toHaveText('Preparado para traer datos...');
  expect(llamadas).toBe(1);

  // Reintento sin recargar: el boton vuelve a pedir confirmacion.
  await page.click('#btnTraerDatos');
  await expect(page.locator('#bsmsg-confirm')).toBeVisible({ timeout: 30_000 });
});

// Change dm-ticket-75636-validar-fechas-renovacion: antes de grabar con renovación, btnGrabarRenovacion
// consulta PROC_LIST_CONFIG_RENOV_INCOMP. Si devuelve configuraciones con datos de renovación incompletos,
// las lista en modalRenovIncompletas y no llama a PROC_GRABAR_ACTPREMAS_SS; si no devuelve filas, graba
// como antes. Las dos respuestas se simulan con page.route (también la de PROC_GRABAR_ACTPREMAS_SS, para no
// renovar datos reales de la base).
function respuestaWs(filas) {
  return { status: 200, contentType: 'application/json', body: JSON.stringify({ resultado: { Table: filas }, codError: 0, error: '', tipo: 'dataset' }) };
}

async function simularRenovacion(page, filasValidacion) {
  const llamadas = { validacion: 0, grabar: 0 };
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';
    if (postData.includes('_nombreMetodo_=PROC_LIST_CONFIG_RENOV_INCOMP')) {
      llamadas.validacion++;
      await route.fulfill(respuestaWs(filasValidacion));
      return;
    }
    if (postData.includes('_nombreMetodo_=PROC_GRABAR_ACTPREMAS_SS')) {
      llamadas.grabar++;
      await route.fulfill(respuestaWs([{ RESULTADO: 1, MENSAJE: null }]));
      return;
    }
    await route.continue();
  });
  return llamadas;
}

async function clickGrabarRenovacion(page) {
  await page.fill('#codConfigDesde', '1');
  await page.fill('#codConfigHasta', '999999999');
  // El botón está en una solapa que puede no estar activa: se dispara el click por jQuery.
  await page.evaluate(() => { $('#btnGrabarRenovacion').click(); });
}

test('con configuraciones de renovación incompletas, Grabar renovación las lista y no graba', async ({ page }) => {
  const llamadas = await simularRenovacion(page, [{
    COD_CONFIGURACION: 471917, COD_CONTRATO_SS: 25674, COD_CLIENTE: 5163563, NOMBRE_CLIENTE: 'CLIENTE DE PRUEBA',
    FECHA_ULTIMA_RENOVACION: null, FECHA_PROXIMA_RENOVACION: '2027-01-31T00:00:00', PERIODO_RENOVACION: 1,
    TIEMPO_PERIODO_CUOTA_RENOV: 'Año', MOTIVO: 'Sin fecha de última renovación', RESULTADO: 1, MENSAJE_ERROR: null,
  }]);

  await clickGrabarRenovacion(page);

  await expect(page.locator('#modalRenovIncompletas')).toBeVisible({ timeout: 30_000 });
  const filas = filasReales(page, 'GRILLA_RENOV_INCOMPLETAS');
  await expect(filas).toHaveCount(1);
  await expect(filas.nth(0)).toContainText('Sin fecha de última renovación');
  await expect(filas.nth(0)).toContainText('31/01/2027');
  await expect(filas.nth(0)).not.toContainText('Invalid date');
  expect(llamadas.validacion).toBe(1);
  expect(llamadas.grabar).toBe(0);
});

test('sin configuraciones de renovación incompletas, Grabar renovación graba como antes', async ({ page }) => {
  const llamadas = await simularRenovacion(page, []);

  await clickGrabarRenovacion(page);

  await esperarAlertaYCerrar(page, 'Datos guardados correctamente.', 30_000);
  await expect(page.locator('#modalRenovIncompletas')).toBeHidden();
  expect(llamadas.validacion).toBe(1);
  expect(llamadas.grabar).toBe(1);
});
