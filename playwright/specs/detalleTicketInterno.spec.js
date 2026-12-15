const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig, gotoConReintento } = require('../helpers/login');

// Change: ba-mostrar-mensaje-en-hitos-sistema-detalle-ticket (ver openspec/changes/
// ba-mostrar-mensaje-en-hitos-sistema-detalle-ticket). Cubre la capability
// detalle_ticket_interno/mensaje-en-hito-sistema sobre 170421176-detalleTicketInterno: mismo
// comportamiento que detalleTicket.spec.js pero para la vista admin.
//
// PROC_GET_ADJUNTOS_TICKET_PORTAL y PROC_GET_HITOS_TICKET_PORTAL se mockean (page.route sobre
// **/webservice/wsmetodo, mismo patrón que dashboardTicketsInterno.spec.js) para controlar de
// forma determinística el contenido de MENSAJE/MENSAJE_EDITADO de la fila bajo prueba.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421176-detalleTicketInterno';
const NRO_TICKET = 74783;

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
    // route.fallback() (no route.continue()) - Playwright invoca las rutas que matchean una URL en
    // orden LIFO; con continue() esta rama manda la request directo a la red real y saltea
    // cualquier otro mockearWebservice() registrado ANTES para un nombreMetodo distinto sobre el
    // mismo patrón **/webservice/wsmetodo (confirmado reproduciendo el bug con dos mocks activos a
    // la vez - ver ba-vincular-tareas-detalle-ticket-interno). fallback() cede correctamente al
    // siguiente handler registrado que matchee.
    await route.fallback();
  });
}

async function mockearHitos(page, hitos) {
  await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', []);
  await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', hitos);
}

async function abrirDetalleTicket(page, nroTicket = NRO_TICKET) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  const config = loadConfig(INSTANCIA);
  const baseUrl = (config.credenciales.porFormulario[FORMULARIO] || {}).baseUrl || config.baseUrl;
  // 'domcontentloaded', no 'networkidle' (ba-notificaciones-mensaje-ticket): FORM_ONLOAD ahora abre
  // una conexión SignalR persistente (ControlesChat.ConectarServidor(), necesaria para notificar al
  // enviar un mensaje) -- con 'networkidle' el goto queda colgado esperando que esa conexión
  // "termine" (nunca lo hace), mismo problema ya documentado en pruebaAdjuntos.spec.js.
  await page.goto(`${baseUrl}/abm/detalleTicketInterno?nroTicket=${nroTicket}`, { waitUntil: 'domcontentloaded' });
}

// Detecta cuántas veces (y con qué body) se invocó un método de webservice puntual, sin alterar la
// respuesta real. Playwright invoca las rutas que matchean una URL en orden LIFO (la más reciente
// primera); a diferencia de espiarLlamadaWebservice en misTareas.spec.js (que nunca convive con un
// mockearWebservice del mismo método en el mismo test), acá SÍ hace falta que la request siga
// cayendo en los mocks ya registrados con mockearWebservice/mockearHitos -- por eso usa
// route.fallback() en vez de route.continue(): fallback() cede la request al siguiente handler que
// matchee (los registrados antes), mientras que continue() la despacha directo a la red real
// salteando cualquier mock anterior (confirmado reproduciendo el bug: sin fallback(), GRID_TAREAS
// y GRID_SELECT_ASIG_TICKET terminaban poblados con datos reales de la instancia en vez del mock).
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

// Campos comunes que trae siempre la fila real de PROC_GET_HITOS_TICKET_PORTAL y que
// construirMensaje() necesita para renderizar la burbuja de chat correctamente (si faltan,
// ej. ELIMINADO undefined, construirMensaje los trata como "no viene" y renderiza el estado
// "Mensaje eliminado" en vez del contenido real).
function filaHitoSistema(overrides) {
  return Object.assign({
    ES_MENSAJE_CLIENTE: 1,
    COD_USUARIO: 555,
    USUARIO: 'Juan Perez',
    ENTIDAD: 'Cliente Prueba',
    ADJUNTOS: 0,
    LEIDO: 1,
    ELIMINADO: 0,
    VISIBLE_CLIENTE: 1,
    COD_MENSAJE_RESPUESTA: null,
    USUARIO_RESPUESTA: null,
    TEXTO_RESPUESTA: null,
    COLOR_PERFIL_JK: '#3B82F6',
  }, overrides);
}

test('hito de asignación con mensaje de cliente asociado muestra el hito y el mensaje original en formato de chat', async ({ page }) => {
  await mockearHitos(page, [filaHitoSistema({
    TIPO_HITO: 'ASIGNACION',
    ES_HITO_SISTEMA: 1,
    TEXTO_HITO: 'Ticket asignado a Juan Perez',
    MENSAJE: 'Se rompió la impresora fiscal, necesito que revisen urgente',
    MENSAJE_EDITADO: null,
    FECHA_HORA: '2026-09-24T10:00:00',
    COD_MENSAJE_CLIENTE: 1,
  })]);

  await abrirDetalleTicket(page);

  const contenedor = page.locator('#contenedor-mensajes');
  await expect(contenedor).toContainText('Ticket asignado a Juan Perez');
  // El mensaje se renderiza reutilizando construirMensaje() (misma burbuja de chat que un
  // mensaje normal, con #mensaje-<COD_MENSAJE_CLIENTE> y su clase contenedor-texto-mensaje).
  await expect(contenedor.locator('#mensaje-1 .contenedor-texto-mensaje')).toContainText('Se rompió la impresora fiscal, necesito que revisen urgente');
});

test('hito de sistema sin mensaje asociado no agrega una burbuja de mensaje vacía', async ({ page }) => {
  await mockearHitos(page, [filaHitoSistema({
    TIPO_HITO: 'CAMBIO_ESTADO',
    ES_HITO_SISTEMA: 1,
    TEXTO_HITO: 'Estado cambiado de Abierto a En progreso',
    MENSAJE: null,
    MENSAJE_EDITADO: null,
    FECHA_HORA: '2026-09-24T11:00:00',
    COD_MENSAJE_CLIENTE: 2,
  })]);

  await abrirDetalleTicket(page);

  const contenedor = page.locator('#contenedor-mensajes');
  await expect(contenedor).toContainText('Estado cambiado de Abierto a En progreso');
  await expect(contenedor.locator('#mensaje-2')).toHaveCount(0);
});

test('mensaje editado tiene prioridad sobre el mensaje original', async ({ page }) => {
  await mockearHitos(page, [filaHitoSistema({
    TIPO_HITO: 'ASIGNACION',
    ES_HITO_SISTEMA: 1,
    TEXTO_HITO: 'Ticket asignado a Juan Perez',
    MENSAJE: 'texto original sin editar',
    MENSAJE_EDITADO: 'texto ya editado por el cliente',
    FECHA_HORA: '2026-09-24T10:00:00',
    COD_MENSAJE_CLIENTE: 1,
  })]);

  await abrirDetalleTicket(page);

  const bloqueMensaje = page.locator('#mensaje-1 .contenedor-texto-mensaje');
  await expect(bloqueMensaje).toContainText('texto ya editado por el cliente');
  await expect(bloqueMensaje).not.toContainText('texto original sin editar');
});

// Change: ba-saltos-linea-mensajes-markdown (ver openspec/changes/ba-saltos-linea-mensajes-markdown).
// Cubre detalle_ticket_interno/markdown-en-chat-hitos: marked.parse(..., { breaks: true }) en el
// chat general de hitos, el preview de pedido (#prev-pedido) y el panel "Cotizaciones internas"
// traduce un único `\n` del texto Markdown a un salto de línea visual (<br>) sin dejar de
// interpretar el resto del Markdown soportado.
test.describe('saltos de línea simples en Markdown (chat de hitos, preview de pedido y cotizaciones internas)', () => {
  test('un hito con `\\n` simple en TEXTO_HITO se renderiza con <br> en el chat general', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Primera línea\nSegunda línea',
      FECHA_HORA: '2026-10-28T10:00:00',
      COD_MENSAJE_CLIENTE: 40,
    })]);

    await abrirDetalleTicket(page);

    const bloqueMensaje = page.locator('#mensaje-40 .contenedor-texto-mensaje');
    await expect(bloqueMensaje.locator('br')).toHaveCount(1);
    await expect(bloqueMensaje).toContainText('Primera línea');
    await expect(bloqueMensaje).toContainText('Segunda línea');
  });

  test('el preview de pedido (#prev-pedido) con `\\n` simple en PEDIDO_NORMALIZADO se renderiza con <br>', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      TITULO_TICKET: 'Ticket de prueba',
      PEDIDO_NORMALIZADO: 'Producto A\nProducto B',
      PRIORIDAD: 'MEDIA',
      COD_USUARIO_ASIGNADO: null,
      ASIGNADO_A: null,
      COD_DESARROLLADOR_ASIGNADO: null,
    }]);

    await abrirDetalleTicket(page);

    const preview = page.locator('#prev-pedido');
    await expect(preview.locator('br')).toHaveCount(1);
    await expect(preview).toContainText('Producto A');
    await expect(preview).toContainText('Producto B');
  });

  test('una cotización interna con `\\n` simple en TEXTO_HITO se renderiza con <br> en el panel "Cotizaciones internas"', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      ES_COTIZACION_INTERNA: 1,
      TEXTO_HITO: 'Primera línea\nSegunda línea',
      COD_USUARIO: 555,
      FECHA_HORA: '2026-10-28T10:00:00',
      COD_MENSAJE_CLIENTE: 41,
    })]);

    await abrirDetalleTicket(page);

    const card = page.locator('#contenedor-cotizaciones-internas');
    await expect(card.locator('br')).toHaveCount(1);
    await expect(card).toContainText('Primera línea');
    await expect(card).toContainText('Segunda línea');
  });
});

// Change: ba-vincular-tareas-detalle-ticket-interno (ver openspec/changes/
// ba-vincular-tareas-detalle-ticket-interno). Cubre la capability
// detalle_ticket_interno/vinculacion-tarea-interna: vincular una tarea propia existente (grilla
// seleccionable + botón "Vincular") o crear una tarea nueva ya vinculada al ticket actual.
//
// GET_ASIGNACION_DESARROLLADORES/UDP_ASIGNACION_JK3/SET_ASIGNACION_JK3 se mockean con
// mockearWebservice (ya definido arriba). PROC_GET_TAREAS_ASOCIADAS (recargarTareas) NO se mockea
// a propósito -- mismo criterio que el resto de este archivo, que deja pasar esa llamada al
// backend real de la instancia CREAR -- así que la recarga se verifica por conteo de llamadas
// (espiarLlamadaWebservice), no por el contenido final de GRID_TAREAS.

const CODIGO_DESARROLLADOR_PROPIO = 17042111;

function tareaPropia(overrides) {
  return Object.assign({
    COD_ASIGNACION_JK3: 900,
    NOMBRE_ASIGNACION: 'Tarea de prueba',
    ESTADO_ASIGNACION: 'POR INICIAR',
    NRO_TICKET: null,
    COD_DESARROLLADOR: CODIGO_DESARROLLADOR_PROPIO,
    DESCRIPCION: 'Descripcion de prueba',
    ES_DESCANSO: 0,
    HORAS_ESTIMADAS: 5,
    PRIORIDAD: 3,
    COD_PROCESO_SISTEMA: null,
    COD_TIPO_ASIGNACION_JK3: 1,
    COD_EMPRESA: null,
    COD_DESARROLLADOR_RESP: CODIGO_DESARROLLADOR_PROPIO,
    FECHA_COMPROMISO: null,
  }, overrides);
}

test.describe('vincular tarea existente', () => {
  test('click en "vincular tarea" abre la modal con la grilla de tareas propias poblada', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'GET_ASIGNACION_DESARROLLADORES', [tareaPropia({})]);

    await abrirDetalleTicket(page);
    await page.locator('#BTN_VINCULAR_TAREA').click();

    await expect(page.locator('#modal-vincular-tarea')).toBeVisible();
    await expect(page.locator('#GRID_SELECT_ASIG_TICKET tbody tr')).toHaveCount(1);
    await expect(page.locator('#GRID_SELECT_ASIG_TICKET tbody tr').first()).toContainText('Tarea de prueba');
  });

  test('seleccionar una fila no dispara ninguna llamada de red', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'GET_ASIGNACION_DESARROLLADORES', [tareaPropia({})]);

    await abrirDetalleTicket(page);
    await page.locator('#BTN_VINCULAR_TAREA').click();
    await expect(page.locator('#modal-vincular-tarea')).toBeVisible();

    const llamadasUdp = espiarLlamadaWebservice(page, 'UDP_ASIGNACION_JK3');
    // El evento SeleccionFila lo dispara la celda SEL (primera columna, checkbox), no la fila
    // entera - mismo patrón confirmado en misTareas.spec.js (grillaselectasig).
    await page.locator('#GRID_SELECT_ASIG_TICKET tbody tr').first().locator('td').first().click();

    await page.waitForTimeout(300);
    expect(llamadasUdp.length).toBe(0);
  });

  test('click en "Vincular" ejecuta UDP_ASIGNACION_JK3 con el ticket actual y recarga GRID_TAREAS', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'GET_ASIGNACION_DESARROLLADORES', [tareaPropia({ COD_ASIGNACION_JK3: 901 })]);
    await mockearWebservice(page, 'UDP_ASIGNACION_JK3', [{ RESULTADO: 1, MENSAJE: '' }]);

    const llamadasTareas = espiarLlamadaWebservice(page, 'PROC_GET_TAREAS_ASOCIADAS');
    const llamadasUdp = espiarLlamadaWebservice(page, 'UDP_ASIGNACION_JK3');

    await abrirDetalleTicket(page);
    const llamadasTareasIniciales = llamadasTareas.length;

    await page.locator('#BTN_VINCULAR_TAREA').click();
    await expect(page.locator('#modal-vincular-tarea')).toBeVisible();
    await expect(page.locator('#GRID_SELECT_ASIG_TICKET tbody tr')).toHaveCount(1);
    await page.locator('#GRID_SELECT_ASIG_TICKET tbody tr').first().locator('td').first().click();
    await page.locator('#BTN_CONFIRMAR_VINCULAR_TAREA').click();

    await expect.poll(() => llamadasUdp.length, {
      message: 'esperando la llamada a UDP_ASIGNACION_JK3',
    }).toBeGreaterThan(0);

    expect(llamadasUdp[0]).toContain(`NRO_TICKET=${NRO_TICKET}`);
    expect(llamadasUdp[0]).toContain('COD_ASIGNACION_JK3=901');

    await expect(page.locator('#modal-vincular-tarea')).toBeHidden();
    await expect.poll(() => llamadasTareas.length, {
      message: 'esperando que recargarTareas() vuelva a llamar a PROC_GET_TAREAS_ASOCIADAS',
    }).toBeGreaterThan(llamadasTareasIniciales);
  });

  test('cerrar la modal sin vincular no modifica nada', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'GET_ASIGNACION_DESARROLLADORES', [tareaPropia({})]);

    const llamadasUdp = espiarLlamadaWebservice(page, 'UDP_ASIGNACION_JK3');

    await abrirDetalleTicket(page);
    await page.locator('#BTN_VINCULAR_TAREA').click();
    await expect(page.locator('#modal-vincular-tarea')).toBeVisible();

    await page.locator('#modal-vincular-tarea .close').click();
    await expect(page.locator('#modal-vincular-tarea')).toBeHidden();

    await page.waitForTimeout(300);
    expect(llamadasUdp.length).toBe(0);
  });
});

// Change: ba-fix-duplicados-tareas-asociadas (ver openspec/changes/
// ba-fix-duplicados-tareas-asociadas). Cubre las capabilities detalle_ticket_interno/
// tareas-asociadas-sin-duplicados y detalle_ticket_interno/ver-tarea-asociada-pestana-nueva.
test.describe('listado de tareas asociadas: sin duplicados y botón "ver" en pestaña nueva', () => {
  // PROC_GET_TAREAS_ASOCIADAS no se mockea a propósito en este test (mismo criterio que el resto
  // de este archivo para este webservice, ver comentario en "vincular tarea existente") -- el
  // ticket real #72211 tiene una asignación (#D-5836) de un desarrollador (COD_DESARROLLADOR
  // 100936) con dos registros en USUARIOS, justo el escenario que multiplicaba filas antes del fix
  // de PROC_GET_TAREAS_ASOCIADAS (confirmado por query_database, ver tasks.md 2.3).
  test('una tarea asociada a un responsable con múltiples registros de USUARIOS aparece una única vez', async ({ page }) => {
    await mockearHitos(page, []);

    await abrirDetalleTicket(page, 72211);

    await expect(page.locator('#GRID_TAREAS tbody tr', { hasText: '#D-5836' })).toHaveCount(1);
  });

  test('el botón "ver" de una tarea abre en una pestaña nueva, sin navegar la pestaña actual', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_TAREAS_ASOCIADAS', [{
      COD_ASIGNACION_JK3: 950,
      NOMBRE: 'Tarea de prueba',
      RESPONSABLE: 'Desarrollador de prueba',
      ESTADO_ASIGNACION: 'POR INICIAR',
      HORAS_ESTIMADAS: 2,
      COLOR_PERFIL_JK: '#3B82F6',
      COD_DESARROLLADOR: CODIGO_DESARROLLADOR_PROPIO,
    }]);

    await abrirDetalleTicket(page);

    const link = page.locator('#GRID_TAREAS a[href*="/abm/misTareas?detalleT=950"]');
    await expect(link).toHaveAttribute('target', '_blank');

    const [popup] = await Promise.all([
      page.waitForEvent('popup'),
      link.click(),
    ]);
    await popup.waitForLoadState();
    expect(popup.url()).toContain('/abm/misTareas?detalleT=950');

    // La pestaña original sigue en detalleTicketInterno, no navegó.
    expect(page.url()).toContain(`/abm/detalleTicketInterno?nroTicket=${NRO_TICKET}`);

    await popup.close();
  });
});

test.describe('vincular tarea nueva', () => {
  test('click en "vincular tarea nueva" abre el modal sin el campo de ticket visible', async ({ page }) => {
    await mockearHitos(page, []);

    await abrirDetalleTicket(page);
    await page.locator('#btn-vincular-tarea-nueva-header').click();

    await expect(page.locator('#modal-vincular-tarea-nueva')).toBeVisible();
    // No existe ningún control equivalente a #txtAsignarTicket en este modal (ver design.md /
    // tasks.md 3.2) - NRO_TICKET se fija por código en el evento "Guardar", nunca por un campo.
    await expect(page.locator('#modal-vincular-tarea-nueva #txtAsignarTicket')).toHaveCount(0);
  });

  test('guardar crea la tarea con SET_ASIGNACION_JK3 fijando el ticket actual y recarga GRID_TAREAS', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'SET_ASIGNACION_JK3', [{ RESULTADO: 1, MENSAJE: '' }]);

    const llamadasTareas = espiarLlamadaWebservice(page, 'PROC_GET_TAREAS_ASOCIADAS');
    const llamadasSet = espiarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');

    await abrirDetalleTicket(page);
    const llamadasTareasIniciales = llamadasTareas.length;

    await page.locator('#btn-vincular-tarea-nueva-header').click();
    await expect(page.locator('#modal-vincular-tarea-nueva')).toBeVisible();

    await page.locator('#txtNombreVinc').fill('Tarea nueva de prueba');
    await page.locator('#descripcionVinc').fill('Descripcion de prueba');
    await page.locator('#horasEstimadasVinc').fill('4');
    await page.evaluate((codDesarrolladorPropio) => {
      JKSelectInstances['selDesVinc'].selectItem(codDesarrolladorPropio, 'Desarrollador de prueba');
      JKSelectInstances['selDesRespVinc'].selectItem(codDesarrolladorPropio, 'Desarrollador de prueba');
      JKSelectInstances['selPrioridadVinc'].selectItem(3, 'Alta');
      JKSelectInstances['selTipoVinc'].selectItem(1, 'Tipo de prueba');
    }, CODIGO_DESARROLLADOR_PROPIO);

    await page.locator('#BTN_GUARDAR_VINCULAR_TAREA_NUEVA').click();

    await expect.poll(() => llamadasSet.length, {
      message: 'esperando la llamada a SET_ASIGNACION_JK3',
    }).toBeGreaterThan(0);

    expect(llamadasSet[0]).toContain(`NRO_TICKET=${NRO_TICKET}`);

    await expect(page.locator('#modal-vincular-tarea-nueva')).toBeHidden();
    await expect.poll(() => llamadasTareas.length, {
      message: 'esperando que recargarTareas() vuelva a llamar a PROC_GET_TAREAS_ASOCIADAS',
    }).toBeGreaterThan(llamadasTareasIniciales);
  });

  // Change: ba-mejora-boton-vincular-tarea-nueva. Los campos obligatorios del modal deben coincidir
  // con abm/misTareas (modal-agregar-tarea, validacionesIniciales()): solo nombre, descripcion,
  // desarrollador y tipo de tarea -- responsable/prioridad/horas estimadas son opcionales ahi
  // tambien, con asterisco rojo (`<span style="color:red">*</span>`) solo en los 4 obligatorios.
  test('guardar sin completar responsable, prioridad ni horas estimadas igual crea la tarea (mismos campos obligatorios que misTareas)', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'SET_ASIGNACION_JK3', [{ RESULTADO: 1, MENSAJE: '' }]);

    const llamadasSet = espiarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');

    await abrirDetalleTicket(page);
    await page.locator('#btn-vincular-tarea-nueva-header').click();
    await expect(page.locator('#modal-vincular-tarea-nueva')).toBeVisible();

    await expect(page.locator('#txtNombreVinc').locator('xpath=../label')).toHaveText('Nombre *');
    await expect(page.locator('#descripcionVinc').locator('xpath=../label')).toHaveText('Descripcion *');
    await expect(page.locator('#selDesVinc').locator('xpath=../label')).toHaveText('Desarrollador *');
    await expect(page.locator('#selTipoVinc').locator('xpath=../label')).toHaveText('Tipo tarea *');
    await expect(page.locator('#txtNombreVinc').locator('xpath=../label/span')).toHaveCSS('color', 'rgb(255, 0, 0)');
    await expect(page.locator('#selDesRespVinc').locator('xpath=../label')).toHaveText('Responsable');
    await expect(page.locator('#selPrioridadVinc').locator('xpath=../label')).toHaveText('Prioridad');
    await expect(page.locator('#horasEstimadasVinc').locator('xpath=../label')).toHaveText('Horas estimadas');

    await page.locator('#txtNombreVinc').fill('Tarea nueva de prueba');
    await page.locator('#descripcionVinc').fill('Descripcion de prueba');
    await page.evaluate((codDesarrolladorPropio) => {
      JKSelectInstances['selDesVinc'].selectItem(codDesarrolladorPropio, 'Desarrollador de prueba');
      JKSelectInstances['selTipoVinc'].selectItem(1, 'Tipo de prueba');
    }, CODIGO_DESARROLLADOR_PROPIO);

    await page.locator('#BTN_GUARDAR_VINCULAR_TAREA_NUEVA').click();

    await expect.poll(() => llamadasSet.length, {
      message: 'esperando la llamada a SET_ASIGNACION_JK3',
    }).toBeGreaterThan(0);
    await expect(page.locator('#modal-vincular-tarea-nueva')).toBeHidden();
  });

  test('cancelar el modal de tarea nueva no crea nada', async ({ page }) => {
    await mockearHitos(page, []);

    const llamadasSet = espiarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');

    await abrirDetalleTicket(page);
    await page.locator('#btn-vincular-tarea-nueva-header').click();
    await expect(page.locator('#modal-vincular-tarea-nueva')).toBeVisible();

    await page.locator('#modal-vincular-tarea-nueva .close').click();
    await expect(page.locator('#modal-vincular-tarea-nueva')).toBeHidden();

    await page.waitForTimeout(300);
    expect(llamadasSet.length).toBe(0);
  });

  // Change: ba-mejora-boton-vincular-tarea-nueva (ver openspec/changes/
  // ba-mejora-boton-vincular-tarea-nueva). Cubre la capability detalle_ticket_interno/
  // vinculacion-tarea-interna, requirement "Vincular tarea nueva desde detalleTicketInterno":
  // el modal precarga nombre/descripcion/prioridad/desarrollador a partir del ticket actual.
  // PROC_GET_INFO_TICKET_PORTAL se mockea con los 4 datos de origen; COD_DESARROLLADOR_ASIGNADO es
  // la columna nueva agregada por db-scripts/detalleTicketInterno/aplicados/
  // 20261030-agregar-cod-desarrollador-asignado-proc-get-info-ticket-portal.sql (mapea
  // USUARIOS.COD_DESARROLLADOR, no COD_USUARIO_ASIGNADO -- ver design.md).
  test('el modal se abre con nombre, descripción, prioridad, desarrollador y empresa precargados desde el ticket', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      TITULO_TICKET: 'Error al imprimir comprobante de servicio',
      PEDIDO_NORMALIZADO: 'El cliente necesita que se revise la impresion fiscal',
      PRIORIDAD: 'ALTA',
      COD_USUARIO_ASIGNADO: 555,
      ASIGNADO_A: 'Juan Perez',
      COD_DESARROLLADOR_ASIGNADO: 100001,
      COD_CLIENTE_TICKET: 501858,
      NOMBRE_CLIENTE_TICKET: 'JARDINES DE PAZ S.A.',
    }]);

    await abrirDetalleTicket(page);
    await page.locator('#btn-vincular-tarea-nueva-header').click();
    await expect(page.locator('#modal-vincular-tarea-nueva')).toBeVisible();

    await expect(page.locator('#txtNombreVinc')).toHaveValue(`[Ticket: ${NRO_TICKET}] Error al imprimir comprobante de servicio`);
    await expect(page.locator('#descripcionVinc')).toHaveValue('El cliente necesita que se revise la impresion fiscal');
    await expect(page.locator('#selPrioridadVinc')).toHaveValue('3');
    await expect(page.locator('#selDesVinc')).toHaveValue('100001');
    await expect(page.locator('#selEmpresaVinc')).toHaveValue('501858');

    // Los 5 campos siguen siendo editables antes de guardar.
    await page.locator('#txtNombreVinc').fill('Nombre editado a mano');
    await expect(page.locator('#txtNombreVinc')).toHaveValue('Nombre editado a mano');
  });

  test('la descripción cae al primer mensaje del ticket si no hay pedido normalizado', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Se rompió la impresora fiscal, necesito que revisen urgente',
      FECHA_HORA: '2026-09-24T10:00:00',
      COD_MENSAJE_CLIENTE: 1,
    })]);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      TITULO_TICKET: 'Ticket sin pedido normalizado',
      PEDIDO_NORMALIZADO: '',
      PRIORIDAD: 'MEDIA',
      COD_USUARIO_ASIGNADO: null,
      ASIGNADO_A: null,
      COD_DESARROLLADOR_ASIGNADO: null,
    }]);

    await abrirDetalleTicket(page);
    await page.locator('#btn-vincular-tarea-nueva-header').click();
    await expect(page.locator('#modal-vincular-tarea-nueva')).toBeVisible();

    await expect(page.locator('#descripcionVinc')).toHaveValue('Se rompió la impresora fiscal, necesito que revisen urgente');
  });

  test('el campo de desarrollador y el de empresa quedan vacíos si el ticket no tiene usuario asignado ni empresa', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      TITULO_TICKET: 'Ticket sin asignar',
      PEDIDO_NORMALIZADO: 'Pedido de prueba',
      PRIORIDAD: 'SIN ASIGNAR',
      COD_USUARIO_ASIGNADO: null,
      ASIGNADO_A: null,
      COD_DESARROLLADOR_ASIGNADO: null,
      COD_CLIENTE_TICKET: null,
      NOMBRE_CLIENTE_TICKET: null,
    }]);

    await abrirDetalleTicket(page);
    await page.locator('#btn-vincular-tarea-nueva-header').click();
    await expect(page.locator('#modal-vincular-tarea-nueva')).toBeVisible();

    await expect(page.locator('#selDesVinc')).toHaveValue('');
    await expect(page.locator('#selPrioridadVinc')).toHaveValue('');
    await expect(page.locator('#selEmpresaVinc')).toHaveValue('');
  });
});

// Change: ba-descarga-comprobante-presupuesto-ticket-interno (ver openspec/changes/
// ba-descarga-comprobante-presupuesto-ticket-interno). Cubre la capability
// detalle_ticket_interno/descarga-comprobante-presupuesto: click en el botón icon-download de
// una tarjeta de presupuesto dispara insertTablaTempFiltroCompAdicional →
// PROC_GET_FORMATO_COMPROBANTE → procesarDestinoReporte, igual que verFactura() en
// detalleTicket (sin spec propio todavía del lado cliente).
//
// Mismo criterio que consultas_reversiones.spec.js para flujos de reportes: se deja pasar
// PROC_GET_PRES_TICKET_PORTAL/insertTablaTempFiltroCompAdicional/PROC_GET_FORMATO_COMPROBANTE al
// backend real (no se mockean) porque necesitan un COD_TALONARIO/NRO_COMPROBANTE que exista de
// verdad en la base para no fallar - se usa el ticket real #74818 de la instancia CREAR
// (confirmado por query_database: dos presupuestos P-0001-00000048/49, COD_TALONARIO 108, ambos
// "Pendiente de aprobacion"), el mismo usado en la verificación manual de tasks.md 3.1/3.2.
// Change: ba-adjuntos-descargar-pdf-docx (ver openspec/changes/ba-adjuntos-descargar-pdf-docx).
// Cubre la capability detalle_ticket_interno/acciones-adjuntos-pdf-docx sobre
// 170421176-detalleTicketInterno -- mismo comportamiento final que detalleTicket.spec.js (ver ese
// archivo para el detalle de por qué cambió respecto al plan original):
// - PDF: Vista previa + Abrir + Descargar real (fetch + Blob, con el adjunto mockeado vía
//   page.route para que el fetch tenga algo que traer).
// - DOC/DOCX: solo Descargar (Office Online Viewer no es viable en este entorno por falta de HTTPS
//   en el host de adjuntos, y sin visor nativo "Abrir" tampoco mostraba nada útil).
test.describe('acciones de adjuntos PDF y DOCX (Descargar real; DOCX solo Descargar)', () => {
  const RUTA_PDF = 'adjuntos/1700000000002_documento.pdf';
  const RUTA_DOCX = 'adjuntos/1700000000003_documento.docx';

  function hitoConAdjunto(codMensaje, textoHito) {
    return filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: textoHito,
      FECHA_HORA: '2026-09-24T10:00:00',
      COD_MENSAJE_CLIENTE: codMensaje,
      ADJUNTOS: 1,
    });
  }

  function adjuntoDocumento(ruta, overrides) {
    return Object.assign({
      RUTA: ruta,
      OBSERVACION: ruta.split('/').pop(),
      VISIBLE_CLIENTE: 1,
      ELIMINADO: 0,
    }, overrides);
  }

  async function mockearArchivoDescargable(page, ruta, contentType) {
    await page.route(`**/${ruta}`, (route) => route.fulfill({
      status: 200,
      contentType,
      body: Buffer.from('contenido de prueba'),
    }));
  }

  test('un mensaje con adjunto DOCX muestra el mismo formato de miniatura que PDF, pero con ícono azul', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [adjuntoDocumento(RUTA_DOCX, { COD_MENSAJE_CLIENTE: 25 })]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [hitoConAdjunto(25, 'Les envío el documento')]);

    await abrirDetalleTicket(page);

    const bloqueAdjunto = page.locator('#mensaje-25 [onclick*="abrirModalAdjuntos"]');
    const icono = bloqueAdjunto.locator('.icon-file-text');
    await expect(icono).toHaveClass(/text-primary/);
    await expect(icono).not.toHaveClass(/text-danger/);
    await expect(bloqueAdjunto.locator('img')).toHaveCount(0);
  });

  // Bug encontrado en verificación manual (ba-ampliar-formatos-adjuntos-permitidos): construirBloqueAdjunto
  // (la miniatura inline del chat, separada del carrusel de "todos los adjuntos" que sí se había
  // cubierto) solo contemplaba pdf/docx/doc/txt -- cualquier otra extensión caía al <img> genérico,
  // mostrando un ícono de imagen rota para .pptx/.xlsx/etc. en vez del bloque de ícono + nombre.
  test('un mensaje con adjunto PPTX muestra el mismo formato de miniatura que DOCX, sin intentar renderizarlo como imagen', async ({ page }) => {
    const RUTA_PPTX = 'adjuntos/1700000000004_presentacion.pptx';
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [adjuntoDocumento(RUTA_PPTX, { COD_MENSAJE_CLIENTE: 26 })]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [hitoConAdjunto(26, 'Les envío la presentación')]);

    await abrirDetalleTicket(page);

    const bloqueAdjunto = page.locator('#mensaje-26 [onclick*="abrirModalAdjuntos"]');
    await expect(bloqueAdjunto.locator('.icon-file-text')).toHaveCount(1);
    await expect(bloqueAdjunto.locator('img')).toHaveCount(0);
  });

  test('un PDF en el modal por mensaje ofrece Vista previa y Abrir, y Descargar dispara una descarga real', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [adjuntoDocumento(RUTA_PDF, { COD_MENSAJE_CLIENTE: 20 })]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [hitoConAdjunto(20, 'Les envío el comprobante')]);
    await mockearArchivoDescargable(page, RUTA_PDF, 'application/pdf');

    await abrirDetalleTicket(page);
    await page.locator('#mensaje-20 [onclick*="abrirModalAdjuntos"]').click();

    const item = page.locator('#carousel-adjuntos-inner .carousel-item.active');
    await expect(page.locator('#modal-adjuntos')).toBeVisible();

    const iframe = item.locator('iframe.iframe-vista-previa');
    await expect(iframe).toHaveClass(/d-none/);
    await expect(iframe).toHaveAttribute('src', `${RUTA_PDF}#toolbar=0&navpanes=0&scrollbar=0&view=FitH`);

    await item.getByRole('button', { name: 'Vista previa' }).click();
    await expect(iframe).not.toHaveClass(/d-none/);
    await expect(item.locator('.texto-vista')).toHaveText('Ocultar vista previa');

    await expect(item.getByRole('link', { name: 'Abrir' })).toHaveAttribute('href', RUTA_PDF);

    const [download] = await Promise.all([
      page.waitForEvent('download'),
      item.getByRole('button', { name: 'Descargar' }).click(),
    ]);
    expect(download.suggestedFilename()).toBe(RUTA_PDF.split('/').pop());
  });

  test('un DOCX en el modal por mensaje ofrece únicamente Descargar (sin Vista previa ni Abrir)', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [adjuntoDocumento(RUTA_DOCX, { COD_MENSAJE_CLIENTE: 21 })]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [hitoConAdjunto(21, 'Les envío el contrato')]);

    await abrirDetalleTicket(page);
    await page.locator('#mensaje-21 [onclick*="abrirModalAdjuntos"]').click();

    const item = page.locator('#carousel-adjuntos-inner .carousel-item.active');
    await expect(page.locator('#modal-adjuntos')).toBeVisible();

    await expect(item.getByRole('button', { name: 'Vista previa' })).toHaveCount(0);
    await expect(item.getByRole('link', { name: 'Abrir' })).toHaveCount(0);
    await expect(item.locator('iframe')).toHaveCount(0);

    const descargar = item.getByRole('link', { name: 'Descargar' });
    await expect(descargar).toHaveAttribute('href', RUTA_DOCX);
    await expect(descargar).toHaveAttribute('download', '');
  });

  test('un PDF y un DOCX en el carrusel de todos los adjuntos: PDF con Vista previa/Abrir/Descargar real, DOCX solo Descargar', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [
      adjuntoDocumento(RUTA_PDF, { COD_MENSAJE_CLIENTE: 22 }),
      adjuntoDocumento(RUTA_DOCX, { COD_MENSAJE_CLIENTE: 23 }),
    ]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', []);
    await mockearArchivoDescargable(page, RUTA_PDF, 'application/pdf');

    await abrirDetalleTicket(page);
    await page.locator('#ver-todos-adjuntos').click();
    await expect(page.locator('#modal-todos-adjuntos')).toBeVisible();

    await page.locator('#contenedor-todos-adjuntos [onclick*="abrirCarouselTodosAdjuntos(0)"]').click();
    await expect(page.locator('#modal-todos-adjuntos-carousel').first()).toBeVisible();

    const itemPdf = page.locator('#carousel-todos-adjuntos-inner .carousel-item.active');
    await expect(itemPdf.getByRole('button', { name: 'Vista previa' })).toBeVisible();
    await expect(itemPdf.getByRole('link', { name: 'Abrir' })).toHaveAttribute('href', RUTA_PDF);

    const [download] = await Promise.all([
      page.waitForEvent('download'),
      itemPdf.getByRole('button', { name: 'Descargar' }).click(),
    ]);
    expect(download.suggestedFilename()).toBe(RUTA_PDF.split('/').pop());

    const controlSiguiente = page.locator('#modal-todos-adjuntos-carousel .carousel-control-next');
    await expect(controlSiguiente).not.toHaveClass(/d-none/);
    await controlSiguiente.click();

    const itemDocx = page.locator('#carousel-todos-adjuntos-inner .carousel-item.active');
    await expect(itemDocx.getByRole('button', { name: 'Vista previa' })).toHaveCount(0);
    await expect(itemDocx.getByRole('link', { name: 'Abrir' })).toHaveCount(0);
    const descargarDocx = itemDocx.getByRole('link', { name: 'Descargar' });
    await expect(descargarDocx).toHaveAttribute('href', RUTA_DOCX);
    await expect(descargarDocx).toHaveAttribute('download', '');
  });
});

// Change: ba-soporte-adjuntos-txt (tarea JKmate #6807). Cubre detalle_ticket_interno/
// acciones-adjuntos-txt sobre 170421176-detalleTicketInterno: mismo comportamiento que
// detalleTicket.spec.js pero para la vista interna/operador.
test.describe('acciones de adjuntos .txt (ba-soporte-adjuntos-txt)', () => {
  const RUTA_PDF = 'adjuntos/1700000000002_documento.pdf';
  const RUTA_TXT = 'adjuntos/1700000000004_notas.txt';
  const CONTENIDO_TXT = 'Primera línea de la nota.\nSegunda línea con más detalle.';

  function hitoConAdjunto(codMensaje, textoHito) {
    return filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: textoHito,
      FECHA_HORA: '2026-09-24T10:00:00',
      COD_MENSAJE_CLIENTE: codMensaje,
      ADJUNTOS: 1,
    });
  }

  function adjuntoDocumento(ruta, overrides) {
    return Object.assign({
      RUTA: ruta,
      OBSERVACION: ruta.split('/').pop(),
      VISIBLE_CLIENTE: 1,
      ELIMINADO: 0,
    }, overrides);
  }

  async function mockearArchivoTexto(page, ruta, contenido) {
    await page.route(`**/${ruta}`, (route) => route.fulfill({
      status: 200,
      contentType: 'text/plain',
      body: contenido,
    }));
  }

  async function mockearArchivoDescargable(page, ruta, contentType) {
    await page.route(`**/${ruta}`, (route) => route.fulfill({
      status: 200,
      contentType,
      body: Buffer.from('contenido de prueba'),
    }));
  }

  test('adjuntar un archivo .txt en el composer ya no dispara el error de formato no permitido', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    await expect(page.locator('#modal-adjuntar-archivos')).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTOS', {
      name: 'notas.txt',
      mimeType: 'text/plain',
      buffer: Buffer.from(CONTENIDO_TXT),
    });

    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(1);
  });

  test('un .txt en el modal por mensaje muestra el contenido como texto plano y mantiene Descargar', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [adjuntoDocumento(RUTA_TXT, { COD_MENSAJE_CLIENTE: 30 })]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [hitoConAdjunto(30, 'Les envío las notas')]);
    await mockearArchivoTexto(page, RUTA_TXT, CONTENIDO_TXT);

    await abrirDetalleTicket(page);
    await page.locator('#mensaje-30 [onclick*="abrirModalAdjuntos"]').click();

    const item = page.locator('#carousel-adjuntos-inner .carousel-item.active');
    await expect(page.locator('#modal-adjuntos')).toBeVisible();

    const bloqueTexto = item.locator('pre');
    await expect(bloqueTexto).toContainText('Segunda línea con más detalle.');

    const [download] = await Promise.all([
      page.waitForEvent('download'),
      item.getByRole('button', { name: 'Descargar' }).click(),
    ]);
    expect(download.suggestedFilename()).toBe(RUTA_TXT.split('/').pop());
  });

  test('un .txt en el carrusel de todos los adjuntos muestra el contenido sin perder la posición del carrusel', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [
      adjuntoDocumento(RUTA_PDF, { COD_MENSAJE_CLIENTE: 31 }),
      adjuntoDocumento(RUTA_TXT, { COD_MENSAJE_CLIENTE: 32 }),
    ]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', []);
    await mockearArchivoDescargable(page, RUTA_PDF, 'application/pdf');
    await mockearArchivoTexto(page, RUTA_TXT, CONTENIDO_TXT);

    await abrirDetalleTicket(page);
    await page.locator('#ver-todos-adjuntos').click();
    await expect(page.locator('#modal-todos-adjuntos')).toBeVisible();

    await page.locator('#contenedor-todos-adjuntos [onclick*="abrirCarouselTodosAdjuntos(1)"]').click();
    await expect(page.locator('#modal-todos-adjuntos-carousel').first()).toBeVisible();

    const inner = page.locator('#carousel-todos-adjuntos-inner');
    await expect(inner.locator('.carousel-item').nth(1)).toHaveClass(/active/);

    const itemTxt = inner.locator('.carousel-item.active');
    await expect(itemTxt.locator('pre')).toContainText('Segunda línea con más detalle.');
    await expect(itemTxt.getByRole('button', { name: 'Descargar' })).toBeVisible();
  });

  test('un mensaje con adjunto .txt muestra la miniatura de ícono+nombre, no un <img>', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [adjuntoDocumento(RUTA_TXT, { COD_MENSAJE_CLIENTE: 33 })]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [hitoConAdjunto(33, 'Les envío las notas')]);

    await abrirDetalleTicket(page);

    const bloqueAdjunto = page.locator('#mensaje-33 [onclick*="abrirModalAdjuntos"]');
    await expect(bloqueAdjunto.locator('.icon-file-text')).toHaveCount(1);
    await expect(bloqueAdjunto.locator('img')).toHaveCount(0);
  });
});

test.describe('descarga de comprobante de presupuesto', () => {
  const NRO_TICKET_PRESUPUESTO = 74818;

  test('click en el botón de descarga de un presupuesto ejecuta PROC_GET_FORMATO_COMPROBANTE y abre el comprobante en otra pestaña', async ({ page }) => {
    await mockearHitos(page, []);

    const llamadasFormato = espiarLlamadaWebservice(page, 'PROC_GET_FORMATO_COMPROBANTE');

    await abrirDetalleTicket(page, NRO_TICKET_PRESUPUESTO);

    const botonDescarga = page.locator('#contenedor-presupuesto .icon-download').first();
    await expect(botonDescarga).toBeVisible();

    const [popup] = await Promise.all([
      page.waitForEvent('popup'),
      botonDescarga.click(),
    ]);
    await popup.waitForLoadState();

    await expect.poll(() => llamadasFormato.length, {
      message: 'esperando la llamada a PROC_GET_FORMATO_COMPROBANTE',
    }).toBeGreaterThan(0);
    expect(llamadasFormato[0]).toContain('USA_SEMITEMPORAL=1');

    await popup.close();
  });
});

// Change: ba-centralizar-colores-badges-stat-cards (ver openspec/changes/
// ba-centralizar-colores-badges-stat-cards). Cubre la capability
// shared/centralizacion-estilos-badges-stat-cards sobre 170421176-detalleTicketInterno: mismo
// mecanismo centralizado (aplicarBadgeEstado/aplicarBadgePrioridad) que detalleTicket.spec.js, sin
// mapa de color propio -- no se migró código porque ya usaba el helper centralizado antes de este
// change (ver tasks.md, 4.4). La prueba cruzada contra detalleTicket (mismo ESTADO -> misma clase
// de color) vive en detalleTicket.spec.js.
test('el badge de estado y el de prioridad resuelven a una clase de color del esquema centralizado', async ({ page }) => {
  await mockearHitos(page, []);
  await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'FINALIZADO', PRIORIDAD: 'ALTA' }]);

  await abrirDetalleTicket(page);

  // aplicarBadgeEstado/aplicarBadgePrioridad aplican las clases directamente sobre estos spans
  // (panel "Información"), no sobre un "-badge" hijo -- ver form.html, `<span class="badge"
  // id="estado-ticket">`. El locator "-badge" es de antes de ba-detalle-ticket-titulo-empresa-badges
  // (que movió/renombró los badges bajo el título) y ya no resuelve contra la instancia real.
  // aplicarBadgePrioridad("#prioridad-ticket", ..., "text") se invoca en modo "text" (ver
  // 170421176-FORM_SCRIPTS.js) -- resuelve a una clase "text-<color>", no "badge-<color>" como
  // estado-ticket.
  await expect(page.locator('#estado-ticket')).toHaveClass(/badge-(azul|verde|rojo|amarillo|morado|ambar|critica)/);
  await expect(page.locator('#prioridad-ticket')).toHaveClass(/text-(azul|verde|rojo|amarillo|morado|ambar|critica)/);
});

// Change: ba-fix-adjuntos-chat-comentarios-detalle-ticket (ver openspec/changes/
// ba-fix-adjuntos-chat-comentarios-detalle-ticket). Cubre detalle_ticket_interno/
// carga-asincrona-adjuntos-mensajes, detalle_ticket_interno/carga-progresiva-mensajes-chat y
// detalle_ticket_interno/comentario-interno-habilitado-tras-cierre sobre
// 170421176-detalleTicketInterno (mismos casos que detalleTicket.spec.js, implementación
// duplicada por formulario - ver design.md Decisión 5 - más el caso (d) de comentarios internos).
function mockearWebserviceConDelay(page, nombreMetodo, table, delayMs) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, nombreMetodo)) {
      if (delayMs) await new Promise((resolve) => setTimeout(resolve, delayMs));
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

// abrirFormulario() ya navega una vez a /abm/detalleTicketInterno (sin nroTicket) esperando
// 'networkidle' antes de que abrirDetalleTicket navegue de nuevo con el nroTicket real -- con
// 'networkidle' en esa segunda navegación, Playwright espera a que termine TODO el tráfico de
// red (incluida la respuesta demorada del mock) antes de devolver el control. Para los dos tests
// de condición de carrera de abajo se navega con 'domcontentloaded' en el paso final, mismo
// criterio que detalleTicket.spec.js.
async function abrirDetalleTicketSinEsperarRed(page, nroTicket = NRO_TICKET) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  const config = loadConfig(INSTANCIA);
  const baseUrl = (config.credenciales.porFormulario[FORMULARIO] || {}).baseUrl || config.baseUrl;
  await page.goto(`${baseUrl}/abm/detalleTicketInterno?nroTicket=${nroTicket}`, { waitUntil: 'domcontentloaded' });
}

test.describe('carga asíncrona de mensajes y adjuntos (sin condición de carrera)', () => {
  const RUTA_ADJUNTO_DEMORADO = 'adjuntos/1700000000005_foto.png';

  test('los mensajes aparecen sin esperar a PROC_GET_ADJUNTOS_TICKET_PORTAL, mostrando el loader de carga hasta que el adjunto llega (sin F5)', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Les envío la foto',
      FECHA_HORA: '2026-09-24T10:00:00',
      COD_MENSAJE_CLIENTE: 30,
      ADJUNTOS: 1,
    })]);
    await mockearWebserviceConDelay(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [
      { RUTA: RUTA_ADJUNTO_DEMORADO, OBSERVACION: 'foto.png', VISIBLE_CLIENTE: 1, ELIMINADO: 0, COD_MENSAJE_CLIENTE: 30 },
    ], 1500);

    await abrirDetalleTicketSinEsperarRed(page);

    await expect(page.locator('#mensaje-30 .contenedor-texto-mensaje')).toContainText('Les envío la foto', { timeout: 5000 });
    await expect(page.locator('#mensaje-30 .bloque-adjunto-mensaje .loader-carga-primary')).toBeVisible();
    await expect(page.locator('#mensaje-30 .bloque-adjunto-mensaje img')).toHaveAttribute('src', RUTA_ADJUNTO_DEMORADO, { timeout: 3000 });
  });

  test('si PROC_GET_ADJUNTOS_TICKET_PORTAL resuelve antes que los hitos, el adjunto igual se muestra ya cargado (sin depender del orden de llegada)', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [
      { RUTA: RUTA_ADJUNTO_DEMORADO, OBSERVACION: 'foto.png', VISIBLE_CLIENTE: 1, ELIMINADO: 0, COD_MENSAJE_CLIENTE: 31 },
    ]);
    await mockearWebserviceConDelay(page, 'PROC_GET_HITOS_TICKET_PORTAL', [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Les envío la otra foto',
      FECHA_HORA: '2026-09-24T10:05:00',
      COD_MENSAJE_CLIENTE: 31,
      ADJUNTOS: 1,
    })], 800);

    await abrirDetalleTicket(page);

    await expect(page.locator('#mensaje-31 .bloque-adjunto-mensaje img')).toHaveAttribute('src', RUTA_ADJUNTO_DEMORADO, { timeout: 3000 });
  });
});

test.describe('carga progresiva (paginación de render) del chat', () => {
  // Debe coincidir con TAMANO_LOTE_CHAT de 170421176-FORM_SCRIPTS.js.
  const TAMANO_LOTE_CHAT = 30;

  function hitoChat(cod, index) {
    return filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: `Mensaje número ${index}`,
      FECHA_HORA: `2026-09-24T10:${String(index).padStart(2, '0')}:00`,
      COD_MENSAJE_CLIENTE: cod,
      ADJUNTOS: 0,
    });
  }

  // abrirFormulario() navega dos veces a /abm/detalleTicketInterno, así que
  // recargarMensajes() corre dos veces -- se lee window.chatPaginacion (estado real tras la
  // última carga) en vez de contar llamadas de red, mismo criterio que detalleTicket.spec.js.
  test('el chat arranca mostrando solo el último lote y carga lotes anteriores al scrollear hacia arriba', async ({ page }) => {
    const TOTAL_MENSAJES = 45; // > TAMANO_LOTE_CHAT
    const hitos = Array.from({ length: TOTAL_MENSAJES }, (_, i) => hitoChat(200 + i, i));
    await mockearHitos(page, hitos);

    await abrirDetalleTicket(page);

    await expect(page.locator('#mensaje-200')).toHaveCount(0);
    await expect(page.locator('#mensaje-244')).toBeVisible();
    await expect.poll(() => page.evaluate(() => window.chatPaginacion?.renderizados)).toBe(TAMANO_LOTE_CHAT);

    await page.locator('.chat-scroll-sentinel').scrollIntoViewIfNeeded();
    await expect(page.locator('#mensaje-200')).toBeVisible({ timeout: 3000 });
    await expect.poll(() => page.evaluate(() => window.chatPaginacion?.renderizados)).toBe(TOTAL_MENSAJES);
  });
});

// Change: ba-cotizacion-interna-chat-markdown (ver openspec/changes/
// ba-cotizacion-interna-chat-markdown). Cubre las capabilities detalle_ticket_interno/
// envio-cotizacion-interna, detalle_ticket_interno/markdown-en-chat-hitos,
// detalle_ticket_interno/color-hito-cotizacion-interna y detalle_ticket_interno/
// panel-cotizaciones-internas.
//
// PROC_INS_MEN_TICKET_PORTAL se mockea devolviendo OK:1 (no se prueba contra la BD real, ver
// db-scripts/detalleTicketInterno/pendientes/alter-hitos-cotizacion-interna.sql); el mock de
// PROC_GET_HITOS_TICKET_PORTAL que se instala DESPUÉS del envío ya representa el estado final
// esperado (un único hito TIPO_HITO='MENSAJE' marcado ES_COTIZACION_INTERNA=1, con el texto
// Markdown ya armado) -- mismo criterio que el resto de este archivo para flujos de "enviar y
// recargar" (no se re-simula la lógica del SP, se mockea su resultado).
//
// El render Markdown general (marked.parse) ya existía antes de este change (ver design.md,
// Decisión 4 revisada) -- estos tests cubren el caso puntual de cotización interna, no el soporte
// general de Markdown en sí.
test.describe('cotización interna (panel, envío unificado y color morado)', () => {
  const TEXTO_MARKDOWN_COTIZACION = '## Descripción\n\nNecesita revisión urgente\n\n---\n'
    + '- **Horas cotizadas:** 3 hs\n- **Cotizado a valor hora:** Sí\n- **Usuario destino:** Juan Perez';

  test('el botón "Enviar Cotización Interna" está dentro del panel "Cotizaciones internas" (debajo de "Presupuesto asociado"), no en el chat general', async ({ page }) => {
    await mockearHitos(page, []);

    await abrirDetalleTicket(page);

    await expect(page.locator('#card-cotizaciones-internas #btn-cotizacion-interna')).toHaveCount(1);
    await expect(page.locator('#contenedor-mensajes #btn-cotizacion-interna')).toHaveCount(0);
    await expect(page.locator('#card-presupuesto')).toBeVisible();
    await expect(page.locator('#card-cotizaciones-internas')).toBeVisible();
  });

  test('un ticket sin cotizaciones internas muestra el panel vacío, solo con el botón', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Mensaje interno común, sin cotización',
      COD_USUARIO: 555,
      FECHA_HORA: '2026-10-09T09:00:00',
      COD_MENSAJE_CLIENTE: 42,
    })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#contenedor-cotizaciones-internas')).toContainText('No hay cotizaciones internas');
    await expect(page.locator('#btn-cotizacion-interna')).toBeVisible();
  });

  test('el panel "Cotizaciones internas" lista el hito de cotización interna, que también aparece en el chat general', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      ES_COTIZACION_INTERNA: 1,
      TEXTO_HITO: TEXTO_MARKDOWN_COTIZACION,
      COD_USUARIO: 555,
      FECHA_HORA: '2026-10-09T10:00:00',
      COD_MENSAJE_CLIENTE: 41,
    })]);

    await abrirDetalleTicket(page);

    // El panel renderiza una card propia (construirCardCotizacionInterna), no reutiliza
    // construirMensaje/burbuja-chat -- por eso se verifica por contenido, no por un id de mensaje.
    await expect(page.locator('#contenedor-cotizaciones-internas')).toContainText('Descripción');
    await expect(page.locator('#contenedor-cotizaciones-internas')).not.toContainText('No hay cotizaciones internas');
    const globoChatGeneral = page.locator('#contenedor-mensajes #mensaje-41');
    await expect(globoChatGeneral).toHaveCount(1);
    // Un hito de cotización interna no ofrece responder/editar/eliminar en el chat general.
    await expect(globoChatGeneral.locator('.icon-corner-down-left')).toHaveCount(0);
  });

  test('enviar una cotización interna muestra un único globo nuevo con el texto formateado y color morado propio', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_USUARIOS_PRESUPUESTAN', [{ COD_USUARIO: 555, ALIAS: 'Juan Perez' }]);
    await mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 40, COD_RESULTADO_RECLAMO: 1 }]);

    await abrirDetalleTicket(page);

    const codUsuarioLogueado = await page.evaluate(() => _usuario.COD_USUARIO);

    // Se reemplaza acá (LIFO - ver mockearWebservice más arriba) para representar el estado YA
    // actualizado que recargarMensajes() va a pedir después del envío exitoso.
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      ES_COTIZACION_INTERNA: 1,
      TEXTO_HITO: TEXTO_MARKDOWN_COTIZACION,
      COD_USUARIO: codUsuarioLogueado,
      FECHA_HORA: '2026-10-09T10:00:00',
      COD_MENSAJE_CLIENTE: 40,
    })]);

    await page.locator('#btn-cotizacion-interna').click();
    await expect(page.locator('#modal-cotizacion-interna')).toBeVisible();

    await page.locator('#input-horas-cotizacion').fill('3');
    await page.locator('#check-valor-hora-cotizacion').check();
    await page.locator('#select-usuario-destino-cotizacion').selectOption('555');
    await page.locator('#textarea-descripcion-cotizacion').fill('Necesita revisión urgente');
    await page.locator('#btn-enviar-cotizacion-interna').click();

    await expect(page.locator('#modal-cotizacion-interna')).toBeHidden();

    const globo = page.locator('#mensaje-40');
    await expect(globo).toHaveCount(1);
    await expect(globo.locator('.contenedor-texto-mensaje h2')).toContainText('Descripción');
    await expect(globo.locator('.contenedor-texto-mensaje')).not.toContainText('##');
    await expect(globo.locator('.contenedor-texto-mensaje')).not.toContainText('**');
    // #EDE3FB = rgb(237, 227, 251) - paleta morada, tono "propio" (Decisión 5 de design.md).
    await expect(globo.locator('.burbuja-chat')).toHaveCSS('background-color', 'rgb(237, 227, 251)');
    // El mismo hito también queda listado como card en el panel "Cotizaciones internas".
    await expect(page.locator('#contenedor-cotizaciones-internas')).toContainText('Descripción');
    // Un hito de cotización interna no ofrece responder/editar/eliminar en el chat general,
    // ni siendo "mensaje propio" (que normalmente sí muestra el dropdown de controles).
    await expect(globo.locator('.controles-mensaje')).toHaveCount(0);
    await expect(globo.locator('.icon-corner-down-left')).toHaveCount(0);
  });

  test('regresión: un mensaje interno común desde el chat general sigue viéndose con un único globo y la paleta existente (sin morado)', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 50, COD_RESULTADO_RECLAMO: 1 }]);

    await abrirDetalleTicket(page);

    const codUsuarioLogueado = await page.evaluate(() => _usuario.COD_USUARIO);

    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Mensaje interno sin cotización',
      COD_USUARIO: codUsuarioLogueado,
      VISIBLE_CLIENTE: 0,
      FECHA_HORA: '2026-10-09T11:00:00',
      COD_MENSAJE_CLIENTE: 50,
    })]);

    await page.locator('#TAB_panel-comentario-interno').click();
    await page.locator('#textarea-comentario-interno').fill('Mensaje interno sin cotización');
    await page.locator('#BUTTON_ENVIAR_INTERNO').click();

    const globo = page.locator('#mensaje-50');
    await expect(globo).toHaveCount(1);
    // #ffedc6 = rgb(255, 237, 198) - paleta existente (interno propio), no la morada.
    await expect(globo.locator('.burbuja-chat')).toHaveCSS('background-color', 'rgb(255, 237, 198)');
  });

  // Change: ba-fix-detalleticketinterno-guardado-efectos-colaterales (ver openspec/changes/
  // ba-fix-detalleticketinterno-guardado-efectos-colaterales). Cubre la capability
  // detalle_ticket_interno/guardado-edicion-ticket-sin-efectos-colaterales: BTN_GUARDAR_INFO_CLICK
  // (modal "Editar informacion", distinto del botón "Enviar Cotización Interna" de arriba) no debe
  // marcar el mensaje insertado como cotización interna ni finalizar el ticket, aunque el usuario
  // complete "Asignado a" y "Comentario".
  test('regresión: guardar la edición general con usuario asignado y comentario no agrega una cotización interna', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'ABIERTO',
      COD_ESTADO: 1,
      PRIORIDAD: 'ALTA',
      TIPO_SISTEMA: 'Facturación',
      COD_TIPO_TICKET: 9,
      TIPO_TICKET: 'OTRO / SIN DETERMINAR',
      COD_USUARIO_ASIGNADO: 555,
      ASIGNADO_A: 'Juan Perez',
    }]);
    await mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 60, COD_RESULTADO_RECLAMO: 1 }]);

    // Registrado después de los mocks de arriba (LIFO) para espiar sin dejar de cumplir con ellos.
    const llamadasIns = espiarLlamadaWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL');

    await abrirDetalleTicket(page);

    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    // Espera a que PROC_GET_INFO_TICKET_PORTAL (disparado por el click) termine de poblar los
    // selects antes de completar el comentario, igual que el resto de este archivo con cargas
    // asíncronas de modal.
    await expect(page.locator('#select-asignado')).toHaveValue('555');

    await page.locator('#textarea-comentario-edicion').fill('Comentario de edición general');
    await page.locator('#btn-guardar-info').click();

    await expect.poll(() => llamadasIns.length, {
      message: 'esperando la llamada a PROC_INS_MEN_TICKET_PORTAL',
    }).toBeGreaterThan(0);
    expect(llamadasIns[0]).not.toContain('P_ES_COTIZACION_INTERNA');

    await expect(page.locator('#modal-editar-informacion')).toBeHidden();
    // recargarMensajes() vuelve a pedir PROC_GET_HITOS_TICKET_PORTAL (mockeado vacío arriba) - el
    // panel sigue sin ninguna cotización nueva a partir de este guardado.
    await expect(page.locator('#contenedor-cotizaciones-internas')).toContainText('No hay cotizaciones internas');
  });

  test('regresión: guardar la edición general sin cambiar el select "Estado" no modifica el badge de estado del ticket', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'ABIERTO',
      COD_ESTADO: 1,
      PRIORIDAD: 'ALTA',
      TIPO_SISTEMA: 'Facturación',
      COD_TIPO_TICKET: 9,
      TIPO_TICKET: 'OTRO / SIN DETERMINAR',
      COD_USUARIO_ASIGNADO: 555,
      ASIGNADO_A: 'Juan Perez',
    }]);
    await mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 61, COD_RESULTADO_RECLAMO: 1 }]);

    await abrirDetalleTicket(page);

    // cargarInformacionTicket() aplica aplicarBadgeEstado("#estado-ticket", ...) directamente sobre
    // ese span (no crea un "-badge" hijo, a diferencia de lo que asume el test ya existente de la
    // línea ~515 de este archivo, que falla contra la instancia real por el mismo motivo -- ver
    // form.html, panel "Información": `<span class="badge" id="estado-ticket">`).
    const badgeAntes = await page.locator('#estado-ticket').textContent();

    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    // El select ya viene con el estado actual seleccionado (COD_ESTADO) - no se lo toca.
    await expect(page.locator('#select-estado')).toHaveValue('1');

    await page.locator('#textarea-comentario-edicion').fill('Comentario sin cambiar estado');
    await page.locator('#btn-guardar-info').click();

    await expect(page.locator('#modal-editar-informacion')).toBeHidden();
    // recargarInfoTicket() vuelve a pedir PROC_GET_INFO_TICKET_PORTAL (mismo mock, mismo ESTADO) -
    // el badge no cambia, confirmando que este guardado no finalizó ni modificó el ticket.
    await expect(page.locator('#estado-ticket')).toHaveText(badgeAntes);
  });
});

// Change: ba-editar-proceso-sistema-detalleticketinterno (ver openspec/changes/
// ba-editar-proceso-sistema-detalleticketinterno). Cubre la capability detalle_ticket_interno/
// proceso-sistema-editable-modal-informacion: select "Proceso sistema" nuevo en
// modal-editar-informacion, mismo mecanismo (DATASET inline sobre PROC_GET_PROCESO_SISTEMA_TODOS)
// que selProcesoSistemaTarea en abm/misTareas.
//
// PROC_GET_INFO_TICKET_PORTAL ya devolvía COD_PROCESO_SISTEMA antes de este change. La columna
// NOMBRE_PROCESO_SISTEMA (PROCESOS_SISTEMAS.NOMBRE) también ya existía pero no se usa para esto --
// otros formularios la consumen con su significado de siempre (ver proposal.md) -- se agregó una
// columna aditiva nueva RUTA_PROCESO_SISTEMA (PROCESOS_SISTEMAS.PROCESO, ej. "abm/prueba") porque
// el panel "Información" y la precarga del select deben mostrar la ruta, igual que las opciones
// del propio select (CAMPO_DESC_DATASET="PROCESO" sobre PROC_GET_PROCESO_SISTEMA_TODOS).
test.describe('select "Proceso sistema" en el modal de edición (ba-editar-proceso-sistema-detalleticketinterno)', () => {
  function datosTicketCompletos(overrides) {
    return Object.assign({
      ESTADO: 'ABIERTO',
      COD_ESTADO: 1,
      PRIORIDAD: 'ALTA',
      TIPO_SISTEMA: 'Facturación',
      COD_TIPO_TICKET: 9,
      TIPO_TICKET: 'OTRO / SIN DETERMINAR',
      COD_USUARIO_ASIGNADO: 555,
      ASIGNADO_A: 'Juan Perez',
      // select-estado precarga con COD_RESULTADO_RECLAMO_VIGENTE/RESULTADO (no con COD_ESTADO) --
      // sin esto, validarDatosIniciales() de BTN_GUARDAR_INFO_CLICK.js bloquea el guardado con
      // "Debe asignar un estado" porque el select queda vacío.
      COD_RESULTADO_RECLAMO_VIGENTE: 1,
      RESULTADO: 'Abierto',
    }, overrides);
  }

  test('el ticket con proceso de sistema asociado abre el modal con el select ya preseleccionado', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [datosTicketCompletos({
      COD_PROCESO_SISTEMA: 5,
      RUTA_PROCESO_SISTEMA: 'abm/facturacion',
    })]);

    await abrirDetalleTicket(page);

    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    await expect(page.locator('#select-proceso-sistema')).toHaveValue('5');
  });

  test('el ticket sin proceso de sistema asociado abre el modal con el select sin preseleccionar', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [datosTicketCompletos({
      COD_PROCESO_SISTEMA: null,
      RUTA_PROCESO_SISTEMA: null,
    })]);

    await abrirDetalleTicket(page);

    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    await expect(page.locator('#select-proceso-sistema')).toHaveValue('');
  });

  test('cambiar el proceso de sistema y guardar envía el nuevo COD_PROCESO_SISTEMA a PROC_INS_MEN_TICKET_PORTAL', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [datosTicketCompletos({
      COD_PROCESO_SISTEMA: 5,
      RUTA_PROCESO_SISTEMA: 'abm/facturacion',
    })]);
    await mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 70, COD_RESULTADO_RECLAMO: 1 }]);

    const llamadasIns = espiarLlamadaWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL');

    await abrirDetalleTicket(page);

    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    await expect(page.locator('#select-proceso-sistema')).toHaveValue('5');

    await page.evaluate(() => {
      JKSelectInstances['select-proceso-sistema'].selectItem(7, 'abm/soporte');
    });
    await page.locator('#textarea-comentario-edicion').fill('Cambio de proceso de sistema');
    await page.locator('#btn-guardar-info').click();

    await expect.poll(() => llamadasIns.length, {
      message: 'esperando la llamada a PROC_INS_MEN_TICKET_PORTAL',
    }).toBeGreaterThan(0);
    expect(llamadasIns[0]).toContain('P_COD_PROCESO_SISTEMA=7');

    await expect(page.locator('#modal-editar-informacion')).toBeHidden();
  });

  test('guardar sin tocar el select "Proceso sistema" (ya precargado) reenvía el mismo valor, sin vaciar el proceso actual del ticket', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [datosTicketCompletos({
      COD_PROCESO_SISTEMA: 5,
      RUTA_PROCESO_SISTEMA: 'abm/facturacion',
    })]);
    await mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 71, COD_RESULTADO_RECLAMO: 1 }]);

    const llamadasIns = espiarLlamadaWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL');

    await abrirDetalleTicket(page);

    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    await expect(page.locator('#select-proceso-sistema')).toHaveValue('5');

    await page.locator('#textarea-comentario-edicion').fill('Comentario sin tocar el proceso de sistema');
    await page.locator('#btn-guardar-info').click();

    await expect.poll(() => llamadasIns.length, {
      message: 'esperando la llamada a PROC_INS_MEN_TICKET_PORTAL',
    }).toBeGreaterThan(0);
    // El select ya viene precargado con el proceso actual (5) -- no tocarlo reenvía ese mismo
    // valor (no se omite, porque .val() no está vacío), así que el ticket no pierde su proceso.
    expect(llamadasIns[0]).toContain('P_COD_PROCESO_SISTEMA=5');
  });

  test('guardar sin seleccionar ningún proceso de sistema (ticket sin proceso previo) no bloquea el guardado', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [datosTicketCompletos({
      COD_PROCESO_SISTEMA: null,
      RUTA_PROCESO_SISTEMA: null,
    })]);
    await mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 72, COD_RESULTADO_RECLAMO: 1 }]);

    const llamadasIns = espiarLlamadaWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL');

    await abrirDetalleTicket(page);

    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    await expect(page.locator('#select-proceso-sistema')).toHaveValue('');

    await page.locator('#textarea-comentario-edicion').fill('Comentario sin proceso de sistema');
    await page.locator('#btn-guardar-info').click();

    await expect.poll(() => llamadasIns.length, {
      message: 'esperando la llamada a PROC_INS_MEN_TICKET_PORTAL',
    }).toBeGreaterThan(0);
    expect(llamadasIns[0]).not.toContain('P_COD_PROCESO_SISTEMA');
    await expect(page.locator('#modal-editar-informacion')).toBeHidden();
  });
});

// Pedido del desarrollador durante verificación manual (fuera del alcance original de la
// propuesta): el panel "Información" (fuera del modal) también debe mostrar el proceso de sistema
// asociado, con la ruta (RUTA_PROCESO_SISTEMA), igual que el select del modal.
test.describe('panel "Información": fila "Proceso sistema" con la ruta', () => {
  test('con proceso asociado, muestra la ruta devuelta por PROC_GET_INFO_TICKET_PORTAL', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'ABIERTO',
      PRIORIDAD: 'ALTA',
      COD_PROCESO_SISTEMA: 5,
      RUTA_PROCESO_SISTEMA: 'abm/facturacion',
    }]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#proceso-sistema-ticket')).toHaveText('abm/facturacion');
  });

  test('sin proceso asociado, muestra "Sin proceso asociado"', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'ABIERTO',
      PRIORIDAD: 'ALTA',
      COD_PROCESO_SISTEMA: null,
      RUTA_PROCESO_SISTEMA: null,
    }]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#proceso-sistema-ticket')).toHaveText('Sin proceso asociado');
  });
});

test.describe('comentarios internos habilitados tras cierre del ticket', () => {
  for (const estado of ['FINALIZADO', 'CANCELADO']) {
    test(`ticket ${estado}: comentarios internos siguen habilitados, chat con el cliente queda deshabilitado`, async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: estado, PRIORIDAD: 'ALTA' }]);

      await abrirDetalleTicket(page);

      await expect(page.locator('#textarea-comentario-interno')).toBeEnabled();
      await expect(page.locator('#BUTTON_ENVIAR_INTERNO')).toBeEnabled();

      await expect(page.locator('#textarea-comentario')).toBeDisabled();
      await expect(page.locator('#BUTTON_ENVIAR')).toBeDisabled();
    });
  }
});

// Change: ba-detalle-ticket-titulo-empresa-badges (ver openspec/changes/
// ba-detalle-ticket-titulo-empresa-badges). Cubre la capability
// detalle_ticket_interno/encabezado-numero-empresa-y-sin-badges sobre
// 170421176-detalleTicketInterno: el título pasa a mostrar "#T-<nro_ticket> - <asunto>", se agrega
// debajo una línea con la empresa/cliente del ticket (NOMBRE_CLIENTE_TICKET, nuevo campo de
// PROC_GET_INFO_TICKET_PORTAL) más el contacto (CONTACTO) con un ícono al lado, separados por un
// "-" que solo aparece si ambos datos están presentes, y se eliminan los controles de badge de
// número/estado/prioridad debajo del título.
test.describe('encabezado: título, línea de empresa/contacto y sin badges', () => {
  test('el título muestra "#T-<numero> - <asunto>"', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'FINALIZADO', PRIORIDAD: 'ALTA', TITULO_TICKET: 'Error al emitir factura',
    }]);

    await abrirDetalleTicket(page);

    await expect(page.locator('[data-nombre_control="Titulo JK3 - #titulo-detalle-ticket"] > div'))
      .toHaveText(`#T-${NRO_TICKET} - Error al emitir factura`);
  });

  test('ya no existen los controles de badge de número/estado/prioridad debajo del título', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'FINALIZADO', PRIORIDAD: 'ALTA' }]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#nro-ticket-badge')).toHaveCount(0);
    await expect(page.locator('#estado-ticket-badge')).toHaveCount(0);
    await expect(page.locator('#prioridad-ticket-badge')).toHaveCount(0);
  });

  test('con empresa y contacto presentes, muestra ambos separados por "-" y el ícono junto al contacto', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'FINALIZADO',
      PRIORIDAD: 'ALTA',
      NOMBRE_CLIENTE_TICKET: 'JARDINES DE PAZ S.A.',
      CONTACTO: 'Juan Perez',
    }]);

    await abrirDetalleTicket(page);

    const parrafo = page.locator('#empresa-ticket-desc').locator('xpath=ancestor::p[1]');
    await expect(parrafo).toBeVisible();
    await expect(page.locator('#empresa-ticket-desc')).toHaveText('JARDINES DE PAZ S.A.');
    await expect(page.locator('#contacto-ticket-desc')).toContainText('Juan Perez');
    await expect(page.locator('#contacto-ticket-desc .icon-circle-user-round')).toBeVisible();
    await expect(page.locator('#separador-empresa-contacto')).toBeVisible();
  });

  test('sin contacto, se oculta el separador pero se sigue mostrando la empresa', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'FINALIZADO',
      PRIORIDAD: 'ALTA',
      NOMBRE_CLIENTE_TICKET: 'JARDINES DE PAZ S.A.',
      CONTACTO: null,
    }]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#empresa-ticket-desc')).toHaveText('JARDINES DE PAZ S.A.');
    await expect(page.locator('#contacto-ticket-desc')).toBeEmpty();
    await expect(page.locator('#separador-empresa-contacto')).toBeHidden();
  });

  test('sin empresa asociada, no se muestra ninguna línea (ni el separador ni el contacto)', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'FINALIZADO',
      PRIORIDAD: 'ALTA',
      NOMBRE_CLIENTE_TICKET: null,
      CONTACTO: 'Juan Perez',
    }]);

    await abrirDetalleTicket(page);

    const parrafo = page.locator('#empresa-ticket-desc').locator('xpath=ancestor::p[1]');
    await expect(parrafo).toBeHidden();
  });
});

// Change: ba-chat-tickets-menu-tapado-responder-roto (ver openspec/changes/
// ba-chat-tickets-menu-tapado-responder-roto). Cubre la capability
// detalle_ticket_interno/chat-acciones-mensaje-largo: un mensaje largo (sin espacios, para forzar
// el ancho máximo de la burbuja) no debe encoger/tapar el menú de acciones, y "Responder" debe
// seguir funcionando con texto que contenga comillas simples, comillas dobles o `<`/`>` -- antes
// del fix esos caracteres rompían el atributo `onclick` inline (ver Decisión 2 de design.md).
test.describe('chat: menú de acciones con mensaje largo y Responder con texto problemático', () => {
  const TEXTO_PROBLEMATICO = 'Él dijo "andá a revisar esto" y yo le dije \'dale\' <ahora mismo> '
    + 'palabra-muy-larga-sin-espacios-que-ocupa-todo-el-ancho-disponible-de-la-burbuja-para-reproducir-el-bug-original-de-la-tarea-6401';

  test('un mensaje propio largo y con comillas/HTML no encoge el menú de acciones, y "Responder" abre el bloque con el texto correcto', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA' }]);
    await abrirDetalleTicket(page);

    const codUsuarioLogueado = await page.evaluate(() => _usuario.COD_USUARIO);

    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: TEXTO_PROBLEMATICO,
      COD_USUARIO: codUsuarioLogueado,
      USUARIO: 'Juan Perez',
      FECHA_HORA: '2026-10-20T10:00:00',
      COD_MENSAJE_CLIENTE: 74519,
    })]);
    await page.evaluate(() => recargarMensajes());

    const globo = page.locator('#mensaje-74519');
    await expect(globo).toBeVisible();
    // El ícono de los "..." está oculto por defecto (opacity/translateX vía CSS de
    // plantilla.css) y solo se revela al hacer hover sobre la fila del mensaje.
    await globo.hover();

    const toggle = globo.locator('.controles-mensaje .dropdown-toggle');
    // Antes del fix, el ícono/menú no tenía flex-shrink:0 -- un mensaje sin espacios podía
    // ensanchar la burbuja lo suficiente como para encogerlo a un ancho casi nulo (ver addendum
    // de Decisión 1 en design.md).
    const cajaToggle = await toggle.boundingBox();
    expect(cajaToggle.width).toBeGreaterThan(5);

    await toggle.click();
    const itemResponder = globo.locator('.dropdown-menu .js-responder-mensaje');
    await expect(itemResponder).toBeVisible();
    await itemResponder.click();

    const bloqueRespuesta = page.locator('#mensaje-respuesta');
    await expect(bloqueRespuesta).toBeVisible();
    await expect(bloqueRespuesta).toContainText('Juan Perez');
    await expect(bloqueRespuesta).toContainText('andá a revisar esto');
  });

  test('el primer mensaje del ticket (de otro usuario, largo y con comillas/HTML) permite Responder desde la flecha sin quedar tapado', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: TEXTO_PROBLEMATICO,
      COD_USUARIO: 999,
      USUARIO: 'Cliente Prueba',
      ENTIDAD: 'Cliente Prueba SA',
      FECHA_HORA: '2026-10-01T09:00:00',
      COD_MENSAJE_CLIENTE: 1,
    })]);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA' }]);

    await abrirDetalleTicket(page, 74519);

    const globo = page.locator('#mensaje-1');
    await expect(globo).toBeVisible();
    await globo.hover();

    const flecha = globo.locator('.js-responder-mensaje');
    const cajaFlecha = await flecha.boundingBox();
    expect(cajaFlecha.width).toBeGreaterThan(5);

    await flecha.click();
    const bloqueRespuesta = page.locator('#mensaje-respuesta');
    await expect(bloqueRespuesta).toBeVisible();
    await expect(bloqueRespuesta).toContainText('Cliente Prueba');
    await expect(bloqueRespuesta).toContainText('andá a revisar esto');
  });
});

// Change: ba-unificar-paneles-agenda-mistareas-detalleticket (ver openspec/changes/
// ba-unificar-paneles-agenda-mistareas-detalleticket). Cubre la capability
// detalle_ticket_interno/avatar-iniciales-panel-agenda: cargarInformacionAgenda() SHALL renderizar
// un avatar circular con las iniciales de USUARIO_AGENDA sobre fondo COLOR_PERFIL_JK (o #3B82F6 si
// es nulo/vacío) para cada fila del panel "Agenda / planificación", en reemplazo del badge
// badge-counter/badge-counter-verde que antes indicaba vencimiento junto al nombre. El texto de
// fecha (text-danger) sigue indicando vencido -- ese criterio no cambió.
function filaAgenda(overrides) {
  return Object.assign({
    ESTA_AGENDADO: 1,
    COD_EVENTO: 1,
    COD_AGENDA: 1,
    EVENTO: 'Visita técnica',
    DESCRIPCION: '',
    FECHA_EVENTO: '2026-10-25T10:00:00',
    FECHA_HASTA: '2026-10-25T11:00:00',
    TODO_DIA: 0,
    REALIZADO: 0,
    COD_USUARIO_AGENDA: 34,
    USUARIO_AGENDA: 'Bautista Rodriguez',
    COD_USUARIO_CREADOR: 34,
    USUARIO_CREADOR: 'Bautista Rodriguez',
    COD_MENSAJE_CLIENTE: null,
    FECHA_MENSAJE: null,
    COD_ASIGNACION_JK3: null,
    COLOR_PERFIL_JK: '#3B82F6',
  }, overrides);
}

test.describe('panel "Agenda / planificación": avatar con iniciales en vez de badge rojo/verde', () => {
  test('fila con color de perfil definido muestra avatar circular con iniciales y ese color de fondo', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
      filaAgenda({ USUARIO_AGENDA: 'Bautista Rodriguez', COLOR_PERFIL_JK: '#FF5722' }),
    ]);

    await abrirDetalleTicket(page);

    const fila = page.locator('#agenda-lista > div').first();
    await expect(fila.locator('.badge-counter, .badge-counter-verde')).toHaveCount(0);
    const avatar = fila.locator('.rounded-circle');
    await expect(avatar).toHaveText('BR');
    await expect(avatar).toHaveCSS('background-color', 'rgb(255, 87, 34)');
  });

  test('fila sin color de perfil usa #3B82F6 como fondo por defecto', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
      filaAgenda({ USUARIO_AGENDA: 'Bautista Rodriguez', COLOR_PERFIL_JK: null }),
    ]);

    await abrirDetalleTicket(page);

    const avatar = page.locator('#agenda-lista > div').first().locator('.rounded-circle');
    await expect(avatar).toHaveCSS('background-color', 'rgb(59, 130, 246)');
  });

  test('evento vencido sigue marcando la fecha en rojo aunque el avatar no cambie de color', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
      filaAgenda({
        USUARIO_AGENDA: 'Bautista Rodriguez',
        FECHA_EVENTO: '2020-01-01T10:00:00',
        FECHA_HASTA: '2020-01-01T11:00:00',
      }),
    ]);

    await abrirDetalleTicket(page);

    const fila = page.locator('#agenda-lista > div').first();
    await expect(fila.locator('.text-danger')).not.toHaveCount(0);
  });

  // Change: ba-unificar-avatar-perfil-procs. PROC_GET_AGENDAS_TICKET_ADMIN agrega FOTO_USUARIO.
  test('fila con FOTO_USUARIO cargada muestra la imagen en vez del círculo de color + iniciales', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
      filaAgenda({ USUARIO_AGENDA: 'Bautista Rodriguez', COLOR_PERFIL_JK: '#FF5722', FOTO_USUARIO: '/uploads/perfiles/170421-foto.jpg' }),
    ]);

    await abrirDetalleTicket(page);

    const fila = page.locator('#agenda-lista > div').first();
    await expect(fila.locator('img')).toHaveAttribute('src', '/uploads/perfiles/170421-foto.jpg');
    await expect(fila.locator('.rounded-circle')).not.toContainText('BR');
  });
});

// Change: ba-unificar-avatar-perfil-procs. PROC_GET_HITOS_TICKET_PORTAL agrega FOTO_USUARIO -- el
// avatar del chat (construirMensaje) prioriza la foto de perfil del autor sobre color+iniciales.
test.describe('chat de mensajes: avatar con foto de perfil (ba-unificar-avatar-perfil-procs)', () => {
  test('autor del mensaje con FOTO_USUARIO cargada: el avatar muestra la imagen', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Hola, ¿cómo va?',
      COD_USUARIO: 777,
      USUARIO: 'Bautista Rodriguez',
      FOTO_USUARIO: '/uploads/perfiles/170421-foto.jpg',
      FECHA_HORA: '2026-09-24T10:00:00',
      COD_MENSAJE_CLIENTE: 40,
    })]);

    await abrirDetalleTicket(page);

    const mensaje = page.locator('#mensaje-40');
    await expect(mensaje.locator('img')).toHaveAttribute('src', '/uploads/perfiles/170421-foto.jpg');
  });

  test('autor del mensaje sin FOTO_USUARIO: el avatar muestra color + iniciales, igual que antes', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Hola, ¿cómo va?',
      COD_USUARIO: 778,
      USUARIO: 'Bautista Rodriguez',
      FOTO_USUARIO: null,
      FECHA_HORA: '2026-09-24T10:00:00',
      COD_MENSAJE_CLIENTE: 41,
    })]);

    await abrirDetalleTicket(page);

    const mensaje = page.locator('#mensaje-41');
    await expect(mensaje.locator('img')).toHaveCount(0);
    await expect(mensaje.locator('.rounded-circle')).toContainText('BR');
  });
});

// Change: ba-mostrar-anio-agenda-planificacion (ver openspec/changes/
// ba-mostrar-anio-agenda-planificacion). Cubre la capability detalle_ticket_interno/
// mostrar-anio-fecha-agenda-no-actual: cargarInformacionAgenda() SHALL incluir el año en el texto
// de fecha (FECHA_EVENTO/FECHA_HASTA) solo cuando ese año difiere del año actual.
test.describe('panel "Agenda / planificación": año visible solo cuando difiere del actual (ba-mostrar-anio-agenda-planificacion)', () => {
  const anioActual = new Date().getFullYear();
  const anioDistinto = anioActual - 1;

  test('agenda del año actual: el texto de fecha no incluye el año', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
      filaAgenda({
        FECHA_EVENTO: `${anioActual}-10-25T10:00:00`,
        FECHA_HASTA: `${anioActual}-10-26T11:00:00`,
      }),
    ]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#agenda-lista')).not.toContainText(String(anioActual));
  });

  test('agenda de un año distinto al actual: el texto de fecha incluye ese año', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
      filaAgenda({
        FECHA_EVENTO: `${anioDistinto}-10-20T10:00:00`,
        FECHA_HASTA: `${anioDistinto}-10-21T11:00:00`,
      }),
    ]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#agenda-lista')).toContainText(String(anioDistinto));
  });
});

// Change: ba-notificaciones-mensaje-ticket (ver openspec/changes/ba-notificaciones-mensaje-ticket).
// Cubre la capability detalle_ticket_interno/notificacion-mensaje-nuevo sobre
// 170421176-detalleTicketInterno: al enviar el mensaje visible para el cliente (enviarMensaje(),
// BUTTON_ENVIAR, NO enviarMensajeInterno()/BUTTON_ENVIAR_INTERNO) con OK===1, se llama a
// PROC_INS_NOTIF_MSJ_TICKET y se emite ControlesChat.Send dirigido (nunca broadcast, destino
// "C"+codClienteTicket) al canal "onNotifMsjTicketRecibido_C"+codClienteTicket; la nota interna
// nunca notifica. ControlesChat.Send se espía (no se mockea el hub real) interceptando la
// asignación de window.ControlesChat.
test.describe('notificación dirigida al cliente dueño del ticket al enviar un mensaje (ba-notificaciones-mensaje-ticket)', () => {
  async function instalarEspiaControlesChat(page) {
    await page.addInitScript(() => {
      window.__notifSendCalls = [];
      let valorReal;
      Object.defineProperty(window, 'ControlesChat', {
        configurable: true,
        get() { return valorReal; },
        set(real) {
          valorReal = Object.assign({}, real, {
            Send: function (...args) {
              window.__notifSendCalls.push(args);
              return real.Send.apply(real, args);
            },
          });
        },
      });
    });
  }

  function mockearEnvioMensaje(page, nombreMetodoBoton, codMensajeCliente) {
    return mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [
      { OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: codMensajeCliente, COD_RESULTADO_RECLAMO: 1 },
    ]);
  }

  test('mensaje visible al cliente (BUTTON_ENVIAR): PROC_INS_NOTIF_MSJ_TICKET y ControlesChat.Send dirigido al cliente', async ({ page }) => {
    await instalarEspiaControlesChat(page);
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA', COD_CLIENTE_TICKET: 77 }]);
    await mockearEnvioMensaje(page, 'BUTTON_ENVIAR', 777);

    let parametrosNotif = null;
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_INS_NOTIF_MSJ_TICKET')) {
        parametrosNotif = new URLSearchParams(postData);
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [{ RESULTADO: 1, MENSAJE_ERROR: null }] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.fallback();
    });

    await abrirDetalleTicket(page);
    await page.locator('#textarea-comentario').fill('mensaje visible para el cliente');
    await page.locator('#BUTTON_ENVIAR').click();

    await expect.poll(() => page.evaluate(() => window.__notifSendCalls.length)).toBeGreaterThan(0);
    const [destino, , canal] = await page.evaluate(() => window.__notifSendCalls[0]);
    expect(destino).toBe('C77');
    expect(destino).not.toBe(''); // nunca broadcast
    expect(canal).toBe('onNotifMsjTicketRecibido_C77');
    expect(parametrosNotif.get('P_COD_CLIENTE_DESTINO')).toBe('77');
    expect(parametrosNotif.get('P_COD_MENSAJE_CLIENTE')).toBe('777');
  });

  // Pedido explícito del desarrollador: si quien manda el mensaje NO es el desarrollador asignado al
  // ticket (ej. otro admin/dev distinto responde), hay que notificar tanto al cliente como al
  // asignado (2 notificaciones) -- si el que manda ES el propio asignado, solo se notifica al
  // cliente (no tiene sentido notificarse a uno mismo).
  test('otro admin (no el asignado) manda el mensaje visible: notifica a cliente Y a usuario asignado', async ({ page }) => {
    await instalarEspiaControlesChat(page);
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA', COD_CLIENTE_TICKET: 77 }]);
    // _usuario solo existe después de la navegación -- primera carga liviana solo para leer el
    // COD_USUARIO logueado, igual que el patrón ya usado en este archivo (ver codUsuarioLogueado
    // más arriba en el spec).
    await abrirDetalleTicket(page);
    const codUsuarioLogueado = await page.evaluate(() => _usuario.COD_USUARIO);
    const codUsuarioAsignadoDistinto = codUsuarioLogueado + 100000; // garantizado distinto al logueado

    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA', COD_CLIENTE_TICKET: 77, COD_USUARIO_ASIGNADO: codUsuarioAsignadoDistinto }]);
    await mockearEnvioMensaje(page, 'BUTTON_ENVIAR', 779);
    await mockearWebservice(page, 'PROC_INS_NOTIF_MSJ_TICKET', [{ RESULTADO: 1, MENSAJE_ERROR: null }]);
    await page.reload({ waitUntil: 'domcontentloaded' });

    await page.locator('#textarea-comentario').fill('mensaje de otro admin, no el asignado');
    await page.locator('#BUTTON_ENVIAR').click();

    await expect.poll(() => page.evaluate(() => window.__notifSendCalls.length)).toBeGreaterThanOrEqual(2);
    const destinos = await page.evaluate(() => window.__notifSendCalls.map((args) => args[0]));
    expect(destinos).toContain('C77');
    expect(destinos).toContain('U' + codUsuarioAsignadoDistinto);
  });

  test('el propio asignado manda el mensaje visible: notifica solo al cliente (no a sí mismo)', async ({ page }) => {
    await instalarEspiaControlesChat(page);
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA', COD_CLIENTE_TICKET: 77 }]);
    await abrirDetalleTicket(page);
    const codUsuarioLogueado = await page.evaluate(() => _usuario.COD_USUARIO);

    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA', COD_CLIENTE_TICKET: 77, COD_USUARIO_ASIGNADO: codUsuarioLogueado }]);
    await mockearEnvioMensaje(page, 'BUTTON_ENVIAR', 780);
    await mockearWebservice(page, 'PROC_INS_NOTIF_MSJ_TICKET', [{ RESULTADO: 1, MENSAJE_ERROR: null }]);
    await page.reload({ waitUntil: 'domcontentloaded' });

    await page.locator('#textarea-comentario').fill('mensaje del propio asignado');
    await page.locator('#BUTTON_ENVIAR').click();

    await expect.poll(() => page.evaluate(() => window.__notifSendCalls.length)).toBeGreaterThan(0);
    await page.waitForTimeout(500); // margen para confirmar que NO llega un segundo Send
    const destinos = await page.evaluate(() => window.__notifSendCalls.map((args) => args[0]));
    expect(destinos).toEqual(['C77']);
  });

  test('nota interna (BUTTON_ENVIAR_INTERNO): no llama a PROC_INS_NOTIF_MSJ_TICKET ni emite nada', async ({ page }) => {
    await instalarEspiaControlesChat(page);
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA', COD_CLIENTE_TICKET: 77 }]);
    await mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [
      { OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 778, COD_RESULTADO_RECLAMO: 1 },
    ]);

    let llamoNotif = false;
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_INS_NOTIF_MSJ_TICKET')) llamoNotif = true;
      await route.fallback();
    });

    await abrirDetalleTicket(page);
    await page.locator('#TAB_panel-comentario-interno').click();
    await page.locator('#textarea-comentario-interno').fill('nota interna que no debe notificar');
    await page.locator('#BUTTON_ENVIAR_INTERNO').click();

    await expect(page.locator('#textarea-comentario-interno')).toHaveValue('');
    expect(llamoNotif).toBe(false);
    expect(await page.evaluate(() => window.__notifSendCalls.length)).toBe(0);
  });
});

// Change: ba-fix-boton-ver-adjuntos (tarea JKmate #6639). Cubre detalle_ticket_interno/
// boton-ver-adjunto-precargado: el botón "Ver" de la grilla de adjuntos precargados (staging,
// previo al envío/guardado) abría una URI data: con window.open, bloqueada por la navegación de
// top-frame de los navegadores Chromium -- se migró a Blob + URL.createObjectURL. "Borrar" no se
// tocó. Se espía window.open (en vez de dejarlo abrir una pestaña real) para verificar que la URL
// pasada es blob: y no data:.
test.describe('grilla de adjuntos precargados: "Ver" y "Borrar" (ba-fix-boton-ver-adjuntos)', () => {
  async function agregarAdjuntoStaging(page) {
    // El modal #modal-adjuntar-archivos arranca oculto -- la grilla de adjuntos ya subidos
    // (#CONTROL_FORM_17042289) vive adentro, así que hace falta abrirlo antes de que sus botones
    // Ver/Borrar sean clickeables (mismo ajuste que detalleTicket.spec.js).
    if (!(await page.locator('#modal-adjuntar-archivos').isVisible())) {
      await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
      await expect(page.locator('#modal-adjuntar-archivos')).toBeVisible();
    }
    const cantidadAntes = await page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]').count();
    await page.setInputFiles('#SUBIR_ADJUNTOS', {
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(cantidadAntes + 1);
  }

  test('"Ver" abre una blob: URL con window.open, no data:', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);
    await page.evaluate(() => {
      window.__openCalls = [];
      window.open = (url) => { window.__openCalls.push(url); return null; };
    });

    await agregarAdjuntoStaging(page);
    await page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]').first().click();

    await expect.poll(() => page.evaluate(() => window.__openCalls.length)).toBe(1);
    const urlAbierta = await page.evaluate(() => window.__openCalls[0]);
    expect(urlAbierta.startsWith('blob:')).toBe(true);
    expect(urlAbierta.startsWith('data:')).toBe(false);
  });

  test('"Borrar" elimina la fila correspondiente sin afectar las demás', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await agregarAdjuntoStaging(page);
    await agregarAdjuntoStaging(page);
    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="borrarAdjuntoEnGrilla"]')).toHaveCount(2);

    await page.locator('#CONTROL_FORM_17042289 [onclick^="borrarAdjuntoEnGrilla"]').first().click();

    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="borrarAdjuntoEnGrilla"]')).toHaveCount(1);
  });
});

// Change: ba-cerrar-modal-adjuntos-carga-exitosa (tarea JKmate #6943). Cubre la capability
// detalle_ticket_interno/cierre-automatico-modal-adjuntos: al agregarse correctamente al menos un
// archivo a la grilla de staging (agregarArchivoDesdeAdjunto, disparado por #SUBIR_ADJUNTOS), el
// modal #modal-adjuntar-archivos se oculta automáticamente -- el cierre ocurre ahí, NO al confirmarse
// el guardado real posterior (guardarAdjuntosReclamo/Insertar_Archivo_SAC_Recl, que recién se dispara
// al enviar el mensaje). También cubre el fix de sincronización de la grilla vacía: el panel que
// envuelve la grilla (PANEL - #CONTROL_FORM_17042286) debe quedar oculto al abrir el modal sin
// adjuntos staged, en vez de arrastrar el estado de una apertura anterior.
test.describe('cierre automático del modal de adjuntos al agregar un archivo a la grilla (ba-cerrar-modal-adjuntos-carga-exitosa)', () => {
  test('abrir el modal sin adjuntos staged mantiene oculto el panel de la grilla', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA' }]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    await expect(page.locator('#modal-adjuntar-archivos')).toBeVisible();

    await expect(page.locator('[data-nombre_control="PANEL - #CONTROL_FORM_17042286"]')).toBeHidden();
  });

  test('agregar un adjunto válido a la grilla cierra #modal-adjuntar-archivos automáticamente', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA' }]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTOS', {
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(1);

    await expect(modalAdjuntos).toBeHidden();
  });

  test('reabrir el modal con un adjunto ya staged muestra el panel de la grilla', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA' }]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await page.setInputFiles('#SUBIR_ADJUNTOS', {
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(1);
    await expect(modalAdjuntos).toBeHidden();

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();

    await expect(page.locator('[data-nombre_control="PANEL - #CONTROL_FORM_17042286"]')).toBeVisible();
  });

  test('archivo con extensión no permitida no se agrega a la grilla y mantiene #modal-adjuntar-archivos visible', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA' }]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTOS', {
      name: 'adjunto-test.exe',
      mimeType: 'application/octet-stream',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(0);
    await expect(modalAdjuntos).toBeVisible();
  });
});

// Change: ba-ampliar-formatos-adjuntos-permitidos (tarea JKmate #7089, spec: detalle_ticket_
// interno/formatos-adjuntos-permitidos). Unifica extensionesPermitidas con el resto del módulo de
// tickets, sumando formatos de oficina (xlsx/xls/csv/pptx/ppt) y de imagen hoy bloqueados
// (gif/bmp/webp).
test.describe('formatos de adjunto ampliados (ba-ampliar-formatos-adjuntos-permitidos)', () => {
  test('adjuntar un archivo .xlsx se acepta y se agrega a la grilla', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA' }]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTOS', {
      name: 'planilla.xlsx',
      mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      buffer: Buffer.from('contenido de prueba .xlsx'),
    });

    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(1);
  });

  test('adjuntar un archivo .bmp o .webp se acepta y se agrega a la grilla', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA' }]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTOS', {
      name: 'captura.bmp',
      mimeType: 'image/bmp',
      buffer: Buffer.from('contenido de prueba .bmp'),
    });

    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(1);
  });

  test('adjuntar un archivo .mp4 sigue rechazado por formato no permitido', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{ ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA' }]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTOS', {
      name: 'video.mp4',
      mimeType: 'video/mp4',
      buffer: Buffer.from('contenido de prueba .mp4'),
    });

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(0);
    await expect(modalAdjuntos).toBeVisible();
  });
});

// Change: ba-compactar-paneles-vacios-columna-derecha (ver openspec/changes/
// ba-compactar-paneles-vacios-columna-derecha). Cubre la capability
// detalle_ticket_interno/compactacion-paneles-columna-derecha: cada panel de la columna derecha
// (`#card-presupuesto`, `#card-cotizaciones-internas`, `#card-agenda`, `#card-historial`) agrega un
// icono fijo al header y, cuando no tiene contenido real, agrega la clase `.panel-sin-borde` al
// header (`.card-header-columna-derecha`) y muestra el `<span>` `.sin-informacion-columna-derecha`
// -- independientemente de si el panel tiene o no un botón de acción visible (ver nota de la task
// 1.3 en tasks.md: el criterio se actualizó en vivo con el desarrollador para que el mensaje
// aparezca siempre que no haya contenido real, no solo cuando tampoco hay botón). Estos tests
// cubren exactamente lo que pide tasks.md 4.1: presencia/ausencia del borde superior y del texto
// "sin información", no el estado del botón de cada panel (ya cubierto por specs/tests propios de
// cada capability, y en el caso de Presupuesto depende además de un permiso que no es parte de este
// change -- ver openspec/specs/detalle_ticket_interno/permiso-presupuestar-usuario).
test.describe('compactación de paneles vacíos de columna derecha (icono, borde y mensaje "sin información")', () => {
  test('cada panel de columna derecha muestra su icono fijo en el header', async ({ page }) => {
    await mockearHitos(page, []);

    await abrirDetalleTicket(page);

    await expect(page.locator('#card-presupuesto .card-header-columna-derecha .icon-receipt')).toBeVisible();
    await expect(page.locator('#card-cotizaciones-internas .card-header-columna-derecha .icon-calculator')).toBeVisible();
    await expect(page.locator('#card-agenda .card-header-columna-derecha .icon-calendar-clock')).toBeVisible();
    await expect(page.locator('#card-historial .card-header-columna-derecha .icon-history')).toBeVisible();
  });

  test.describe('Presupuesto asociado', () => {
    test('sin presupuesto cargado: header sin borde y muestra "Sin presupuesto"', async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', []);

      await abrirDetalleTicket(page);

      const header = page.locator('#card-presupuesto .card-header-columna-derecha');
      await expect(header).toHaveClass(/panel-sin-borde/);
      const sinInformacion = page.locator('#card-presupuesto .sin-informacion-columna-derecha');
      await expect(sinInformacion).toBeVisible();
      await expect(sinInformacion).toHaveText('Sin presupuesto');
    });

    test('con presupuesto cargado: header mantiene el borde y oculta el mensaje', async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [{
        COD_TALONARIO: 108,
        NRO_COMPROBANTE: '00000048',
        TIPO_COMPROBANTE: 'Presupuesto',
        IMPORTE: '1.000,00',
        ESTADO_PRESUPUESTO: 'Pendiente de aprobacion',
        COD_RESULTADO_PRESUPUESTO: 1,
        RESULTADO_PRESUPUESTO: 'PRESUPUESTO PENDIENTE',
        FECHA_COMPROBANTE: '2026-09-24',
        FECHA_HORA_APROBO: null,
        PUEDE_APROBAR: 1,
        PUEDE_RECHAZAR: 1,
      }]);

      await abrirDetalleTicket(page);

      const header = page.locator('#card-presupuesto .card-header-columna-derecha');
      await expect(header).not.toHaveClass(/panel-sin-borde/);
      await expect(page.locator('#card-presupuesto .sin-informacion-columna-derecha')).toBeHidden();
    });
  });

  test.describe('Cotizaciones internas', () => {
    test('sin cotizaciones internas: header sin borde y muestra el mensaje de "sin información"', async ({ page }) => {
      await mockearHitos(page, []);

      await abrirDetalleTicket(page);

      const header = page.locator('#card-cotizaciones-internas .card-header-columna-derecha');
      await expect(header).toHaveClass(/panel-sin-borde/);
      await expect(page.locator('#card-cotizaciones-internas .sin-informacion-columna-derecha')).toBeVisible();
    });

    test('con una cotización interna cargada: header mantiene el borde y oculta el mensaje', async ({ page }) => {
      await mockearHitos(page, [filaHitoSistema({
        TIPO_HITO: 'MENSAJE',
        ES_HITO_SISTEMA: 0,
        ES_COTIZACION_INTERNA: 1,
        TEXTO_HITO: '## Descripción\n\nNecesita revisión urgente',
        COD_USUARIO: 555,
        FECHA_HORA: '2026-10-09T10:00:00',
        COD_MENSAJE_CLIENTE: 70,
      })]);

      await abrirDetalleTicket(page);

      const header = page.locator('#card-cotizaciones-internas .card-header-columna-derecha');
      await expect(header).not.toHaveClass(/panel-sin-borde/);
      await expect(page.locator('#card-cotizaciones-internas .sin-informacion-columna-derecha')).toBeHidden();
    });
  });

  test.describe('Agenda / planificación', () => {
    test('sin eventos agendados: header sin borde y muestra "Sin eventos agendados"', async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
        filaAgenda({ ESTA_AGENDADO: 0, COD_EVENTO: null, USUARIO_AGENDA: null, FECHA_EVENTO: null, FECHA_HASTA: null }),
      ]);

      await abrirDetalleTicket(page);

      const header = page.locator('#card-agenda .card-header-columna-derecha');
      await expect(header).toHaveClass(/panel-sin-borde/);
      const sinInformacion = page.locator('#card-agenda .sin-informacion-columna-derecha');
      await expect(sinInformacion).toBeVisible();
      await expect(sinInformacion).toHaveText('Sin eventos agendados');
    });

    test('con al menos un evento agendado: header mantiene el borde y oculta el mensaje', async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [filaAgenda({})]);

      await abrirDetalleTicket(page);

      const header = page.locator('#card-agenda .card-header-columna-derecha');
      await expect(header).not.toHaveClass(/panel-sin-borde/);
      await expect(page.locator('#card-agenda .sin-informacion-columna-derecha')).toBeHidden();
    });
  });

  test.describe('Historial / trazabilidad', () => {
    test('sin hitos de sistema: header sin borde y muestra "Sin historial"', async ({ page }) => {
      await mockearHitos(page, []);

      await abrirDetalleTicket(page);

      const header = page.locator('#card-historial .card-header-columna-derecha');
      await expect(header).toHaveClass(/panel-sin-borde/);
      const sinInformacion = page.locator('#card-historial .sin-informacion-columna-derecha');
      await expect(sinInformacion).toBeVisible();
      await expect(sinInformacion).toHaveText('Sin historial');
    });

    test('con al menos un hito de sistema: header mantiene el borde y oculta el mensaje', async ({ page }) => {
      await mockearHitos(page, [filaHitoSistema({
        TIPO_HITO: 'CAMBIO_ESTADO',
        ES_HITO_SISTEMA: 1,
        TEXTO_HITO: 'Estado cambiado de Abierto a En progreso',
        FECHA_HORA: '2026-10-09T11:00:00',
        COD_MENSAJE_CLIENTE: 71,
      })]);

      await abrirDetalleTicket(page);

      const header = page.locator('#card-historial .card-header-columna-derecha');
      await expect(header).not.toHaveClass(/panel-sin-borde/);
      await expect(page.locator('#card-historial .sin-informacion-columna-derecha')).toBeHidden();
    });
  });
});

// Change: ba-replicar-pegado-imagenes-tickets (tarea JKmate #6661), modificado por
// ba-pegar-imagen-adjunto-sin-modal (tarea JKmate #6918). Cubre la capability
// detalle_ticket_interno/pegar-imagen-portapapeles-comentario: pegar (Ctrl+V) una imagen desde el
// portapapeles en #textarea-comentario (mensaje al cliente) o en #textarea-comentario-interno (nota
// interna) precarga la grilla de adjuntos CONTROL_FORM_17042289 (manejarPasteComentario ->
// agregarArchivoDesdeAdjunto) SIN abrir #modal-adjuntar-archivos, en ninguno de los dos textareas
// (comparten el mismo handler), y pide confirmación vía BSConfirm (#bsmsg-confirm) si ya hay un
// adjunto con el mismo nombre. Mismo patrón que misTareas.spec.js y detalleTicket.spec.js
// (ba-pegar-imagen-adjunto-sin-modal).
async function pegarArchivoEnTextarea(page, selector, { nombre, tipoMime } = {}) {
  await page.locator(selector).evaluate((textarea, { nombre, tipoMime }) => {
    const dataTransfer = new DataTransfer();
    const archivo = new File(['contenido-de-prueba'], nombre, { type: tipoMime });
    dataTransfer.items.add(archivo);
    const evento = new ClipboardEvent('paste', {
      bubbles: true,
      cancelable: true,
      clipboardData: dataTransfer,
    });
    textarea.dispatchEvent(evento);
  }, { nombre, tipoMime });
}

function cantidadFilasGrillaAdjuntosDetalleTicketInterno(page) {
  return page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]').count();
}

test.describe('pegar imagen del portapapeles en el comentario (ba-pegar-imagen-adjunto-sin-modal)', () => {
  test('pegar una imagen en #textarea-comentario agrega el adjunto a la grilla sin abrir el modal', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeHidden();

    await pegarArchivoEnTextarea(page, '#textarea-comentario', { nombre: 'captura.png', tipoMime: 'image/png' });

    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicketInterno(page)).toBe(1);
    await expect(modalAdjuntos).toBeHidden();
  });

  test('pegar texto plano en #textarea-comentario no agrega ningún adjunto ni abre el modal', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await pegarArchivoEnTextarea(page, '#textarea-comentario', { nombre: 'notas.txt', tipoMime: 'text/plain' });

    await expect(modalAdjuntos).toBeHidden();
    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(0);
  });

  test('pegar una imagen en #textarea-comentario-interno agrega el adjunto a la grilla sin abrir el modal', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);
    await page.locator('#TAB_panel-comentario-interno').click();

    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeHidden();

    await pegarArchivoEnTextarea(page, '#textarea-comentario-interno', { nombre: 'captura.png', tipoMime: 'image/png' });

    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicketInterno(page)).toBe(1);
    await expect(modalAdjuntos).toBeHidden();
  });

  test('pegar texto plano en #textarea-comentario-interno no agrega ningún adjunto ni abre el modal', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);
    await page.locator('#TAB_panel-comentario-interno').click();

    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await pegarArchivoEnTextarea(page, '#textarea-comentario-interno', { nombre: 'notas.txt', tipoMime: 'text/plain' });

    await expect(modalAdjuntos).toBeHidden();
    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(0);
  });

  test('pegar una imagen en #textarea-comentario con un nombre ya cargado muestra la confirmación de BSConfirm', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await pegarArchivoEnTextarea(page, '#textarea-comentario', { nombre: 'captura.png', tipoMime: 'image/png' });
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicketInterno(page)).toBe(1);

    await pegarArchivoEnTextarea(page, '#textarea-comentario', { nombre: 'captura.png', tipoMime: 'image/png' });

    const confirmacion = page.locator('#bsmsg-confirm');
    await expect(confirmacion).toBeVisible();
    await expect(confirmacion).toContainText('captura.png');
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicketInterno(page)).toBe(1);
  });

  test('confirmar la confirmación de nombre duplicado agrega una segunda fila', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await pegarArchivoEnTextarea(page, '#textarea-comentario', { nombre: 'captura.png', tipoMime: 'image/png' });
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicketInterno(page)).toBe(1);

    await pegarArchivoEnTextarea(page, '#textarea-comentario', { nombre: 'captura.png', tipoMime: 'image/png' });
    const confirmacion = page.locator('#bsmsg-confirm');
    await expect(confirmacion).toBeVisible();
    await confirmacion.getByRole('button', { name: 'Si' }).click();

    await expect(confirmacion).toBeHidden();
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicketInterno(page)).toBe(2);
  });

  test('cancelar la confirmación de nombre duplicado no agrega una segunda fila', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await pegarArchivoEnTextarea(page, '#textarea-comentario', { nombre: 'captura.png', tipoMime: 'image/png' });
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicketInterno(page)).toBe(1);

    await pegarArchivoEnTextarea(page, '#textarea-comentario', { nombre: 'captura.png', tipoMime: 'image/png' });
    const confirmacion = page.locator('#bsmsg-confirm');
    await expect(confirmacion).toBeVisible();
    await confirmacion.getByRole('button', { name: 'No' }).click();

    await expect(confirmacion).toBeHidden();
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicketInterno(page)).toBe(1);
  });

  // ba-animacion-pegado-adjunto-ctrlv (tarea JKmate #6924): pegar una imagen dispara
  // animarPegadoAdjunto (plantilla compartida "Portal de Tickets") -- un elemento temporal
  // .anim-pegado-adjunto que se agrega al DOM y se remueve solo al terminar, y el contador de
  // adjuntos recién se actualiza en ese momento, no antes. Cada textarea anima hacia el botón de
  // adjuntos de su propio lado (#BUTTON_ADJ_ARCHIVOS para el mensaje al cliente,
  // #BUTTON_ADJ_ARCHIVOS_INTERNO para la nota interna), aunque ambos reflejen la misma grilla
  // CONTROL_FORM_17042289.
  test('pegar en #textarea-comentario anima hasta #BUTTON_ADJ_ARCHIVOS y el contador se actualiza recién al finalizar', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    const animacion = page.locator('.anim-pegado-adjunto');
    const contador = page.locator('#BUTTON_ADJ_ARCHIVOS .contador-adjuntos');

    await pegarArchivoEnTextarea(page, '#textarea-comentario', { nombre: 'captura.png', tipoMime: 'image/png' });

    await expect(animacion).toHaveCount(1);
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicketInterno(page)).toBe(1);
    await expect(contador).not.toHaveText('1');

    await expect(animacion).toHaveCount(0, { timeout: 3000 });
    await expect(contador).toHaveText('1');
  });

  test('pegar en #textarea-comentario-interno anima hasta #BUTTON_ADJ_ARCHIVOS_INTERNO y el contador se actualiza recién al finalizar', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);
    await page.locator('#TAB_panel-comentario-interno').click();

    const animacion = page.locator('.anim-pegado-adjunto');
    const contador = page.locator('#BUTTON_ADJ_ARCHIVOS_INTERNO .contador-adjuntos');

    await pegarArchivoEnTextarea(page, '#textarea-comentario-interno', { nombre: 'captura.png', tipoMime: 'image/png' });

    await expect(animacion).toHaveCount(1);
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicketInterno(page)).toBe(1);
    await expect(contador).not.toHaveText('1');

    await expect(animacion).toHaveCount(0, { timeout: 3000 });
    await expect(contador).toHaveText('1');
  });
});

// Change: ba-presupuesto-aprobar-rechazar-detalle-ticket-interno (ver openspec/changes/
// ba-presupuesto-aprobar-rechazar-detalle-ticket-interno). Cubre la capability
// detalle_ticket_interno/aprobar-rechazar-presupuesto: un usuario interno con PUEDE_PRESUPUESTAR = 1
// ve los botones Aprobar/Rechazar en la tarjeta de presupuesto y puede confirmar la acción desde el
// modal nuevo (#modal-confirmar-presu, control CONTROL_FORM_170772637 para "Accion"), con el mismo
// flujo que ya tiene abm/detalleTicket.
//
// COD_USUARIO_LOGUEADO = 34 (BAUTISTAR, usuario con el que loguea este spec - ver
// credenciales.default en playwright/local/CREAR.json), mismo valor ya confirmado y usado en
// misTicketsInterno.spec.js.
test.describe('aprobar/rechazar presupuesto (usuario interno con permiso)', () => {
  const COD_USUARIO_PRESUPUESTA = 34;

  function presupuestoPendiente(overrides) {
    return Object.assign({
      COD_TALONARIO: 108,
      NRO_COMPROBANTE: 'P-0001-00000048',
      IMPORTE: 15000,
      ESTADO_PRESUPUESTO: 'Pendiente de aprobacion',
      PUEDE_APROBAR: 1,
      PUEDE_RECHAZAR: 1,
      FECHA_HORA_APROBO: null,
    }, overrides);
  }

  // FORM_ONLOAD llama a PROC_GET_USUARIOS_PRESUPUESTAN una sola vez (permisoPresupuestarChequeado)
  // para resolver estadoActual.puedePresupuestar antes de que cargarPresupuesto() gatee los botones
  // -- el mock tiene que estar activo ANTES de abrirDetalleTicket, no después.
  async function mockearPermisoPresupuestar(page, puedePresupuestar) {
    const fila = puedePresupuestar
      ? [{ COD_USUARIO: COD_USUARIO_PRESUPUESTA, ALIAS: 'Bautista R.', PUEDE_PRESUPUESTAR: 1, PERMITE_FACTURAR: 1 }]
      : [];
    await mockearWebservice(page, 'PROC_GET_USUARIOS_PRESUPUESTAN', fila);
  }

  test('usuario con PUEDE_PRESUPUESTAR ve los botones Aprobar y Rechazar/Consultar en un presupuesto pendiente', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearPermisoPresupuestar(page, true);
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [presupuestoPendiente({})]);

    await abrirDetalleTicket(page);

    const tarjeta = page.locator('#contenedor-presupuesto');
    await expect(tarjeta.locator('.btn-aprobar')).toBeVisible();
    await expect(tarjeta.locator('.btn-rechazar')).toBeVisible();
  });

  test('un presupuesto ya resuelto (Aprobado/Rechazado) no muestra ningún botón de acción', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearPermisoPresupuestar(page, true);
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [presupuestoPendiente({
      ESTADO_PRESUPUESTO: 'Aprobado', PUEDE_APROBAR: 0, PUEDE_RECHAZAR: 0,
    })]);

    await abrirDetalleTicket(page);

    const tarjeta = page.locator('#contenedor-presupuesto');
    await expect(tarjeta).toContainText('Aprobado');
    await expect(tarjeta.locator('.btn-aprobar')).toHaveCount(0);
    await expect(tarjeta.locator('.btn-rechazar')).toHaveCount(0);
  });

  test('click en "Aprobar" abre el modal de confirmación con título y color verde, y confirmar ejecuta la aprobación', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearPermisoPresupuestar(page, true);
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [presupuestoPendiente({})]);
    await mockearWebservice(page, 'PROC_APR_PRES_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null }]);

    const llamadasAprobar = espiarLlamadaWebservice(page, 'PROC_APR_PRES_TICKET_PORTAL');

    await abrirDetalleTicket(page);
    await page.locator('#contenedor-presupuesto .btn-aprobar').click();

    await expect(page.locator('#modal-confirmar-presu')).toBeVisible();
    await expect(page.locator('#modal-confirmar-presu .modal-title')).toHaveText('Aprobar presupuesto P-0001-00000048');
    await expect(page.locator('#estado-presupuesto')).toHaveText('Aprobado');
    await expect(page.locator('#estado-presupuesto')).toHaveClass(/text-success/);

    // Reemplazado (LIFO) para representar el estado ya actualizado que recargarPresupuesto() va a
    // pedir después de la aprobación exitosa - mismo criterio que el resto del archivo.
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [presupuestoPendiente({
      ESTADO_PRESUPUESTO: 'Aprobado', PUEDE_APROBAR: 0, PUEDE_RECHAZAR: 0,
    })]);

    await page.locator('#CONTROL_FORM_170772637').click();

    await expect.poll(() => llamadasAprobar.length, {
      message: 'esperando la llamada a PROC_APR_PRES_TICKET_PORTAL',
    }).toBeGreaterThan(0);
    expect(llamadasAprobar[0]).toContain(`P_COD_USUARIO_APROBO=${COD_USUARIO_PRESUPUESTA}`);

    await expect(page.locator('#modal-confirmar-presu')).toBeHidden();
    await expect(page.locator('#contenedor-presupuesto')).toContainText('Aprobado');
  });

  test('click en "Rechazar/Consultar" abre el modal con título y color rojo, y confirmar ejecuta el rechazo', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearPermisoPresupuestar(page, true);
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [presupuestoPendiente({})]);
    await mockearWebservice(page, 'PROC_RECH_PRES_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null }]);

    const llamadasRechazar = espiarLlamadaWebservice(page, 'PROC_RECH_PRES_TICKET_PORTAL');

    await abrirDetalleTicket(page);
    await page.locator('#contenedor-presupuesto .btn-rechazar').click();

    await expect(page.locator('#modal-confirmar-presu')).toBeVisible();
    await expect(page.locator('#modal-confirmar-presu .modal-title')).toHaveText('Rechazar presupuesto P-0001-00000048');
    await expect(page.locator('#estado-presupuesto')).toHaveText('Rechazado');
    await expect(page.locator('#estado-presupuesto')).toHaveClass(/text-danger/);

    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [presupuestoPendiente({
      ESTADO_PRESUPUESTO: 'Rechazado', PUEDE_APROBAR: 0, PUEDE_RECHAZAR: 0,
    })]);

    await page.locator('#CONTROL_FORM_170772637').click();

    await expect.poll(() => llamadasRechazar.length, {
      message: 'esperando la llamada a PROC_RECH_PRES_TICKET_PORTAL',
    }).toBeGreaterThan(0);
    expect(llamadasRechazar[0]).toContain(`P_COD_USUARIO_RECHAZO=${COD_USUARIO_PRESUPUESTA}`);

    await expect(page.locator('#modal-confirmar-presu')).toBeHidden();
    await expect(page.locator('#contenedor-presupuesto')).toContainText('Rechazado');
  });

  test('cerrar el modal sin confirmar no ejecuta ninguna acción (ni aprobación ni rechazo)', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearPermisoPresupuestar(page, true);
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [presupuestoPendiente({})]);

    const llamadasAprobar = espiarLlamadaWebservice(page, 'PROC_APR_PRES_TICKET_PORTAL');
    const llamadasRechazar = espiarLlamadaWebservice(page, 'PROC_RECH_PRES_TICKET_PORTAL');

    await abrirDetalleTicket(page);
    await page.locator('#contenedor-presupuesto .btn-aprobar').click();
    await expect(page.locator('#modal-confirmar-presu')).toBeVisible();

    await page.locator('#modal-confirmar-presu').getByRole('button', { name: 'Cancelar' }).click();
    await expect(page.locator('#modal-confirmar-presu')).toBeHidden();

    await page.waitForTimeout(300);
    expect(llamadasAprobar.length).toBe(0);
    expect(llamadasRechazar.length).toBe(0);
  });

  test('usuario interno sin PUEDE_PRESUPUESTAR no ve ningún botón de aprobar/rechazar presupuesto, aunque haya un presupuesto pendiente', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearPermisoPresupuestar(page, false);
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [presupuestoPendiente({})]);

    await abrirDetalleTicket(page);

    const tarjeta = page.locator('#contenedor-presupuesto');
    await expect(tarjeta).toContainText('Pendiente de aprobacion');
    await expect(tarjeta.locator('.btn-aprobar')).toHaveCount(0);
    await expect(tarjeta.locator('.btn-rechazar')).toHaveCount(0);
  });
});

// Change: ba-comprobante-presupuesto-detalle-ticket (ver openspec/changes/
// ba-comprobante-presupuesto-detalle-ticket). Cubre la capability
// detalle_ticket_interno/texto-confirmacion-presupuesto-pendiente sobre
// 170421176-detalleTicketInterno: cargarPresupuesto() siempre muestra NRO_COMPROBANTE e IMPORTE,
// pero el texto "Por favor revisa y confirma para continuar." solo aparece cuando
// ESTADO_PRESUPUESTO === "Pendiente de aprobacion" (antes se mostraba siempre).
test.describe('texto de confirmación condicionado al estado del presupuesto', () => {
  function filaPresupuesto(overrides) {
    return Object.assign({
      COD_TALONARIO: 108,
      NRO_COMPROBANTE: 'P-0001-00000059',
      IMPORTE: '1.000,00',
      ESTADO_PRESUPUESTO: 'Pendiente de aprobacion',
      PUEDE_APROBAR: 1,
      PUEDE_RECHAZAR: 1,
      FECHA_HORA_APROBO: null,
    }, overrides);
  }

  for (const estado of ['Pendiente de aprobacion', 'Aprobado', 'Rechazado']) {
    test(`presupuesto ${estado}: muestra NRO_COMPROBANTE e IMPORTE`, async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [filaPresupuesto({ ESTADO_PRESUPUESTO: estado })]);

      await abrirDetalleTicket(page);

      const tarjeta = page.locator('#contenedor-presupuesto');
      await expect(tarjeta).toContainText('P-0001-00000059');
      await expect(tarjeta).toContainText('1.000,00');
    });
  }

  test('presupuesto Pendiente de aprobación: muestra el texto de confirmación', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [filaPresupuesto({ ESTADO_PRESUPUESTO: 'Pendiente de aprobacion' })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#contenedor-presupuesto')).toContainText('Por favor revisa y confirma para continuar.');
  });

  for (const estado of ['Aprobado', 'Rechazado']) {
    test(`presupuesto ${estado}: no muestra el texto de confirmación`, async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [filaPresupuesto({ ESTADO_PRESUPUESTO: estado })]);

      await abrirDetalleTicket(page);

      await expect(page.locator('#contenedor-presupuesto')).not.toContainText('Por favor revisa y confirma para continuar.');
    });
  }
});

// Change: ba-agregar-tipo-ticket-detalle (ver openspec/changes/ba-agregar-tipo-ticket-detalle).
// Cubre la capability detalle_ticket_interno/tipo-de-ticket-visualizacion-edicion: visualización del
// Tipo de Ticket en el panel "Información", combo obligatorio "Tipo Ticket" en el modal de edición
// (análogo a "Tipo Sistema"), y envío de P_NUEVO_COD_TIPO_TICKET al guardar sin afectar el
// comportamiento ya existente de "Tipo Sistema".
test.describe('Tipo Ticket: visualización y edición obligatoria', () => {
  test('el panel "Información" muestra el valor de Tipo Ticket cuando viene cargado', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA', TIPO_TICKET: 'CONSULTA DE USO',
    }]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#tipo-ticket-catalogo')).toHaveText('CONSULTA DE USO');
  });

  test('el panel "Información" muestra "Sin tipo" cuando TIPO_TICKET viene nulo (dato histórico)', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA', TIPO_TICKET: null,
    }]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#tipo-ticket-catalogo')).toHaveText('Sin tipo');
  });

  test('el combo "Tipo Ticket" del modal de edición se precarga con el valor actual del ticket', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA', TIPO_SISTEMA: 'Facturación',
      COD_TIPO_TICKET: 2, TIPO_TICKET: 'CONSULTA DE USO',
    }]);

    await abrirDetalleTicket(page);

    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    await expect(page.locator('#select-tipo-ticket')).toHaveValue('2');
  });

  test('intentar guardar sin seleccionar Tipo Ticket muestra el aviso y no ejecuta el guardado', async ({ page }) => {
    await mockearHitos(page, []);
    // Sin COD_TIPO_TICKET en la respuesta: el combo queda sin preseleccionar.
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA', TIPO_SISTEMA: 'Facturación',
      COD_USUARIO_ASIGNADO: 555, ASIGNADO_A: 'Juan Perez',
    }]);
    const llamadasIns = espiarLlamadaWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL');

    await abrirDetalleTicket(page);

    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    await expect(page.locator('#select-asignado')).toHaveValue('555');

    await page.locator('#textarea-comentario-edicion').fill('Comentario de edición general');
    await page.locator('#btn-guardar-info').click();

    // El aviso de validación bloquea el submit: no se ejecuta el guardado y el modal sigue abierto.
    await page.waitForTimeout(300);
    expect(llamadasIns.length).toBe(0);
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
  });

  test('guardado exitoso con Tipo Ticket seleccionado envía P_NUEVO_COD_TIPO_TICKET', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA', TIPO_SISTEMA: 'Facturación',
      COD_TIPO_TICKET: 2, TIPO_TICKET: 'CONSULTA DE USO',
      RESULTADO: 'Abierto', COD_RESULTADO_RECLAMO_VIGENTE: 1,
      COD_USUARIO_ASIGNADO: 555, ASIGNADO_A: 'Juan Perez',
    }]);
    await mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 90, COD_RESULTADO_RECLAMO: 1 }]);
    const llamadasIns = espiarLlamadaWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL');

    await abrirDetalleTicket(page);

    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    await expect(page.locator('#select-tipo-ticket')).toHaveValue('2');

    await page.locator('#textarea-comentario-edicion').fill('Comentario con cambio de tipo de ticket');
    await page.locator('#btn-guardar-info').click();

    await expect.poll(() => llamadasIns.length, {
      message: 'esperando la llamada a PROC_INS_MEN_TICKET_PORTAL',
    }).toBeGreaterThan(0);
    expect(llamadasIns[0]).toContain('P_NUEVO_COD_TIPO_TICKET=2');

    await expect(page.locator('#modal-editar-informacion')).toBeHidden();
  });

  test('Tipo Sistema se sigue enviando normalmente junto con Tipo Ticket, sin afectarse entre sí', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'ABIERTO', PRIORIDAD: 'ALTA', TIPO_SISTEMA: 'Facturación',
      COD_TIPO_TICKET: 2, TIPO_TICKET: 'CONSULTA DE USO',
      RESULTADO: 'Abierto', COD_RESULTADO_RECLAMO_VIGENTE: 1,
      COD_USUARIO_ASIGNADO: 555, ASIGNADO_A: 'Juan Perez',
    }]);
    await mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 91, COD_RESULTADO_RECLAMO: 1 }]);
    const llamadasIns = espiarLlamadaWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL');

    await abrirDetalleTicket(page);

    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    // Tipo Ticket ya viene preseleccionado (obligatorio) - solo se cambia Tipo Sistema.
    await expect(page.locator('#select-tipo-ticket')).toHaveValue('2');

    await page.locator('#textarea-comentario-edicion').fill('Solo cambio tipo sistema');
    await page.locator('#btn-guardar-info').click();

    await expect.poll(() => llamadasIns.length, {
      message: 'esperando la llamada a PROC_INS_MEN_TICKET_PORTAL',
    }).toBeGreaterThan(0);
    // Tipo Ticket se reenvía con su valor actual (obligatorio, no se vacía) junto al resto.
    expect(llamadasIns[0]).toContain('P_NUEVO_COD_TIPO_TICKET=2');
    expect(llamadasIns[0]).toContain('P_NUEVO_TIPO_SISTEMA');

    await expect(page.locator('#modal-editar-informacion')).toBeHidden();
  });
});

// Change: ba-boton-registrar-horas-presupuesto (ver openspec/changes/
// ba-boton-registrar-horas-presupuesto). Cubre la capability detalle_ticket_interno/
// boton-registrar-horas-presupuesto-aprobado: el botón "Registrar horas" (#btn-registrar-horas,
// panel "Presupuesto asociado") se muestra únicamente cuando al menos un presupuesto devuelto por
// PROC_GET_PRES_TICKET_PORTAL tiene ESTADO_PRESUPUESTO === "Aprobado", y al hacer click abre
// registrotrabajo?nroTicket=<nro> (sin "abm/", mismo criterio de URL relativa que el resto del
// portal) en una pestaña nueva, sin navegar la pestaña actual (corrección en vivo pedida por el
// desarrollador tras la primera versión).
test.describe('botón "Registrar horas" (presupuesto aprobado)', () => {
  function filaPresupuestoRegistrarHoras(overrides) {
    return Object.assign({
      COD_TALONARIO: 108,
      NRO_COMPROBANTE: 'P-0001-00000060',
      IMPORTE: '1.000,00',
      ESTADO_PRESUPUESTO: 'Pendiente de aprobacion',
      PUEDE_APROBAR: 0,
      PUEDE_RECHAZAR: 0,
      FECHA_HORA_APROBO: null,
    }, overrides);
  }

  test('con un presupuesto Aprobado, el botón "Registrar horas" es visible', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [
      filaPresupuestoRegistrarHoras({ ESTADO_PRESUPUESTO: 'Aprobado' }),
    ]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#btn-registrar-horas')).toBeVisible();
  });

  test('sin presupuestos, el botón "Registrar horas" no se muestra', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', []);

    await abrirDetalleTicket(page);

    await expect(page.locator('#btn-registrar-horas')).toBeHidden();
  });

  test('con presupuestos solo "Pendiente de aprobacion"/"Rechazado" (sin ninguno Aprobado), el botón no se muestra', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [
      filaPresupuestoRegistrarHoras({ NRO_COMPROBANTE: 'P-0001-00000060', ESTADO_PRESUPUESTO: 'Pendiente de aprobacion' }),
      filaPresupuestoRegistrarHoras({ COD_TALONARIO: 109, NRO_COMPROBANTE: 'P-0001-00000061', ESTADO_PRESUPUESTO: 'Rechazado' }),
    ]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#btn-registrar-horas')).toBeHidden();
  });

  test('click en "Registrar horas" abre registrotrabajo en una pestaña nueva, con el mismo número de ticket, sin navegar la pestaña actual', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [
      filaPresupuestoRegistrarHoras({ ESTADO_PRESUPUESTO: 'Aprobado' }),
    ]);

    await abrirDetalleTicket(page);
    await expect(page.locator('#btn-registrar-horas')).toBeVisible();

    const [popup] = await Promise.all([
      page.waitForEvent('popup'),
      page.locator('#btn-registrar-horas').click(),
    ]);
    await popup.waitForLoadState();

    // registrarHoras() usa window.open con una URL RELATIVA ("registrotrabajo?...", sin "abm/"
    // hardcodeado) - el navegador la resuelve contra el directorio de la página actual
    // (/abm/detalleTicketInterno -> /abm/), por eso la pestaña nueva SÍ termina en
    // /abm/registrotrabajo. Lo que importa (y lo que pidió el desarrollador) es que el código no
    // escriba "abm/" a mano, no que la URL final carezca de ese segmento.
    expect(popup.url()).toContain(`/abm/registrotrabajo?nroTicket=${NRO_TICKET}`);

    // La pestaña original sigue en detalleTicketInterno, no navegó.
    expect(page.url()).toContain(`/abm/detalleTicketInterno?nroTicket=${NRO_TICKET}`);

    await popup.close();
  });
});

// Tarea JKmate #6964 (ver openspec/changes/ba-anio-inline-hito-chat). Reemplaza la cobertura de
// #badge-fecha-chat (change archivado ba-anio-badge-fecha-chat, capability
// detalle_ticket_interno/anio-badge-fecha-chat ahora eliminada): el año se muestra inline en la
// fecha de cada hito del chat (atributo data-fecha-hito, texto armado con
// formatearFechaConAnioSiCorresponde) en vez de un badge flotante aparte. Cubre
// detalle_ticket_interno/anio-fecha-inline-hito-chat.
test.describe('año inline en la fecha de cada hito del chat (#6964)', () => {
  const anioActual = new Date().getFullYear();
  const anioDistinto = anioActual - 1;

  test('hito del año en curso: la fecha inline no incluye el año', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Mensaje de este año',
      FECHA_HORA: `${anioActual}-09-24T10:00:00`,
      COD_MENSAJE_CLIENTE: 60,
    })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#mensaje-60 [data-fecha-hito]')).not.toContainText(String(anioActual));
  });

  test('hito de un año distinto al actual: la fecha inline incluye ese año antes de la hora', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Mensaje de otro año',
      FECHA_HORA: `${anioDistinto}-09-24T10:00:00`,
      COD_MENSAJE_CLIENTE: 61,
    })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#mensaje-61 [data-fecha-hito]')).toContainText(String(anioDistinto));
  });

  test('#badge-fecha-chat ya no existe en el DOM', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Mensaje',
      FECHA_HORA: `${anioActual}-09-24T10:00:00`,
      COD_MENSAJE_CLIENTE: 62,
    })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#badge-fecha-chat')).toHaveCount(0);
  });
});

// Change: ba-unificar-modal-adjuntar-archivo-tickets (ver openspec/changes/
// ba-unificar-modal-adjuntar-archivo-tickets). Cubre la capability
// detalle_ticket_interno/modal-adjuntar-archivo-sin-boton: mismo comportamiento que
// detalleTicket.spec.js -- el modal #modal-adjuntar-archivos pasa a modal-md, ya no tiene botón
// "Agregar" (#BTN_AGREGAR_ADJ), y el input #SUBIR_ADJUNTOS sube el archivo automáticamente al
// seleccionarlo.
test.describe('modal de adjuntar archivo sin botón Agregar (detalle_ticket_interno/modal-adjuntar-archivo-sin-boton)', () => {
  test('el modal se renderiza con la clase modal-md', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    const dialog = page.locator('#modal-adjuntar-archivos .modal-dialog');
    await expect(dialog).toHaveClass(/modal-md/);
    await expect(dialog).not.toHaveClass(/modal-lg/);
  });

  test('no se renderiza ningún botón Agregar', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await expect(page.locator('#BTN_AGREGAR_ADJ')).toHaveCount(0);
  });

  test('seleccionar un archivo en #SUBIR_ADJUNTOS lo sube automáticamente sin presionar ningún botón', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    await expect(page.locator('#modal-adjuntar-archivos')).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTOS', {
      name: 'adjunto-automatico.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });

    await expect(page.locator('#CONTROL_FORM_17042289 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(1);
  });
});

// Change: ba-chat-vivo-refresco-editar-eliminar-mensaje (tarea JKmate #7007). Cubre la extensión de
// detalle_ticket_interno/chat-en-vivo-mensajes: editar o eliminar un mensaje propio emite el mismo
// broadcast silencioso (chatTicketEnviarSilencioso sobre onMensajeTicketRecibido_<codReclamo>) que ya
// usa el envío de un mensaje nuevo, y cualquier otra pestaña con el mismo ticket abierto lo refleja
// ejecutando recargarMensajes() sin F5.
//
// Dos sesiones reales (sin mockear PROC_INS_MEN_TICKET_PORTAL/PROC_EDITAR_MENSAJE_TICKET/
// PROC_DEL_MEN_TICKET_PORTAL ni el hub SignalR) -- mismo criterio que pruebaAdjuntos.spec.js (spike
// chat-tiempo-real-signalr): el objetivo es validar el broadcast real entre dos pestañas, no solo el
// markup. Usa el ticket real NRO_TICKET (74783) ya usado por el resto de este archivo.
test.describe('chat en vivo: editar/eliminar mensaje refresca otra pestaña sin F5 (ba-chat-vivo-refresco-editar-eliminar-mensaje)', () => {
  let contextosAbiertos;

  // Default 30s se queda corto: cada test levanta DOS sesiones reales completas (login +
  // navegación a un ticket con bastante historial + 2.5s de espera a que ControlesChat.ReSend
  // registre el listener), secuencialmente.
  test.setTimeout(120000);

  test.beforeEach(() => {
    contextosAbiertos = [];
  });

  test.afterEach(async () => {
    for (const context of contextosAbiertos) {
      await context.close();
    }
  });

  // Ticket real abierto (no FINALIZADO/CANCELADO) provisto por el desarrollador puntualmente para
  // estos dos tests -- el composer de mensajes (#textarea-comentario/#BUTTON_ENVIAR) se deshabilita
  // en un ticket finalizado (como el NRO_TICKET=74783 que usa el resto de este archivo, solo lectura
  // ahí), y acá hace falta poder enviar/editar/eliminar un mensaje real.
  const NRO_TICKET_ABIERTO = 74834;

  async function abrirSesionEnTicket(browser, credencialesOverride) {
    const context = await browser.newContext();
    const page = await context.newPage();
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO, credencialesOverride });
    const config = loadConfig(INSTANCIA);
    const baseUrl = (config.credenciales.porFormulario[FORMULARIO] || {}).baseUrl || config.baseUrl;
    // 'domcontentloaded', no 'networkidle' -- mismo motivo que abrirDetalleTicket() más arriba en
    // este archivo (la conexión SignalR persistente nunca deja la red "idle"). gotoConReintento (no
    // page.goto liso) porque abrirFormulario() ya termina con una navegación a /abm/detalleTicketInterno
    // sin nroTicket, y esta segunda puede competir con un redirect propio todavía en curso (mismo
    // ERR_ABORTED documentado en helpers/login.js).
    await gotoConReintento(page, `${baseUrl}/abm/detalleTicketInterno?nroTicket=${NRO_TICKET_ABIERTO}`, { waitUntil: 'domcontentloaded' });
    // 30s, no 15s -- este ticket real tiene bastante historial (mensajes + adjuntos sin mockear),
    // tarda más en terminar de renderizar el composer que un ticket de prueba liviano.
    await page.locator('#textarea-comentario').waitFor({ state: 'visible', timeout: 30000 });
    // ControlesChat.ReSend recién registra el listener del canal onMensajeTicketRecibido_<ticket>
    // después del setTimeout(2000) de 170421176-FORM_ONLOAD.js -- sin esta espera, un broadcast
    // emitido demasiado pronto no tiene listener del lado receptor todavía.
    await page.waitForTimeout(2500);
    return { context, page };
  }

  async function abrirAmbasSesiones(browser) {
    const config = loadConfig(INSTANCIA);
    const adminA = await abrirSesionEnTicket(browser); // credencial default (BAUTISTAR)
    // config.credenciales.admin (USUARIOPRO) no sirve acá -- es un rol más acotado (sin "Panel
    // principal"/"Nuevo ticket" en el menú) y la navegación a un ticket ajeno termina redirigida a
    // /abm/agendaEventoTickets en vez de abrir detalleTicketInterno (confirmado reproduciéndolo).
    // YANINAN sí tiene acceso admin pleno (la usan 170421186-agendaEventoTickets y
    // 170771187-dashboardDetallexDesarrollador en playwright/local/CREAR.json).
    const adminB = await abrirSesionEnTicket(browser, config.credenciales.porFormulario['170421186-agendaEventoTickets']);
    contextosAbiertos.push(adminA.context, adminB.context);
    return { adminA, adminB };
  }

  // PROC_INS_MEN_TICKET_PORTAL devuelve el COD_MENSAJE_CLIENTE recién insertado en la misma
  // respuesta -- se lee de ahí en vez de inferirlo del DOM, más robusto que buscarlo por xpath.
  async function enviarMensajeYObtenerCod(page, texto) {
    const [response] = await Promise.all([
      page.waitForResponse((res) => res.request().method() === 'POST'
        && (res.request().postData() || '').includes('_nombreMetodo_=PROC_INS_MEN_TICKET_PORTAL')),
      (async () => {
        await page.locator('#textarea-comentario').fill(texto);
        await page.locator('#BUTTON_ENVIAR').click();
      })(),
    ]);
    const body = await response.json();
    return body.resultado.Table[0].COD_MENSAJE_CLIENTE;
  }

  test('Admin A edita un mensaje propio y Admin B lo ve reflejado sin F5', async ({ browser }) => {
    const { adminA, adminB } = await abrirAmbasSesiones(browser);
    const textoOriginal = `mensaje editable ${Date.now()}`;
    const textoEditado = `${textoOriginal} (editado)`;

    const codMensaje = await enviarMensajeYObtenerCod(adminA.page, textoOriginal);
    const idMensaje = `mensaje-${codMensaje}`;

    await expect(adminA.page.locator(`#${idMensaje}`)).toBeVisible({ timeout: 10000 });
    await expect(adminB.page.locator(`#${idMensaje}`)).toBeVisible({ timeout: 10000 });

    // force: true -- la burbuja-chat del propio mensaje intercepta el punto donde cae el ícono de
    // 3 puntos (controles-mensaje) por un solape de layout preexistente en construirMensaje() (no
    // relacionado a este change), confirmado reproduciéndolo: el toggle está visible/habilitado,
    // solo tapado. El click sigue disparando el listener delegado real de Bootstrap.
    await adminA.page.locator(`#${idMensaje} .dropdown-toggle`).click({ force: true });
    await adminA.page.locator(`[data-accion="editar"][data-cod-mensaje="${codMensaje}"]`).click();
    await expect(adminA.page.locator('#modal-controles-mensaje')).toBeVisible();

    await adminA.page.locator('#textarea-editar-mensaje').fill(textoEditado);
    await adminA.page.locator('#CONTROL_FORM_17042354').click();
    await expect(adminA.page.locator('#modal-controles-mensaje')).toBeHidden();

    // Admin B no recarga la página -- el refresco viene del broadcast silencioso emitido tras el
    // éxito de PROC_EDITAR_MENSAJE_TICKET.
    await expect(adminB.page.locator(`#${idMensaje} .contenedor-texto-mensaje`)).toContainText('(editado)', { timeout: 10000 });
  });

  test('Admin A elimina un mensaje propio y Admin B lo ve reflejado sin F5', async ({ browser }) => {
    const { adminA, adminB } = await abrirAmbasSesiones(browser);
    const texto = `mensaje a eliminar ${Date.now()}`;

    const codMensaje = await enviarMensajeYObtenerCod(adminA.page, texto);
    const idMensaje = `mensaje-${codMensaje}`;

    await expect(adminA.page.locator(`#${idMensaje}`)).toBeVisible({ timeout: 10000 });
    await expect(adminB.page.locator(`#${idMensaje}`)).toBeVisible({ timeout: 10000 });

    // force: true -- mismo solape de layout preexistente que en el test de editar (ver comentario
    // de ahí).
    await adminA.page.locator(`#${idMensaje} .dropdown-toggle`).click({ force: true });
    await adminA.page.locator(`[data-accion="eliminar"][data-cod-mensaje="${codMensaje}"]`).click();
    await expect(adminA.page.locator('#modal-controles-mensaje')).toBeVisible();

    await adminA.page.locator('#CONTROL_FORM_17042354').click();
    await expect(adminA.page.locator('#modal-controles-mensaje')).toBeHidden();

    // Admin B no recarga la página -- el refresco viene del broadcast silencioso emitido tras el
    // éxito de PROC_DEL_MEN_TICKET_PORTAL. "Eliminado" (no "Mensaje eliminado") es el texto real
    // que construirMensaje() renderiza para hito.ELIMINADO !== 0 (ver 170421176-FORM_SCRIPTS.js).
    await expect(adminB.page.locator(`#${idMensaje}`)).toContainText('Eliminado', { timeout: 10000 });
  });
});

// Change: ba-optimizar-limpieza-notificaciones-campana (tarea JKmate #7115). Cubre el flujo de
// auto-marcado de notificaciones propias del ticket (FORM_ONLOAD -> autoMarcarNotificacionesPropiasDelTicket()):
// antes hacía 1 llamada a PROC_LIST_NOTIF_MSJ_TICKET (sin filtrar por ticket server-side) + N
// llamadas secuenciales a PROC_MARCAR_VISTA_NOTIF_TICKET (una por notificación); ahora es 1 llamada
// a PROC_LIST_NOTIF_MSJ_TICKET con P_COD_RECLAMO = nroTicket (filtro server-side) + como máximo 1
// llamada en lote a PROC_MARCAR_GRUPO_NOTIF_TICKET (ver design.md, Decisiones D1/D2 revisada/D3).
// Réplica exacta de detalleTicket.spec.js (mismas funciones, misma guarda de concurrencia, mismo
// aviso por socket) pero sobre 170421176-detalleTicketInterno.
test.describe('auto-marcado de notificaciones del ticket (ba-optimizar-limpieza-notificaciones-campana)', () => {
  function filaNotif(cod, overrides) {
    return Object.assign({
      COD_NOTIF_MENSAJE_TICKET: cod,
      COD_RECLAMO: NRO_TICKET,
      TITULO_TICKET: 'Ticket de prueba',
      COD_MENSAJE_CLIENTE: cod,
      NOMBRE_REMITENTE: 'Cliente Prueba',
      COLOR_REMITENTE: null,
      TIPO_NOTIF: 1,
      DESCRIPCION_TIPO_NOTIF: 'Mensaje nuevo',
      ESTADO_NUEVO: null,
      FECHA_HORA: '2026-12-04T10:00:00',
      VISTA: 0,
      CANT_GRUPO: 1,
    }, overrides);
  }

  // abrirDetalleTicket() -> abrirFormulario() navega primero a /abm/detalleTicketInterno SIN
  // nroTicket (para resolver login/landing) y RECIÉN DESPUÉS a la URL real con ?nroTicket=... --
  // FORM_ONLOAD corre en las DOS navegaciones, así que autoMarcarNotificacionesPropiasDelTicket()
  // también se dispara dos veces: la primera con codReclamo vacío (P_COD_RECLAMO no llega a
  // mandarse -- WebserviceJKMT descarta claves null, ver memoria
  // project-webservicejkmt-descarta-claves-null), la segunda con el nroTicket real. El mock simula
  // el filtro real del SP (D1): solo devuelve `notifs` cuando P_COD_RECLAMO coincide con el ticket
  // bajo prueba -- la llamada de la navegación preliminar (sin ese parámetro) recibe tabla vacía y
  // no se cuenta, igual que haría el SP real contra un ticket que no es el que estamos probando.
  async function mockearFlujoAutoMarcado(page, { nroTicket, notifs, resultadoMarcado }) {
    const estado = { llamadasList: 0, llamadasMarcar: 0, parametrosMarcar: null };
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_LIST_NOTIF_MSJ_TICKET')) {
        const params = new URLSearchParams(postData);
        const esDelTicketBajoPrueba = params.get('P_COD_RECLAMO') === String(nroTicket);
        if (esDelTicketBajoPrueba) estado.llamadasList++;
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: esDelTicketBajoPrueba ? notifs : [] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_MARCAR_GRUPO_NOTIF_TICKET')) {
        estado.llamadasMarcar++;
        estado.parametrosMarcar = new URLSearchParams(postData);
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [resultadoMarcado] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.fallback();
    });
    return estado;
  }

  test('con notificaciones propias no vistas del ticket: 1 sola llamada a PROC_LIST_NOTIF_MSJ_TICKET filtrando por P_COD_RECLAMO, y 1 sola llamada en lote a PROC_MARCAR_GRUPO_NOTIF_TICKET', async ({ page }) => {
    await mockearHitos(page, []);
    const estado = await mockearFlujoAutoMarcado(page, {
      nroTicket: NRO_TICKET,
      notifs: [filaNotif(1001), filaNotif(1002), filaNotif(1003)],
      resultadoMarcado: { RESULTADO: 1, MENSAJE_ERROR: null },
    });

    await abrirDetalleTicket(page);

    await expect.poll(() => estado.llamadasMarcar).toBeGreaterThan(0);
    expect(estado.llamadasList).toBe(1);
    expect(estado.llamadasMarcar).toBe(1);
    // CSV ';'-separado con los 3 códigos, en una única llamada (no N llamadas de a uno).
    expect(estado.parametrosMarcar.get('P_COD_NOTIF_MENSAJE_TICKET')).toBe('1001;1002;1003');
  });

  test('sin notificaciones pendientes del ticket: no llama a PROC_MARCAR_GRUPO_NOTIF_TICKET', async ({ page }) => {
    await mockearHitos(page, []);
    const estado = await mockearFlujoAutoMarcado(page, {
      nroTicket: NRO_TICKET,
      notifs: [],
      resultadoMarcado: { RESULTADO: 1, MENSAJE_ERROR: null },
    });

    await abrirDetalleTicket(page);
    await expect(page.locator('#contenedor-mensajes')).toBeVisible();

    expect(estado.llamadasList).toBeGreaterThan(0);
    expect(estado.llamadasMarcar).toBe(0);
  });

  test('PROC_LIST_NOTIF_MSJ_TICKET se invoca con P_COD_RECLAMO = nroTicket actual (filtro server-side, ya no .filter() client-side)', async ({ page }) => {
    await mockearHitos(page, []);
    let parametrosList = null;
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_LIST_NOTIF_MSJ_TICKET')) {
        const params = new URLSearchParams(postData);
        // Solo guarda la llamada real (la de la navegación preliminar sin nroTicket no manda
        // P_COD_RECLAMO en absoluto -- ver comentario de mockearFlujoAutoMarcado más arriba).
        if (params.get('P_COD_RECLAMO') === String(NRO_TICKET)) parametrosList = params;
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.fallback();
    });

    await abrirDetalleTicket(page);
    await expect.poll(() => parametrosList).toBeTruthy();

    expect(parametrosList.get('P_COD_RECLAMO')).toBe(String(NRO_TICKET));
  });
});

// Change: ba-fix-edicion-mensaje-truncado-detalleticketinterno (tarea JKmate #6926). Cubre la
// capability detalle_ticket_interno/edicion-mensaje-texto-original: el textarea de edición
// (abrirModalControlesMsj, accion === "editar") debe precargarse desde
// window.datosMensajesChat[codMensaje].texto (texto original crudo) en vez del DOM renderizado
// (Markdown + truncado visual + botón "Ver más").
//
// Se mockea PROC_GET_HITOS_TICKET_PORTAL con COD_USUARIO = window._usuario.COD_USUARIO real de la
// sesión logueada (controlesMensaje de construirMensaje() solo se renderiza si esMensajePropio) --
// se obtiene con una primera navegación sin ese mensaje y se recarga la página ya con el route
// mockeado (page.route sigue activo tras un reload), en vez de depender de credenciales fijas cuyo
// COD_USUARIO podría cambiar. El mensaje "largo" repite líneas para superar el umbral de
// evaluarBotonesVerMas (20% de window.innerHeight, viewport default 1280x720 -> ~144px).
test.describe('edición de mensaje: el textarea carga el texto original, no el renderizado (ba-fix-edicion-mensaje-truncado-detalleticketinterno)', () => {
  const TEXTO_LARGO = Array.from({ length: 15 }, (_, i) => `Línea de prueba número ${i + 1} para forzar el truncado visual.`).join('\n');
  const TEXTO_CORTO = 'Mensaje corto sin truncado.';

  async function abrirTicketConMensajePropio(page, textoHito, codMensaje) {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);
    const codUsuario = await page.evaluate(() => window._usuario.COD_USUARIO);

    // FECHA_HORA tiene que ser reciente (construirMensaje deshabilita Editar/Eliminar si pasaron
    // más de 5 minutos desde FECHA_HORA, ver 170421176-FORM_SCRIPTS.js) -- una fecha fija quedaría
    // vencida apenas pase ese umbral desde que se escribió este test.
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: textoHito,
      COD_USUARIO: codUsuario,
      FECHA_HORA: new Date().toISOString(),
      COD_MENSAJE_CLIENTE: codMensaje,
    })]);
    await page.reload({ waitUntil: 'domcontentloaded' });
    await expect(page.locator(`#mensaje-${codMensaje}`)).toBeVisible();
  }

  async function abrirModalEdicion(page, codMensaje) {
    // force: true -- mismo solape de layout preexistente en construirMensaje() ya documentado en
    // el describe "chat en vivo" de este archivo (no relacionado a este change).
    await page.locator(`#mensaje-${codMensaje} .dropdown-toggle`).click({ force: true });
    await page.locator(`[data-accion="editar"][data-cod-mensaje="${codMensaje}"]`).click();
    await expect(page.locator('#modal-controles-mensaje')).toBeVisible();
  }

  test('editar un mensaje largo colapsado: el textarea carga el texto original, sin "Ver más" ni espacios de más', async ({ page }) => {
    const codMensaje = 500;
    await abrirTicketConMensajePropio(page, TEXTO_LARGO, codMensaje);

    const botonVerMas = page.locator(`#mensaje-${codMensaje} .btn-vermas`);
    await expect(botonVerMas).not.toHaveClass(/d-none/);
    await expect(botonVerMas).toHaveText('Ver más');

    await abrirModalEdicion(page, codMensaje);

    const valorTextarea = await page.locator('#textarea-editar-mensaje').inputValue();
    expect(valorTextarea).toBe(TEXTO_LARGO);
    expect(valorTextarea).not.toContain('Ver más');
  });

  test('editar un mensaje corto (sin truncado): el textarea sigue cargando el texto completo igual que antes del fix', async ({ page }) => {
    const codMensaje = 501;
    await abrirTicketConMensajePropio(page, TEXTO_CORTO, codMensaje);

    await expect(page.locator(`#mensaje-${codMensaje} .btn-vermas`)).toHaveClass(/d-none/);

    await abrirModalEdicion(page, codMensaje);

    await expect(page.locator('#textarea-editar-mensaje')).toHaveValue(TEXTO_CORTO);
  });

  test('editar un mensaje largo ya expandido ("Ver menos"): el textarea carga el mismo texto completo que en el caso colapsado', async ({ page }) => {
    const codMensaje = 502;
    await abrirTicketConMensajePropio(page, TEXTO_LARGO, codMensaje);

    const botonVerMas = page.locator(`#mensaje-${codMensaje} .btn-vermas`);
    await botonVerMas.click();
    await expect(botonVerMas).toHaveText('Ver menos');

    await abrirModalEdicion(page, codMensaje);

    const valorTextarea = await page.locator('#textarea-editar-mensaje').inputValue();
    expect(valorTextarea).toBe(TEXTO_LARGO);
    expect(valorTextarea).not.toContain('Ver más');
  });
});

// Change: ba-estado-en-gestion-respuesta-cliente (tarea JKmate #7132). Cubre la capability
// detalle_ticket/reactivacion-automatica-en-gestion, escenario "Mensaje de un operador no dispara
// la transición": PROC_INS_MEN_TICKET_PORTAL solo reactiva el estado a EN GESTIÓN cuando quien
// responde es un usuario cliente (COALESCE(V_DE_CREAR, 0) = 0) -- un comentario interno
// (BUTTON_ENVIAR_INTERNO, P_ES_INTERNO = 1) sobre un ticket en ESPERANDO INFORMACIÓN DEL CLIENTE
// no debe cambiar el badge de estado.
test.describe('ba-estado-en-gestion-respuesta-cliente: un mensaje de operador no dispara la transición de estado', () => {
  test('nota interna sobre un ticket en ESPERANDO INFORMACIÓN DEL CLIENTE: el badge de estado no cambia', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [{
      ESTADO: 'ESPERANDO INFORMACIÓN DEL CLIENTE',
      COD_ESTADO: 19,
      PRIORIDAD: 'ALTA',
      TIPO_SISTEMA: 'Facturación',
      COD_TIPO_TICKET: 9,
      TIPO_TICKET: 'OTRO / SIN DETERMINAR',
      COD_USUARIO_ASIGNADO: 555,
      ASIGNADO_A: 'Juan Perez',
    }]);
    // El SP real nunca reasigna COD_RESULTADO_RECLAMO para un mensaje de operador -- el mock
    // devuelve el mismo código de estado vigente (19), igual que haría PROC_INS_MEN_TICKET_PORTAL.
    await mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 71, COD_RESULTADO_RECLAMO: 19 }]);

    await abrirDetalleTicket(page);
    await expect(page.locator('#estado-ticket')).toHaveText('ESPERANDO INFORMACIÓN DEL CLIENTE');

    // El textarea de comentario interno vive dentro de una pestaña oculta por defecto -- hay que
    // activarla primero (mismo patrón que el test de "Mensaje interno sin cotización" más arriba).
    await page.locator('#TAB_panel-comentario-interno').click();
    await page.locator('#textarea-comentario-interno').fill('Reviso el caso, te aviso en un rato');
    await page.locator('#BUTTON_ENVIAR_INTERNO').click();

    await expect(page.locator('#textarea-comentario-interno')).toHaveValue('');
    // enviarMensajeInterno() no llama a recargarInfoTicket() -- el badge queda como estaba.
    await expect(page.locator('#estado-ticket')).toHaveText('ESPERANDO INFORMACIÓN DEL CLIENTE');
  });
});

// Change: ba-notif-asignacion-ticket-en-vivo (tarea JKmate #7152, ver openspec/changes/
// ba-notif-asignacion-ticket-en-vivo). Cubre la capability detalle_ticket_interno/
// notificacion-ticket-asignado-desarrollador: dos sesiones reales (sin mockear
// PROC_INS_MEN_TICKET_PORTAL ni el hub SignalR), mismo criterio que el describe "chat en vivo" de
// este archivo y agendaEventoTickets.spec.js (ba-notificacion-agendamiento-evento-usuario-distinto)
// -- el objetivo es validar el broadcast real vía ControlesChat.Send, no solo el markup. Usa el
// mismo ticket real abierto (74834) y las credenciales reales de BAUTISTAR (COD_USUARIO 34,
// credencial default) y YANINAN (COD_USUARIO 22, credenciales.porFormulario
// ['170421186-agendaEventoTickets']) ya confirmadas y usadas por esos dos archivos.
test.describe('aviso en vivo al asignar el ticket a un desarrollador (ba-notif-asignacion-ticket-en-vivo)', () => {
  let contextosAbiertos;

  // Mismo motivo que el describe "chat en vivo" de este archivo: cada test levanta sesión(es)
  // real(es) completas (login + navegación + espera a que ControlesChat.ReSend registre el
  // listener), y algunos tests hacen dos guardados secuenciales sobre la misma sesión.
  test.setTimeout(120000);

  test.beforeEach(() => {
    contextosAbiertos = [];
  });

  test.afterEach(async () => {
    for (const context of contextosAbiertos) {
      await context.close();
    }
  });

  const COD_USUARIO_BAUTISTAR = 34; // sesión A, credencial default
  const COD_USUARIO_YANINAN = 22; // sesión B, credenciales.porFormulario['170421186-agendaEventoTickets']
  const NRO_TICKET_ABIERTO = 74834; // mismo ticket real (abierto, no finalizado) que el describe "chat en vivo"

  async function abrirSesionEnTicket(browser, credencialesOverride, nroTicket) {
    const context = await browser.newContext();
    const page = await context.newPage();
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO, credencialesOverride });
    const config = loadConfig(INSTANCIA);
    const baseUrl = (config.credenciales.porFormulario[FORMULARIO] || {}).baseUrl || config.baseUrl;
    await gotoConReintento(page, `${baseUrl}/abm/detalleTicketInterno?nroTicket=${nroTicket}`, { waitUntil: 'domcontentloaded' });
    // #campana-notificaciones, no #textarea-comentario -- la sesión B de este describe mira
    // deliberadamente OTRO ticket (ver abrirAmbasSesiones), que puede estar FINALIZADO (composer
    // deshabilitado, pero sigue "visible").
    await page.locator('#campana-notificaciones').waitFor({ state: 'visible', timeout: 30000 });
    // ControlesChat.ReSend recién registra el listener onNotifMsjTicketRecibido_U<COD_USUARIO> 2000ms
    // después de conectar -- mismo motivo documentado en el describe "chat en vivo" de este archivo.
    await page.waitForTimeout(2500);
    return { context, page };
  }

  async function abrirAmbasSesiones(browser) {
    const config = loadConfig(INSTANCIA);
    const adminA = await abrirSesionEnTicket(browser, undefined, NRO_TICKET_ABIERTO); // BAUTISTAR, en el ticket que se reasigna
    // adminB mira OTRO ticket (NRO_TICKET = 74783, no el 74834 que se reasigna) a propósito:
    // ba-notificaciones-campana-portal-tickets engancha autoMarcarNotificacionesPropiasDelTicket()
    // al mismo socket onNotifMsjTicketRecibido_U<COD_USUARIO> que este change usa para el aviso en
    // vivo, y ese auto-marcado filtra por el COD_RECLAMO de la página actual -- si B estuviera en el
    // mismo ticket 74834, la notificación quedaría marcada como vista casi al instante y el
    // badge/dropdown nunca llegarían a mostrarla, aunque el aviso en vivo haya funcionado
    // (reproducido: falló así en la primera versión de este describe).
    const adminB = await abrirSesionEnTicket(browser, config.credenciales.porFormulario['170421186-agendaEventoTickets'], NRO_TICKET); // YANINAN
    contextosAbiertos.push(adminA.context, adminB.context);
    return { adminA, adminB };
  }

  async function asignarDesdeModalEdicion(page, codUsuarioDestino, nombreUsuarioDestino) {
    const llamadasIns = espiarLlamadaWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL');
    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-editar-informacion')).toBeVisible();
    // Espera a que PROC_GET_INFO_TICKET_PORTAL (disparado por el click) termine de precargar el
    // select antes de pisarlo -- mismo criterio que el resto de este archivo con cargas de modal.
    await expect(page.locator('#select-asignado')).not.toHaveValue('');
    await page.evaluate(([cod, nombre]) => {
      JKSelectInstances['select-asignado'].selectItem(cod, nombre);
    }, [codUsuarioDestino, nombreUsuarioDestino]);
    await page.locator('#textarea-comentario-edicion').fill(`Reasignación de prueba (aviso en vivo ${Date.now()})`);
    await page.locator('#btn-guardar-info').click();

    await expect.poll(() => llamadasIns.length, {
      message: 'esperando la llamada a PROC_INS_MEN_TICKET_PORTAL',
    }).toBeGreaterThan(0);
    await expect(page.locator('#modal-editar-informacion')).toBeHidden();
  }

  // select-usuario-destino-cotizacion es un <select> nativo (se lee con $(...).val(), no un
  // JKSelectInstances) -- a diferencia de select-asignado, .selectOption() de Playwright exige que
  // la opción ya exista en el DOM. En vez de depender de qué usuarios trae poblados el <select> real
  // contra la base de la instancia (frágil, puede cambiar), se inyecta la opción si todavía no está.
  async function forzarOpcionSiFalta(page, selector, value, label) {
    await page.evaluate(([sel, val, lbl]) => {
      const el = document.querySelector(sel);
      if (!el) return;
      const yaExiste = Array.from(el.options).some((o) => o.value === String(val));
      if (!yaExiste) {
        const opt = document.createElement('option');
        opt.value = String(val);
        opt.textContent = lbl;
        el.appendChild(opt);
      }
    }, [selector, value, label]);
  }

  async function asignarDesdeCotizacionInterna(page, codUsuarioDestino, nombreUsuarioDestino) {
    const llamadasIns = espiarLlamadaWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL');
    await page.locator('#btn-cotizacion-interna').click();
    await expect(page.locator('#modal-cotizacion-interna')).toBeVisible();

    await page.locator('#input-horas-cotizacion').fill('1');
    await forzarOpcionSiFalta(page, '#select-usuario-destino-cotizacion', codUsuarioDestino, nombreUsuarioDestino);
    await page.locator('#select-usuario-destino-cotizacion').selectOption(String(codUsuarioDestino));
    await page.locator('#textarea-descripcion-cotizacion').fill(`Cotización de prueba (aviso en vivo ${Date.now()})`);
    await page.locator('#btn-enviar-cotizacion-interna').click();

    await expect.poll(() => llamadasIns.length, {
      message: 'esperando la llamada a PROC_INS_MEN_TICKET_PORTAL',
    }).toBeGreaterThan(0);
    await expect(page.locator('#modal-cotizacion-interna')).toBeHidden();
  }

  test('asignación desde "Editar información" a un usuario distinto: la campana del destino se actualiza en vivo, sin F5', async ({ browser }) => {
    const { adminA, adminB } = await abrirAmbasSesiones(browser);

    // Baseline determinístico: A se autoasigna primero (no dispara aviso, ver el test de
    // autoasignación más abajo) para fijar un "valor previo" conocido en estadoActual.codUsuarioAsignado
    // -- sin este paso, el valor previo real del ticket en la base podría ya ser 22 (YANINAN) por una
    // corrida anterior, y la condición 3 de design.md (distinto del valor previo) no dispararía el aviso.
    await asignarDesdeModalEdicion(adminA.page, COD_USUARIO_BAUTISTAR, 'Bautista Rodriguez');

    const badgeB = adminB.page.locator('#badge-campana-notificaciones');
    const cantidadAntes = (await badgeB.isVisible().catch(() => false)) ? Number(await badgeB.textContent()) : 0;

    await asignarDesdeModalEdicion(adminA.page, COD_USUARIO_YANINAN, 'Yanina');

    // Sesión B no recarga la página -- el badge se actualiza solo por el broadcast real de
    // ControlesChat.Send hacia "U" + COD_USUARIO_YANINAN.
    await expect(badgeB).toBeVisible({ timeout: 10000 });
    await expect.poll(async () => Number(await badgeB.textContent()), { timeout: 10000 }).toBeGreaterThan(cantidadAntes);

    await adminB.page.locator('#campana-notificaciones').click();
    const listaB = adminB.page.locator('#lista-dropdown-campana-notificaciones');
    // Alcance de este change: solo valida que el aviso llegó en vivo con el ticket correcto, no el
    // formato exacto bold+link del texto (eso depende de notifParsearAsignacionAgendamientoCampana
    // en plantilla.js, que requiere "te asignó" CON tilde -- PROC_INS_MEN_TICKET_PORTAL hoy arma el
    // texto sin tilde ("te asigno"), bug preexistente de ba-notificaciones-asignacion-agendamiento-
    // ticket encontrado en la verificación manual de este change y ya cargado como tarea dev aparte,
    // fuera de este alcance).
    await expect(listaB).toContainText(`#${NRO_TICKET_ABIERTO}`);
  });

  test('envío de cotización interna a un usuario distinto: la campana del destino se actualiza en vivo, sin F5', async ({ browser }) => {
    const { adminA, adminB } = await abrirAmbasSesiones(browser);

    // Baseline determinístico, mismo motivo que el test de arriba: PROC_INS_MEN_TICKET_PORTAL
    // también compara contra V_COD_USUARIO_DESTINO_ANTERIOR en la rama de cotización interna (no
    // solo en la de edición de ticket, como asumía design.md) -- sin este paso, una corrida anterior
    // de este archivo que ya haya dejado el ticket asignado a YANINAN haría que esta reasignación al
    // mismo usuario no dispare ninguna notificación nueva server-side.
    await asignarDesdeModalEdicion(adminA.page, COD_USUARIO_BAUTISTAR, 'Bautista Rodriguez');

    const badgeB = adminB.page.locator('#badge-campana-notificaciones');
    const cantidadAntes = (await badgeB.isVisible().catch(() => false)) ? Number(await badgeB.textContent()) : 0;

    await asignarDesdeCotizacionInterna(adminA.page, COD_USUARIO_YANINAN, 'Yanina');

    await expect(badgeB).toBeVisible({ timeout: 10000 });
    await expect.poll(async () => Number(await badgeB.textContent()), { timeout: 10000 }).toBeGreaterThan(cantidadAntes);

    await adminB.page.locator('#campana-notificaciones').click();
    const listaB = adminB.page.locator('#lista-dropdown-campana-notificaciones');
    // Mismo criterio que el test de arriba -- no se valida el formato exacto bold+link.
    await expect(listaB).toContainText(`#${NRO_TICKET_ABIERTO}`);
  });

  test('autoasignación en ambos flujos (modal de edición y cotización interna) no dispara ningún aviso en vivo propio', async ({ browser }) => {
    const adminA = await abrirSesionEnTicket(browser, undefined, NRO_TICKET_ABIERTO); // BAUTISTAR, credencial default
    contextosAbiertos.push(adminA.context);

    const badgeA = adminA.page.locator('#badge-campana-notificaciones');
    const cantidadAntes = (await badgeA.isVisible().catch(() => false)) ? Number(await badgeA.textContent()) : 0;

    await asignarDesdeModalEdicion(adminA.page, COD_USUARIO_BAUTISTAR, 'Bautista Rodriguez');
    await asignarDesdeCotizacionInterna(adminA.page, COD_USUARIO_BAUTISTAR, 'Bautista Rodriguez');

    // Margen razonable para descartar que un broadcast tarde en llegar, sin encadenar una espera
    // larga e inútil si en realidad nunca llega (que es lo correcto acá).
    await adminA.page.waitForTimeout(3000);
    const cantidadDespues = (await badgeA.isVisible().catch(() => false)) ? Number(await badgeA.textContent()) : 0;
    expect(cantidadDespues).toBe(cantidadAntes);
  });
});
