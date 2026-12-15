const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

// Change: ba-notificaciones-campana-portal-tickets (ver openspec/changes/
// ba-notificaciones-campana-portal-tickets). Cubre:
// - detalleTicketInterno/notificacion-cambio-estado-ticket: BTN_GUARDAR_INFO_CLICK dispara
//   notificarCambioEstadoACliente() (PROC_INS_NOTIF_MSJ_TICKET, P_TIPO_NOTIF = 2) solo cuando
//   cambia la categoría GRUESA de ESTADO (ESTADOS_RECLAMOS.ESTADO), no cualquier cambio de
//   RESULTADO_RECLAMO granular -- ver cargarInformacionTicket() en FORM_SCRIPTS.js.
// - detalle_ticket_interno/notificacion-mensaje-nuevo (requerimiento de auto-marcado): al entrar al
//   ticket, autoMarcarNotificacionesPropiasDelTicket() marca como vistas TODAS las notificaciones
//   pendientes de ESE ticket (mensaje, cambio de estado, presupuesto), no solo las de mensaje nuevo.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421176-detalleTicketInterno';
const NRO_TICKET = 74783;

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

async function abrirDetalleTicket(page, nroTicket = NRO_TICKET) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  const config = loadConfig(INSTANCIA);
  const baseUrl = (config.credenciales.porFormulario[FORMULARIO] || {}).baseUrl || config.baseUrl;
  await page.goto(`${baseUrl}/abm/detalleTicketInterno?nroTicket=${nroTicket}`, { waitUntil: 'domcontentloaded' });
}

function espiarLlamadaWebservice(page, nombreMetodo) {
  const llamadas = [];
  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';
    if (request.method() === 'POST' && postData.includes(`_nombreMetodo_=${nombreMetodo}`)) {
      llamadas.push(postData);
    }
    await route.fallback();
  });
  return llamadas;
}

function mockearWebserviceFijo(page, nombreMetodo, table) {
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

function infoTicket(overrides) {
  return Object.assign({
    ESTADO: 'PENDIENTE',
    PRIORIDAD: 'ALTA',
    TIPO_SISTEMA: 'Facturación',
    COD_TIPO_TICKET: 9,
    TIPO_TICKET: 'OTRO / SIN DETERMINAR',
    COD_USUARIO_ASIGNADO: 555,
    ASIGNADO_A: 'Juan Perez',
    COD_CLIENTE_TICKET: 501,
    RESULTADO: 'PARA REVISAR',
    COD_RESULTADO_RECLAMO_VIGENTE: 10,
  }, overrides);
}

test.describe('notificación de cambio de estado (categoría gruesa) desde BTN_GUARDAR_INFO_CLICK', () => {
  test('guardar con cambio de categoría de ESTADO dispara PROC_INS_NOTIF_MSJ_TICKET con TIPO_NOTIF 2', async ({ page }) => {
    await mockearWebserviceFijo(page, 'PROC_GET_HITOS_TICKET_PORTAL', []);
    await mockearWebserviceFijo(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', []);

    let guardado = false;
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_GET_INFO_TICKET_PORTAL')) {
        const datos = guardado ? infoTicket({ ESTADO: 'RESUELTO', COD_RESULTADO_RECLAMO_VIGENTE: 20, RESULTADO: 'RESUELTO' }) : infoTicket({});
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [datos] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_INS_MEN_TICKET_PORTAL')) {
        guardado = true;
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 900, COD_RESULTADO_RECLAMO: 20 }] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_INS_NOTIF_MSJ_TICKET')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [{ RESULTADO: 1, MENSAJE_ERROR: null }] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.fallback();
    });

    const llamadasNotif = espiarLlamadaWebservice(page, 'PROC_INS_NOTIF_MSJ_TICKET');

    await abrirDetalleTicket(page);
    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    await expect(page.locator('#select-estado')).toHaveValue('10');

    await page.evaluate(() => {
      JKSelectInstances['select-estado'].selectItem(20, 'RESUELTO');
    });
    await page.locator('#textarea-comentario-edicion').fill('Cambio de estado de prueba');
    await page.locator('#btn-guardar-info').click();

    await expect.poll(() => llamadasNotif.length, {
      message: 'esperando la llamada a PROC_INS_NOTIF_MSJ_TICKET',
    }).toBeGreaterThan(0);

    expect(llamadasNotif[0]).toContain('P_TIPO_NOTIF=2');
    expect(llamadasNotif[0]).toContain('P_ESTADO_NUEVO=RESUELTO');
    expect(llamadasNotif[0]).toContain(`P_COD_CLIENTE_DESTINO=${infoTicket({}).COD_CLIENTE_TICKET}`);
  });

  test('guardar sin cambio de categoría de ESTADO no dispara ninguna notificación', async ({ page }) => {
    await mockearWebserviceFijo(page, 'PROC_GET_HITOS_TICKET_PORTAL', []);
    await mockearWebserviceFijo(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', []);
    // Mismo ESTADO ('PENDIENTE') antes y después -- ni siquiera cambia el RESULTADO granular acá.
    await mockearWebserviceFijo(page, 'PROC_GET_INFO_TICKET_PORTAL', [infoTicket({})]);
    await mockearWebserviceFijo(page, 'PROC_INS_MEN_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 901, COD_RESULTADO_RECLAMO: 10 }]);

    const llamadasNotif = espiarLlamadaWebservice(page, 'PROC_INS_NOTIF_MSJ_TICKET');

    await abrirDetalleTicket(page);
    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();

    await page.locator('#textarea-comentario-edicion').fill('Comentario sin cambiar estado');
    await page.locator('#btn-guardar-info').click();

    await expect(page.locator('#modal-editar-informacion')).toBeHidden();
    await page.waitForTimeout(300);
    expect(llamadasNotif.length).toBe(0);
  });
});

test.describe('auto-marcado al entrar al ticket cubre todos los tipos de notificación', () => {
  test('con notificaciones pendientes de mensaje, estado y presupuesto para este ticket, las tres se marcan como vistas al cargar', async ({ page }) => {
    await mockearWebserviceFijo(page, 'PROC_GET_HITOS_TICKET_PORTAL', []);
    await mockearWebserviceFijo(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', []);
    await mockearWebserviceFijo(page, 'PROC_GET_INFO_TICKET_PORTAL', [infoTicket({})]);
    await mockearWebserviceFijo(page, 'PROC_LIST_NOTIF_MSJ_TICKET', [
      { COD_NOTIF_MENSAJE_TICKET: 10, COD_RECLAMO: NRO_TICKET, TIPO_NOTIF: 1, DESCRIPCION_TIPO_NOTIF: 'Mensaje nuevo', ESTADO_NUEVO: null, NOMBRE_REMITENTE: 'Juan Perez', FECHA_HORA: '2026-11-26T10:00:00', RESULTADO: 1, MENSAJE_ERROR: null },
      { COD_NOTIF_MENSAJE_TICKET: 11, COD_RECLAMO: NRO_TICKET, TIPO_NOTIF: 2, DESCRIPCION_TIPO_NOTIF: 'Cambio de estado', ESTADO_NUEVO: 'RESUELTO', NOMBRE_REMITENTE: null, FECHA_HORA: '2026-11-26T10:00:00', RESULTADO: 1, MENSAJE_ERROR: null },
      { COD_NOTIF_MENSAJE_TICKET: 12, COD_RECLAMO: NRO_TICKET, TIPO_NOTIF: 3, DESCRIPCION_TIPO_NOTIF: 'Presupuesto aprobado', ESTADO_NUEVO: null, NOMBRE_REMITENTE: null, FECHA_HORA: '2026-11-26T10:00:00', RESULTADO: 1, MENSAJE_ERROR: null },
      // Notificación de OTRO ticket -- no debe marcarse.
      { COD_NOTIF_MENSAJE_TICKET: 99, COD_RECLAMO: NRO_TICKET + 1, TIPO_NOTIF: 1, DESCRIPCION_TIPO_NOTIF: 'Mensaje nuevo', ESTADO_NUEVO: null, NOMBRE_REMITENTE: 'Otro', FECHA_HORA: '2026-11-26T10:00:00', RESULTADO: 1, MENSAJE_ERROR: null },
    ]);
    await mockearWebserviceFijo(page, 'PROC_MARCAR_VISTA_NOTIF_TICKET', [{ RESULTADO: 1, MENSAJE_ERROR: null }]);

    const llamadasMarcarVista = espiarLlamadaWebservice(page, 'PROC_MARCAR_VISTA_NOTIF_TICKET');

    await abrirDetalleTicket(page);

    await expect.poll(() => llamadasMarcarVista.length, {
      message: 'esperando que se marquen como vistas las 3 notificaciones de este ticket',
    }).toBe(3);

    const codsMarcados = llamadasMarcarVista.map((l) => l.match(/P_COD_NOTIF_MENSAJE_TICKET=(\d+)/)[1]).sort();
    expect(codsMarcados).toEqual(['10', '11', '12']);
  });
});
