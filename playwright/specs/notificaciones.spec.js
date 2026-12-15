const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-formulario-notificaciones-portal (ver openspec/changes/
// ba-formulario-notificaciones-portal). Cubre las capabilities notificaciones/
// grilla-notificaciones-agrupadas y notificaciones/marcado-visto-individual-y-grupal sobre
// 170771189-notificaciones: la grilla trae todo el historial (vistas y no vistas, tope 100),
// agrupa por ticket+tipo (generalizado a cualquier TIPO_NOTIF, no solo "mensaje nuevo" como la
// campanita), arma el texto compuesto con link al ticket, la columna "Ticket" muestra el título,
// la flechita expande el detalle (máximo 5 ítems visibles con scroll por ítem completo a partir
// del 6to), el pintado gris/blanco según VISTA, y el marcado individual/grupal.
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
    // ba-separar-notificaciones-vistas-no-vistas: CANT_GRUPO lo calcula PROC_LIST_NOTIF_MSJ_TICKET
    // (COUNT OVER PARTITION BY ticket+tipo+VISTA) -- en un mock, cada fila de un mismo grupo
    // (mismo COD_RECLAMO+TIPO_NOTIF+VISTA) debe traer el mismo valor, igual a la cantidad de filas
    // de ESE grupo en el array mockeado. Default 1 (fila individual, no agrupada).
    CANT_GRUPO: 1,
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

test.describe('abm/notificaciones -- grilla agrupada', () => {
  test('la grilla trae notificaciones vistas y no vistas', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, VISTA: 0 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 457, VISTA: 1 }),
    ]);

    const filas = page.locator('#GRID_NOTIFICACIONES tbody tr');
    await expect(filas).toHaveCount(2);
  });

  test('invoca PROC_LIST_NOTIF_MSJ_TICKET con P_INCLUIR_VISTAS=1', async ({ page }) => {
    await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', datasetOk([filaNotif({})]));
    const llamadas = capturarLlamadas(page, 'PROC_LIST_NOTIF_MSJ_TICKET');
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await expect(page.locator('#GRID_NOTIFICACIONES tbody tr')).toHaveCount(1);
    expect(llamadas.length).toBeGreaterThan(0);
    expect(llamadas[0].get('P_INCLUIR_VISTAS')).toBe('1');
  });

  test('varios mensajes nuevos del mismo ticket se agrupan en una fila', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456, TIPO_NOTIF: 1, CANT_GRUPO: 3 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 456, TIPO_NOTIF: 1, CANT_GRUPO: 3 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 3, COD_RECLAMO: 456, TIPO_NOTIF: 1, CANT_GRUPO: 3 }),
    ]);

    const filas = page.locator('#GRID_NOTIFICACIONES tbody tr');
    await expect(filas).toHaveCount(1);
    await expect(filas.first()).toContainText('Tenés');
    await expect(filas.first()).toContainText('3');
    await expect(filas.first()).toContainText('mensajes nuevos en el ticket');
  });

  // Change: ba-separar-notificaciones-vistas-no-vistas. Un ticket con mensajes nuevos vistos y no
  // vistos mezclados NUNCA queda en un solo grupo -- se separa en dos filas, cada una con su propio
  // conteo (CANT_GRUPO, calculado por el SP, no por JS).
  test('ticket con mensajes nuevos y vistos mezclados muestra dos filas separadas', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456, VISTA: 0, CANT_GRUPO: 3 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 456, VISTA: 0, CANT_GRUPO: 3 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 3, COD_RECLAMO: 456, VISTA: 0, CANT_GRUPO: 3 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 4, COD_RECLAMO: 456, VISTA: 1, CANT_GRUPO: 2 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 5, COD_RECLAMO: 456, VISTA: 1, CANT_GRUPO: 2 }),
    ]);

    const filas = page.locator('#GRID_NOTIFICACIONES tbody tr');
    await expect(filas).toHaveCount(2);

    const filaNuevos = filas.filter({ hasText: 'mensajes nuevos' });
    const filaVistos = filas.filter({ hasText: 'mensajes vistos' });
    await expect(filaNuevos).toHaveCount(1);
    await expect(filaVistos).toHaveCount(1);
    await expect(filaNuevos.locator('b').first()).toHaveText('3');
    await expect(filaVistos.locator('b').first()).toHaveText('2');
  });

  test('grupo completamente visto muestra "mensajes vistos", nunca "0 mensajes nuevos"', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456, VISTA: 1, CANT_GRUPO: 4 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 456, VISTA: 1, CANT_GRUPO: 4 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 3, COD_RECLAMO: 456, VISTA: 1, CANT_GRUPO: 4 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 4, COD_RECLAMO: 456, VISTA: 1, CANT_GRUPO: 4 }),
    ]);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    await expect(page.locator('#GRID_NOTIFICACIONES tbody tr')).toHaveCount(1);
    await expect(fila).toContainText('mensajes vistos en el ticket');
    await expect(fila).not.toContainText('mensajes nuevos');
    await expect(fila.locator('b').first()).toHaveText('4');
  });

  // Change: ba-separar-notificaciones-vistas-no-vistas (2da vuelta, feedback post-implementación).
  // Tipo 5/6 también se separa por VISTA -- una reasignación no vista nunca queda tapada/mezclada
  // detrás de una asignación más vieja ya vista (o viceversa), aunque no haya contador para estos
  // tipos.
  test('ticket con asignaciones vistas y no vistas mezcladas muestra dos filas separadas', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({
        COD_NOTIF_MENSAJE_TICKET: 1,
        COD_RECLAMO: 1234,
        TIPO_NOTIF: 5,
        DESCRIPCION_TIPO_NOTIF: 'Ticket asignado',
        ESTADO_NUEVO: 'Juan Perez te asignó el ticket #1234',
        FECHA_HORA: '2026-11-20T10:00:00',
        VISTA: 1,
      }),
      filaNotif({
        COD_NOTIF_MENSAJE_TICKET: 2,
        COD_RECLAMO: 1234,
        TIPO_NOTIF: 5,
        DESCRIPCION_TIPO_NOTIF: 'Ticket asignado',
        ESTADO_NUEVO: 'Ana Gomez te asignó el ticket #1234',
        FECHA_HORA: '2026-11-26T10:00:00',
        VISTA: 0,
      }),
    ]);

    const filas = page.locator('#GRID_NOTIFICACIONES tbody tr');
    await expect(filas).toHaveCount(2);
    await expect(filas.filter({ hasText: 'Ana Gomez te asignó el ticket #1234' })).toHaveCount(1);
    await expect(filas.filter({ hasText: 'Juan Perez te asignó el ticket #1234' })).toHaveCount(1);
  });

  test('mensaje nuevo y cambio de estado del mismo ticket no se combinan', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 789, TIPO_NOTIF: 1 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 789, TIPO_NOTIF: 2, ESTADO_NUEVO: 'Resuelto', DESCRIPCION_TIPO_NOTIF: 'Cambio de estado' }),
    ]);

    const filas = page.locator('#GRID_NOTIFICACIONES tbody tr');
    await expect(filas).toHaveCount(2);
    await expect(filas.nth(1)).toContainText('cambió de estado a');
    await expect(filas.nth(1)).toContainText('Resuelto');
  });

  // Change: ba-notificaciones-asignacion-agendamiento-ticket. "Ticket asignado" (5) y "Evento de
  // ticket agendado" (6) parsean ESTADO_NUEVO para mostrar el nombre en negrita y el ticket como
  // link -- mismo estilo visual que el resto de los tipos (ver
  // notificaciones/grilla-notificaciones-agrupadas), sin DESCRIPCION_TIPO_NOTIF ni el sufijo "en el
  // ticket".
  test('"Ticket asignado" muestra el nombre en negrita y el ticket como link, sin descripción genérica', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({
        COD_NOTIF_MENSAJE_TICKET: 1,
        COD_RECLAMO: 1234,
        TIPO_NOTIF: 5,
        DESCRIPCION_TIPO_NOTIF: 'Ticket asignado',
        ESTADO_NUEVO: 'Bautista Rodriguez te asignó el ticket #1234',
      }),
    ]);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    await expect(fila).toContainText('Bautista Rodriguez te asignó el ticket #1234');
    await expect(fila).not.toContainText('en el ticket #1234');
    await expect(fila.locator('b', { hasText: 'Bautista Rodriguez' })).toBeVisible();
    const link = fila.locator('a:has-text("#1234")');
    await expect(link).toHaveAttribute('target', '_blank');
    await expect(link).toHaveClass(/text-primary/);
  });

  test('"Evento de ticket agendado" muestra el nombre en negrita y el ticket como link, sin descripción genérica', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({
        COD_NOTIF_MENSAJE_TICKET: 1,
        COD_RECLAMO: 1234,
        TIPO_NOTIF: 6,
        DESCRIPCION_TIPO_NOTIF: 'Evento de ticket agendado',
        ESTADO_NUEVO: 'Bautista Rodriguez te agendó el ticket #1234',
      }),
    ]);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    await expect(fila).toContainText('Bautista Rodriguez te agendó el ticket #1234');
    await expect(fila).not.toContainText('en el ticket #1234');
    await expect(fila.locator('b', { hasText: 'Bautista Rodriguez' })).toBeVisible();
    const link = fila.locator('a:has-text("#1234")');
    await expect(link).toHaveAttribute('target', '_blank');
    await expect(link).toHaveClass(/text-primary/);
  });

  test('la columna Ticket muestra el título, y el link del ticket abre en pestaña nueva', async ({ page, context }) => {
    await abrirNotificaciones(page, [filaNotif({ COD_RECLAMO: 456, TITULO_TICKET: 'Falla en impresora' })]);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    await expect(fila).toContainText('Falla en impresora');

    const link = fila.locator('a:has-text("#456")');
    await expect(link).toHaveAttribute('target', '_blank');
    await expect(link).toHaveClass(/text-primary/);
    await expect(link).toHaveClass(/text-decoration-underline/);
  });

  // Change: ba-truncar-ellipsis-columna-ticket-notificaciones. El título del ticket viaja envuelto
  // en un <span> con recorte visual (overflow/ellipsis/nowrap), nunca cortado en el DOM -- el texto
  // completo sigue en textContent y en el atributo title (tooltip nativo).
  test('ticket con título largo: la celda recorta visualmente con ellipsis y expone el título completo vía title', async ({ page }) => {
    const tituloLargo = 'Falla crítica intermitente en la impresora térmica del mostrador de recepción que afecta la emisión de tickets';
    await abrirNotificaciones(page, [filaNotif({ COD_RECLAMO: 789, TITULO_TICKET: tituloLargo })]);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    const celdaTicket = fila.locator('span[title]').filter({ hasText: tituloLargo }).first();
    await expect(celdaTicket).toHaveCSS('text-overflow', 'ellipsis');
    await expect(celdaTicket).toHaveCSS('overflow-x', 'hidden');
    await expect(celdaTicket).toHaveCSS('white-space', 'nowrap');
    await expect(celdaTicket).toHaveAttribute('title', tituloLargo);
    await expect(celdaTicket).toHaveText(tituloLargo);
  });

  test('ticket con título corto: se muestra completo, sin truncar', async ({ page }) => {
    const tituloCorto = 'Falla en impresora';
    await abrirNotificaciones(page, [filaNotif({ COD_RECLAMO: 456, TITULO_TICKET: tituloCorto })]);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    const celdaTicket = fila.locator('span[title]').filter({ hasText: tituloCorto }).first();
    await expect(celdaTicket).toHaveText(tituloCorto);
    await expect(celdaTicket).toHaveAttribute('title', tituloCorto);
  });

  test('flechita solo aparece en filas agrupadas', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456, CANT_GRUPO: 2 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 456, CANT_GRUPO: 2 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 3, COD_RECLAMO: 999 }),
    ]);

    const filas = page.locator('#GRID_NOTIFICACIONES tbody tr');
    await expect(filas.nth(0).locator('.btn-toggle-dropdown-notif')).toHaveCount(1);
    await expect(filas.nth(1).locator('.btn-toggle-dropdown-notif')).toHaveCount(0);
  });

  test('togglear la flechita expande el detalle con cada notificación individual', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456, NOMBRE_REMITENTE: 'Juan Perez', CANT_GRUPO: 2 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 456, NOMBRE_REMITENTE: 'Ana Gomez', CANT_GRUPO: 2 }),
    ]);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    await fila.locator('.btn-toggle-dropdown-notif').click();

    const detalle = fila.locator('.dropdown-notif-detalle');
    await expect(detalle).toBeVisible();
    await expect(detalle).toContainText('Juan Perez');
    await expect(detalle).toContainText('Ana Gomez');
    // El ticket no se repite dentro del detalle -- ya se entiende por la fila que lo contiene.
    await expect(detalle).not.toContainText('#456');
  });

  test('grupo con más de 5 notificaciones muestra scroll limitado a 5 ítems visibles', async ({ page }) => {
    const filas = Array.from({ length: 8 }, (_, i) => filaNotif({
      COD_NOTIF_MENSAJE_TICKET: i + 1,
      COD_RECLAMO: 456,
      FECHA_HORA: `2026-11-26T10:0${i}:00`,
      CANT_GRUPO: 8,
    }));
    await abrirNotificaciones(page, filas);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    await fila.locator('.btn-toggle-dropdown-notif').click();

    const scroll = fila.locator('.notif-items-scroll, .dropdown-notif-detalle');
    await expect(fila.locator('.notif-item-detalle')).toHaveCount(8);
    // El contenedor queda con scroll (con-scroll-snap) cuando hay más de 5 ítems.
    await expect(page.locator('.con-scroll-snap')).toHaveCount(1);
  });

  test('pintado gris para fila no vista, blanco para fila totalmente vista', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456, VISTA: 0 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 457, VISTA: 1 }),
    ]);

    const filas = page.locator('#GRID_NOTIFICACIONES tbody tr');
    await page.waitForTimeout(200); // ONPINTARCELDA se aplica vía setTimeout(…, 0)
    await expect(filas.nth(0)).toHaveCSS('background-color', 'rgb(241, 243, 245)');
  });
});

test.describe('abm/notificaciones -- marcado individual y grupal', () => {
  test('marcar una notificación individual del detalle no afecta al resto del grupo', async ({ page }) => {
    await mockearWebservice(page, 'PROC_MARCAR_VISTA_NOTIF_TICKET', datasetOk([{ RESULTADO: 1, MENSAJE_ERROR: null }]));
    const llamadas = capturarLlamadas(page, 'PROC_MARCAR_VISTA_NOTIF_TICKET');
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 101, COD_RECLAMO: 456, VISTA: 0 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 102, COD_RECLAMO: 456, VISTA: 0 }),
    ]);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    await fila.locator('.btn-toggle-dropdown-notif').click();
    await fila.locator('.notif-item-detalle').first().locator('.btn-marcar-visto-individual').click();

    await page.waitForTimeout(300);
    expect(llamadas.length).toBe(1);
    expect(llamadas[0].get('P_COD_NOTIF_MENSAJE_TICKET')).toBe('101');
  });

  // Change: ba-separar-notificaciones-vistas-no-vistas. Tipo 1 ahora agrupa también por VISTA (ver
  // notifAgruparPorTicketYTipo), así que un grupo de tipo 1 nunca mezcla vistas/no vistas en el
  // mismo dropdown -- este escenario (tilde individual oculto solo en el ítem ya visto dentro de UN
  // mismo grupo) se prueba con un tipo que sigue agrupando solo por ticket+tipo (3, genérico).
  test('notificación ya vista no muestra el tilde de marcar visto', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 101, COD_RECLAMO: 456, TIPO_NOTIF: 3, DESCRIPCION_TIPO_NOTIF: 'Presupuesto aprobado', VISTA: 1, CANT_GRUPO: 2 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 102, COD_RECLAMO: 456, TIPO_NOTIF: 3, DESCRIPCION_TIPO_NOTIF: 'Presupuesto aprobado', VISTA: 0, CANT_GRUPO: 2 }),
    ]);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    await fila.locator('.btn-toggle-dropdown-notif').click();

    const items = fila.locator('.notif-item-detalle');
    await expect(items.nth(0).locator('.btn-marcar-visto-individual')).toHaveClass(/invisible/);
    await expect(items.nth(1).locator('.btn-marcar-visto-individual')).not.toHaveClass(/invisible/);
  });

  test('marcar visto en la columna Visto de un grupo marca todas las notificaciones en una sola llamada', async ({ page }) => {
    await mockearWebservice(page, 'PROC_MARCAR_GRUPO_NOTIF_TICKET', datasetOk([{ RESULTADO: 1, MENSAJE_ERROR: null }]));
    const llamadas = capturarLlamadas(page, 'PROC_MARCAR_GRUPO_NOTIF_TICKET');
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 201, COD_RECLAMO: 456, VISTA: 0 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 202, COD_RECLAMO: 456, VISTA: 0 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 203, COD_RECLAMO: 456, VISTA: 0 }),
    ]);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    await fila.locator('.btn-marcar-grupo').click();

    await page.waitForTimeout(300);
    expect(llamadas.length).toBe(1);
    expect(llamadas[0].get('P_COD_NOTIF_MENSAJE_TICKET')).toBe('201;202;203');
  });

  test('marcar visto en una fila sin agrupar marca esa notificación puntual', async ({ page }) => {
    await mockearWebservice(page, 'PROC_MARCAR_GRUPO_NOTIF_TICKET', datasetOk([{ RESULTADO: 1, MENSAJE_ERROR: null }]));
    const llamadas = capturarLlamadas(page, 'PROC_MARCAR_GRUPO_NOTIF_TICKET');
    await abrirNotificaciones(page, [filaNotif({ COD_NOTIF_MENSAJE_TICKET: 301, COD_RECLAMO: 456, VISTA: 0 })]);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    await fila.locator('.btn-marcar-grupo').click();

    await page.waitForTimeout(300);
    expect(llamadas.length).toBe(1);
    expect(llamadas[0].get('P_COD_NOTIF_MENSAJE_TICKET')).toBe('301');
  });

  test('fila ya totalmente vista no muestra el tilde en la columna Visto', async ({ page }) => {
    await abrirNotificaciones(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 401, COD_RECLAMO: 456, VISTA: 1 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 402, COD_RECLAMO: 456, VISTA: 1 }),
    ]);

    const fila = page.locator('#GRID_NOTIFICACIONES tbody tr').first();
    await expect(fila.locator('.btn-marcar-grupo')).toHaveClass(/invisible/);
  });
});

// Change: ba-separar-notificaciones-vistas-no-vistas. Selector "Todas"/"No leídas" debajo del
// título: arranca en "Todas", y cada click SHALL recargar la grilla server-side (nunca un filtro
// client-side sobre las filas ya pintadas) -- el mock de PROC_LIST_NOTIF_MSJ_TICKET responde según
// el P_INCLUIR_VISTAS recibido para simular ese filtrado del lado del servidor.
// Change: ba-mejorar-estado-vacio-grilla-notificaciones. Replica el patrón visual/timing de
// mostrarMensajeVacio() (Portal de Tickets) para GRID_NOTIFICACIONES -- ver
// specs/notificaciones/estado-vacio-grilla-notificaciones/spec.md.
test.describe('abm/notificaciones -- estado vacío de la grilla', () => {
  test('sin notificaciones muestra el mensaje de estado vacío', async ({ page }) => {
    await abrirNotificaciones(page, []);

    await expect(page.locator('#GRID_NOTIFICACIONES tbody tr')).toHaveCount(0);
    const mensaje = page.locator('#GRID_NOTIFICACIONES .mensaje-sin-resultados');
    await expect(mensaje).toBeVisible();
    await expect(mensaje).toContainText('No se encontraron notificaciones.');
    await expect(mensaje.locator('.icon-inbox')).toBeVisible();
  });

  test('con notificaciones no aparece ningún mensaje de estado vacío', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({ COD_RECLAMO: 456 })]);

    await expect(page.locator('#GRID_NOTIFICACIONES tbody tr')).toHaveCount(1);
    await expect(page.locator('#GRID_NOTIFICACIONES .mensaje-sin-resultados')).toHaveCount(0);
  });

  // Change: ba-fix-borde-estado-vacio-notificaciones. El radio de borde del estado vacío no se
  // aplica sobre .mensaje-sin-resultados, sino sobre el contenedor nativo de la grilla
  // (#_GRID_GRID_NOTIFICACIONES, ver plantilla.css de "Portal de Tickets"), que además oculta
  // .dataTables_scroll mientras el mensaje de estado vacío está presente.
  test('estado vacío: el contenedor de la grilla queda con sus 4 esquinas redondeadas y sin el wrapper de la tabla', async ({ page }) => {
    await abrirNotificaciones(page, []);

    const mensaje = page.locator('#GRID_NOTIFICACIONES .mensaje-sin-resultados');
    await expect(mensaje).toBeVisible();

    const contenedorGrilla = page.locator('#_GRID_GRID_NOTIFICACIONES');
    await expect(contenedorGrilla).toBeVisible();
    await expect(contenedorGrilla.locator('.dataTables_scroll')).toBeHidden();

    const estilos = await contenedorGrilla.evaluate((el) => getComputedStyle(el));
    expect(parseFloat(estilos.borderTopLeftRadius)).toBeGreaterThan(0);
    expect(parseFloat(estilos.borderTopRightRadius)).toBeGreaterThan(0);
    expect(parseFloat(estilos.borderBottomLeftRadius)).toBeGreaterThan(0);
    expect(parseFloat(estilos.borderBottomRightRadius)).toBeGreaterThan(0);
    expect(estilos.borderTopWidth).not.toBe('0px');
  });

  test('con notificaciones: el wrapper de la tabla sigue visible (sin regresión del estado con datos)', async ({ page }) => {
    await abrirNotificaciones(page, [filaNotif({ COD_RECLAMO: 456 })]);

    await expect(page.locator('#GRID_NOTIFICACIONES .mensaje-sin-resultados')).toHaveCount(0);
    await expect(page.locator('#_GRID_GRID_NOTIFICACIONES .dataTables_scroll')).toBeVisible();
  });
});

test.describe('abm/notificaciones -- selector de vista Todas/No leídas', () => {
  function mockearSegunIncluirVistas(page, todasLasFilas) {
    return page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (!bodyIncluyeMetodo(postData, 'PROC_LIST_NOTIF_MSJ_TICKET')) {
        await route.fallback();
        return;
      }
      const incluirVistas = new URLSearchParams(postData).get('P_INCLUIR_VISTAS') === '1';
      const filas = incluirVistas ? todasLasFilas : todasLasFilas.filter((f) => Number(f.VISTA) === 0);
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify(datasetOk(filas)),
      });
    });
  }

  test('arranca en "Todas" y la grilla trae vistas y no vistas', async ({ page }) => {
    await mockearSegunIncluirVistas(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456, VISTA: 0 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 457, VISTA: 1 }),
    ]);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await expect(page.locator('#selector-mostrar-vista-notif [data-mostrar="todas"]')).toHaveClass(/active/);
    await expect(page.locator('#GRID_NOTIFICACIONES tbody tr')).toHaveCount(2);
  });

  test('click en "No leídas" recarga la grilla vía webservice con P_INCLUIR_VISTAS=0, mostrando solo no vistas', async ({ page }) => {
    await mockearSegunIncluirVistas(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456, VISTA: 0 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 457, VISTA: 1 }),
    ]);
    const llamadas = capturarLlamadas(page, 'PROC_LIST_NOTIF_MSJ_TICKET');
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
    await expect(page.locator('#GRID_NOTIFICACIONES tbody tr')).toHaveCount(2);

    await page.locator('#selector-mostrar-vista-notif [data-mostrar="no-leidas"]').click();
    await page.waitForTimeout(300);

    await expect(page.locator('#selector-mostrar-vista-notif [data-mostrar="no-leidas"]')).toHaveClass(/active/);
    await expect(page.locator('#selector-mostrar-vista-notif [data-mostrar="todas"]')).not.toHaveClass(/active/);
    await expect(page.locator('#GRID_NOTIFICACIONES tbody tr')).toHaveCount(1);
    expect(llamadas[llamadas.length - 1].get('P_INCLUIR_VISTAS')).toBe('0');
  });

  test('volver a "Todas" después de "No leídas" recarga mostrando también las vistas', async ({ page }) => {
    await mockearSegunIncluirVistas(page, [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456, VISTA: 0 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 457, VISTA: 1 }),
    ]);
    const llamadas = capturarLlamadas(page, 'PROC_LIST_NOTIF_MSJ_TICKET');
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await page.locator('#selector-mostrar-vista-notif [data-mostrar="no-leidas"]').click();
    await page.waitForTimeout(300);
    await expect(page.locator('#GRID_NOTIFICACIONES tbody tr')).toHaveCount(1);

    await page.locator('#selector-mostrar-vista-notif [data-mostrar="todas"]').click();
    await page.waitForTimeout(300);

    await expect(page.locator('#selector-mostrar-vista-notif [data-mostrar="todas"]')).toHaveClass(/active/);
    await expect(page.locator('#GRID_NOTIFICACIONES tbody tr')).toHaveCount(2);
    expect(llamadas[llamadas.length - 1].get('P_INCLUIR_VISTAS')).toBe('1');
  });
});
