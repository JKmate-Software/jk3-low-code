const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-centralizar-colores-badges-stat-cards (ver openspec/changes/
// ba-centralizar-colores-badges-stat-cards). Cubre la capability
// shared/centralizacion-estilos-badges-stat-cards sobre 170421172-misTickets: el badge de ESTADO
// de cada fila de GRID_MISTICKETS se arma en cargarTickets() con `getEstiloEstado(el.ESTADO)`
// (mecanismo centralizado de la Plantilla "Portal de Tickets"), sin mapa de color propio -- no se
// migró código porque ya usaba el helper centralizado antes de este change (ver tasks.md, 4.5).
//
// Este es el primer spec de este formulario (no existía uno previo). Agrega un único test acotado
// al alcance de esta task -- no replica cobertura de otras capabilities de misTickets.
//
// 170421172-misTickets no tenía override en playwright/local/CREAR.json todavía: se agregó uno
// (mismo usuario/baseUrl/login que 170421167-dashboardTicketsCliente, confirmado por el propio
// código del formulario -- su FORM_ONLOAD.js arma el breadcrumb con "Inicio" -> dashboardTicketsCliente
// y cargarTickets() depende de `_usuario.COD_CLIENTE`, igual que ese dashboard, así que es el mismo
// portal de cliente, servido en el mismo host/puerto distinto al admin).
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421172-misTickets';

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
    await route.fallback();
  });
}

function filaTicket(overrides) {
  return Object.assign({
    COD_RECLAMO: 8001,
    ESTADO: 'FINALIZADO',
    PRIORIDAD: 'ALTA',
    TIPO_TICKET: 'GAS',
    FECHA_ULTIMA_ACTUALIZACION: '2026-09-28T10:00:00',
  }, overrides);
}

async function abrirMisTickets(page) {
  // PROC_GET_ACTIVIDAD_RECIENTE también se dispara en FORM_ONLOAD.js -- se deja pasar a la red
  // real salvo que un test puntual necesite controlarlo (no es el caso de esta capability).
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

test('el badge de ESTADO de una fila de la grilla resuelve a una clase de color del esquema centralizado', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_CLIENTE_PORTAL', [filaTicket()]);
  await abrirMisTickets(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-8001' });
  await expect(fila.locator('.badgeEstado')).toHaveClass(/badge-(azul|verde|rojo|amarillo|morado|ambar|critica)/);
});

// Change: ba-tickets-loading-component-performance (ver openspec/changes/
// ba-tickets-loading-component-performance). Cubre misTickets/overlay-carga-componentes: la grilla
// (cargarTickets(), con el guard idLlamadaGlobal/miLlamada ya existente) y el banner de actividad
// reciente muestran su propio overlay mientras su llamada está en curso, de forma independiente
// entre los 2.
//
// Mismo mecanismo de delay artificial que dashboardTicketsInterno.spec.js (abrirFormulario espera
// networkidle, que no resuelve hasta que el webservice demorado responde).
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

test('el overlay de la grilla aparece mientras PROC_GET_TICKETS_CLIENTE_PORTAL está en curso y se oculta al renderizar', async ({ page }) => {
  await mockearWebserviceConDelay(page, 'PROC_GET_TICKETS_CLIENTE_PORTAL', [filaTicket()], 500);
  const apertura = abrirMisTickets(page);

  const overlay = page.locator('#_GRID_GRID_MISTICKETS .spinner-carga-overlay');
  // Timeout ampliado: abrirMisTickets() incluye todo el flujo de login antes de llegar a esta
  // página, que puede tardar más que el timeout default de expect() (5s).
  await expect(overlay).toBeVisible({ timeout: 20000 });
  await expect(overlay).toHaveCount(0);

  await apertura;
});

test('el overlay de la grilla reaparece y se oculta de nuevo al cambiar el orden', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_CLIENTE_PORTAL', [filaTicket()]);
  await abrirMisTickets(page);

  await mockearWebserviceConDelay(page, 'PROC_GET_TICKETS_CLIENTE_PORTAL', [filaTicket()], 500);
  await page.locator('#CONTROL_FORM_1704278').selectOption('2');

  const overlay = page.locator('#_GRID_GRID_MISTICKETS .spinner-carga-overlay');
  await expect(overlay).toBeVisible();
  await expect(overlay).toHaveCount(0);
});

test('el overlay del banner de actividad reciente aparece mientras PROC_GET_ACTIVIDAD_RECIENTE está en curso y se oculta al resolver', async ({ page }) => {
  await mockearWebserviceConDelay(page, 'PROC_GET_ACTIVIDAD_RECIENTE', [
    { COD_RECLAMO: 1, TEXTO_HITO: 'Actividad de prueba', TIPO_HITO: 'MENSAJE' },
  ], 500);
  const apertura = abrirMisTickets(page);

  const overlay = page.locator('#banner-notificacion .spinner-carga-overlay');
  await expect(overlay).toBeVisible({ timeout: 20000 });
  await expect(overlay).toHaveCount(0);

  await apertura;
});

test('los overlays de la grilla y del banner se ocultan de forma independiente', async ({ page }) => {
  // Delays bien separados a propósito: el overhead acumulado de IPC de Playwright entre
  // aserciones sucesivas puede comerse cientos de ms, y un gap chico entre delays puede hacer que
  // una aserción "sigue visible" se evalúe después de que ese overlay ya se ocultó solo, sin que
  // haya ningún bug real de por medio.
  await mockearWebserviceConDelay(page, 'PROC_GET_TICKETS_CLIENTE_PORTAL', [filaTicket()], 500);
  await mockearWebserviceConDelay(page, 'PROC_GET_ACTIVIDAD_RECIENTE', [
    { COD_RECLAMO: 1, TEXTO_HITO: 'Actividad de prueba', TIPO_HITO: 'MENSAJE' },
  ], 4000);
  const apertura = abrirMisTickets(page);

  const overlayGrilla = page.locator('#_GRID_GRID_MISTICKETS .spinner-carga-overlay');
  const overlayBanner = page.locator('#banner-notificacion .spinner-carga-overlay');

  await expect(overlayGrilla).toBeVisible({ timeout: 20000 });
  await expect(overlayBanner).toBeVisible({ timeout: 20000 });

  await expect(overlayGrilla).toHaveCount(0);
  await expect(overlayBanner).toBeVisible();

  await expect(overlayBanner).toHaveCount(0, { timeout: 10000 });
  await apertura;
});

// Change: ba-mistickets-columna-creado-por (ver openspec/changes/ba-mistickets-columna-creado-por).
// Cubre misTickets/columna-creado-por-grilla-cliente: la grilla de la vista cliente agrega la
// columna "Responsable" (CAMPO CONTACTO, de solo lectura) al final del RETURNS de
// PROC_GET_TICKETS_CLIENTE_PORTAL, sin tocar las columnas existentes. (Título final "Responsable"
// en vez de "Creado por" -- ajustado a pedido del desarrollador durante la implementación; el
// campo/capability sigue siendo el mismo, ver RECLAMOS.CONTACTO.)
async function indiceColumnaGrilla(page, titulo) {
  const encabezados = await page.locator('#GRID_MISTICKETS thead th').allTextContents();
  return encabezados.findIndex((t) => t.trim() === titulo) + 1;
}

test('la columna "Responsable" muestra el contacto (RECLAMOS.CONTACTO) que creó el ticket', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_CLIENTE_PORTAL', [filaTicket({ CONTACTO: 'Juan Pérez' })]);
  await abrirMisTickets(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-8001' });
  const indiceResponsable = await indiceColumnaGrilla(page, 'Responsable');
  await expect(fila.locator(`td:nth-child(${indiceResponsable})`)).toHaveText('Juan Pérez');
});

test('las columnas existentes de la grilla siguen mostrando los mismos valores tras agregar "Responsable"', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_CLIENTE_PORTAL', [filaTicket({
    TITULO_TICKET: 'Corte de luz',
    FECHA_CREACION: '2026-09-20T08:30:00',
    CONTACTO: 'Juan Pérez',
  })]);
  await abrirMisTickets(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-8001' });
  const indiceAsunto = await indiceColumnaGrilla(page, 'ASUNTO');
  const indiceTipo = await indiceColumnaGrilla(page, 'TIPO');
  const indicePrioridad = await indiceColumnaGrilla(page, 'PRIORIDAD');
  const indiceFechaUltimaActualizacion = await indiceColumnaGrilla(page, 'FECHA_ULTIMA_ACTUALIZACION');
  const indiceFechaCreacion = await indiceColumnaGrilla(page, 'FECHA_CREACION');

  await expect(fila.locator(`td:nth-child(${indiceAsunto})`)).toHaveText('Corte de luz');
  await expect(fila.locator(`td:nth-child(${indiceTipo})`)).toContainText('GAS');
  await expect(fila.locator(`td:nth-child(${indicePrioridad})`)).toContainText('ALTA');
  await expect(fila.locator('.badgeEstado')).toHaveText('FINALIZADO');
  await expect(fila.locator(`td:nth-child(${indiceFechaUltimaActualizacion})`)).toHaveText('2026-09-28T10:00:00');
  await expect(fila.locator(`td:nth-child(${indiceFechaCreacion})`)).toHaveText('2026-09-20T08:30:00');
});

// Change: ba-click-nro-ticket-abre-detalle (ver openspec/changes/ba-click-nro-ticket-abre-detalle).
// Cubre misTickets/click-numero-ticket-abre-detalle: el número de ticket de la grilla (el.COD_RECLAMO
// en cargarTickets()) reusa los mismos handlers verTicket/abrirTicketNuevaPestana que ya usaba
// BTN_ACCIONES, así que clickearlo navega al mismo detalle que el botón de acciones de esa fila.
test('click en el número de ticket de la grilla abre el detalle del ticket', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_CLIENTE_PORTAL', [filaTicket()]);
  await abrirMisTickets(page);

  const numeroTicket = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-8001' }).locator('span', { hasText: '#T-8001' });
  await numeroTicket.click();

  await page.waitForURL((url) => url.pathname === '/abm/detalleTicket' && url.searchParams.get('nroTicket') === '8001');
});

test('el número de ticket de la grilla se muestra con cursor de puntero', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_CLIENTE_PORTAL', [filaTicket()]);
  await abrirMisTickets(page);

  const numeroTicket = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-8001' }).locator('span', { hasText: '#T-8001' });
  await expect(numeroTicket).toHaveCSS('cursor', 'pointer');
});

// Change: ba-boton-nuevo-ticket-mistickets (ver openspec/changes/ba-boton-nuevo-ticket-mistickets).
// Cubre misTickets/boton-nuevo-ticket-mismo-destino-sidebar: el botón "Abrir nuevo ticket"
// (CONTROL_FORM_1704270) navega al mismo destino que el link "Nuevo ticket" del sidebar de la
// plantilla Portal de Tickets (/abm/emisionreclamo?codCatMensaje=1003), en vez de /abm/ingreso_reclamo.
test('click en "Abrir nuevo ticket" navega al mismo destino que "Nuevo ticket" del sidebar', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_CLIENTE_PORTAL', [filaTicket()]);
  await abrirMisTickets(page);

  await page.locator('#CONTROL_FORM_1704270').click();

  await page.waitForURL((url) => url.pathname === '/abm/emisionreclamo' && url.searchParams.get('codCatMensaje') === '1003');
});
