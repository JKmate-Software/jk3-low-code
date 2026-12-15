const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-notificaciones-campana-portal-tickets (ver openspec/changes/
// ba-notificaciones-campana-portal-tickets). Cubre la capability portal_de_tickets/
// campana-notificaciones: la campana deja de navegar a abm/pruebaAdjuntos?testNotificacion=1 y pasa
// a abrir un dropdown in-place con el listado de PROC_LIST_NOTIF_MSJ_TICKET (agrupado por ticket,
// separando "mensaje nuevo"/"cambio de estado"/"presupuesto"), de solo lectura + navegación -- sin
// botón de marcar vista individual/masiva (pedido explícito del desarrollador: el auto-marcado al
// entrar al ticket, más el hook en vivo sobre el socket de notificaciones, ya cubre esos casos; un
// botón manual quedaba redundante).
//
// Change: ba-formulario-notificaciones-portal -- "Ver todas las notificaciones" deja de ser un
// placeholder: es un link (<a href="/abm/notificaciones">) directo, sin JS, que navega al
// historial completo (ver portal_de_tickets/campana-notificaciones -- Requirement modificado).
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
    await route.fallback();
  });
}

function filaNotif(overrides) {
  return Object.assign({
    COD_NOTIF_MENSAJE_TICKET: 1,
    COD_RECLAMO: 456,
    COD_MENSAJE_CLIENTE: 555,
    NOMBRE_REMITENTE: 'Juan Perez',
    TIPO_NOTIF: 1,
    DESCRIPCION_TIPO_NOTIF: 'Mensaje nuevo',
    ESTADO_NUEVO: null,
    FECHA_HORA: '2026-11-26T10:00:00',
    RESULTADO: 1,
    MENSAJE_ERROR: null,
  }, overrides);
}

test.describe('dropdown de la campana de notificaciones', () => {
  test('click en la campana abre el dropdown in-place (sin navegación) con el listado pendiente', async ({ page }) => {
    await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', [filaNotif({})]);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await page.locator('#campana-notificaciones').click();

    await expect(page.locator('#dropdown-campana-notificaciones')).toBeVisible();
    await expect(page.locator('#dropdown-campana-notificaciones')).toContainText('Juan Perez');
    await expect(page.locator('#dropdown-campana-notificaciones')).toContainText('456');
    // Sin navegación ni pestaña nueva.
    await expect(page).toHaveURL(new RegExp(`/abm/dashboardTicketsInterno`));
  });

  test('no hay botón de marcar vista individual ni de marcar todas (dropdown de solo lectura)', async ({ page }) => {
    await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', [filaNotif({})]);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await page.locator('#campana-notificaciones').click();

    await expect(page.locator('#btn-campana-marcar-todas')).toHaveCount(0);
    await expect(page.locator('.btn-campana-marcar-vista')).toHaveCount(0);
  });

  test('varios mensajes nuevos del mismo ticket se agrupan en una sola fila', async ({ page }) => {
    await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 456 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 456 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 3, COD_RECLAMO: 456 }),
    ]);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await page.locator('#campana-notificaciones').click();

    const lista = page.locator('#lista-dropdown-campana-notificaciones');
    await expect(lista).toContainText('Tenés');
    await expect(lista).toContainText('3');
    await expect(lista).toContainText('mensajes nuevos en el ticket');
    await expect(lista.locator('.border.rounded-3')).toHaveCount(1);
  });

  test('mensaje nuevo y cambio de estado del mismo ticket se muestran en filas separadas, nunca combinadas', async ({ page }) => {
    await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 789, TIPO_NOTIF: 1 }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 789, TIPO_NOTIF: 2, ESTADO_NUEVO: 'FINALIZADO', DESCRIPCION_TIPO_NOTIF: 'Cambio de estado' }),
    ]);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await page.locator('#campana-notificaciones').click();

    const lista = page.locator('#lista-dropdown-campana-notificaciones');
    await expect(lista.locator('.border.rounded-3')).toHaveCount(2);
    await expect(lista).toContainText('cambió de estado a');
    await expect(lista).toContainText('FINALIZADO');
  });

  test('presupuesto aprobado se muestra en verde y rechazado en rojo', async ({ page }) => {
    await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', [
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1, COD_RECLAMO: 111, TIPO_NOTIF: 3, DESCRIPCION_TIPO_NOTIF: 'Presupuesto aprobado' }),
      filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2, COD_RECLAMO: 222, TIPO_NOTIF: 4, DESCRIPCION_TIPO_NOTIF: 'Presupuesto rechazado' }),
    ]);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await page.locator('#campana-notificaciones').click();

    const lista = page.locator('#lista-dropdown-campana-notificaciones');
    await expect(lista.locator('b.text-success', { hasText: 'Presupuesto aprobado' })).toBeVisible();
    await expect(lista.locator('b.text-danger', { hasText: 'Presupuesto rechazado' })).toBeVisible();
  });

  // Change: ba-notificaciones-asignacion-agendamiento-ticket. "Ticket asignado" (5) y "Evento de
  // ticket agendado" (6) parsean ESTADO_NUEVO para mostrar el nombre en negrita y el ticket como
  // link -- mismo estilo visual que el resto de los tipos (ver
  // portal_de_tickets/campana-notificaciones), sin DESCRIPCION_TIPO_NOTIF ni el sufijo "en el
  // ticket".
  test('"Ticket asignado" muestra el nombre en negrita y el ticket como link en el dropdown', async ({ page }) => {
    await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', [
      filaNotif({
        COD_NOTIF_MENSAJE_TICKET: 1,
        COD_RECLAMO: 1234,
        TIPO_NOTIF: 5,
        DESCRIPCION_TIPO_NOTIF: 'Ticket asignado',
        ESTADO_NUEVO: 'Bautista Rodriguez te asignó el ticket #1234',
      }),
    ]);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await page.locator('#campana-notificaciones').click();

    const lista = page.locator('#lista-dropdown-campana-notificaciones');
    await expect(lista).toContainText('Bautista Rodriguez te asignó el ticket #1234');
    await expect(lista).not.toContainText('en el ticket #1234');
    await expect(lista.locator('b', { hasText: 'Bautista Rodriguez' })).toBeVisible();
    await expect(lista.locator('a:has-text("#1234")')).toHaveClass(/text-primary/);
  });

  test('"Evento de ticket agendado" muestra el nombre en negrita y el ticket como link en el dropdown', async ({ page }) => {
    await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', [
      filaNotif({
        COD_NOTIF_MENSAJE_TICKET: 1,
        COD_RECLAMO: 1234,
        TIPO_NOTIF: 6,
        DESCRIPCION_TIPO_NOTIF: 'Evento de ticket agendado',
        ESTADO_NUEVO: 'Bautista Rodriguez te agendó el ticket #1234',
      }),
    ]);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await page.locator('#campana-notificaciones').click();

    const lista = page.locator('#lista-dropdown-campana-notificaciones');
    await expect(lista).toContainText('Bautista Rodriguez te agendó el ticket #1234');
    await expect(lista).not.toContainText('en el ticket #1234');
    await expect(lista.locator('b', { hasText: 'Bautista Rodriguez' })).toBeVisible();
    await expect(lista.locator('a:has-text("#1234")')).toHaveClass(/text-primary/);
  });

  test('"Ver todas las notificaciones" es un link directo a abm/notificaciones', async ({ page }) => {
    await mockearWebservice(page, 'PROC_LIST_NOTIF_MSJ_TICKET', [filaNotif({})]);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await page.locator('#campana-notificaciones').click();

    const link = page.locator('#btn-campana-ver-todas');
    await expect(link).toHaveAttribute('href', '/abm/notificaciones');

    await link.click();
    await expect(page).toHaveURL(/\/abm\/notificaciones/);
  });
});
