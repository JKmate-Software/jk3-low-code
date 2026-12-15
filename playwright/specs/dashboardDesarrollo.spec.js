const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-dashboard-desarrollo-estadisticas-equipo (ver openspec/changes/
// ba-dashboard-desarrollo-estadisticas-equipo). Cubre el dashboard de estadísticas del equipo de
// desarrollo (170421184-dashboardDesarrollo): encabezado estándar, los 3 bloques de datos ya
// resueltos en este change (resumen del día, tendencia 7 días y tiempo de resolución) y que los 2
// gráficos Chart.js renderizan sin error de consola.
//
// PANEL_SALUD_BACKLOG y PANEL_CALIDAD NO se cubren acá a propósito -- sus stored procedures no se
// escribieron por falta de fecha de vencimiento de tarea y de umbral de SLA en el esquema real, sus
// htmlbox siguen con el placeholder vacío (ver tasks.md sección 3 y la tarea derivada
// COD_ASIGNACION_JK3 5990, COD_DESARROLLADOR 170421).
//
// Change: ba-fix-dashboard-desarrollo-reconocimiento-semana (ver openspec/changes/
// ba-fix-dashboard-desarrollo-reconocimiento-semana). El bloque "Reconocimiento de la semana" (el
// 6to de los 6 del mockup) SÍ se cubre acá: la demora original (+30s a ~1min, confirmada contra
// MON$STATEMENTS que no era un problema de la query en sí) resultó ser la sub-query de
// RACHA_DIAS_SIN_REAPERTURAS, la única sin acotar por fecha (full-scan de DET_RECLAMOS_CLIENTES) --
// y con el criterio de "reapertura" actual no hay ningún ticket que matchee en toda la historia de
// esta instancia, así que PROC_GET_DASH_DES_RECONOC la hardcodea en -1 en vez de calcularla (ver
// design.md del change para el detalle completo, incluido un intento de fix descartado -- partir el
// procedure en dos por tipo de columna -- que no resolvía la demora real).
//
// Change: ba-fix-ventana-semana-reconocimiento-dashboard-desarrollo (tarea JKmate #6057).
// PROC_GET_DASH_DES_RECONOC pasó de una ventana móvil de últimos 7 días a la semana calendario
// actual (lunes a domingo) para "Mejor Desarrollador" y "Destrabó el más viejo"; el copy de "sin
// datos" de este último ahora dice "esta semana" en vez de "últimos 7 días".
//
// Change: ba-fix-dashboard-desarrollo-alias-ticket-viejo (tarea JKmate #6103). TICKET_VIEJO_DEV_ALIAS
// ahora resuelve por quién ejecutó la finalización del ticket (no por tareas de ASIGNACION_JK3 100%
// completas), y el sub-bloque "Destrabó el más viejo" muestra el alias como texto principal (misma
// jerarquía que "Mejor Desarrollador") con el avatar cayendo a "?" cuando no hay alias -- nunca al
// número de ticket.
//
// Change: ba-fix-avatar-reconocimiento-iniciales-color-perfil (tarea JKmate #6170). Los avatares de
// "Mejor Desarrollador" y "Destrabó el más viejo" ahora muestran 2 iniciales también cuando el alias
// es una sola palabra (antes mostraban 1, ver obtenerIniciales en eventos/170421184-FORM_SCRIPTS.js),
// y su background-color refleja el COLOR_PERFIL_JK real del desarrollador reconocido -- expuesto por
// PROC_GET_DASH_DES_RECONOC como MEJOR_DEV_COLOR_PERFIL_JK y TICKET_VIEJO_COLOR_PERFIL_JK (sin "_DEV"
// en este último: con él el nombre de columna supera los 31 caracteres de Firebird) -- en vez del
// gris fijo #F1F5F9 que traía `form.html`, con fallback #3B82F6 si viene nulo/vacío.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421184-dashboardDesarrollo';

async function abrirDashboardDesarrollo(page, erroresConsola) {
  page.on('console', (msg) => {
    if (msg.type() === 'error') {
      erroresConsola.push(msg.text());
    }
  });
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

function mockearReconocimiento(page, table) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_DASH_DES_RECONOC')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: table }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });
}

// Change: ba-dashboard-desarrollo-sin-scroll.
function mockearMetodo(page, nombreMetodo, fila) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, nombreMetodo)) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [fila] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });
}

test('el formulario carga con título y breadcrumb correctos', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  // El control "Titulo JK3" no emite un id propio en el HTML compilado (a diferencia de HTMLBOX/
  // PANEL) -- se identifica por el data-nombre_control que sí incluye el ID lógico del control.
  await expect(page.locator('[data-nombre_control*="TITULO_DASHBOARD_DESARROLLO"]')).toContainText('Dashboard de Desarrollo');
  await expect(page.getByRole('navigation').filter({ hasText: 'Dashboard de Desarrollo' })).toBeVisible();
});

test('el resumen del día se pinta con datos reales tras el onload', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  // PROC_GET_DASH_DES_RESUMEN siempre devuelve una fila (COUNT nunca es NULL) -- alcanza con
  // confirmar que el placeholder inicial ("&nbsp;") fue reemplazado por un valor numérico.
  await expect(page.locator('#stat-tickets-cerrados-hoy')).not.toHaveText('');
  await expect(page.locator('#stat-tickets-creados-hoy')).not.toHaveText('');
  await expect(page.locator('#stat-tickets-cerrados-hoy')).toHaveText(/\d+/);
  await expect(page.locator('#stat-tickets-creados-hoy')).toHaveText(/\d+/);
});

test('los 2 gráficos Chart.js se renderizan sin error de consola', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  const canvasTendencia = page.locator('#cerradosVsCreadosChart');
  const canvasTiempoResolucion = page.locator('#tiempoResolucionChart');

  await expect(canvasTendencia).toBeVisible();
  await expect(canvasTiempoResolucion).toBeVisible();

  // Chart.js expande el <canvas> a la altura/ancho reales del contenedor recién al instanciar el
  // gráfico -- un canvas sin dimensiones es la señal más simple de que `new Chart(...)` nunca
  // llegó a ejecutarse (por ejemplo, por un error de JS silencioso antes de esa línea).
  const cajaTendencia = await canvasTendencia.boundingBox();
  const cajaTiempoResolucion = await canvasTiempoResolucion.boundingBox();
  expect(cajaTendencia.width).toBeGreaterThan(0);
  expect(cajaTendencia.height).toBeGreaterThan(0);
  expect(cajaTiempoResolucion.width).toBeGreaterThan(0);
  expect(cajaTiempoResolucion.height).toBeGreaterThan(0);

  expect(erroresConsola, `errores de consola: ${erroresConsola.join(' | ')}`).toHaveLength(0);
});

// Change: ba-dashboard-desarrollo-tareas-sin-ticket. El panel PANEL_TENDENCIA_7D ahora aclara en
// su título que las series existentes son de tickets, y suma un tercer badge/dataset "Tareas"
// (tareas de ASIGNACION_JK3 sin ticket asociado) con el mismo mecanismo de toggle que ya usan
// "Cerrados"/"Creados".
test('el título de PANEL_TENDENCIA_7D aclara que es de tickets y el badge "Tareas" togglea sin error de consola', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  await expect(page.locator('#PANEL_TENDENCIA_7D-TITLE')).toContainText('Tickets');

  const badgeTareas = page.locator('#PANEL_TENDENCIA_7D .badge[onclick*="toggleDataset(2"]');
  await expect(badgeTareas).toBeVisible();
  await expect(badgeTareas).toHaveText('Tareas');

  await badgeTareas.click();

  expect(erroresConsola, `errores de consola: ${erroresConsola.join(' | ')}`).toHaveLength(0);
});

// Change: ba-fix-dashboard-desarrollo-reconocimiento-semana. Los 3 sub-bloques con datos reales
// (mock determinístico -- los datos reales de la instancia varían semana a semana).
test('el bloque "Reconocimiento de la semana" pinta los 3 sub-bloques con datos reales', async ({ page }) => {
  await mockearReconocimiento(page, [{
    PERIODO_DESDE: '2026-09-14',
    PERIODO_HASTA: '2026-09-21',
    MEJOR_DEV_COD_DESARROLLADOR: 1008410,
    MEJOR_DEV_ALIAS: 'FLEHMANN',
    MEJOR_DEV_CANT_TAREAS: 28,
    TICKET_VIEJO_COD_RECLAMO: 74582,
    TICKET_VIEJO_TITULO: 'Error de usuario en Baja de Articulo',
    TICKET_VIEJO_DIAS_ABIERTO: 3,
    TICKET_VIEJO_CANT_TAREAS: 2,
    TICKET_VIEJO_DEV_ALIAS: 'FLEHMANN',
    RACHA_DIAS_SIN_REAPERTURAS: 12,
  }]);
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  await expect(page.locator('#reconocimiento-mejor-dev-nombre')).toHaveText('FLEHMANN');
  await expect(page.locator('#reconocimiento-mejor-dev-detalle')).toContainText('28 tareas');
  // Change ba-fix-avatar-reconocimiento-iniciales-color-perfil: obtenerIniciales() devuelve 2
  // caracteres también para un alias de una sola palabra -- "FLEHMANN" -> "FL" en ambos avatares
  // (antes devolvía 1 sola inicial, "F").
  await expect(page.locator('#reconocimiento-mejor-dev-iniciales')).toHaveText('FL');
  // TICKET_VIEJO_DEV_ALIAS poblado: el avatar muestra iniciales de desarrollador (nunca "T-74582")
  // y el alias aparece como texto principal, misma jerarquía que #reconocimiento-mejor-dev-nombre.
  await expect(page.locator('#reconocimiento-ticket-viejo-iniciales')).toHaveText('FL');
  await expect(page.locator('#reconocimiento-ticket-viejo-titulo')).toHaveText('FLEHMANN');
  await expect(page.locator('#reconocimiento-ticket-viejo-detalle')).toContainText('Error de usuario en Baja de Articulo');
  await expect(page.locator('#reconocimiento-racha-titulo')).toContainText('12 días');

  expect(erroresConsola, `errores de consola: ${erroresConsola.join(' | ')}`).toHaveLength(0);
});

// Change: ba-fix-avatar-reconocimiento-iniciales-color-perfil (tarea JKmate #6170). El background-
// color de ambos círculos de avatar refleja el COLOR_PERFIL_JK real del desarrollador reconocido, en
// vez del gris fijo #F1F5F9 que traía form.html. Colores de ejemplo tomados de un par de filas reales
// de DESARROLLADORES (vía query_database) para no inventar valores arbitrarios.
test('el background-color de los avatares de reconocimiento refleja el COLOR_PERFIL_JK real (no el gris fijo)', async ({ page }) => {
  await mockearReconocimiento(page, [{
    PERIODO_DESDE: '2026-09-14',
    PERIODO_HASTA: '2026-09-21',
    MEJOR_DEV_COD_DESARROLLADOR: 100001,
    MEJOR_DEV_ALIAS: 'LMARCANO',
    MEJOR_DEV_COLOR_PERFIL_JK: '#03A9F4',
    MEJOR_DEV_CANT_TAREAS: 15,
    TICKET_VIEJO_COD_RECLAMO: 74582,
    TICKET_VIEJO_TITULO: 'Error de usuario en Baja de Articulo',
    TICKET_VIEJO_DIAS_ABIERTO: 3,
    TICKET_VIEJO_CANT_TAREAS: 2,
    TICKET_VIEJO_DEV_ALIAS: 'PMACHADO',
    TICKET_VIEJO_COLOR_PERFIL_JK: '#8D6E63',
    RACHA_DIAS_SIN_REAPERTURAS: 12,
  }]);
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  const grisFijo = 'rgb(241, 245, 249)';
  await expect(page.locator('#reconocimiento-mejor-dev-iniciales')).toHaveCSS('background-color', 'rgb(3, 169, 244)');
  await expect(page.locator('#reconocimiento-ticket-viejo-iniciales')).toHaveCSS('background-color', 'rgb(141, 110, 99)');
  await expect(page.locator('#reconocimiento-mejor-dev-iniciales')).not.toHaveCSS('background-color', grisFijo);
  await expect(page.locator('#reconocimiento-ticket-viejo-iniciales')).not.toHaveCSS('background-color', grisFijo);

  expect(erroresConsola, `errores de consola: ${erroresConsola.join(' | ')}`).toHaveLength(0);
});

// Change: ba-fix-dashboard-desarrollo-alias-ticket-viejo (tarea JKmate #6103). Ticket más viejo
// cerrado pero sin ningún desarrollador resoluble (TICKET_VIEJO_DEV_ALIAS vacío) -- el avatar cae al
// fallback neutro "?" (nunca el número de ticket) y la referencia del ticket sigue visible.
test('el bloque "Destrabó el más viejo" usa el fallback neutro cuando no hay desarrollador resoluble', async ({ page }) => {
  await mockearReconocimiento(page, [{
    PERIODO_DESDE: '2026-09-14',
    PERIODO_HASTA: '2026-09-21',
    MEJOR_DEV_COD_DESARROLLADOR: 1008410,
    MEJOR_DEV_ALIAS: 'FLEHMANN',
    MEJOR_DEV_CANT_TAREAS: 28,
    TICKET_VIEJO_COD_RECLAMO: 74590,
    TICKET_VIEJO_TITULO: 'Reclamo sin tareas de desarrollo asociadas',
    TICKET_VIEJO_DIAS_ABIERTO: 5,
    TICKET_VIEJO_CANT_TAREAS: 0,
    TICKET_VIEJO_DEV_ALIAS: '',
    RACHA_DIAS_SIN_REAPERTURAS: 12,
  }]);
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  await expect(page.locator('#reconocimiento-ticket-viejo-iniciales')).toHaveText('?');
  await expect(page.locator('#reconocimiento-ticket-viejo-titulo')).toContainText('T-74590');
  await expect(page.locator('#reconocimiento-ticket-viejo-detalle')).toContainText('Abierto 5 días');

  expect(erroresConsola, `errores de consola: ${erroresConsola.join(' | ')}`).toHaveLength(0);
});

// Change: ba-fix-dashboard-desarrollo-reconocimiento-semana. Estado explícito de "sin datos" para
// "Destrabó el más viejo" y "Racha sin reaperturas" (sentinel -1) -- es el caso real actual de la
// instancia (ningún ticket cerrado en los últimos 7 días con el criterio de "reapertura" vigente,
// que además no matchea nunca en toda la historia -- ver design.md del change).
test('el bloque "Reconocimiento de la semana" muestra el estado explícito de "sin datos" (sentinel -1)', async ({ page }) => {
  await mockearReconocimiento(page, [{
    PERIODO_DESDE: '2026-09-14',
    PERIODO_HASTA: '2026-09-21',
    MEJOR_DEV_COD_DESARROLLADOR: 1008410,
    MEJOR_DEV_ALIAS: 'FLEHMANN',
    MEJOR_DEV_CANT_TAREAS: 28,
    TICKET_VIEJO_COD_RECLAMO: -1,
    TICKET_VIEJO_TITULO: '',
    TICKET_VIEJO_DIAS_ABIERTO: 0,
    TICKET_VIEJO_CANT_TAREAS: 0,
    TICKET_VIEJO_DEV_ALIAS: '',
    RACHA_DIAS_SIN_REAPERTURAS: -1,
  }]);
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  await expect(page.locator('#reconocimiento-ticket-viejo-titulo')).toHaveText('Sin datos en el período');
  await expect(page.locator('#reconocimiento-ticket-viejo-detalle')).toContainText('Ningún ticket cerrado esta semana');
  await expect(page.locator('#reconocimiento-racha-badge')).toHaveText('-');
  await expect(page.locator('#reconocimiento-racha-titulo')).toHaveText('Sin reaperturas registradas');

  expect(erroresConsola, `errores de consola: ${erroresConsola.join(' | ')}`).toHaveLength(0);
});

// Change: ba-fix-ventana-semana-reconocimiento-dashboard-desarrollo (tarea JKmate #6057).
// PROC_GET_DASH_DES_RECONOC pasó de una ventana móvil de 7 días a la semana calendario actual
// (lunes a domingo) -- sin mockear, para validar el cálculo real contra el lunes de la semana en
// curso calculado en el propio test. Si "Destrabó el más viejo" queda en el estado "sin datos", el
// copy ya no debe mencionar "7 días" (quedó desactualizado con el cambio de período).
const MESES_ES = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];

function lunesDeLaSemana(fecha) {
  const dia = fecha.getDay(); // 0 = domingo, 1 = lunes, ..., 6 = sábado
  const offset = (dia + 6) % 7;
  const lunes = new Date(fecha);
  lunes.setDate(fecha.getDate() - offset);
  return lunes;
}

test('el período de "Reconocimiento de la semana" corresponde a la semana calendario actual', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  const lunes = lunesDeLaSemana(new Date());
  const domingo = new Date(lunes);
  domingo.setDate(lunes.getDate() + 6);
  const periodoEsperado = `${lunes.getDate()} al ${domingo.getDate()} de ${MESES_ES[domingo.getMonth()]}`;

  await expect(page.locator('#reconocimiento-periodo')).toHaveText(periodoEsperado);

  const detalleTicketViejo = page.locator('#reconocimiento-ticket-viejo-detalle');
  const tituloTicketViejo = await page.locator('#reconocimiento-ticket-viejo-titulo').textContent();
  if (tituloTicketViejo === 'Sin datos en el período') {
    await expect(detalleTicketViejo).not.toContainText('7 días');
  }

  expect(erroresConsola, `errores de consola: ${erroresConsola.join(' | ')}`).toHaveLength(0);
});

// Change: ba-fix-dashboard-desarrollo-reconocimiento-semana. Regresión del bug original: la llamada
// real (sin mockear) a PROC_GET_DASH_DES_RECONOC tardaba +30s/~1min por la sub-query de racha sin
// acotar por fecha -- ahora hardcodeada en -1, debería responder en el mismo orden que el resto del
// dashboard. Umbral generoso (10s) para no ser frágil ante variaciones normales de red/servidor,
// pero muy por debajo de la demora original.
test('PROC_GET_DASH_DES_RECONOC responde en un tiempo razonable (regresión de la demora)', async ({ page }) => {
  const respuestaReconoc = page.waitForResponse((res) =>
    bodyIncluyeMetodo(res.request().postData(), 'PROC_GET_DASH_DES_RECONOC') && res.status() === 200
  );

  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);
  const respuesta = await respuestaReconoc;

  const timing = respuesta.request().timing();
  expect(timing.responseEnd, `timing de PROC_GET_DASH_DES_RECONOC: ${JSON.stringify(timing)}`).toBeLessThan(10000);
});

// Change: ba-centralizar-colores-badges-stat-cards (ver openspec/changes/
// ba-centralizar-colores-badges-stat-cards). Cubre la capability
// shared/centralizacion-estilos-badges-stat-cards sobre 170421184-dashboardDesarrollo: las 6
// stat-cards de este dashboard son todas de métrica sin estado/prioridad asociado
// (`data-stat-metrica`, ver form.html) -- `aplicarColoresStatCardsDesdeDataAttrs()` (Plantilla
// "Portal de Tickets") resuelve `colorStatCardMetrica()` y fija la custom property CSS
// `--card-accent` en cada una al cargar la página. No se afirma un valor exacto de color (no es
// verificable desde esta sesión) -- solo que el mecanismo centralizado efectivamente corrió y
// asignó algo, no vacío.
test('cada stat-card de métrica tiene un --card-accent resuelto (no vacío) por el esquema centralizado', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  const cards = page.locator('[data-stat-metrica]');
  await expect(cards).not.toHaveCount(0);

  const accents = await cards.evaluateAll((els) =>
    els.map((el) => getComputedStyle(el).getPropertyValue('--card-accent').trim())
  );
  for (const accent of accents) {
    expect(accent).not.toBe('');
  }
});

// Change: ba-dashboard-desarrollo-sin-scroll (ver openspec/changes/ba-dashboard-desarrollo-sin-scroll).
// Layout sin scroll vertical: se quita el switch decorativo 7D/30D de "Tiempo de resolución" (no
// refiltraba datos), se agrega una aclaración de qué mide ese gráfico, el texto fijo de "Salud del
// backlog" pasa a tooltip, y "Calidad" muestra los 2 valores en formato compacto. Ninguno de los 3
// procedures involucrados (PROC_GET_DASH_DES_TIEMPO_RES, PROC_GET_DASH_DES_BACKLOG,
// PROC_GET_DASH_DES_CALIDAD) cambia de firma ni de lógica -- se mockean solo para fijar valores
// determinísticos a verificar.
test('el switch 7D/30D ya no está presente en "Tiempo de resolución"', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  await expect(page.locator('#PANEL_TIEMPO_RESOLUCION [onclick*="selectPeriod"]')).toHaveCount(0);
  await expect(page.getByText('7D', { exact: true })).toHaveCount(0);
  await expect(page.getByText('30D', { exact: true })).toHaveCount(0);

  expect(erroresConsola, `errores de consola: ${erroresConsola.join(' | ')}`).toHaveLength(0);
});

test('el gráfico de "Tiempo de resolución" renderiza las 4 barras con los valores de PROC_GET_DASH_DES_TIEMPO_RES', async ({ page }) => {
  await mockearMetodo(page, 'PROC_GET_DASH_DES_TIEMPO_RES', {
    PROMEDIO_DIAS_7D: 2.5,
    PROMEDIO_DIAS_30D: 3.1,
    PROMEDIO_DIAS_SEMANA_1: 4,
    PROMEDIO_DIAS_SEMANA_2: 3.5,
    PROMEDIO_DIAS_SEMANA_3: 2.8,
    PROMEDIO_DIAS_SEMANA_4: 2,
  });
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  await expect(page.locator('#tiempoResolucionChart')).toBeVisible();
  const datos = await page.evaluate(() => window.tiempoResolucionChart.data.datasets[0].data);
  expect(datos).toEqual([4, 3.5, 2.8, 2]);

  expect(erroresConsola, `errores de consola: ${erroresConsola.join(' | ')}`).toHaveLength(0);
});

test('la aclaración de qué mide "Tiempo de resolución" está presente en el DOM', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  const tooltip = page.locator('#HTMLBOX_TIEMPO_RESOLUCION [data-bs-toggle="tooltip"]');
  await expect(tooltip).toHaveCount(1);
  // Bootstrap tooltip.js mueve "title" a "data-bs-original-title" al inicializar -- el nativo queda vacío.
  await expect(tooltip).toHaveAttribute('data-bs-original-title', /promedio de d[ií]as.*resolverse.*semana/i);

  expect(erroresConsola, `errores de consola: ${erroresConsola.join(' | ')}`).toHaveLength(0);
});

test('el texto descriptivo de "Salud del backlog" no está visible como bloque fijo pero sí vía tooltip', async ({ page }) => {
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  // Los 3 <p> fijos quedaron comentados en el TEXTO (ver HTMLBOX_SALUD_BACKLOG), no solo ocultos --
  // no deberían existir en el DOM compilado.
  await expect(page.locator('#backlog-sin-asignar-detalle')).toHaveCount(0);
  await expect(page.getByText('Sin comentarios, cambios de estado ni horas cargadas.')).toHaveCount(0);
  await expect(page.getByText('Contra la fecha estimada de la tarea.')).toHaveCount(0);

  const tooltip = page.locator('#HTMLBOX_SALUD_BACKLOG [data-bs-toggle="tooltip"]');
  await expect(tooltip).toHaveCount(1);
  // Bootstrap tooltip.js mueve "title" a "data-bs-original-title" al inicializar -- el nativo queda vacío.
  await expect(tooltip).toHaveAttribute('data-bs-original-title', /requieren asignaci[oó]n de responsable/i);

  expect(erroresConsola, `errores de consola: ${erroresConsola.join(' | ')}`).toHaveLength(0);
});

test('"Calidad" muestra % dentro de SLA y % Reabiertos devueltos por PROC_GET_DASH_DES_CALIDAD', async ({ page }) => {
  await mockearMetodo(page, 'PROC_GET_DASH_DES_CALIDAD', {
    PCT_REABIERTOS_30D: 3.4,
    PCT_DENTRO_SLA_30D: 96.7,
  });
  const erroresConsola = [];
  await abrirDashboardDesarrollo(page, erroresConsola);

  await expect(page.locator('#calidad-reabiertos-val')).toHaveText('3,4%');
  await expect(page.locator('#calidad-sla-val')).toHaveText('96,7%');

  expect(erroresConsola, `errores de consola: ${erroresConsola.join(' | ')}`).toHaveLength(0);
});
