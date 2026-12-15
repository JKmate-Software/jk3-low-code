const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

// Change: ba-dashboard-detalle-por-desarrollador (tarea JKmate #6670) + ba-stat-cards-dashboard-
// desarrollador (tarea JKmate #6827, conecta COMBO_DESARROLLADOR a datos reales y reemplaza el
// hardcode de las 5 stat cards por PROC_GET_RESUMEN_DASH_X_DES) + ba-horas-por-semana-dashboard-
// desarrollador (tarea JKmate #6828, conecta el panel "Horas por semana" a datos reales de agenda
// vía PROC_LIST_HORAS_AGENDA_SEM, con la semana actual resaltada) + ba-panel-tiempo-dash-x-
// desarrollador (tarea JKmate #6830, conecta el panel "En que se fue el tiempo" a datos reales por
// tipo de tarea vía PROC_GET_TIPOS_TAREA_DASH_X_DES) + ba-panel-tiempo-fue-layout (tarea JKmate
// #6837, rediseña el layout de cada fila del panel "En que se fue el tiempo" -- horas/porcentaje en
// la cabecera de la fila y barra de progreso individual por categoría, sin barra segmentada
// compartida -- e iguala la altura del header de ese panel con la de "Horas por semana") +
// ba-dashboard-ticket-responsable-datos-reales (tarea JKmate #6871, ajusta espaciado/layout del
// panel "Tickets donde es responsable" y reemplaza sus valores de ejemplo por datos reales vía
// PROC_GET_TICK_RESP_DASH_X_DES, con las 3 stat-cards del panel migradas al mecanismo centralizado
// data-stat-metrica/COLORES_METRICA_STATCARD) + ba-dashboard-detalle-desarrollador-stat-cards
// (tarea JKmate #6875, ajusta espaciado/layout del panel "Sus tareas del backlog" -- reemplaza su
// estado de ejemplo "Bloqueada" por "Reabierta", migra sus 3 stat-cards al mismo mecanismo
// data-stat-metrica/COLORES_METRICA_STATCARD, cambia el link al tablero por un ícono
// icon-corner-down-right sin flecha, y reemplaza sus valores de ejemplo por datos reales vía
// PROC_GET_BACKLOG_DASH_X_DES). Cubre el layout completo del dashboard de
// detalle por desarrollador (170771187-dashboardDetallexDesarrollador): título, combo
// "Desarrollador" condicionado por _usuario.ES_ADMIN (ahora poblado con datos reales), las 5 stat
// cards (ahora con datos reales), el panel "Horas por semana" (ahora con datos reales), el panel
// "En que se fue el tiempo" (ahora con datos reales), el panel "Tickets donde es responsable"
// (ahora con datos reales), el panel "Sus tareas del backlog" (ahora con datos reales) y el panel
// "Cumplimiento": ba-panel-cumplimiento-statcards (tarea JKmate #6879) le quitó el selector de
// rango (sin función real) y migró 2 de sus 3 estadísticas ("tareas vencidas hoy", "tickets sin
// respuesta +2 días") de barra de progreso a stat-card con color vía
// data-stat-metrica/COLORES_METRICA_STATCARD, mismo mecanismo que "Tickets donde es responsable" y
// "Sus tareas del backlog" en este mismo formulario; y ba-cumplimiento-dashboard-x-desarrollador
// (tarea JKmate #6880) reemplaza sus 4 valores de ejemplo hardcodeados por datos reales vía
// PROC_GET_CUMPLIM_DASH_X_DES (porcentaje + detalle "X de Y tareas" + width real de la barra de
// progreso, y las 2 stat-cards), cerrando la última excepción "sin conexión a datos reales" del
// formulario + ba-unificar-filtro-desarrollador-dashboard (tarea JKmate #6913, unifica el filtro de
// COD_USUARIO a COD_DESARROLLADOR en el combo y los 6 webservices del dashboard -- los 5
// *_DASH_X_DES más PROC_LIST_HORAS_AGENDA_SEM, ampliación de alcance detectada durante el apply --
// para habilitar el link `/abm/misTareas?desarrollador=COD_DESARROLLADOR` de
// ba-redirigir-link-tablero-tareas-backlog) + ba-redirigir-link-tablero-tareas-backlog (tarea
// JKmate #6882: el link "Ver en el tablero de tareas" del panel "Sus tareas del backlog" navega a
// `/abm/misTareas?desarrollador=<COD_DESARROLLADOR>&desarrolladorNombre=<ALIAS>` del desarrollador
// seleccionado en el combo cuando `_usuario.ES_ADMIN == 1`, y sigue yendo a `/abm/misTareas` sin
// filtro para un no-admin).
const INSTANCIA = 'CREAR';
const FORMULARIO = '170771187-dashboardDetallexDesarrollador';

// Desarrollador alternativo (activo, distinto del usuario admin de pruebas DEV-ZALOVCS) para el
// test de cambio de selección del combo -- confirmado con query_database contra
// USUARIOS/DESARROLLADORES. Desde ba-unificar-filtro-desarrollador-dashboard, COMBO_DESARROLLADOR y
// los 6 webservices del dashboard trabajan en el dominio COD_DESARROLLADOR, no COD_USUARIO (para
// DEV-ZALOVCS y DEV-CALEJANDRO puntualmente COD_DESARROLLADOR == COD_USUARIO, no son de los 7
// desarrolladores con 2 COD_USUARIO -- ver design.md hallazgo clave -- por eso el valor numérico no
// cambia, aunque el dominio sí).
const COD_OTRO_DESARROLLADOR = 100137;
const ALIAS_OTRO_USUARIO = 'DEV-CALEJANDRO';

// Mismo mapa que COLORES_TIPO_TAREA/COLOR_TIPO_TAREA_FALLBACK en
// eventos/170771187-FORM_SCRIPTS.js, para verificar que cada fila usa su color propio (y no un
// color compartido/repetido entre categorías distintas).
const COLORES_TIPO_TAREA = {
  'Análisis I+D': '#8B5CF6',
  DEFECTO: '#E74C3C',
  Desarrollo: '#3B82F6',
  Implementación: '#27AE60',
  Sql: '#F59E0B',
  Test: '#D97706',
  'UX/UI': '#94A3B8',
};
const COLOR_TIPO_TAREA_FALLBACK = '#CBD5E1';

async function abrirDashboard(page, erroresConsola, credencialesOverride) {
  page.on('console', (msg) => {
    if (msg.type() === 'error') {
      erroresConsola.push(msg.text());
    }
  });
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO, credencialesOverride });
}

// Change: ba-mis-tareas-filtro-desarrollador-admin (ver playwright/specs/misTareas.spec.js) ya
// documentó que `abrirFormulario` con `credencialesOverride: credenciales.admin` puede perder la
// carrera contra el redirect propio post-login de USUARIOPRO (termina en otra pantalla, ej.
// agendaEventoTickets) -- login manual con `networkidle` en el goto final, mismo patrón que
// `abrirMisTareasComoAdmin` en ese spec.
async function abrirDashboardComoAdmin(page, erroresConsola) {
  page.on('console', (msg) => {
    if (msg.type() === 'error') {
      erroresConsola.push(msg.text());
    }
  });
  const config = loadConfig(INSTANCIA);
  // `credenciales.admin` (USUARIOPRO) no tiene permiso de acceso a este formulario nuevo todavía
  // (confirmado en vivo: cualquier navegación a /abm/dashboardDetallexDesarrollador lo redirige a
  // /abm/agendaEventoTickets, su pantalla por defecto) -- usuario admin alternativo confirmado por
  // el desarrollador con acceso a este formulario puntual.
  const { usuario, clave } = config.credenciales.adminDashboardDetalleDesarrollador;

  await page.goto(`${config.baseUrl}/account/login`, { waitUntil: 'networkidle' });
  await page.getByPlaceholder('Usuario').fill(usuario);
  await page.locator('#tbPassword').fill(clave);
  await page.getByRole('button', { name: 'Ingresar' }).click();
  await page.waitForURL((url) => !url.pathname.startsWith('/account/login'), { timeout: 15000 });

  const nombreSinPrefijo = FORMULARIO.replace(/^\d+-/, '');
  await page.goto(`${config.baseUrl}/abm/${nombreSinPrefijo}`, { waitUntil: 'networkidle' });
}

function esperarLlamadaResumen(page, codDesarrollador) {
  return page.waitForResponse((res) => {
    if (!res.url().includes('/webservice/wsmetodo')) return false;
    const postData = res.request().postData() || '';
    if (!postData.includes('_nombreMetodo_=PROC_GET_RESUMEN_DASH_X_DES')) return false;
    if (codDesarrollador === undefined) return true;
    return postData.includes(String(codDesarrollador));
  });
}

// Ruido de consola ajeno a este formulario, presente en TODA carga de página `abm/` de esta
// plantilla (confirmado en vivo con un script de debug aparte, no viene de nuestro código): el
// script global de Google Maps de la plantilla ("InvalidValueError: not an instance of
// HTMLInputElement") y dos errores de inicialización del shell que agendaEventoTickets.spec.js ya
// documentó igual ("google is not defined", "CallWebService is not defined").
const RUIDO_CONSOLA_SHELL = [
  'InvalidValueError: not an instance of HTMLInputElement',
  'google is not defined',
  'CallWebService is not defined',
];

function erroresConsolaInesperados(erroresConsola) {
  return erroresConsola.filter((error) => !RUIDO_CONSOLA_SHELL.some((ruido) => error.includes(ruido)));
}

// El HTTP response crudo de wsmetodo viene envuelto ({resultado:{Table:[...]}, codError, ...});
// WebserviceJKMT.Ejecutar() del lado del cliente lo desenvuelve antes de pasarlo al callback como
// el array "resultados" -- acá hay que desenvolverlo igual para leer la respuesta desde el test.
async function filasDesdeRespuestaWs(response) {
  const body = await response.json();
  return body.resultado.Table;
}

function esperarLlamadaHoras(page, codDesarrollador) {
  return page.waitForResponse((res) => {
    if (!res.url().includes('/webservice/wsmetodo')) return false;
    const postData = res.request().postData() || '';
    if (!postData.includes('_nombreMetodo_=PROC_LIST_HORAS_AGENDA_SEM')) return false;
    if (codDesarrollador === undefined) return true;
    return postData.includes(String(codDesarrollador));
  });
}

function esperarLlamadaTiposTarea(page, codDesarrollador) {
  return page.waitForResponse((res) => {
    if (!res.url().includes('/webservice/wsmetodo')) return false;
    const postData = res.request().postData() || '';
    if (!postData.includes('_nombreMetodo_=PROC_GET_TIPOS_TAREA_DASH_X_DES')) return false;
    if (codDesarrollador === undefined) return true;
    return postData.includes(String(codDesarrollador));
  });
}

function esperarLlamadaTicketsResponsable(page, codDesarrollador) {
  return page.waitForResponse((res) => {
    if (!res.url().includes('/webservice/wsmetodo')) return false;
    const postData = res.request().postData() || '';
    if (!postData.includes('_nombreMetodo_=PROC_GET_TICK_RESP_DASH_X_DES')) return false;
    if (codDesarrollador === undefined) return true;
    return postData.includes(String(codDesarrollador));
  });
}

function esperarLlamadaBacklog(page, codDesarrollador) {
  return page.waitForResponse((res) => {
    if (!res.url().includes('/webservice/wsmetodo')) return false;
    const postData = res.request().postData() || '';
    if (!postData.includes('_nombreMetodo_=PROC_GET_BACKLOG_DASH_X_DES')) return false;
    if (codDesarrollador === undefined) return true;
    return postData.includes(String(codDesarrollador));
  });
}

function esperarLlamadaCumplimiento(page, codDesarrollador) {
  return page.waitForResponse((res) => {
    if (!res.url().includes('/webservice/wsmetodo')) return false;
    const postData = res.request().postData() || '';
    if (!postData.includes('_nombreMetodo_=PROC_GET_CUMPLIM_DASH_X_DES')) return false;
    if (codDesarrollador === undefined) return true;
    return postData.includes(String(codDesarrollador));
  });
}

// Formatea igual que renderizarPanelEnQueSeFueElTiempo() en eventos/170771187-FORM_SCRIPTS.js
// (change ba-panel-tiempo-fue-layout, tarea #6837: horas/porcentaje en la cabecera de la fila, ya
// no al fondo junto a un círculo), para poder predecir el texto exacto de cada fila a partir de la
// respuesta cruda del SP.
function formatearHorasYPorcentajeFila(fila, totalHoras) {
  const horas = Number(fila.HORAS) || 0;
  const porcentaje = totalHoras > 0 ? Math.round((horas / totalHoras) * 100) : 0;
  return { horasTexto: horas.toFixed(1).replace('.', ',') + ' h', porcentajeTexto: porcentaje + '%', porcentaje };
}

test('el formulario carga con el título estándar', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  // El control "Titulo JK3" no emite un id propio en el HTML compilado -- se identifica por el
  // data-nombre_control que sí incluye el ID lógico del control (mismo patrón que dashboardDesarrollo).
  await expect(page.locator('[data-nombre_control*="TITULO_DASHBOARD_DETALLE_DESARROLLADOR"]')).toContainText('Dashboard Detalle Por Desarrollador');
  await expect(page.getByRole('navigation').filter({ hasText: 'Dashboard Detalle Por Desarrollador' })).toBeVisible();

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('el combo "Desarrollador" se puebla con desarrolladores reales y preselecciona al usuario admin actual', async ({ page }) => {
  const erroresConsola = [];
  const respuestaResumen = esperarLlamadaResumen(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  await respuestaResumen;

  await expect(page.locator('[data-nombre_control="SELECT AJAX - #COMBO_DESARROLLADOR"]')).not.toHaveClass(/d-none/);

  // COMBO_DESARROLLADOR (input hidden) guarda el COD_DESARROLLADOR real (global de sesión
  // _cod_desarrollador, mismo mecanismo que ya usa abm/misTareas); el usuario admin de prueba de
  // este formulario es BAUTISTAR (COD_DESARROLLADOR=170421, confirmado con query_database -- no es
  // DEV-ZALOVCS, ver playwright/local/CREAR.json credenciales.adminDashboardDetalleDesarrollador).
  // El texto visible (_JKSEARCH) se setea con _usuario.ALIAS.
  await expect(page.locator('#COMBO_DESARROLLADOR')).toHaveValue('170421');
  await expect(page.locator('#COMBO_DESARROLLADOR_JKSEARCH')).toHaveValue('BAUTISTAR');

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('el combo "Desarrollador" no se renderiza (ni ocupa espacio) para un usuario no admin', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  const wrapperCombo = page.locator('[data-nombre_control="SELECT AJAX - #COMBO_DESARROLLADOR"]');
  await expect(wrapperCombo).toHaveClass(/d-none/);
  await expect(page.locator('#COMBO_DESARROLLADOR')).not.toBeVisible();

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('carga inicial: las 5 stat cards reflejan los valores reales devueltos por PROC_GET_RESUMEN_DASH_X_DES, cada una con su color', async ({ page }) => {
  const erroresConsola = [];
  const respuestaResumen = esperarLlamadaResumen(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  const datos = (await filasDesdeRespuestaWs(await respuestaResumen))[0];

  expect(datos.RESULTADO).toBe(1);
  await expect(page.locator('#stat-tickets-atendidos')).toHaveText(String(datos.TICKETS_ATENDIDOS));
  await expect(page.locator('#stat-tareas-backlog-cerradas')).toHaveText(String(datos.TAREAS_BACKLOG_CERRADAS));
  await expect(page.locator('#stat-tiempo-ciclo')).toHaveText(Number(datos.TIEMPO_CICLO).toFixed(1).replace('.', ',') + ' días');
  await expect(page.locator('#stat-reaperturas-30d')).toHaveText(Math.round(datos.PCT_REABIERTOS_30D) + '%');
  await expect(page.locator('#stat-horas-cargadas')).toHaveText(Math.round(datos.HORAS_TRABAJADAS) + ' / ' + Math.round(datos.HORAS_ESPERADAS) + ' h');

  // 5 colores distintos entre sí (requisito de la spec) -- el color se fija vía la custom property
  // --card-accent que consume la clase global .stat-card (mismo patrón que
  // abm/dashboardDocumentacionProcesos), no en el texto del valor ni con border-top inline.
  const colores = await page.evaluate(() =>
    Array.from(document.querySelectorAll('[data-stat-metrica]')).map((el) => el.style.getPropertyValue('--card-accent'))
  );
  expect(colores).toHaveLength(5);
  expect(new Set(colores).size).toBe(5);

  // Tooltip (Bootstrap) con el detalle de qué muestra cada card -- Bootstrap mueve `title` a
  // `data-bs-original-title` al inicializar el tooltip (ver comentario en plantilla.js), así que
  // ya no está en `title` para cuando corre este assert.
  const tooltips = await page.evaluate(() =>
    Array.from(document.querySelectorAll('[data-stat-metrica]')).map((el) => el.getAttribute('data-bs-original-title'))
  );
  expect(tooltips.every((t) => !!t && t.length > 0)).toBe(true);

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('cambiar la selección del combo repinta las stat cards con los datos del desarrollador elegido', async ({ page }) => {
  const erroresConsola = [];
  const respuestaInicial = esperarLlamadaResumen(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  await respuestaInicial;

  const respuestaCambio = esperarLlamadaResumen(page, COD_OTRO_DESARROLLADOR);
  // Se invoca selectItem directamente sobre la instancia de cJKSelect en vez de tipear en el
  // buscador -- dispara el mismo onSelectItem que un click real en una opción del dropdown
  // (ver api/jkselect.js: selectItem() termina llamando a this.onSelectItem(value, text, ...)).
  await page.evaluate(
    ({ cod, alias }) => {
      JKSelectInstances['COMBO_DESARROLLADOR'].selectItem(cod, alias);
    },
    { cod: COD_OTRO_DESARROLLADOR, alias: ALIAS_OTRO_USUARIO }
  );

  const datos = (await filasDesdeRespuestaWs(await respuestaCambio))[0];
  expect(datos.RESULTADO).toBe(1);
  await expect(page.locator('#stat-tickets-atendidos')).toHaveText(String(datos.TICKETS_ATENDIDOS));
  await expect(page.locator('#stat-tareas-backlog-cerradas')).toHaveText(String(datos.TAREAS_BACKLOG_CERRADAS));
  await expect(page.locator('#stat-horas-cargadas')).toHaveText(Math.round(datos.HORAS_TRABAJADAS) + ' / ' + Math.round(datos.HORAS_ESPERADAS) + ' h');

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('el panel "Horas por semana" invoca PROC_LIST_HORAS_AGENDA_SEM con el desarrollador actual y renderiza el gráfico Chart.js apilado con sus badges toggle en el header', async ({ page }) => {
  const erroresConsola = [];
  const respuestaHoras = esperarLlamadaHoras(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  const filas = await filasDesdeRespuestaWs(await respuestaHoras);

  const canvas = page.locator('#horasPorSemanaChart');
  await expect(canvas).toBeVisible();

  const caja = await canvas.boundingBox();
  expect(caja.width).toBeGreaterThan(0);
  expect(caja.height).toBeGreaterThan(0);

  // Los datasets del gráfico vienen de la respuesta real de PROC_LIST_HORAS_AGENDA_SEM, no de los
  // arrays hardcodeados que tenía la versión con datos de ejemplo.
  const datasets = await page.evaluate(() => window.horasPorSemanaChart.data.datasets.map((d) => d.data));
  expect(datasets).toHaveLength(2);
  expect(datasets[0]).toHaveLength(8);
  expect(datasets[1]).toHaveLength(8);
  expect(datasets[0]).toEqual(filas.map((f) => Number(f.HORAS_ATENCION_TICKETS) || 0));
  expect(datasets[1]).toEqual(filas.map((f) => Number(f.HORAS_TAREAS_BACKLOG) || 0));

  // Sin subtítulo "últimas 8 semanas" -- cada columna aclara directamente el rango de fechas real
  // de esa semana (ej. "11/11 - 17/11"), no una etiqueta genérica "S-1"/"S-2". Change
  // ba-fix-border-radius-formato-fechas-grafico-horas-semana (tarea #6916): siempre "DD/MM - DD/MM"
  // con ambos extremos completos, incluso cuando caen en el mismo mes (ya no se abrevia a "DD-DD/MM").
  const etiquetas = await page.evaluate(() => window.horasPorSemanaChart.data.labels);
  expect(etiquetas).toHaveLength(8);
  for (const etiqueta of etiquetas) {
    expect(etiqueta).toMatch(/^\d{1,2}\/\d{1,2} - \d{1,2}\/\d{1,2}$/);
  }
  await expect(page.locator('[data-nombre_control="PANEL - #PANEL_HORAS_POR_SEMANA"] .card-header')).not.toContainText('últimas 8 semanas');

  // Change ba-fix-border-radius-formato-fechas-grafico-horas-semana (tarea #6916): el borderRadius
  // de cada dataset es una función scriptable de Chart.js (context.dataIndex) que devuelve un
  // objeto por esquina ({topLeft, topRight, bottomLeft, bottomRight}, no un número plano) -- con
  // borderSkipped:false un número redondearía por igual las 4 esquinas de cada segmento. Regla real:
  // "Atención de tickets" (base del stack cuando tiene valor) siempre lleva radius abajo (toca el
  // eje X) y arriba solo si es el único segmento con valor; "Tareas del backlog" (tope del stack
  // cuando tiene valor) siempre lleva radius arriba y abajo solo si es el único segmento con valor
  // (sin "Atención de tickets" debajo). Cuando ambos tienen valor, la costura entre ambos (borde
  // inferior de backlog / borde superior de atención) queda siempre recta. Se resuelve acá invocando
  // la función directamente con los datasets reales devueltos por el SP, para cada uno de los 3
  // casos posibles por columna.
  const radiosResueltos = await page.evaluate(() => {
    const datasets = window.horasPorSemanaChart.data.datasets;
    const chart = window.horasPorSemanaChart;
    return datasets[0].data.map((_, dataIndex) => ({
      atencion: datasets[0].borderRadius({ dataIndex, chart }),
      backlog: datasets[1].borderRadius({ dataIndex, chart }),
    }));
  });
  for (let i = 0; i < radiosResueltos.length; i++) {
    const atencionTiene = datasets[0][i] > 0;
    const backlogTiene = datasets[1][i] > 0;
    const { atencion, backlog } = radiosResueltos[i];
    if (atencionTiene && backlogTiene) {
      // Ambos segmentos con valor: redondeo solo en los bordes externos del stack (arriba de
      // backlog, abajo de atención); la costura interna queda recta en ambos lados.
      expect(atencion.topLeft, `columna ${i} (ambos > 0) atención.topLeft`).toBe(0);
      expect(atencion.topRight, `columna ${i} (ambos > 0) atención.topRight`).toBe(0);
      expect(atencion.bottomLeft, `columna ${i} (ambos > 0) atención.bottomLeft`).toBeGreaterThan(0);
      expect(atencion.bottomRight, `columna ${i} (ambos > 0) atención.bottomRight`).toBeGreaterThan(0);
      expect(backlog.topLeft, `columna ${i} (ambos > 0) backlog.topLeft`).toBeGreaterThan(0);
      expect(backlog.topRight, `columna ${i} (ambos > 0) backlog.topRight`).toBeGreaterThan(0);
      expect(backlog.bottomLeft, `columna ${i} (ambos > 0) backlog.bottomLeft`).toBe(0);
      expect(backlog.bottomRight, `columna ${i} (ambos > 0) backlog.bottomRight`).toBe(0);
    } else if (backlogTiene) {
      // Solo "Tareas del backlog": barra simple, redondeada arriba y abajo.
      expect(backlog.topLeft, `columna ${i} (solo backlog) topLeft`).toBeGreaterThan(0);
      expect(backlog.topRight, `columna ${i} (solo backlog) topRight`).toBeGreaterThan(0);
      expect(backlog.bottomLeft, `columna ${i} (solo backlog) bottomLeft`).toBeGreaterThan(0);
      expect(backlog.bottomRight, `columna ${i} (solo backlog) bottomRight`).toBeGreaterThan(0);
    } else if (atencionTiene) {
      // Solo "Atención de tickets": barra simple, redondeada arriba y abajo.
      expect(atencion.topLeft, `columna ${i} (solo atención) topLeft`).toBeGreaterThan(0);
      expect(atencion.topRight, `columna ${i} (solo atención) topRight`).toBeGreaterThan(0);
      expect(atencion.bottomLeft, `columna ${i} (solo atención) bottomLeft`).toBeGreaterThan(0);
      expect(atencion.bottomRight, `columna ${i} (solo atención) bottomRight`).toBeGreaterThan(0);
    }
  }

  // La etiqueta de la semana actual (última fila devuelta por el SP, porque el SP las devuelve de
  // la más antigua a la más nueva) se distingue en negrita del resto -- ver
  // renderizarGraficoHorasPorSemana()/indiceSemanaActual, expuesto en window para no depender de
  // cómo Chart.js resuelve internamente la opción scriptable ticks.font.
  const indiceSemanaActual = await page.evaluate(() => window.horasPorSemanaIndiceSemanaActual);
  expect(indiceSemanaActual).toBe(filas.length - 1);

  // Mismo patrón que los badges Cerrados/Creados/Tareas de PANEL_TENDENCIA_7D en
  // abm/dashboardDesarrollo: badges clickeables en el header (inyectados por onLoad), no una
  // leyenda estática en el cuerpo del panel.
  const badgeAtencion = page.locator('#PANEL_HORAS_POR_SEMANA .badge[onclick*="toggleDatasetHoras(0"]');
  const badgeBacklog = page.locator('#PANEL_HORAS_POR_SEMANA .badge[onclick*="toggleDatasetHoras(1"]');
  await expect(badgeAtencion).toHaveText('Atención de tickets');
  await expect(badgeBacklog).toHaveText('Tareas del backlog');

  await badgeAtencion.click();
  const visibleTrasClick = await page.evaluate(() => window.horasPorSemanaChart.isDatasetVisible(0));
  expect(visibleTrasClick).toBe(false);

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('cambiar la selección del combo recalcula el panel "Horas por semana" con los datos del desarrollador elegido', async ({ page }) => {
  const erroresConsola = [];
  const respuestaInicial = esperarLlamadaHoras(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  await respuestaInicial;

  const respuestaCambio = esperarLlamadaHoras(page, COD_OTRO_DESARROLLADOR);
  await page.evaluate(
    ({ cod, alias }) => {
      JKSelectInstances['COMBO_DESARROLLADOR'].selectItem(cod, alias);
    },
    { cod: COD_OTRO_DESARROLLADOR, alias: ALIAS_OTRO_USUARIO }
  );

  const filas = await filasDesdeRespuestaWs(await respuestaCambio);
  expect(filas[0].RESULTADO).toBe(1);

  const datasets = await page.evaluate(() => window.horasPorSemanaChart.data.datasets.map((d) => d.data));
  expect(datasets[0]).toEqual(filas.map((f) => Number(f.HORAS_ATENCION_TICKETS) || 0));
  expect(datasets[1]).toEqual(filas.map((f) => Number(f.HORAS_TAREAS_BACKLOG) || 0));

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('carga inicial: el panel "En que se fue el tiempo" mantiene la barra segmentada superior y además muestra, por cada tipo de tarea real devuelto por PROC_GET_TIPOS_TAREA_DASH_X_DES, una fila con nombre/horas/porcentaje en la cabecera y una barra de progreso individual propia', async ({ page }) => {
  const erroresConsola = [];
  const respuestaTiposTarea = esperarLlamadaTiposTarea(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  const filas = await filasDesdeRespuestaWs(await respuestaTiposTarea);

  expect(filas[0].RESULTADO).toBe(1);
  expect(filas.length).toBeGreaterThan(0);

  const panel = page.locator('#PANEL_EN_QUE_SE_FUE_EL_TIEMPO');
  const totalHoras = filas.reduce((acumulado, fila) => acumulado + (Number(fila.HORAS) || 0), 0);

  // Change ba-panel-tiempo-fue-layout (tarea #6837): la barra horizontal segmentada superior
  // (0-100% compartida entre categorías) se mantiene a pedido del desarrollador -- un segmento por
  // categoría, proporcional a su % del total.
  const segmentos = panel.locator('.d-flex.rounded-3.overflow-hidden > div');
  await expect(segmentos).toHaveCount(filas.length);

  for (let i = 0; i < filas.length; i++) {
    const fila = filas[i];
    const { horasTexto, porcentajeTexto, porcentaje } = formatearHorasYPorcentajeFila(fila, totalHoras);
    // Escopada por fila (índice, mismo orden en que el SP -- ORDER BY NOMBRE -- y el JS las
    // renderizan) en vez de buscar el texto en todo el panel: con varios tipos de tarea en las
    // mismas horas/porcentaje para el usuario de prueba, el texto puede repetirse entre filas.
    const filaLi = panel.locator('ul.list-unstyled > li').nth(i);
    await expect(filaLi.locator('span.text-dark')).toHaveText(fila.NOMBRE);
    await expect(filaLi.locator('strong')).toHaveText(horasTexto);
    await expect(filaLi.locator('span.text-muted')).toHaveText(porcentajeTexto);

    // Columnas de ancho fijo (horas / porcentaje) para que ambas queden alineadas entre filas sin
    // importar la cantidad de dígitos de cada una (ver comentario en renderizarPanelEnQueSeFueElTiempo).
    const columnaHoras = filaLi.locator('strong').locator('xpath=..');
    const columnaPorcentaje = filaLi.locator('span.text-muted');
    await expect(columnaHoras).toHaveCSS('text-align', 'right');
    await expect(columnaPorcentaje).toHaveCSS('text-align', 'right');

    // Barra de progreso individual de la fila -- un solo `.progress-bar` propio con el `width`
    // igual al porcentaje de esa categoría, además de la segmentada de arriba.
    const barraFila = filaLi.locator('.progress-bar');
    await expect(barraFila).toHaveCount(1);
    await expect(barraFila).toHaveAttribute('style', new RegExp('width:\\s*' + porcentaje + '%'));

    const colorEsperado = COLORES_TIPO_TAREA[fila.NOMBRE] || COLOR_TIPO_TAREA_FALLBACK;
    await expect(barraFila).toHaveAttribute('style', new RegExp('background-color:\\s*' + colorEsperado, 'i'));
  }

  // No deben quedar más filas renderizadas que las que devolvió el procedure.
  await expect(panel.locator('ul.list-unstyled > li')).toHaveCount(filas.length);

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('cambiar la selección del combo recalcula el panel "En que se fue el tiempo" con los datos del desarrollador elegido', async ({ page }) => {
  const erroresConsola = [];
  const respuestaInicial = esperarLlamadaTiposTarea(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  await respuestaInicial;

  const respuestaCambio = esperarLlamadaTiposTarea(page, COD_OTRO_DESARROLLADOR);
  await page.evaluate(
    ({ cod, alias }) => {
      JKSelectInstances['COMBO_DESARROLLADOR'].selectItem(cod, alias);
    },
    { cod: COD_OTRO_DESARROLLADOR, alias: ALIAS_OTRO_USUARIO }
  );

  const filas = await filasDesdeRespuestaWs(await respuestaCambio);
  expect(filas[0].RESULTADO).toBe(1);

  const panel = page.locator('#PANEL_EN_QUE_SE_FUE_EL_TIEMPO');
  const totalHoras = filas.reduce((acumulado, fila) => acumulado + (Number(fila.HORAS) || 0), 0);
  for (let i = 0; i < filas.length; i++) {
    const filaLi = panel.locator('ul.list-unstyled > li').nth(i);
    const { horasTexto, porcentajeTexto } = formatearHorasYPorcentajeFila(filas[i], totalHoras);
    await expect(filaLi.locator('span.text-dark')).toHaveText(filas[i].NOMBRE);
    await expect(filaLi.locator('strong')).toHaveText(horasTexto);
    await expect(filaLi.locator('span.text-muted')).toHaveText(porcentajeTexto);
  }

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('carga inicial: el panel "Tickets donde es responsable" refleja los valores reales devueltos por PROC_GET_TICK_RESP_DASH_X_DES, en col-6 con estilo stat-card', async ({ page }) => {
  const erroresConsola = [];
  const respuestaTicketsResponsable = esperarLlamadaTicketsResponsable(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  const datos = (await filasDesdeRespuestaWs(await respuestaTicketsResponsable))[0];

  expect(datos.RESULTADO).toBe(1);

  const panel = page.locator('[data-nombre_control="PANEL - #PANEL_TICKETS_RESPONSABLE"]');
  await expect(panel).toHaveClass(/col-md-6/);

  await expect(page.locator('#ticket-resp-abiertos-hoy')).toHaveText(`${datos.ABIERTOS_HOY} abiertos hoy`);
  await expect(page.locator('#ticket-resp-esperan-respuesta')).toHaveText(String(datos.ESPERAN_RESPUESTA));
  await expect(page.locator('#ticket-resp-con-tarea-curso')).toHaveText(String(datos.CON_TAREA_EN_CURSO));
  await expect(page.locator('#ticket-resp-esperan-cliente')).toHaveText(String(datos.ESPERAN_CLIENTE));

  // No deben quedar los literales mock originales de la versión con datos de ejemplo.
  await expect(page.locator('#ticket-resp-abiertos-hoy')).not.toHaveText('4 abiertos hoy');
  await expect(page.locator('#ticket-resp-tiempo-promedio')).not.toHaveText('3,5 h');

  if (datos.TIEMPO_PROM_PRIMERA_RESP_HS == null) {
    await expect(page.locator('#ticket-resp-tiempo-promedio')).toHaveText('-');
  } else {
    await expect(page.locator('#ticket-resp-tiempo-promedio')).toHaveText(
      Number(datos.TIEMPO_PROM_PRIMERA_RESP_HS).toFixed(1).replace('.', ',') + ' h'
    );
    // Signo/color del comparativo según si el promedio reciente es peor (rojo, "+") o mejor/igual
    // (verde, "-") que el promedio histórico del desarrollador.
    const comparativo = page.locator('#ticket-resp-tiempo-promedio-comparativo');
    if (datos.DELTA_VS_PROMEDIO_HS == null || Number(datos.DELTA_VS_PROMEDIO_HS) === 0) {
      await expect(comparativo).toHaveText('');
    } else if (Number(datos.DELTA_VS_PROMEDIO_HS) > 0) {
      await expect(comparativo).toHaveClass(/text-danger/);
      await expect(comparativo).toContainText('+');
    } else {
      await expect(comparativo).toHaveClass(/text-success/);
      await expect(comparativo).toContainText('-');
    }
  }

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('cambiar la selección del combo recalcula el panel "Tickets donde es responsable" con los datos del desarrollador elegido', async ({ page }) => {
  const erroresConsola = [];
  const respuestaInicial = esperarLlamadaTicketsResponsable(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  await respuestaInicial;

  const respuestaCambio = esperarLlamadaTicketsResponsable(page, COD_OTRO_DESARROLLADOR);
  await page.evaluate(
    ({ cod, alias }) => {
      JKSelectInstances['COMBO_DESARROLLADOR'].selectItem(cod, alias);
    },
    { cod: COD_OTRO_DESARROLLADOR, alias: ALIAS_OTRO_USUARIO }
  );

  const datos = (await filasDesdeRespuestaWs(await respuestaCambio))[0];
  expect(datos.RESULTADO).toBe(1);
  await expect(page.locator('#ticket-resp-abiertos-hoy')).toHaveText(`${datos.ABIERTOS_HOY} abiertos hoy`);
  await expect(page.locator('#ticket-resp-esperan-respuesta')).toHaveText(String(datos.ESPERAN_RESPUESTA));
  await expect(page.locator('#ticket-resp-con-tarea-curso')).toHaveText(String(datos.CON_TAREA_EN_CURSO));
  await expect(page.locator('#ticket-resp-esperan-cliente')).toHaveText(String(datos.ESPERAN_CLIENTE));

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('las 3 stat-cards del panel "Tickets donde es responsable" usan data-stat-metrica y no tienen border-top inline', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  const cards = page.locator('#PANEL_TICKETS_RESPONSABLE .stat-card');
  await expect(cards).toHaveCount(3);

  const atributos = await cards.evaluateAll((els) =>
    els.map((el) => ({ metrica: el.getAttribute('data-stat-metrica'), style: el.getAttribute('style') }))
  );
  for (const { metrica, style } of atributos) {
    expect(metrica).toBeTruthy();
    expect(style || '').not.toMatch(/border-top/);
  }
  expect(new Set(atributos.map((a) => a.metrica)).size).toBe(3);

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('carga inicial: el panel "Sus tareas del backlog" refleja los valores reales devueltos por PROC_GET_BACKLOG_DASH_X_DES, en col-6, con 3 estados ("Pendiente por iniciar"/"Iniciado"/"Reabierta", ya no "Bloqueada"), color vía data-stat-metrica y el ícono antes del link al tablero', async ({ page }) => {
  const erroresConsola = [];
  const respuestaBacklog = esperarLlamadaBacklog(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  const datos = (await filasDesdeRespuestaWs(await respuestaBacklog))[0];

  expect(datos.RESULTADO).toBe(1);

  const panel = page.locator('[data-nombre_control="PANEL - #PANEL_TAREAS_BACKLOG"]');
  await expect(panel).toHaveClass(/col-md-6/);

  // Valores reales, no los de ejemplo hardcodeados (5/4/1) de la versión anterior -- y ya no existe
  // ningún elemento "Bloqueada".
  await expect(page.locator('#backlog-pendiente-iniciar')).toHaveText(String(datos.PENDIENTE_POR_INICIAR));
  await expect(page.locator('#backlog-iniciado')).toHaveText(String(datos.INICIADO));
  await expect(page.locator('#backlog-reabierta')).toHaveText(String(datos.REABIERTA));
  await expect(page.locator('#backlog-bloqueada')).toHaveCount(0);

  // Texto auxiliar: "N tareas - X en curso" (change ba-corregir-conteo-tareas-dashboard-
  // desarrollador, tarea #6942) -- ya no hay ningún límite de ejemplo hardcodeado, X es
  // EN_CURSO real devuelto por el SP, y N (TOTAL_TAREAS) ya suma las 4 categorías.
  await expect(page.locator('#backlog-total-tareas')).toHaveText(`${datos.TOTAL_TAREAS} tareas - ${datos.EN_CURSO} en curso`);
  await expect(page.locator('#backlog-total-tareas')).not.toContainText('límite de 4 en curso');

  const cards = panel.locator('.stat-card');
  await expect(cards).toHaveCount(3);
  const atributos = await cards.evaluateAll((els) =>
    els.map((el) => ({ metrica: el.getAttribute('data-stat-metrica'), style: el.getAttribute('style') }))
  );
  for (const { metrica, style } of atributos) {
    expect(metrica).toBeTruthy();
    expect(style || '').not.toMatch(/border-top/);
  }
  expect(new Set(atributos.map((a) => a.metrica)).size).toBe(3);

  const linkTablero = page.locator('#link-ver-tablero-tareas');
  await expect(linkTablero).toBeVisible();
  await expect(linkTablero).toContainText('Ver en el tablero de tareas');
  await expect(linkTablero).not.toContainText('→');
  await expect(linkTablero.locator('.icon-corner-down-right')).toHaveCount(1);
  // Change ba-redirigir-link-tablero-tareas-backlog: para un admin, el link ya sale con el
  // filtro de desarrollador del seleccionado en el combo -- en la carga inicial es el propio
  // desarrollador de la sesión (BAUTISTAR, COD_DESARROLLADOR=170421, ver
  // abrirDashboardComoAdmin), no `/abm/misTareas` sin query string.
  await expect(linkTablero).toHaveAttribute('href', '/abm/misTareas?desarrollador=170421&desarrolladorNombre=BAUTISTAR');
  await expect(linkTablero.locator('xpath=..')).not.toHaveClass(/border-top/);

  // Ícono y texto en la misma línea siempre (d-inline-flex align-items-center, no depende de que
  // el ícono entre "por casualidad" en el ancho disponible) -- se verifica comparando la posición
  // vertical (top) del ícono y del nodo de texto dentro del link.
  const { topIcono, topTexto } = await linkTablero.evaluate((a) => {
    const icono = a.querySelector('.icon-corner-down-right').getBoundingClientRect();
    const rangoTexto = document.createRange();
    const nodoTexto = Array.from(a.childNodes).find((n) => n.nodeType === Node.TEXT_NODE && n.textContent.trim());
    rangoTexto.selectNodeContents(nodoTexto);
    const texto = rangoTexto.getBoundingClientRect();
    return { topIcono: icono.top, topTexto: texto.top };
  });
  expect(Math.abs(topIcono - topTexto)).toBeLessThan(2);

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('cambiar la selección del combo recalcula el panel "Sus tareas del backlog" con los datos del desarrollador elegido', async ({ page }) => {
  const erroresConsola = [];
  const respuestaInicial = esperarLlamadaBacklog(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  await respuestaInicial;

  const respuestaCambio = esperarLlamadaBacklog(page, COD_OTRO_DESARROLLADOR);
  await page.evaluate(
    ({ cod, alias }) => {
      JKSelectInstances['COMBO_DESARROLLADOR'].selectItem(cod, alias);
    },
    { cod: COD_OTRO_DESARROLLADOR, alias: ALIAS_OTRO_USUARIO }
  );

  const datos = (await filasDesdeRespuestaWs(await respuestaCambio))[0];
  expect(datos.RESULTADO).toBe(1);
  await expect(page.locator('#backlog-pendiente-iniciar')).toHaveText(String(datos.PENDIENTE_POR_INICIAR));
  await expect(page.locator('#backlog-iniciado')).toHaveText(String(datos.INICIADO));
  await expect(page.locator('#backlog-reabierta')).toHaveText(String(datos.REABIERTA));
  await expect(page.locator('#backlog-total-tareas')).toHaveText(`${datos.TOTAL_TAREAS} tareas - ${datos.EN_CURSO} en curso`);

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

// Change ba-corregir-conteo-tareas-dashboard-desarrollador (tarea #6942): TOTAL_TAREAS ahora suma
// también EN_CURSO (asignaciones con un registro abierto en HORARIOS_DESARROLLADORES).
test('el texto auxiliar del panel "Sus tareas del backlog" suma las 4 categorías en el total y muestra el conteo real de "en curso"', async ({ page }) => {
  const erroresConsola = [];
  const respuestaBacklog = esperarLlamadaBacklog(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  const datos = (await filasDesdeRespuestaWs(await respuestaBacklog))[0];

  expect(datos.RESULTADO).toBe(1);
  const sumaEsperada =
    Number(datos.PENDIENTE_POR_INICIAR) + Number(datos.INICIADO) + Number(datos.REABIERTA) + Number(datos.EN_CURSO);
  expect(Number(datos.TOTAL_TAREAS)).toBe(sumaEsperada);
  await expect(page.locator('#backlog-total-tareas')).toHaveText(`${datos.TOTAL_TAREAS} tareas - ${datos.EN_CURSO} en curso`);

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

// Mientras el webservice todavía no respondió, el texto auxiliar debe mostrar "-" para N y X, nunca
// un número ficticio (ni el límite hardcodeado que tenía antes de este change).
test('antes de que responda el webservice, el texto auxiliar del panel "Sus tareas del backlog" arranca en "-" para N y X, nunca con datos ficticios', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  const response = await page.request.get(page.url());
  const html = await response.text();
  expect(html).toContain('id="backlog-total-tareas">- tareas - - en curso<');
  expect(html).not.toContain('límite de 4 en curso');

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

// Change ba-redirigir-link-tablero-tareas-backlog (tarea JKmate #6882): el link "Ver en el
// tablero de tareas" navega con el filtro de desarrollador del combo cuando el usuario es admin,
// en vez de ir siempre a /abm/misTareas sin filtro.
test('admin: seleccionar un desarrollador distinto en el combo actualiza el href del link al tablero con ese COD_DESARROLLADOR (no el COD_USUARIO)', async ({ page }) => {
  const erroresConsola = [];
  const respuestaInicial = esperarLlamadaBacklog(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  await respuestaInicial;

  const linkTablero = page.locator('#link-ver-tablero-tareas');
  await expect(linkTablero).toHaveAttribute('href', '/abm/misTareas?desarrollador=170421&desarrolladorNombre=BAUTISTAR');

  const respuestaCambio = esperarLlamadaBacklog(page, COD_OTRO_DESARROLLADOR);
  await page.evaluate(
    ({ cod, alias }) => {
      JKSelectInstances['COMBO_DESARROLLADOR'].selectItem(cod, alias);
    },
    { cod: COD_OTRO_DESARROLLADOR, alias: ALIAS_OTRO_USUARIO }
  );
  await respuestaCambio;

  await expect(linkTablero).toHaveAttribute(
    'href',
    `/abm/misTareas?desarrollador=${COD_OTRO_DESARROLLADOR}&desarrolladorNombre=${ALIAS_OTRO_USUARIO}`
  );

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('no-admin: el link al tablero de tareas sigue apuntando a /abm/misTareas sin ningún parámetro', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  const linkTablero = page.locator('#link-ver-tablero-tareas');
  await expect(linkTablero).toBeVisible();
  await expect(linkTablero).toHaveAttribute('href', '/abm/misTareas');

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('los paneles "Tickets donde es responsable" y "Sus tareas del backlog" tienen la misma altura (md+)', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);
  await page.setViewportSize({ width: 1280, height: 900 });

  const alturaResponsable = await page.locator('#PANEL_TICKETS_RESPONSABLE').evaluate((el) => el.getBoundingClientRect().height);
  const alturaBacklog = await page.locator('#PANEL_TAREAS_BACKLOG').evaluate((el) => el.getBoundingClientRect().height);
  expect(Math.abs(alturaResponsable - alturaBacklog)).toBeLessThan(1);

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('carga inicial: el panel "Cumplimiento" ocupa el ancho completo (col-12), al final, sin selector de periodo y con los valores reales devueltos por PROC_GET_CUMPLIM_DASH_X_DES', async ({ page }) => {
  const erroresConsola = [];
  const respuestaCumplimiento = esperarLlamadaCumplimiento(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  const datos = (await filasDesdeRespuestaWs(await respuestaCumplimiento))[0];

  expect(datos.RESULTADO).toBe(1);

  const panel = page.locator('[data-nombre_control="PANEL - #PANEL_CUMPLIMIENTO"]');
  await expect(panel).toHaveClass(/col-md-12/);

  // Change ba-panel-cumplimiento-statcards: el selector segmentado de rango (sin función real, no
  // recalculaba nada) se quita del panel por completo.
  await expect(panel.locator('#selector-periodo-cumplimiento')).toHaveCount(0);
  await expect(panel.locator('.selector-mostrar-grupo')).toHaveCount(0);

  const pctEsperado = Math.round(datos.PCT_CUMPLIMIENTO || 0) + '%';
  await expect(page.locator('#cumplimiento-pct')).toHaveText(pctEsperado);
  await expect(page.locator('#cumplimiento-pct-detalle')).toHaveText(`${datos.TAREAS_CUMPLIDAS} de ${datos.TAREAS_CON_COMPROMISO} tareas`);
  await expect(page.locator('#cumplimiento-tareas-vencidas')).toHaveText(String(datos.TAREAS_VENCIDAS));
  await expect(page.locator('#cumplimiento-tickets-sin-responder')).toHaveText(String(datos.TICKETS_SIN_RESPUESTA_2D));

  // No deben quedar los valores de ejemplo hardcodeados de la versión anterior a este change.
  await expect(page.locator('#cumplimiento-pct')).not.toHaveText('92%');
  await expect(page.locator('#cumplimiento-pct-detalle')).not.toHaveText('11 de 12 tareas');

  // El width de la barra de progreso también refleja el % real (ya no queda fijo en 92%, ver fix
  // de ba-cumplimiento-dashboard-x-desarrollador).
  const widthBarra = await panel.locator('.progress-bar').evaluate((el) => el.style.width);
  expect(widthBarra).toBe(pctEsperado);

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('antes de que responda el webservice, el panel "Cumplimiento" arranca en "-" y con la barra de progreso en 0%, nunca con datos ficticios', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  // Se verifica el estado inicial del control (antes de cualquier respuesta de
  // PROC_GET_CUMPLIM_DASH_X_DES) leyendo form.html compilado -- abrirDashboard ya esperó a que la
  // página cargue, así que para capturar el estado "sin dato todavía" se lee el HTML servido crudo
  // en vez de depender de una carrera contra la respuesta real del webservice.
  const response = await page.request.get(page.url());
  const html = await response.text();
  expect(html).toContain('id="cumplimiento-pct">-<');
  expect(html).toContain('id="cumplimiento-pct-detalle">-<');
  expect(html).toContain('id="cumplimiento-tareas-vencidas">-<');
  expect(html).toContain('id="cumplimiento-tickets-sin-responder">-<');
  expect(html).toMatch(/class="progress-bar" style="width:0%/);

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('cambiar la selección del combo recalcula el panel "Cumplimiento" con los datos del desarrollador elegido', async ({ page }) => {
  const erroresConsola = [];
  const respuestaInicial = esperarLlamadaCumplimiento(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  await respuestaInicial;

  const respuestaCambio = esperarLlamadaCumplimiento(page, COD_OTRO_DESARROLLADOR);
  await page.evaluate(
    ({ cod, alias }) => {
      JKSelectInstances['COMBO_DESARROLLADOR'].selectItem(cod, alias);
    },
    { cod: COD_OTRO_DESARROLLADOR, alias: ALIAS_OTRO_USUARIO }
  );

  const datos = (await filasDesdeRespuestaWs(await respuestaCambio))[0];
  expect(datos.RESULTADO).toBe(1);

  const pctEsperado = Math.round(datos.PCT_CUMPLIMIENTO || 0) + '%';
  await expect(page.locator('#cumplimiento-pct')).toHaveText(pctEsperado);
  await expect(page.locator('#cumplimiento-pct-detalle')).toHaveText(`${datos.TAREAS_CUMPLIDAS} de ${datos.TAREAS_CON_COMPROMISO} tareas`);
  await expect(page.locator('#cumplimiento-tareas-vencidas')).toHaveText(String(datos.TAREAS_VENCIDAS));
  await expect(page.locator('#cumplimiento-tickets-sin-responder')).toHaveText(String(datos.TICKETS_SIN_RESPUESTA_2D));

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('las 2 stat-cards nuevas del panel "Cumplimiento" ("tareas vencidas hoy", "tickets sin respuesta +2 días") usan data-stat-metrica sin color inline, ya no hay barra de progreso para esas dos métricas, y el panel tiene padding horizontal visible', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);

  const panel = page.locator('#PANEL_CUMPLIMIENTO');
  const cards = panel.locator('.stat-card');
  await expect(cards).toHaveCount(2);

  const atributos = await cards.evaluateAll((els) =>
    els.map((el) => ({ metrica: el.getAttribute('data-stat-metrica'), style: el.getAttribute('style') }))
  );
  for (const { metrica, style } of atributos) {
    expect(metrica).toBeTruthy();
    expect(style || '').not.toMatch(/color:/);
  }
  expect(atributos.map((a) => a.metrica).sort()).toEqual([
    'cumplimiento-tareas-vencidas',
    'cumplimiento-tickets-sin-respuesta',
  ]);

  // El % de cumplimiento conserva su propia barra de progreso (fuera de alcance de este change) --
  // dentro del panel debe quedar exactamente esa, ninguna más (antes había 3: una por métrica).
  await expect(panel.locator('.progress-bar')).toHaveCount(1);

  // Padding horizontal visible en el contenido del HTMLBOX (antes solo tenía padding vertical
  // heredado del card-body, sin padding horizontal propio).
  const paddingIzquierdo = await page.locator('#HTMLBOX_CUMPLIMIENTO > div').first().evaluate((el) => parseFloat(getComputedStyle(el).paddingLeft));
  expect(paddingIzquierdo).toBeGreaterThan(0);

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

// Change ba-dashboarddetalledesarrollador-panel-tiempo-ui (tarea JKmate #6908): la barra
// segmentada superior (`.d-flex.rounded-3.overflow-hidden`) queda oculta con `d-none` -- sigue
// existiendo en el DOM (y repintándose con sus segmentos, ver test de arriba) pero no debe ser
// visible -- el HTMLBOX gana padding propio (`p-3`) y cada fila del listado muestra un dot de color
// como columna propia a la izquierda de TODO el bloque nombre+barra (no solo del nombre): el dot es
// hermano del `div.flex-grow-1` que agrupa el header (nombre + horas/%) y la barra de progreso de
// esa fila, no un elemento inline dentro del span del nombre.
test('el panel "En que se fue el tiempo" oculta la barra segmentada superior, tiene padding propio y cada fila muestra un dot de color en su propia columna, a la izquierda del nombre y su barra de progreso', async ({ page }) => {
  const erroresConsola = [];
  const respuestaTiposTarea = esperarLlamadaTiposTarea(page);
  await abrirDashboardComoAdmin(page, erroresConsola);
  const filas = await filasDesdeRespuestaWs(await respuestaTiposTarea);

  expect(filas[0].RESULTADO).toBe(1);
  expect(filas.length).toBeGreaterThan(0);

  const htmlbox = page.locator('#HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO');
  await expect(htmlbox).toHaveClass(/p-3/);

  const barraSegmentada = htmlbox.locator('.d-flex.rounded-3.overflow-hidden');
  await expect(barraSegmentada).toHaveClass(/d-none/);
  await expect(barraSegmentada).not.toBeVisible();

  const panel = page.locator('#PANEL_EN_QUE_SE_FUE_EL_TIEMPO');
  for (let i = 0; i < filas.length; i++) {
    const fila = filas[i];
    const filaLi = panel.locator('ul.list-unstyled > li').nth(i);

    // El dot es hijo directo del wrapper de la fila (`li > div`), hermano del bloque
    // `div.flex-grow-1` que agrupa nombre + barra -- no está dentro de span.text-dark.
    const filaWrapper = filaLi.locator('> div');
    const dot = filaWrapper.locator('> span.rounded-circle');
    await expect(dot).toHaveCount(1);

    const bloqueNombreYBarra = filaWrapper.locator('> div.flex-grow-1');
    await expect(bloqueNombreYBarra).toHaveCount(1);
    await expect(bloqueNombreYBarra.locator('span.text-dark')).toHaveText(fila.NOMBRE);

    const colorEsperado = COLORES_TIPO_TAREA[fila.NOMBRE] || COLOR_TIPO_TAREA_FALLBACK;
    await expect(dot).toHaveAttribute('style', new RegExp('background-color:\\s*' + colorEsperado, 'i'));

    // La barra de progreso de la fila vive dentro del mismo bloque que el nombre (debajo), no al
    // lado del dot -- confirma el layout [dot][nombre arriba / barra abajo].
    const barraFila = bloqueNombreYBarra.locator('.progress-bar');
    await expect(barraFila).toHaveCount(1);

    // El resto del contenido de la fila (horas/porcentaje/barra) se mantiene intacto.
    const { horasTexto, porcentajeTexto, porcentaje } = formatearHorasYPorcentajeFila(
      fila,
      filas.reduce((acumulado, f) => acumulado + (Number(f.HORAS) || 0), 0)
    );
    await expect(filaLi.locator('strong')).toHaveText(horasTexto);
    await expect(filaLi.locator('span.text-muted')).toHaveText(porcentajeTexto);
    await expect(barraFila).toHaveAttribute('style', new RegExp('width:\\s*' + porcentaje + '%'));
  }

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

test('los paneles "Horas por semana" y "En que se fue el tiempo" tienen la misma altura (md+)', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboard(page, erroresConsola);
  await page.setViewportSize({ width: 1280, height: 900 });

  const alturaHoras = await page.locator('#PANEL_HORAS_POR_SEMANA').evaluate((el) => el.getBoundingClientRect().height);
  const alturaTiempo = await page.locator('#PANEL_EN_QUE_SE_FUE_EL_TIEMPO').evaluate((el) => el.getBoundingClientRect().height);
  expect(Math.abs(alturaHoras - alturaTiempo)).toBeLessThan(1);

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

// La Plantilla "Portal de Tickets" dispara llamadas propias de shell en TODA pantalla (widgets
// genéricos de panel/usuario/agenda, confirmado en vivo -- ninguno relacionado con los paneles de
// este dashboard). Desde ba-cumplimiento-dashboard-x-desarrollador ya no queda ningún panel
// hardcodeado en el formulario: las 5 stat cards (PROC_GET_RESUMEN_DASH_X_DES), "Horas por semana"
// (PROC_LIST_HORAS_AGENDA_SEM), "En que se fue el tiempo" (PROC_GET_TIPOS_TAREA_DASH_X_DES),
// "Tickets donde es responsable" (PROC_GET_TICK_RESP_DASH_X_DES), "Sus tareas del backlog"
// (PROC_GET_BACKLOG_DASH_X_DES) y "Cumplimiento" (PROC_GET_CUMPLIM_DASH_X_DES, desde este change)
// consultan todos datos reales.
const METODOS_PERMITIDOS = [
  'PROC_GET_PANEL_X_USU_WIDGET',
  'PROC_GET_SAC_USUARIO_WIDGET',
  'PROC_GET_AGENDAS_EVENTOS_WIDGET',
  'PROC_GET_USUARIO_X_COD',
  'PROC_GET_FORMATO__MONEDA',
  'getNovedades',
  'PROC_GET_RESUMEN_DASH_X_DES',
  'PROC_LIST_HORAS_AGENDA_SEM',
  'PROC_GET_TIPOS_TAREA_DASH_X_DES',
  'PROC_GET_TICK_RESP_DASH_X_DES',
  'PROC_GET_BACKLOG_DASH_X_DES',
  'PROC_GET_CUMPLIM_DASH_X_DES',
];

test('ningún panel invoca un webservice fuera de lo esperado (todos los paneles del dashboard consultan datos reales, sin hardcode)', async ({ page }) => {
  const llamadas = [];
  page.on('request', (req) => {
    if (req.url().includes('/webservice/wsmetodo')) {
      const postData = req.postData() || '';
      const match = postData.match(/_nombreMetodo_=([^&]+)/);
      llamadas.push(match ? decodeURIComponent(match[1]) : postData);
    }
  });

  const erroresConsola = [];
  await abrirDashboardComoAdmin(page, erroresConsola);
  await page.waitForTimeout(1000);

  const llamadasNoPermitidas = llamadas.filter((metodo) => !METODOS_PERMITIDOS.includes(metodo));
  expect(llamadasNoPermitidas, `llamadas a webservice ajenas a lo esperado: ${llamadasNoPermitidas.join(' | ')}`).toHaveLength(0);
  expect(llamadas).toContain('PROC_GET_RESUMEN_DASH_X_DES');
  expect(llamadas).toContain('PROC_LIST_HORAS_AGENDA_SEM');
  expect(llamadas).toContain('PROC_GET_TIPOS_TAREA_DASH_X_DES');
  expect(llamadas).toContain('PROC_GET_TICK_RESP_DASH_X_DES');
  expect(llamadas).toContain('PROC_GET_BACKLOG_DASH_X_DES');
  expect(llamadas).toContain('PROC_GET_CUMPLIM_DASH_X_DES');
  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});

// Change ba-spinner-dashboard-detalle-desarrollador (tarea JKmate #6944): cada uno de los 6
// paneles muestra el overlay de carga estándar (mostrarSpinnerCarga/ocultarSpinnerCarga, misma
// clase ".spinner-carga-overlay" que ya usa abm/dashboardDesarrollo, ver
// JK3-ADA/Plantillas/Portal de Tickets/plantilla.js) mientras su webservice está en vuelo -- acá se
// demora la respuesta de cada SP con page.route para poder observar el overlay en pantalla antes de
// que se resuelva.
const PANELES_CON_SPINNER = [
  { metodo: 'PROC_GET_RESUMEN_DASH_X_DES', htmlbox: '#HTMLBOX_STAT_CARDS_RESUMEN' },
  { metodo: 'PROC_LIST_HORAS_AGENDA_SEM', htmlbox: '#HTMLBOX_HORAS_POR_SEMANA' },
  { metodo: 'PROC_GET_TIPOS_TAREA_DASH_X_DES', htmlbox: '#HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO' },
  { metodo: 'PROC_GET_TICK_RESP_DASH_X_DES', htmlbox: '#HTMLBOX_TICKETS_RESPONSABLE' },
  { metodo: 'PROC_GET_BACKLOG_DASH_X_DES', htmlbox: '#HTMLBOX_TAREAS_BACKLOG' },
  { metodo: 'PROC_GET_CUMPLIM_DASH_X_DES', htmlbox: '#HTMLBOX_CUMPLIMIENTO' },
];

// Demora la respuesta real del método indicado (deja pasar el resto sin tocar) para poder observar
// el spinner mientras la llamada está en vuelo -- misma técnica de page.route que ya usan otros
// specs de este repo para simular latencia puntual de un webservice.
async function demorarRespuestaWebservice(page, metodo, demoraMs) {
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';
    if (postData.includes('_nombreMetodo_=' + metodo)) {
      await new Promise((resolve) => setTimeout(resolve, demoraMs));
    }
    await route.continue();
  });
}

function esperarLlamadaGenerica(page, metodo, codDesarrollador) {
  return page.waitForResponse((res) => {
    if (!res.url().includes('/webservice/wsmetodo')) return false;
    const postData = res.request().postData() || '';
    if (!postData.includes('_nombreMetodo_=' + metodo)) return false;
    if (codDesarrollador === undefined) return true;
    return postData.includes(String(codDesarrollador));
  });
}

for (const { metodo, htmlbox } of PANELES_CON_SPINNER) {
  test(`el panel con ${htmlbox} muestra el spinner de carga mientras ${metodo} está en vuelo y lo oculta al resolver`, async ({ page }) => {
    const erroresConsola = [];
    await demorarRespuestaWebservice(page, metodo, 1000);

    const respuesta = esperarLlamadaGenerica(page, metodo);
    // No se espera (await) la carga completa acá -- `abrirDashboardComoAdmin` navega con
    // `waitUntil: 'networkidle'`, que no resuelve hasta que la red queda quieta, es decir DESPUÉS
    // de que la respuesta demorada ya llegó y el spinner ya se ocultó. Se dispara sin esperar para
    // poder observar el overlay mientras la respuesta todavía está en vuelo.
    const cargaPromise = abrirDashboardComoAdmin(page, erroresConsola);

    // Mientras la respuesta está demorada (1000ms), el overlay ya debe estar visible -- timeout
    // generoso (15s) porque todavía hay que completar el login + las 2 navegaciones previas de
    // `abrirDashboardComoAdmin` antes de que el formulario dispare esta llamada en particular.
    await expect(page.locator(htmlbox + ' .spinner-carga-overlay')).toBeVisible({ timeout: 15000 });

    await respuesta;
    await expect(page.locator(htmlbox + ' .spinner-carga-overlay')).toHaveCount(0);
    await cargaPromise;

    const inesperados = erroresConsolaInesperados(erroresConsola);
    expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
  });
}

test('cambiar la selección del combo vuelve a mostrar los 6 spinners de carga durante el refresco, no solo en la carga inicial', async ({ page }) => {
  const erroresConsola = [];
  const respuestasIniciales = Promise.all(PANELES_CON_SPINNER.map(({ metodo }) => esperarLlamadaGenerica(page, metodo)));
  await abrirDashboardComoAdmin(page, erroresConsola);
  await respuestasIniciales;

  // Ninguno debe quedar visible una vez resueltas todas las cargas iniciales.
  for (const { htmlbox } of PANELES_CON_SPINNER) {
    await expect(page.locator(htmlbox + ' .spinner-carga-overlay')).toHaveCount(0);
  }

  // Demora las 6 respuestas del refresco disparado por el cambio de desarrollador para poder
  // observar los 6 overlays reaparecidos al mismo tiempo.
  for (const { metodo } of PANELES_CON_SPINNER) {
    await demorarRespuestaWebservice(page, metodo, 1000);
  }

  const respuestasCambio = Promise.all(
    PANELES_CON_SPINNER.map(({ metodo }) => esperarLlamadaGenerica(page, metodo, COD_OTRO_DESARROLLADOR))
  );
  await page.evaluate(
    ({ cod, alias }) => {
      JKSelectInstances['COMBO_DESARROLLADOR'].selectItem(cod, alias);
    },
    { cod: COD_OTRO_DESARROLLADOR, alias: ALIAS_OTRO_USUARIO }
  );

  for (const { htmlbox } of PANELES_CON_SPINNER) {
    await expect(page.locator(htmlbox + ' .spinner-carga-overlay')).toBeVisible();
  }

  await respuestasCambio;

  for (const { htmlbox } of PANELES_CON_SPINNER) {
    await expect(page.locator(htmlbox + ' .spinner-carga-overlay')).toHaveCount(0);
  }

  const inesperados = erroresConsolaInesperados(erroresConsola);
  expect(inesperados, `errores de consola: ${inesperados.join(' | ')}`).toHaveLength(0);
});
