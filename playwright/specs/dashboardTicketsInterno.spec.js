const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-dashboard-interno-alertas-novedades (ver openspec/changes/
// ba-dashboard-interno-alertas-novedades). Cubre las 3 capabilities de este change sobre
// 170421174-dashboardTicketsInterno:
// - remocion-proximas-acciones: la sección "Proximas acciones" (badges + grilla) ya no existe.
// - alertas-operativas-reales: las 3 alertas se calculan con PROC_GET_ALERTAS_OPERATIVAS, no con
//   el mock hardcodeado `alertasOperativasMock` (que incluía un 4to tipo "deploy programado",
//   descartado por completo).
// - novedades-audiencia-administrador: carrusel de HD_GET_TODOS_ARTICULOS con I_AUDIENCIA=1,
//   reusando tal cual `carrouselNovedades` de dashboardTicketsCliente.
//
// Las alertas y las novedades se testean con la respuesta real del webservice mockeada
// (page.route sobre **/webservice/wsmetodo, mismo patrón que crm_facturacion.spec.js) en vez de
// depender del estado de datos real de la instancia -- ni "cuántos tickets están resueltos hoy"
// ni "cuántos artículos hay publicados para audiencia administrador" son determinísticos.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421174-dashboardTicketsInterno';

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

function mockearWebservice(page, nombreMetodo, table) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, nombreMetodo)) {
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

async function abrirDashboard(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

test('la sección "Proximas acciones" ya no existe', async ({ page }) => {
  await abrirDashboard(page);

  await expect(page.locator('#CONTROL_FORM_17042120')).toHaveCount(0);
  await expect(page.locator('#CONTROL_FORM_17042334')).toHaveCount(0);
  await expect(page.locator('#GRID_TICKETS')).toHaveCount(0);
});

test('la sección "Alertas operativas" ya no muestra el mock hardcodeado', async ({ page }) => {
  await abrirDashboard(page);

  // "1 deploy programado" era el 4to tipo de alerta del mock, sin fuente de datos real -- se
  // descartó por completo en este change (no tiene equivalente entre las 3 alertas nuevas).
  await expect(page.locator('#alertas-operativas-lista')).not.toContainText('deploy programado');
});

test('con alertas operativas reales > 0, la sección muestra las alertas esperadas', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_ALERTAS_OPERATIVAS', [{
    COMENTARIOS_SIN_RESPONDER: 3,
    TAREAS_PENDIENTES_CIERRE: 0,
    TICKETS_RESUELTOS_HOY: 5,
  }]);

  await abrirDashboard(page);

  const lista = page.locator('#alertas-operativas-lista');
  await expect(lista).toContainText('3 comentarios sin responder');
  await expect(lista).toContainText('en tickets abiertos');
  await expect(lista).toContainText('5 tickets resueltos hoy');
  // TAREAS_PENDIENTES_CIERRE vino en 0 -- esa alerta se omite por completo.
  await expect(lista).not.toContainText('tareas pendientes de cierre');
});

test('sin ninguna alerta operativa, se muestra el estado vacío ya existente', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_ALERTAS_OPERATIVAS', [{
    COMENTARIOS_SIN_RESPONDER: 0,
    TAREAS_PENDIENTES_CIERRE: 0,
    TICKETS_RESUELTOS_HOY: 0,
  }]);

  await abrirDashboard(page);

  await expect(page.locator('#alertas-operativas-lista')).toContainText('No hay alertas');
});

test('la sección "Novedades" muestra un carrusel cuando hay artículos publicados', async ({ page }) => {
  await mockearWebservice(page, 'HD_GET_TODOS_ARTICULOS', [
    { TITULO: 'Nueva funcionalidad de tickets', NOMBRE_CATEGORIA: 'FORMULARIOS', SLUG: 'nueva-funcionalidad-tickets' },
    { TITULO: 'Mantenimiento programado', NOMBRE_CATEGORIA: 'PRIMEROS PASOS', SLUG: 'mantenimiento-programado' },
  ]);

  await abrirDashboard(page);

  const items = page.locator('#carrusel-noticias .carousel-item');
  await expect(items).toHaveCount(2);
  await expect(items.first()).toContainText('Nueva funcionalidad de tickets');
  await expect(page.locator('#contador')).toHaveText('1 / 2');
});

test('la sección "Novedades" no muestra el carrusel cuando no hay artículos publicados', async ({ page }) => {
  await mockearWebservice(page, 'HD_GET_TODOS_ARTICULOS', []);

  await abrirDashboard(page);

  await expect(page.locator('#carrusel-noticias .carousel-item')).toHaveCount(0);
});

// Change: ba-dashboard-tickets-altura-paneles (ver openspec/changes/
// ba-dashboard-tickets-altura-paneles). Cubre dashboardTicketsInterno/sincronizacion-altura-paneles:
// "Actividad reciente" (CONTROL_FORM_17042128) ya no fuerza h-100, y "Pendientes por responsable"
// sincroniza el max-height de #pendientes-responsable-lista contra la altura renderizada de ese
// panel vía sincronizarAlturaPaneles(), descontando el header/padding propio de la card
// CONTROL_FORM_17042129 -- así la altura TOTAL de esa card (no solo el listado) iguala a la de
// "Actividad reciente" cuando el contenido alcanza el tope, en vez del max-height:21rem fijo
// anterior.
function actividadReciente(cantidad) {
  return Array.from({ length: cantidad }, (_, i) => ({
    TIPO_HITO: 'MENSAJE',
    FECHA_HITO: '2026-09-24T10:00:00',
    TEXTO_HITO: `Actividad de prueba ${i + 1}`,
    COD_RECLAMO: 1000 + i,
    USUARIO: 'Usuario Prueba',
  }));
}

function pendientesPorResponsableMock(cantidad) {
  return Array.from({ length: cantidad }, (_, i) => ({
    RESPONSABLE: `Responsable ${i + 1}`,
    COD_RESPONSABLE: 100 + i,
    CANTIDAD: i + 1,
  }));
}

async function esperarSincronizacionAltura(page) {
  await page.waitForFunction(() => {
    const el = document.querySelector('#pendientes-responsable-lista');
    return !!el && !!el.style.maxHeight && parseFloat(el.style.maxHeight) > 0;
  });
}

test('con muchos pendientes, la altura total de la card "Pendientes por responsable" coincide con la de "Actividad reciente"', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_ACTIVIDAD_RECIENTE', actividadReciente(3));
  await mockearWebservice(page, 'PROC_GET_PEND_X_RESP', pendientesPorResponsableMock(30));

  await abrirDashboard(page);
  await esperarSincronizacionAltura(page);

  const alturaCardActividad = await page.locator('#CONTROL_FORM_17042128').evaluate((el) => el.getBoundingClientRect().height);
  const alturaCardPendientes = await page.locator('#CONTROL_FORM_17042129').evaluate((el) => el.getBoundingClientRect().height);

  expect(Math.abs(alturaCardPendientes - alturaCardActividad)).toBeLessThanOrEqual(2);
});

test('con pocos pendientes, "Pendientes por responsable" no muestra scroll interno', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_ACTIVIDAD_RECIENTE', actividadReciente(4));
  await mockearWebservice(page, 'PROC_GET_PEND_X_RESP', pendientesPorResponsableMock(2));

  await abrirDashboard(page);
  await esperarSincronizacionAltura(page);

  const { scrollHeight, clientHeight } = await page.locator('#pendientes-responsable-lista').evaluate((el) => ({
    scrollHeight: el.scrollHeight,
    clientHeight: el.clientHeight,
  }));

  expect(scrollHeight).toBeLessThanOrEqual(clientHeight);
});

test('con muchos pendientes, "Pendientes por responsable" muestra scroll interno sin que la card crezca más allá de "Actividad reciente"', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_ACTIVIDAD_RECIENTE', actividadReciente(2));
  await mockearWebservice(page, 'PROC_GET_PEND_X_RESP', pendientesPorResponsableMock(30));

  await abrirDashboard(page);
  await esperarSincronizacionAltura(page);

  const lista = page.locator('#pendientes-responsable-lista');
  const { scrollHeight, clientHeight } = await lista.evaluate((el) => ({
    scrollHeight: el.scrollHeight,
    clientHeight: el.clientHeight,
  }));
  const alturaCardActividad = await page.locator('#CONTROL_FORM_17042128').evaluate((el) => el.getBoundingClientRect().height);
  const alturaCardPendientes = await page.locator('#CONTROL_FORM_17042129').evaluate((el) => el.getBoundingClientRect().height);

  expect(scrollHeight).toBeGreaterThan(clientHeight);
  expect(alturaCardPendientes).toBeLessThanOrEqual(alturaCardActividad + 2);
});

// Change: ba-unificar-avatar-perfil-procs. PROC_GET_PEND_X_RESP agrega FOTO_USUARIO --
// pendientesPorResponsable() invoca construirAvatarUsuario(1, FOTO_USUARIO || COLOR_PERFIL_JK,
// RESPONSABLE), priorizando la foto de perfil sobre color+iniciales.
test.describe('"Pendientes por responsable": avatar con foto de perfil (ba-unificar-avatar-perfil-procs)', () => {
  test('responsable con FOTO_USUARIO cargada muestra la imagen en vez del círculo de color + iniciales', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_PEND_X_RESP', [{
      RESPONSABLE: 'Bautista Rodriguez',
      COD_RESPONSABLE: 1,
      CANTIDAD: 3,
      COLOR_PERFIL_JK: '#FF5722',
      FOTO_USUARIO: '/uploads/perfiles/170421-foto.jpg',
    }]);

    await abrirDashboard(page);

    const fila = page.locator('#pendientes-responsable-lista > div').first();
    await expect(fila.locator('img')).toHaveAttribute('src', '/uploads/perfiles/170421-foto.jpg');
    await expect(fila.locator('.rounded-circle')).not.toContainText('BR');
  });

  test('responsable sin FOTO_USUARIO muestra color + iniciales, igual que antes', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_PEND_X_RESP', [{
      RESPONSABLE: 'Bautista Rodriguez',
      COD_RESPONSABLE: 1,
      CANTIDAD: 3,
      COLOR_PERFIL_JK: '#FF5722',
      FOTO_USUARIO: null,
    }]);

    await abrirDashboard(page);

    const fila = page.locator('#pendientes-responsable-lista > div').first();
    await expect(fila.locator('img')).toHaveCount(0);
    await expect(fila.locator('.rounded-circle')).toContainText('BR');
    await expect(fila.locator('.rounded-circle')).toHaveCSS('background-color', 'rgb(255, 87, 34)');
  });
});

// Change: ba-centralizar-colores-badges-stat-cards (ver openspec/changes/
// ba-centralizar-colores-badges-stat-cards). Cubre la capability
// shared/centralizacion-estilos-badges-stat-cards sobre 170421174-dashboardTicketsInterno: sus 7
// stat-cards (data-stat-metrica: tickets-total, tickets-pendientes-activos, tickets-sin-asignar;
// data-stat-estado: FINALIZADO, PRESUPUESTO APROBADO, AGENDADO, CANCELADO) toman `--card-accent`
// del mecanismo centralizado de la Plantilla "Portal de Tickets". La prueba cruzada de consistencia
// contra dashboardTicketsCliente (mismo estado -> mismo color) vive en
// dashboardTicketsCliente.spec.js, para no duplicarla en ambos archivos.
test('cada stat-card (estado o métrica) tiene un --card-accent resuelto (no vacío) por el esquema centralizado', async ({ page }) => {
  await abrirDashboard(page);

  const cards = page.locator('[data-stat-estado], [data-stat-metrica]');
  await expect(cards).not.toHaveCount(0);

  const accents = await cards.evaluateAll((els) =>
    els.map((el) => getComputedStyle(el).getPropertyValue('--card-accent').trim())
  );
  for (const accent of accents) {
    expect(accent).not.toBe('');
  }
});

// Change: ba-tickets-loading-component-performance (ver openspec/changes/
// ba-tickets-loading-component-performance). Cubre dashboardTicketsInterno/overlay-carga-componentes:
// cada uno de los 6 componentes que dispara un webservice en FORM_ONLOAD muestra su propio overlay
// (clonado de #spinner por mostrarSpinnerCarga/ocultarSpinnerCarga, Plantilla "Portal de Tickets")
// mientras esa llamada está en curso, y lo oculta al resolver (éxito o error), de forma
// independiente de los overlays de los demás componentes.
//
// Los webservices se mockean con un delay artificial (mockearWebserviceConDelay) para poder
// observar el overlay "en vuelo" -- sin delay, la respuesta mockeada resuelve antes de que el test
// llegue a aserirlo. abrirDashboard() no se espera hasta el final de cada test (apertura queda sin
// await hasta el cierre) porque su goto interno usa waitUntil:'networkidle', que no resuelve hasta
// que el webservice demorado responde -- esperarlo antes de revisar el overlay lo dejaría siempre
// ya oculto.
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
    // fallback() (no continue()): con varios mockearWebserviceConDelay apilados en el mismo test
    // (ver "se ocultan de forma independiente"), continue() manda la request directo a la red real
    // salteando los handlers registrados ANTES -- fallback() sí los encadena correctamente.
    await route.fallback();
  });
}

const COMPONENTES_OVERLAY = [
  { metodo: 'PROC_GET_DASH_TICKETS_INICIO', selectorContenedor: '#CONTROL_FORM_17042119', fila: {} },
  { metodo: 'PROC_GET_PEND_X_RESP', selectorContenedor: '#CONTROL_FORM_17042129', fila: { RESPONSABLE: 'Responsable Prueba', COD_RESPONSABLE: 1, CANTIDAD: 1 } },
  { metodo: 'PROC_GET_CANT_X_PRIORIDAD', selectorContenedor: '#CONTROL_FORM_17042270', fila: { PRIORIDAD: 'ALTA', CANTIDAD: 3 } },
  { metodo: 'PROC_GET_ACTIVIDAD_RECIENTE', selectorContenedor: '#CONTROL_FORM_17042128', fila: actividadReciente(1)[0] },
  { metodo: 'PROC_GET_ALERTAS_OPERATIVAS', selectorContenedor: '#CONTROL_FORM_17042130', fila: { COMENTARIOS_SIN_RESPONDER: 1, TAREAS_PENDIENTES_CIERRE: 0, TICKETS_RESUELTOS_HOY: 0 } },
  { metodo: 'HD_GET_TODOS_ARTICULOS', selectorContenedor: '#carrusel-noticias', fila: { TITULO: 'Novedad de prueba', NOMBRE_CATEGORIA: 'FORMULARIOS', SLUG: 'novedad-prueba' } },
];

for (const { metodo, selectorContenedor, fila } of COMPONENTES_OVERLAY) {
  test(`el overlay de "${selectorContenedor}" aparece mientras ${metodo} está en curso y se oculta al resolver`, async ({ page }) => {
    await mockearWebserviceConDelay(page, metodo, [fila], 500);
    const apertura = abrirDashboard(page);

    const overlay = page.locator(`${selectorContenedor} .spinner-carga-overlay`);
    // Timeout ampliado: abrirDashboard() incluye todo el flujo de login antes de llegar a esta
    // página, que puede tardar más que el timeout default de expect() (5s).
    await expect(overlay).toBeVisible({ timeout: 20000 });
    await expect(overlay).toHaveCount(0);

    await apertura;
  });
}

// Change: ba-dashboard-tickets-quitar-click-colores-prioridad (ver openspec/changes/
// ba-dashboard-tickets-quitar-click-colores-prioridad). Cubre dashboardTicketsInterno/
// stat-cards-no-clickeables (las stat-cards de CONTROL_FORM_17042119 dejan de navegar al hacer
// click, se elimina el bloque "STAT-CARDS CLICKEABLES" de la tarea #6315) y
// dashboardTicketsInterno/colores-grafico-prioridad-paleta-plantilla (el pie chart de prioridades
// toma color de getEstiloPrioridad/colorStatCardPrioridad de plantilla.js en vez de su propio
// MAPA_PRIORIDADES hardcodeado).
test('el click en una stat-card de estado o de métrica no navega a ningún lado', async ({ page }) => {
  await abrirDashboard(page);

  const urlOriginal = page.url();

  // Una de cada tipo alcanza para cubrir ambos atributos (data-stat-estado/data-stat-metrica) --
  // el handler que distinguía ambos ya no existe, así que no hace falta cubrir las 7.
  await page.locator('[data-stat-estado="FINALIZADO"]').click();
  await expect(page).toHaveURL(urlOriginal);

  await page.locator('[data-stat-metrica="tickets-total"]').click();
  await expect(page).toHaveURL(urlOriginal);
});

test('las stat-cards ya no muestran cursor pointer', async ({ page }) => {
  await abrirDashboard(page);

  const cursor = await page.locator('[data-stat-estado="FINALIZADO"]').evaluate((el) => getComputedStyle(el).cursor);
  expect(cursor).not.toBe('pointer');
});

test('el gráfico de prioridades pinta cada segmento con el color de la paleta centralizada de plantilla.js', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_CANT_X_PRIORIDAD', [
    { PRIORIDAD: 'ALTA', CANTIDAD: 3 },
    { PRIORIDAD: 'URGENTE', CANTIDAD: 2 },
  ]);

  await abrirDashboard(page);
  await expect(page.locator('#grafico-prioridades')).toBeVisible();

  // getEstiloPrioridad/colorStatCardPrioridad son funciones globales de la Plantilla "Portal de
  // Tickets" (plantilla.js), ya cargadas en la página -- se invocan tal cual desde el navegador
  // para obtener el color esperado, en vez de hardcodear los hex acá (eso sería repetir en el test
  // el mismo acoplamiento a un mapeo propio que el change elimina del formulario).
  const { labels, backgroundColor, borderColor } = await page.evaluate(() => {
    const chart = Chart.getChart('grafico-prioridades');
    return {
      labels: chart.data.labels,
      backgroundColor: chart.data.datasets[0].backgroundColor,
      borderColor: chart.data.datasets[0].borderColor,
    };
  });

  expect(labels.length).toBeGreaterThan(0);

  for (let i = 0; i < labels.length; i++) {
    const prioridad = labels[i];
    const { colorEsperado, bordeEsperado } = await page.evaluate((p) => ({
      colorEsperado: getEstiloPrioridad(p).color,
      bordeEsperado: colorStatCardPrioridad(p),
    }), prioridad);

    expect(backgroundColor[i]).toBe(colorEsperado);
    expect(borderColor[i]).toBe(bordeEsperado);
  }
});

test('los overlays de dos componentes distintos del dashboard interno se ocultan de forma independiente', async ({ page }) => {
  // Delays bien separados a propósito: el overhead acumulado de IPC de Playwright entre
  // aserciones sucesivas puede comerse cientos de ms, y un gap chico entre delays puede hacer que
  // una aserción "sigue visible" se evalúe después de que ese overlay ya se ocultó solo, sin que
  // haya ningún bug real de por medio.
  await mockearWebserviceConDelay(page, 'PROC_GET_DASH_TICKETS_INICIO', [{}], 500);
  await mockearWebserviceConDelay(page, 'PROC_GET_CANT_X_PRIORIDAD', [{ PRIORIDAD: 'ALTA', CANTIDAD: 3 }], 4000);
  const apertura = abrirDashboard(page);

  const overlayStats = page.locator('#CONTROL_FORM_17042119 .spinner-carga-overlay');
  const overlayGrafico = page.locator('#CONTROL_FORM_17042270 .spinner-carga-overlay');

  // Timeout ampliado en la primera aserción de cada uno: abrirDashboard() incluye todo el flujo
  // de login antes de llegar a esta página, que puede tardar más que el timeout default (5s).
  await expect(overlayStats).toBeVisible({ timeout: 20000 });
  await expect(overlayGrafico).toBeVisible({ timeout: 20000 });

  // El de stat cards resuelve primero -- debe ocultarse mientras el del gráfico, que resuelve
  // más tarde, sigue visible.
  await expect(overlayStats).toHaveCount(0);
  await expect(overlayGrafico).toBeVisible();

  await expect(overlayGrafico).toHaveCount(0, { timeout: 10000 });
  await apertura;
});
