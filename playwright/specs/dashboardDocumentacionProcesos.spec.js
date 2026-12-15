const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-stats-prioridad-tickets-dashboard (tarea JKmate #6734). Cubre el formulario
// 170771186-dashboardDocumentacionProcesos. Los tests anteriores de este spec (de los changes
// ba-dashboard-documentacion-procesos / ba-dashboard-doc-procesos-grilla-mock-sin-carrusel) se
// borraron a pedido explícito del desarrollador: testeaban data 100% mock/ficticia en un formulario
// que todavía no tiene nada estable para testear, y quedaban inútiles apenas el mock se reemplaza
// por datos reales.

const INSTANCIA = 'CREAR';
const FORMULARIO = '170771186-dashboardDocumentacionProcesos';

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

// ba-spinner-carga-dashboard-documentacion-procesos/overlay-carga-componentes: mismo mecanismo de
// delay artificial que dashboardTicketsCliente.spec.js/dashboardTicketsInterno.spec.js --
// fallback() (no continue()) para que varios mockearWebserviceConDelay apilados en el mismo test se
// encadenen correctamente en vez de que el segundo registrado se salte al primero.
function mockearWebserviceConDelay(page, nombreMetodo, table, delayMs) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, nombreMetodo)) {
      await new Promise((resolve) => setTimeout(resolve, delayMs));
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: table }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.fallback();
  });
}

async function abrirDashboard(page, erroresConsola, llamadasWebservice) {
  page.on('console', (msg) => {
    if (msg.type() === 'error') {
      erroresConsola.push(msg.text());
    }
  });
  if (llamadasWebservice) {
    page.on('request', (req) => {
      const postData = req.postData();
      if (req.url().includes('/webservice/wsmetodo') && postData) {
        llamadasWebservice.push(postData);
      }
    });
  }
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

// dashboardDocumentacionProcesos/mock-vista-prioridad-tickets, change ba-stats-prioridad-tickets-dashboard
// (tarea JKmate #6734): los 4 valores dejan de ser el mock hardcodeado (128/11/156/7) y pasan a venir
// de PROC_GET_STATS_PRIORIDAD_DASHD vía WebserviceJKMT.Ejecutar() en FORM_onLoad.
test('los 4 stat cards de "Prioridad por tickets" muestran valores reales (no el mock 128/11/156/7)', async ({ page }) => {
  const erroresConsola = [];
  const llamadasWebservice = [];
  await abrirDashboard(page, erroresConsola, llamadasWebservice);

  const valorTickets = page.locator('#STAT_TICKETS_PERIODO_VALOR');
  const valorProcesosSinGuia = page.locator('#STAT_PROCESOS_SIN_GUIA_VALOR');
  const valorConsultasEvitables = page.locator('#STAT_CONSULTAS_EVITABLES_VALOR');
  const valorGuiasPublicadas = page.locator('#STAT_GUIAS_PUBLICADAS_VALOR');

  await expect(valorTickets).toHaveText(/^\d+$/);
  await expect(valorProcesosSinGuia).toHaveText(/^\d+$/);
  await expect(valorConsultasEvitables).toHaveText(/^\d+$/);
  await expect(valorGuiasPublicadas).toHaveText(/^\d+$/);

  const mockValoresViejos = ['128', '11', '156', '7'];
  const valoresActuales = await Promise.all([
    valorTickets.textContent(),
    valorProcesosSinGuia.textContent(),
    valorConsultasEvitables.textContent(),
    valorGuiasPublicadas.textContent(),
  ]);
  expect(valoresActuales).not.toEqual(mockValoresViejos);

  const llamadasAStatsDashd = llamadasWebservice.filter((postData) => bodyIncluyeMetodo(postData, 'PROC_GET_STATS_PRIORIDAD_DASHD'));
  expect(llamadasAStatsDashd.length).toBeGreaterThan(0);
});

// dashboardDocumentacionProcesos/panel-motivo-tickets-datos-reales, change ba-panel-motivo-tickets-real
// (tarea JKmate #6745): el panel "Motivo de los tickets" deja de mostrar la barra/leyenda de 4
// segmentos hardcodeada y pasa a mostrar la distribucion real de RECLAMOS por COD_TIPO_TICKET, vía
// PROC_GET_MOTIVO_TICKETS_DASHD, con un selector de periodo propio (Esta semana / Este mes / Todos).
test('el selector de "Motivo de los tickets" muestra las 3 opciones de periodo como botones', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  const botones = await page.locator('#selector-periodo-motivo-tickets button').allTextContents();
  expect(botones.map((o) => o.trim())).toEqual(['Esta semana', 'Este mes', 'Todos']);
  await expect(page.locator('#selector-periodo-motivo-tickets button[data-periodo="SEMANA"]')).toHaveClass(/\bactive\b/);
});

test('cambiar el periodo de "Motivo de los tickets" dispara una nueva llamada al webservice y repinta el panel', async ({ page }) => {
  const erroresConsola = [];
  const llamadasWebservice = [];
  await abrirDashboard(page, erroresConsola, llamadasWebservice);

  const contarLlamadas = () => llamadasWebservice.filter((postData) => bodyIncluyeMetodo(postData, 'PROC_GET_MOTIVO_TICKETS_DASHD')).length;

  await expect.poll(contarLlamadas).toBeGreaterThan(0);
  const llamadasIniciales = contarLlamadas();

  await page.locator('#selector-periodo-motivo-tickets button[data-periodo="MES"]').click();

  await expect.poll(contarLlamadas).toBeGreaterThan(llamadasIniciales);
  await expect(page.locator('#selector-periodo-motivo-tickets button[data-periodo="MES"]')).toHaveClass(/\bactive\b/);
});

test('la leyenda de "Motivo de los tickets" siempre lista los 6 tipos de TIPOS_TICKET activos, y los porcentajes suman 100', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  await page.locator('#selector-periodo-motivo-tickets button[data-periodo="TODOS"]').click();
  // 'TODOS' (sin filtro de fecha) siempre tiene datos en esta instancia -- esperamos a que el
  // repintado inyecte al menos un '%', a diferencia de solo chequear que el marcador desapareció:
  // el período 'SEMANA' cargado al inicio puede no tener tickets y repinta igual (barra gris de
  // "sin datos", marcador ya removido) antes de que termine de llegar la respuesta de 'TODOS'.
  await expect(page.locator('#LEYENDA_MOTIVO_TICKETS')).toContainText('%');

  const itemsLeyenda = await page.locator('#LEYENDA_MOTIVO_TICKETS > span').count();
  expect(itemsLeyenda).toBe(6);

  const textoLeyenda = await page.locator('#LEYENDA_MOTIVO_TICKETS').innerText();
  const porcentajes = [...textoLeyenda.matchAll(/(\d+)%/g)].map((m) => Number(m[1]));
  expect(porcentajes.length).toBe(6);

  const suma = porcentajes.reduce((acc, p) => acc + p, 0);
  expect(suma).toBeGreaterThanOrEqual(99);
  expect(suma).toBeLessThanOrEqual(101);
});

// dashboardDocumentacionProcesos/mock-vista-prioridad-tickets, change
// ba-dashboard-doc-procesos-ocultar-impacto-expandir-motivo (tarea JKmate #6751): el panel "Impacto
// de lo documentado" (datos mock) se oculta y "Motivo de los tickets" pasa a ocupar col-12.
test('el panel "Impacto de lo documentado" no es visible y "Motivo de los tickets" ocupa el ancho completo', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  await expect(page.getByText('Impacto de lo documentado')).toHaveCount(0);

  const columnaMotivo = page.locator('div.form-group[data-COD_PROCESO_SISTEMA_CONTROL="170772671"]');
  await expect(columnaMotivo).toHaveClass(/\bcol-12\b/);
  await expect(columnaMotivo).not.toHaveClass(/\bcol-md-4\b/);
  await expect(columnaMotivo.getByText('Motivo de los tickets')).toBeVisible();
});

// dashboardDocumentacionProcesos/mock-vista-consultar-documentacion, change
// ba-stats-consultar-documentacion-reales (tarea JKmate #6753): los 4 valores dejan de ser el mock
// hardcodeado (28/64, 19/64, 12/64, 21) y pasan a venir de PROC_GET_STATS_CONSULTA_DASHD vía
// WebserviceJKMT.Ejecutar() en FORM_onLoad.
test('los 4 stat cards de "Consultar documentación" muestran valores reales (no el mock 28/64, 19/64, 12/64, 21)', async ({ page }) => {
  const erroresConsola = [];
  const llamadasWebservice = [];
  await abrirDashboard(page, erroresConsola, llamadasWebservice);

  await page.locator('#selector-vistas-dashd button[data-vista="documentacion"]').click();

  const valorGuiaUsuario = page.locator('#STAT_CONSULTA_GUIA_USUARIO_VALOR');
  const valorGuiaTecnica = page.locator('#STAT_CONSULTA_GUIA_TECNICA_VALOR');
  const valorVideo = page.locator('#STAT_CONSULTA_VIDEO_VALOR');
  const valorSinDoc = page.locator('#STAT_CONSULTA_SIN_DOC_VALOR');

  await expect(valorGuiaUsuario).toHaveText(/^\d+ \/ \d+$/);
  await expect(valorGuiaTecnica).toHaveText(/^\d+ \/ \d+$/);
  await expect(valorVideo).toHaveText(/^\d+ \/ \d+$/);
  await expect(valorSinDoc).toHaveText(/^\d+$/);

  const mockValoresViejos = ['28 / 64', '19 / 64', '12 / 64', '21'];
  const valoresActuales = await Promise.all([
    valorGuiaUsuario.textContent(),
    valorGuiaTecnica.textContent(),
    valorVideo.textContent(),
    valorSinDoc.textContent(),
  ]);
  expect(valoresActuales).not.toEqual(mockValoresViejos);

  const llamadasAStatsConsulta = llamadasWebservice.filter((postData) => bodyIncluyeMetodo(postData, 'PROC_GET_STATS_CONSULTA_DASHD'));
  expect(llamadasAStatsConsulta.length).toBeGreaterThan(0);
});

// dashboardDocumentacionProcesos/grilla-consultar-documentacion-datos-reales, change
// ba-grilla-consultar-documentacion-datos-reales (tarea JKmate #6759): la grilla deja de ser el
// array mockGridConsultarDocProc y pasa a venir de PROC_GET_DOC_PROCESOS_DASHD, con columna nueva
// "Módulos" y el orden final NRO/Proceso/Módulos/Tickets 30 d/Guía usuario/Guía técnica/Video/Última
// actualización. A diferencia de PROC_GET_PROCESOS_DASHD (INNER JOIN RECLAMOS de 30 días, usado por
// GRID_PRIORIDAD_DOC_PROC), este procedure lista TODOS los procesos -- se verifica que al menos una
// fila tenga "Tickets 30 d" en 0 (proceso sin tickets recientes, que en la grilla hermana no
// aparecería).
async function obtenerIndiceColumna(grid, campo) {
  const campos = await grid.locator('thead th[data-CAMPO]').evaluateAll(
    (ths) => ths.map((th) => th.getAttribute('data-CAMPO'))
  );
  const indice = campos.indexOf(campo);
  expect(indice).toBeGreaterThanOrEqual(0);
  return indice;
}

test('la grilla "Consultar documentación" muestra las 8 columnas en el orden esperado, con datos reales (vía PROC_GET_DOC_PROCESOS_DASHD) y al menos un proceso sin tickets recientes', async ({ page }) => {
  const erroresConsola = [];
  const llamadasWebservice = [];
  await abrirDashboard(page, erroresConsola, llamadasWebservice);

  await page.locator('#selector-vistas-dashd button[data-vista="documentacion"]').click();

  const grid = page.locator('#GRID_CONSULTAR_DOC_PROC');

  const camposColumnas = await grid.locator('thead th[data-CAMPO]').evaluateAll(
    (ths) => ths.map((th) => th.getAttribute('data-CAMPO')).filter((campo) => campo !== '_SEL_')
  );
  expect(camposColumnas).toEqual([
    'COD_PROCESO_SISTEMA',
    'NOMBRE_PROCESO',
    'MODULO',
    'TICKETS_30D',
    'GUIA_USUARIO',
    'GUIA_TECNICA',
    'VIDEO',
    'ULTIMA_ACTUALIZACION',
  ]);

  await expect(grid.locator('tbody tr').first()).toBeVisible();

  const indiceTickets = await obtenerIndiceColumna(grid, 'TICKETS_30D');
  const valoresTickets = await grid.locator(`tbody tr td:nth-child(${indiceTickets + 1})`).allTextContents();
  expect(valoresTickets.some((v) => v.trim() === '0')).toBe(true);

  const llamadasAlProcedure = llamadasWebservice.filter((postData) => bodyIncluyeMetodo(postData, 'PROC_GET_DOC_PROCESOS_DASHD'));
  expect(llamadasAlProcedure.length).toBeGreaterThan(0);
});

// dashboardDocumentacionProcesos/grilla-consultar-documentacion-datos-reales: "Última actualización"
// ya no es el string hardcodeado del mock -- sale de MAX(FECHA_PUBLICACION) con ESTADO='Publicado',
// "-" si el proceso no tiene ninguna versión publicada (ver design.md del change).
test('"Última actualización" muestra "-" para procesos sin versión publicada y una fecha válida para los que sí tienen', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  await page.locator('#selector-vistas-dashd button[data-vista="documentacion"]').click();

  const grid = page.locator('#GRID_CONSULTAR_DOC_PROC');
  await expect(grid.locator('tbody tr').first()).toBeVisible();

  const indiceUltimaActualizacion = await obtenerIndiceColumna(grid, 'ULTIMA_ACTUALIZACION');
  const valores = (await grid.locator(`tbody tr td:nth-child(${indiceUltimaActualizacion + 1})`).allTextContents())
    .map((v) => v.trim());

  expect(valores.some((v) => v === '-')).toBe(true);
  expect(valores.some((v) => v !== '-' && v !== '')).toBe(true);
});

// Tarea JKmate #6769: PROC_GET_PROCESOS_DASHD y PROC_GET_DOC_PROCESOS_DASHD pasan a filtrar
// PROCESOS_SISTEMAS por JKMTWEB3 = 1 y dejan de anteponer el prefijo "Escritorio: " a RUTA_PROCESO
// (que ambos ONPINTARCELDA pintan debajo del nombre, dentro de la celda NOMBRE_PROCESO) -- al
// filtrar solo procesos web, ese prefijo deja de tener sentido.
test('ninguna fila de GRID_PRIORIDAD_DOC_PROC ni de GRID_CONSULTAR_DOC_PROC muestra el texto "Escritorio: " en la columna Proceso', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  const gridPrioridad = page.locator('#GRID_PRIORIDAD_DOC_PROC');
  // PROC_GET_PROCESOS_DASHD solo lista procesos web con tickets en los últimos 30 días: puede
  // devolver 0 filas legítimamente, así que no exigimos una fila visible, solo esperamos a que
  // termine la carga (desaparece el overlay del spinner) antes de revisar las celdas.
  await expect(gridPrioridad.locator('.spinner-carga-overlay')).toHaveCount(0);
  const indicePrioridad = await obtenerIndiceColumna(gridPrioridad, 'NOMBRE_PROCESO');
  const textosPrioridad = await gridPrioridad.locator(`tbody tr td:nth-child(${indicePrioridad + 1})`).allTextContents();
  expect(textosPrioridad.some((t) => t.includes('Escritorio: '))).toBe(false);

  await page.locator('#selector-vistas-dashd button[data-vista="documentacion"]').click();

  const gridConsultar = page.locator('#GRID_CONSULTAR_DOC_PROC');
  await expect(gridConsultar.locator('tbody tr').first()).toBeVisible();
  const indiceConsultar = await obtenerIndiceColumna(gridConsultar, 'NOMBRE_PROCESO');
  const textosConsultar = await gridConsultar.locator(`tbody tr td:nth-child(${indiceConsultar + 1})`).allTextContents();
  expect(textosConsultar.some((t) => t.includes('Escritorio: '))).toBe(false);
});

// dashboardDocumentacionProcesos/grilla-prioridad-tickets +
// dashboardDocumentacionProcesos/grilla-consultar-documentacion-datos-reales, change
// ba-mensaje-sin-resultados-dashboard-doc-procesos (tarea JKmate #6775): mensaje "No se encontraron
// procesos." acotado a cada grilla (mostrarMensajeSinResultadosGrilla en FORM_onLoad.js) cuando el
// filtro de su propia barra de búsqueda no matchea ninguna fila, y que desaparece al volver a haber
// resultados.
const FILTRO_SIN_COINCIDENCIAS = 'zzzznoexisteesteproceso12345';

test('GRID_PRIORIDAD_DOC_PROC: el mensaje "No se encontraron procesos." aparece al filtrar sin coincidencias y desaparece al limpiar el filtro', async ({ page }, testInfo) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  const grid = page.locator('#GRID_PRIORIDAD_DOC_PROC');
  await expect(grid.locator('.spinner-carga-overlay')).toHaveCount(0);

  // PROC_GET_PROCESOS_DASHD puede devolver 0 filas legítimamente en esta instancia (solo lista
  // procesos con tickets en los últimos 30 días) -- si ya arranca vacía, no hay forma de probar que
  // el mensaje "desaparece" al limpiar el filtro.
  const filasInicialmente = await grid.locator('tbody tr').count();
  if (filasInicialmente === 0) {
    testInfo.skip(true, 'PROC_GET_PROCESOS_DASHD no devolvió filas en esta instancia.');
  }

  await page.locator('#BUSCAR_PRIORIDAD_DASHD').fill(FILTRO_SIN_COINCIDENCIAS);
  await expect(grid.locator('.mensaje-sin-resultados')).toHaveText(/No se encontraron procesos\./);

  await page.locator('#BUSCAR_PRIORIDAD_DASHD').fill('');
  await expect(grid.locator('.mensaje-sin-resultados')).toHaveCount(0);
});

test('GRID_CONSULTAR_DOC_PROC: el mensaje "No se encontraron procesos." aparece al filtrar sin coincidencias y desaparece al limpiar el filtro', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  await page.locator('#selector-vistas-dashd button[data-vista="documentacion"]').click();

  const grid = page.locator('#GRID_CONSULTAR_DOC_PROC');
  await expect(grid.locator('tbody tr').first()).toBeVisible();

  await page.locator('#BUSCAR_CONSULTAR_DOC_DASHD').fill(FILTRO_SIN_COINCIDENCIAS);
  await expect(grid.locator('.mensaje-sin-resultados')).toHaveText(/No se encontraron procesos\./);

  await page.locator('#BUSCAR_CONSULTAR_DOC_DASHD').fill('');
  await expect(grid.locator('.mensaje-sin-resultados')).toHaveCount(0);
});

test('con ambas grillas con datos cargados, ningún mensaje de sin resultados está presente en el DOM', async ({ page }, testInfo) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  const gridPrioridad = page.locator('#GRID_PRIORIDAD_DOC_PROC');
  await expect(gridPrioridad.locator('.spinner-carga-overlay')).toHaveCount(0);
  if ((await gridPrioridad.locator('tbody tr').count()) === 0) {
    testInfo.skip(true, 'PROC_GET_PROCESOS_DASHD no devolvió filas en esta instancia.');
  }
  await expect(gridPrioridad.locator('.mensaje-sin-resultados')).toHaveCount(0);

  await page.locator('#selector-vistas-dashd button[data-vista="documentacion"]').click();
  const gridConsultar = page.locator('#GRID_CONSULTAR_DOC_PROC');
  await expect(gridConsultar.locator('tbody tr').first()).toBeVisible();
  await expect(gridConsultar.locator('.mensaje-sin-resultados')).toHaveCount(0);
});

// Change: ba-animar-indicador-selector-tabs -- cubre dashboardDocumentacionProcesos/toggle-vistas-
// dashboard sobre las dos instancias de .selector-mostrar-grupo de este formulario
// (#selector-vistas-dashd y #selector-periodo-motivo-tickets). Compara `left` del indicador contra
// el `offsetLeft` del botón recién activado (vía posicionarIndicadorSelectorMostrar en
// FORM_onLoad.js), no un snapshot visual.
test('selector-vistas-dashd: clickear "Consultar documentación" mueve el indicador sobre ese botón y le pasa la clase active', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  const boton = page.locator('#selector-vistas-dashd button[data-vista="documentacion"]');
  await boton.click();
  await expect(boton).toHaveClass(/active/);

  const { left, offsetLeft, width, offsetWidth } = await page.locator('#selector-vistas-dashd').evaluate((grupo, selector) => {
    const indicador = grupo.querySelector('.selector-mostrar-indicador');
    const activo = grupo.querySelector(selector);
    return {
      left: indicador.style.left,
      width: indicador.style.width,
      offsetLeft: activo.offsetLeft + 'px',
      offsetWidth: activo.offsetWidth + 'px',
    };
  }, 'button[data-vista="documentacion"]');

  expect(left).toBe(offsetLeft);
  expect(width).toBe(offsetWidth);
});

// dashboardDocumentacionProcesos/busqueda-custom-grillas-aislada, change
// ba-dashboard-doc-procesos-ocultar-busqueda-nativa (tarea JKmate #6789): la barra nativa de
// DataTables de ambas grillas queda oculta por CSS fijo (no solo "tapada" por el input custom), sin
// flash visual al cargar ni al cambiar de pestaña.
test('la barra nativa de búsqueda de DataTables no es visible en ninguna de las dos grillas, ni al cargar ni al cambiar de pestaña', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  await expect(page.locator('#DataTables_Table_0_filter')).toBeHidden();

  await page.locator('#selector-vistas-dashd button[data-vista="documentacion"]').click();
  await expect(page.locator('#GRID_CONSULTAR_DOC_PROC tbody tr').first()).toBeVisible();

  await expect(page.locator('#DataTables_Table_1_filter')).toBeHidden();
  await expect(page.locator('#DataTables_Table_0_filter')).toBeHidden();
});

// dashboardDocumentacionProcesos/busqueda-custom-grillas-aislada, change
// ba-dashboard-doc-procesos-ocultar-busqueda-nativa (tarea JKmate #6789): BUSCAR_PRIORIDAD_DASHD y
// BUSCAR_CONSULTAR_DOC_DASHD tienen clases de binding separadas (barraBusqueda /
// barraBusquedaConsultarDoc) y se re-bindean explícitamente tras cada corrida de moverBusqueda() --
// reproduce el orden de navegación que gatillaba el bug (misTareas, change
// ba-fix-modal-archivados-mistareas): GRID_PRIORIDAD_DOC_PROC carga primero, GRID_CONSULTAR_DOC_PROC
// recién al entrar a su pestaña, y esa segunda carga no debe romper el binding ya funcionando.
test('BUSCAR_CONSULTAR_DOC_DASHD filtra solo GRID_CONSULTAR_DOC_PROC y, al volver a "Prioridad por tickets", BUSCAR_PRIORIDAD_DASHD sigue filtrando únicamente su propia grilla', async ({ page }, testInfo) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  await page.locator('#selector-vistas-dashd button[data-vista="documentacion"]').click();
  const gridConsultar = page.locator('#GRID_CONSULTAR_DOC_PROC');
  await expect(gridConsultar.locator('tbody tr').first()).toBeVisible();
  const filasConsultarTotales = await gridConsultar.locator('tbody tr').count();

  await page.locator('#BUSCAR_CONSULTAR_DOC_DASHD').fill(FILTRO_SIN_COINCIDENCIAS);
  await expect(gridConsultar.locator('.mensaje-sin-resultados')).toHaveText(/No se encontraron procesos\./);

  await page.locator('#BUSCAR_CONSULTAR_DOC_DASHD').fill('');
  await expect(gridConsultar.locator('tbody tr')).toHaveCount(filasConsultarTotales);

  await page.locator('#selector-vistas-dashd button[data-vista="prioridad"]').click();
  const gridPrioridad = page.locator('#GRID_PRIORIDAD_DOC_PROC');
  await expect(gridPrioridad.locator('.spinner-carga-overlay')).toHaveCount(0);

  const filasPrioridadTotales = await gridPrioridad.locator('tbody tr').count();
  if (filasPrioridadTotales === 0) {
    testInfo.skip(true, 'PROC_GET_PROCESOS_DASHD no devolvió filas en esta instancia.');
  }

  await page.locator('#BUSCAR_PRIORIDAD_DASHD').fill(FILTRO_SIN_COINCIDENCIAS);
  await expect(gridPrioridad.locator('.mensaje-sin-resultados')).toHaveText(/No se encontraron procesos\./);
  // La corrida de moverBusqueda() al cargar GRID_CONSULTAR_DOC_PROC no debe haber dejado el
  // buscador de prioridad apuntando al filtro de la otra grilla (GRID_CONSULTAR_DOC_PROC sigue con
  // sus filas intactas, sin mensaje de "sin resultados").
  await expect(gridConsultar.locator('.mensaje-sin-resultados')).toHaveCount(0);

  await page.locator('#BUSCAR_PRIORIDAD_DASHD').fill('');
  await expect(gridPrioridad.locator('tbody tr')).toHaveCount(filasPrioridadTotales);
});

test('selector-periodo-motivo-tickets: clickear "Este mes" mueve el indicador sobre ese botón y le pasa la clase active', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  const boton = page.locator('#selector-periodo-motivo-tickets button[data-periodo="MES"]');
  await boton.click();
  await expect(boton).toHaveClass(/active/);

  const { left, offsetLeft, width, offsetWidth } = await page.locator('#selector-periodo-motivo-tickets').evaluate((grupo, selector) => {
    const indicador = grupo.querySelector('.selector-mostrar-indicador');
    const activo = grupo.querySelector(selector);
    return {
      left: indicador.style.left,
      width: indicador.style.width,
      offsetLeft: activo.offsetLeft + 'px',
      offsetWidth: activo.offsetWidth + 'px',
    };
  }, 'button[data-periodo="MES"]');

  expect(left).toBe(offsetLeft);
  expect(width).toBe(offsetWidth);
});

// Change: ba-spinner-carga-dashboard-documentacion-procesos (tarea JKmate #6839). Cubre los tres
// bloques no-grilla del formulario (stat cards "Prioridad de tickets", stat cards "Consultar
// documentación" y panel "Motivo de los tickets"), que antes pedían sus datos sin mostrar ningún
// indicador de carga.
test('el overlay de "Prioridad de tickets" aparece mientras PROC_GET_STATS_PRIORIDAD_DASHD está en curso y se oculta al resolver', async ({ page }) => {
  await mockearWebserviceConDelay(page, 'PROC_GET_STATS_PRIORIDAD_DASHD', [{
    TICKETS_PERIODO: 9, PROCESOS_CON_TICKET: 5, PROCESOS_SIN_GUIA: 2, PCT_PROCESOS_SIN_GUIA: 40,
    CONSULTAS_EVITABLES: 3, PCT_CONSULTAS_EVITABLES: 33, TOTAL_GUIAS_MES: 4, GUIAS_USUARIO_MES: 2,
    GUIAS_TECNICA_MES: 2, GUIAS_BORRADOR_PENDIENTE: 1,
  }], 500);
  const apertura = abrirDashboard(page, []);

  const overlay = page.locator('#HTMLBOX_STATS_PRIORIDAD_TICKETS .spinner-carga-overlay');
  await expect(overlay).toBeVisible({ timeout: 20000 });
  await expect(page.locator('#STAT_TICKETS_PERIODO_VALOR')).toHaveText('-');

  await expect(overlay).toHaveCount(0);
  await expect(page.locator('#STAT_TICKETS_PERIODO_VALOR')).toHaveText('9');

  await apertura;
});

test('el overlay de "Consultar documentación" aparece mientras PROC_GET_STATS_CONSULTA_DASHD está en curso, sin mostrar valores mock, y se oculta al resolver', async ({ page }) => {
  await mockearWebserviceConDelay(page, 'PROC_GET_STATS_CONSULTA_DASHD', [{
    GUIA_USUARIO_PUB: 7, TOTAL_PROCESOS_SISTEMA: 20, PCT_GUIA_USUARIO_PUB: 35,
    GUIA_TECNICA_PUB: 5, PCT_GUIA_TECNICA_PUB: 25,
    CON_VIDEO_PUB: 3, PCT_CON_VIDEO_PUB: 15,
    SIN_DOCUMENTACION: 10,
  }], 500);
  const apertura = abrirDashboard(page, []);

  await page.locator('#selector-vistas-dashd button[data-vista="documentacion"]').click();

  const overlay = page.locator('#HTMLBOX_STATS_CONSULTAR_DOC .spinner-carga-overlay');
  await expect(overlay).toBeVisible({ timeout: 20000 });
  await expect(page.locator('#STAT_CONSULTA_GUIA_USUARIO_VALOR')).toHaveText('-');
  await expect(page.locator('#STAT_CONSULTA_GUIA_USUARIO_VALOR')).not.toHaveText('28 / 64');

  await expect(overlay).toHaveCount(0);
  await expect(page.locator('#STAT_CONSULTA_GUIA_USUARIO_VALOR')).toHaveText('7 / 20');

  await apertura;
});

test('el panel "Motivo de los tickets" muestra el overlay en la carga inicial y, al cambiar de período, lo vuelve a mostrar con la barra/leyenda vacías (no el período anterior)', async ({ page }) => {
  await mockearWebserviceConDelay(page, 'PROC_GET_MOTIVO_TICKETS_DASHD', [
    { COD_TIPO_TICKET: 1, DESCRIPCION_TIPO_TICKET: 'Consulta', CANTIDAD: 5, PORCENTAJE: 100 },
  ], 500);
  const apertura = abrirDashboard(page, []);

  const overlay = page.locator('#HTMLBOX_PANEL_MOTIVO_TICKETS .spinner-carga-overlay');
  const barra = page.locator('#BARRA_MOTIVO_TICKETS');
  const leyenda = page.locator('#LEYENDA_MOTIVO_TICKETS');

  await expect(overlay).toBeVisible({ timeout: 20000 });
  // cargarMotivoTickets() vacía BARRA_MOTIVO_TICKETS/LEYENDA_MOTIVO_TICKETS apenas muestra el
  // overlay -- no alcanza con que el overlay los tape visualmente, no debe quedar contenido del
  // período anterior en el DOM mientras está cargando.
  await expect(leyenda).toBeEmpty();
  await expect(barra).toBeEmpty();

  await expect(overlay).toHaveCount(0);
  await expect(leyenda).toContainText('Consulta');

  await apertura;

  // Cambio de período: se vuelve a mostrar el overlay con la barra/leyenda vacías (ni el período
  // anterior "Consulta"/"SEMANA" ni el nuevo "Reclamo"/"MES" hasta que resuelve).
  await mockearWebserviceConDelay(page, 'PROC_GET_MOTIVO_TICKETS_DASHD', [
    { COD_TIPO_TICKET: 2, DESCRIPCION_TIPO_TICKET: 'Reclamo', CANTIDAD: 8, PORCENTAJE: 100 },
  ], 500);
  await page.locator('#selector-periodo-motivo-tickets button[data-periodo="MES"]').click();

  await expect(overlay).toBeVisible({ timeout: 20000 });
  await expect(leyenda).toBeEmpty();
  await expect(barra).toBeEmpty();

  await expect(overlay).toHaveCount(0);
  await expect(leyenda).toContainText('Reclamo');
  await expect(leyenda).not.toContainText('Consulta');
});
