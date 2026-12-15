const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-notificaciones-titulo-breadcrumb-filtros (ver openspec/changes/
// ba-notificaciones-titulo-breadcrumb-filtros). Cubre las capabilities notificaciones/
// encabezado-estandar-y-recarga-en-vivo y notificaciones/panel-filtros sobre
// 170771189-notificaciones: título + breadcrumb estándar, inicializado de campanita, recarga
// automática de GRID_NOTIFICACIONES ante cualquier notificación nueva (respetando filtros
// vigentes), botón de filtros con contador, panel flotante (checks de tipo nativos del sistema,
// ticket, rango de fechas) y "Limpiar".
const INSTANCIA = 'CREAR';
const FORMULARIO = '170771189-notificaciones';

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

function mockearWebservice(page, nombreMetodo, respuesta) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, nombreMetodo)) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify(typeof respuesta === 'function' ? respuesta(postData) : respuesta),
      });
      return;
    }
    await route.fallback();
  });
}

function datasetOk(table) {
  return { resultado: { Table: table }, codError: 0, error: '', tipo: 'dataset' };
}

function filaNotif(overrides) {
  return Object.assign({
    COD_NOTIF_MENSAJE_TICKET: 1,
    COD_RECLAMO: 456,
    TITULO_TICKET: 'Falla en impresora',
    COD_MENSAJE_CLIENTE: 555,
    NOMBRE_REMITENTE: 'Juan Perez',
    COLOR_REMITENTE: '#7E57C2',
    TIPO_NOTIF: 1,
    DESCRIPCION_TIPO_NOTIF: 'Mensaje nuevo',
    ESTADO_NUEVO: null,
    FECHA_HORA: '2026-11-26T10:00:00',
    VISTA: 0,
    RESULTADO: 1,
    MENSAJE_ERROR: null,
  }, overrides);
}

// IMPORTANTE: debe registrarse DESPUÉS de mockearWebservice para el mismo método -- Playwright
// invoca los handlers de page.route() en orden inverso al de registro (el último registrado corre
// primero), y esta función usa route.fallback() (no route.continue()) para seguir pasando el
// control al handler anterior en la cadena (el mock, que es quien finalmente hace fulfill()).
function capturarLlamadas(page, nombreMetodo) {
  const llamadas = [];
  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';
    if (request.method() === 'POST' && bodyIncluyeMetodo(postData, nombreMetodo)) {
      llamadas.push(new URLSearchParams(postData));
    }
    await route.fallback();
  });
  return llamadas;
}

async function abrirNotificaciones(page, filas) {
  await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', datasetOk(filas));
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

test.describe('abm/notificaciones -- encabezado estándar y recarga en vivo', () => {
  test('título y breadcrumb visibles al cargar', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);

    await expect(page.locator('[data-nombre_control*="TITULO_NOTIFICACIONES"]')).toContainText('Notificaciones');
    // Hay dos <nav>: la navbar superior del portal y el breadcrumb propio del formulario -- se
    // acota por clase para no chocar con getByRole('navigation') en modo estricto.
    await expect(page.locator('nav.d-flex.align-items-center.mt-3')).toContainText('Inicio');
    await expect(page.locator('nav.d-flex.align-items-center.mt-3')).toContainText('Notificaciones');
  });

  test('inicializa la campanita (conexión en vivo) al cargar', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);

    const inicializada = await page.evaluate(() => window.__campanaNotificacionesInicializada === true);
    expect(inicializada).toBe(true);
  });

  test('llega una notificación nueva sin filtros activos: la grilla se recarga sola', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456 })]);
    await expect(page.locator('#GRID_NOTIFICACIONES tbody tr')).toHaveCount(1);

    await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', datasetOk([
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 999, TIPO_NOTIF: 1 }),
    ]));
    await page.evaluate(() => window.alRecibirNotificacionPropia());

    await expect(page.locator('#GRID_NOTIFICACIONES tbody tr')).toHaveCount(2);
  });

  test('llega una notificación nueva con filtro de tipo activo: se recarga manteniendo el filtro', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, TIPO_NOTIF: 2, DESCRIPCION_TIPO_NOTIF: 'Cambio de estado', ESTADO_NUEVO: 'Resuelto' })]);
    const llamadas = capturarLlamadas(page, 'PROC_LIST_NOTIF_MSJ_TICKET');

    // Aplica el filtro de tipo "Cambio de estado" (CHK_TIPO_NOTIF_2).
    await page.locator('#BTN_FILTROS').click();
    await page.locator('#CHK_TIPO_NOTIF_2').check();
    await page.locator('#BTN_BUSCAR_FILTROS_NOTIF').click();
    await page.waitForTimeout(200);

    await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', datasetOk([
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, TIPO_NOTIF: 2, DESCRIPCION_TIPO_NOTIF: 'Cambio de estado', ESTADO_NUEVO: 'Resuelto' }),
    ]));
    await page.evaluate(() => window.alRecibirNotificacionPropia());
    await page.waitForTimeout(200);

    const ultimaLlamada = llamadas[llamadas.length - 1];
    expect(ultimaLlamada.get('P_TIPOS_NOTIF')).toBe('2');
  });
});

test.describe('abm/notificaciones -- panel de filtros', () => {
  test('sin filtros aplicados, el botón de filtros no muestra contador', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);

    await expect(page.locator('#BTN_FILTROS .contador-filtros-notif')).toBeHidden();
  });

  // Change: ba-checks-tipos-notificacion-faltantes. El panel pasa a tener un check por cada uno de
  // los 6 COD_TIPO_NOTIF vigentes (antes solo había 4).
  test('el panel de filtros muestra 6 checks de tipo', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);

    await page.locator('#BTN_FILTROS').click();
    for (let tipo = 1; tipo <= 6; tipo++) {
      await expect(page.locator(`#CHK_TIPO_NOTIF_${tipo}`)).toBeVisible();
    }
  });

  test('filtrar solo por CHK_TIPO_NOTIF_5 invoca el webservice con P_TIPOS_NOTIF="5"', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);
    const llamadas = capturarLlamadas(page, 'PROC_LIST_NOTIF_MSJ_TICKET');

    await page.locator('#BTN_FILTROS').click();
    await page.locator('#CHK_TIPO_NOTIF_5').check();
    await page.locator('#BTN_BUSCAR_FILTROS_NOTIF').click();
    await page.waitForTimeout(200);

    const ultimaLlamada = llamadas[llamadas.length - 1];
    expect(ultimaLlamada.get('P_TIPOS_NOTIF')).toBe('5');
  });

  test('filtrar solo por CHK_TIPO_NOTIF_6 invoca el webservice con P_TIPOS_NOTIF="6"', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);
    const llamadas = capturarLlamadas(page, 'PROC_LIST_NOTIF_MSJ_TICKET');

    await page.locator('#BTN_FILTROS').click();
    await page.locator('#CHK_TIPO_NOTIF_6').check();
    await page.locator('#BTN_BUSCAR_FILTROS_NOTIF').click();
    await page.waitForTimeout(200);

    const ultimaLlamada = llamadas[llamadas.length - 1];
    expect(ultimaLlamada.get('P_TIPOS_NOTIF')).toBe('6');
  });

  test('combinar CHK_TIPO_NOTIF_1, 5 y 6 invoca el webservice con la unión de los tres tipos', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);
    const llamadas = capturarLlamadas(page, 'PROC_LIST_NOTIF_MSJ_TICKET');

    await page.locator('#BTN_FILTROS').click();
    await page.locator('#CHK_TIPO_NOTIF_1').check();
    await page.locator('#CHK_TIPO_NOTIF_5').check();
    await page.locator('#CHK_TIPO_NOTIF_6').check();
    await page.locator('#BTN_BUSCAR_FILTROS_NOTIF').click();
    await page.waitForTimeout(200);

    const ultimaLlamada = llamadas[llamadas.length - 1];
    expect(ultimaLlamada.get('P_TIPOS_NOTIF')).toBe('1;5;6');
  });

  test('aplicar un filtro de tipo y un filtro de ticket: el contador muestra 2', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);
    await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', datasetOk([filaNotif({ COD_RECLAMO: 456 })]));

    await page.locator('#BTN_FILTROS').click();
    await page.locator('#CHK_TIPO_NOTIF_1').check();
    await page.locator('#INPUT_COD_RECLAMO_FILTRO_NOTIF').fill('456');
    await page.locator('#BTN_BUSCAR_FILTROS_NOTIF').click();

    await expect(page.locator('#BTN_FILTROS .contador-filtros-notif')).toHaveText('2');
  });

  test('aplicar filtro de ticket puntual invoca el webservice con P_COD_RECLAMO', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({ COD_RECLAMO: 456 })]);
    const llamadas = capturarLlamadas(page, 'PROC_LIST_NOTIF_MSJ_TICKET');

    await page.locator('#BTN_FILTROS').click();
    await page.locator('#INPUT_COD_RECLAMO_FILTRO_NOTIF').fill('456');
    await page.locator('#BTN_BUSCAR_FILTROS_NOTIF').click();
    await page.waitForTimeout(200);

    const ultimaLlamada = llamadas[llamadas.length - 1];
    expect(ultimaLlamada.get('P_COD_RECLAMO')).toBe('456');
    await expect(page.locator('#PANEL_FILTROS_NOTIF-COLLAPSE')).toBeHidden();
  });

  test('rango de fechas de un solo día: el filtro aplicado cubre todo ese día', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);
    const llamadas = capturarLlamadas(page, 'PROC_LIST_NOTIF_MSJ_TICKET');

    await page.locator('#BTN_FILTROS').click();
    await page.locator('#FECHA_DESDE_FILTRO_NOTIF').evaluate((el) => { el.value = '26/11/2026'; });
    await page.locator('#FECHA_HASTA_FILTRO_NOTIF').evaluate((el) => { el.value = '26/11/2026'; });
    await page.locator('#BTN_BUSCAR_FILTROS_NOTIF').click();
    await page.waitForTimeout(200);

    const ultimaLlamada = llamadas[llamadas.length - 1];
    expect(ultimaLlamada.get('P_FECHA_DESDE')).toBe('2026-11-26');
    expect(ultimaLlamada.get('P_FECHA_HASTA')).toBe('2026-11-26');
  });

  test('"Limpiar" resetea todos los filtros, vuelve al historial completo y el contador queda en 0', async ({ page }) => {
    // Mock fijo con 2 filas durante todo el test -- lo que se verifica es que "Limpiar" vuelve a
    // traer el historial completo (2 filas) y manda los sentinels de "sin filtro", no que el
    // contenido cambie entre llamadas.
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 999 }),
    ]);
    const llamadas = capturarLlamadas(page, 'PROC_LIST_NOTIF_MSJ_TICKET');

    await page.locator('#BTN_FILTROS').click();
    await page.locator('#CHK_TIPO_NOTIF_1').check();
    await page.locator('#INPUT_COD_RECLAMO_FILTRO_NOTIF').fill('456');
    await page.locator('#BTN_BUSCAR_FILTROS_NOTIF').click();
    await expect(page.locator('#BTN_FILTROS .contador-filtros-notif')).toHaveText('2');

    await page.locator('#BTN_FILTROS').click();
    await page.locator('#BTN_LIMPIAR_FILTROS_NOTIF').click();
    await page.waitForTimeout(200);

    await expect(page.locator('#BTN_FILTROS .contador-filtros-notif')).toBeHidden();
    await expect(page.locator('#GRID_NOTIFICACIONES tbody tr')).toHaveCount(2);
    const ultimaLlamada = llamadas[llamadas.length - 1];
    expect(ultimaLlamada.get('P_TIPOS_NOTIF')).toBe('');
    expect(ultimaLlamada.get('P_COD_RECLAMO')).toBe('0');
  });

  // Change: ba-checks-tipos-notificacion-faltantes.
  test('"Limpiar" destilda los 6 checks de tipo (incluyendo los nuevos 5 y 6) y resetea el contador a 0', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);
    const llamadas = capturarLlamadas(page, 'PROC_LIST_NOTIF_MSJ_TICKET');

    await page.locator('#BTN_FILTROS').click();
    await page.locator('#CHK_TIPO_NOTIF_5').check();
    await page.locator('#CHK_TIPO_NOTIF_6').check();
    await page.locator('#BTN_BUSCAR_FILTROS_NOTIF').click();
    await expect(page.locator('#BTN_FILTROS .contador-filtros-notif')).toHaveText('1');

    await page.locator('#BTN_FILTROS').click();
    await page.locator('#BTN_LIMPIAR_FILTROS_NOTIF').click();
    await page.waitForTimeout(200);

    await expect(page.locator('#BTN_FILTROS .contador-filtros-notif')).toBeHidden();
    for (let tipo = 1; tipo <= 6; tipo++) {
      await expect(page.locator(`#CHK_TIPO_NOTIF_${tipo}`)).not.toBeChecked();
    }
    const ultimaLlamada = llamadas[llamadas.length - 1];
    expect(ultimaLlamada.get('P_TIPOS_NOTIF')).toBe('');
  });
});

// ba-fix-overflow-filtros-notificaciones: el calendario (widget de Eonasdan bootstrap-datetimepicker)
// de FECHA_DESDE_FILTRO_NOTIF/FECHA_HASTA_FILTRO_NOTIF se insertaba por defecto como sibling del
// input dentro de #PANEL_FILTROS_NOTIF-COLLAPSE y quedaba recortado por el overflow-y:auto de
// .filtros-popover. El fix lo desacopla a <body> en cada apertura (ver design.md y nota de bug en
// tasks.md 2.1 -- el plugin reinserta el widget en su contenedor original en CADA apertura, por eso
// se verifica también tras cerrar y volver a abrir el panel, no solo la primera vez).
test.describe('abm/notificaciones -- calendario de filtros sin recorte', () => {
  async function abrirCalendarioYObtenerWidget(page, idInput) {
    await page.locator(`#${idInput}`).click();
    const widget = page.locator('.bootstrap-datetimepicker-widget');
    await expect(widget).toBeVisible();
    return widget;
  }

  async function esquivaRecorteDelPanel(widget) {
    return widget.evaluate((el) => ({
      padreEsBody: el.parentElement && el.parentElement.tagName === 'BODY',
      dentroDelPanel: !!el.closest('#PANEL_FILTROS_NOTIF-COLLAPSE'),
    }));
  }

  test('calendario de FECHA_DESDE_FILTRO_NOTIF se desacopla del panel y no queda recortado', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);
    await page.locator('#BTN_FILTROS').click();

    const widget = await abrirCalendarioYObtenerWidget(page, 'FECHA_DESDE_FILTRO_NOTIF');
    const estado = await esquivaRecorteDelPanel(widget);
    expect(estado.padreEsBody).toBe(true);
    expect(estado.dentroDelPanel).toBe(false);
  });

  test('calendario de FECHA_HASTA_FILTRO_NOTIF se desacopla del panel y no queda recortado', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);
    await page.locator('#BTN_FILTROS').click();

    const widget = await abrirCalendarioYObtenerWidget(page, 'FECHA_HASTA_FILTRO_NOTIF');
    const estado = await esquivaRecorteDelPanel(widget);
    expect(estado.padreEsBody).toBe(true);
    expect(estado.dentroDelPanel).toBe(false);
  });

  test('regresión: cerrar y volver a abrir el panel, el calendario sigue sin recortarse', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({})]);

    // Primera apertura.
    await page.locator('#BTN_FILTROS').click();
    const primerWidget = await abrirCalendarioYObtenerWidget(page, 'FECHA_DESDE_FILTRO_NOTIF');
    expect((await esquivaRecorteDelPanel(primerWidget)).dentroDelPanel).toBe(false);

    // Cierra el panel (sin aplicar) y lo vuelve a abrir -- el plugin reinserta el widget en su
    // contenedor original en cada apertura; este es el escenario puntual que falló antes del fix.
    await page.locator('#BTN_FILTROS').click();
    await expect(page.locator('#PANEL_FILTROS_NOTIF-COLLAPSE')).toBeHidden();

    await page.locator('#BTN_FILTROS').click();
    const segundoWidget = await abrirCalendarioYObtenerWidget(page, 'FECHA_DESDE_FILTRO_NOTIF');
    const estado = await esquivaRecorteDelPanel(segundoWidget);
    expect(estado.padreEsBody).toBe(true);
    expect(estado.dentroDelPanel).toBe(false);
  });
});
