const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-agenda-mis-tickets-interno (ver openspec/changes/ba-agenda-mis-tickets-interno).
// Cubre la capability misTicketsInterno/listado-agenda-tickets sobre
// 170421179-misTicketsInterno: las 4 opciones del select "Ordenar por" (2 renombradas + 2
// nuevas de agenda), el filtro "Fecha de agenda", y la columna AGENDA de la grilla.
//
// PROC_GET_TICKETS_ADMIN_PORTAL se mockea (page.route sobre **/webservice/wsmetodo, mismo
// patrón que dashboardTicketsInterno.spec.js) para controlar de forma determinística los datos
// de agenda de cada fila, y se captura su postData para verificar qué parámetros viajan
// (P_ORDEN_DESC/P_ORDEN_POR_AGENDA/P_FECHA_AGENDA), mismo patrón que misTareas.spec.js.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421179-misTicketsInterno';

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

// Captura cada llamada a PROC_GET_TICKETS_ADMIN_PORTAL sin alterar la respuesta real, exponiendo
// sus parámetros ya parseados (mismo patrón que capturarLlamadaWebservice en misTareas.spec.js).
function capturarLlamadasTickets(page) {
  const llamadas = [];
  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';
    if (request.method() === 'POST' && bodyIncluyeMetodo(postData, 'PROC_GET_TICKETS_ADMIN_PORTAL')) {
      llamadas.push(new URLSearchParams(postData));
    }
    await route.continue();
  });
  return llamadas;
}

function filaTicket(overrides) {
  return Object.assign({
    COD_RECLAMO: 9001,
    NRO_TICKET: 9001,
    ASUNTO: 'Ticket de prueba',
    COD_CLIENTE: 1,
    CLIENTE: 'Cliente Prueba',
    COD_USUARIO_RESPONSABLE: 1,
    RESPONSABLE: 'Responsable Prueba',
    TIPO_SISTEMA: 'GAS',
    PRIORIDAD: 'ALTA',
    // Change: ba-badges-multiseleccion-misticketsinterno -- debe ser uno de los 8 valores reales
    // de ESTADOS_RECLAMOS (ver badgeMap/ESTADOS_BADGE_DEFAULT en FORM_SCRIPTS.js), porque ahora el
    // cliente filtra `resultados` por `estadosFiltroActivos` antes de pintar la grilla. "EN
    // TRÁMITE" está en el set activo por defecto (no es "Cancelado" ni "Finalizados"), así que un
    // ticket con este default aparece en la grilla salvo que un test desactive ese badge a propósito.
    ESTADO: 'EN TRÁMITE',
    FECHA_ULTIMA_ACTUALIZACION: '2026-09-28T10:00:00',
    AGENDA_EVENTO: null,
    AGENDA_FECHA: null,
    AGENDA_COD_USUARIO: null,
  }, overrides);
}

async function abrirMisTicketsInterno(page) {
  // Change: ba-badges-multiseleccion-misticketsinterno -- el panel flotante de filtros
  // (CONTROL_FORM_17042357/BTN_FILTROS) se desarmó; los filtros secundarios quedan siempre
  // visibles en el layout fijo, sin necesidad de abrir nada.
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

test('el select "Ordenar por" muestra las 4 opciones en el orden correcto', async ({ page }) => {
  await abrirMisTicketsInterno(page);

  const opciones = await page.locator('#CONTROL_FORM_1704278 option').allTextContents();
  expect(opciones).toEqual([
    'Fecha creación más reciente',
    'Fecha creación más antigua',
    'Agenda más reciente',
    'Agenda más antigua',
  ]);
});

test('elegir cada opción del select dispara una recarga con los parámetros de orden esperados', async ({ page }) => {
  const llamadas = capturarLlamadasTickets(page);
  await abrirMisTicketsInterno(page);

  const casos = [
    { value: '1', ordenDesc: '1', ordenPorAgenda: '0' },
    { value: '2', ordenDesc: '0', ordenPorAgenda: '0' },
    { value: '3', ordenDesc: '1', ordenPorAgenda: '1' },
    { value: '4', ordenDesc: '0', ordenPorAgenda: '1' },
  ];

  for (const caso of casos) {
    const cantidadAntes = llamadas.length;
    await page.locator('#CONTROL_FORM_1704278').selectOption(caso.value);

    await expect.poll(() => llamadas.length, {
      message: `esperando la recarga disparada por la opción "${caso.value}"`,
    }).toBeGreaterThan(cantidadAntes);

    const ultima = llamadas[llamadas.length - 1];
    expect(ultima.get('P_ORDEN_DESC')).toBe(caso.ordenDesc);
    expect(ultima.get('P_ORDEN_POR_AGENDA')).toBe(caso.ordenPorAgenda);
  }
});

test('el filtro "Fecha de agenda" acota el listado enviando P_FECHA_AGENDA', async ({ page }) => {
  const llamadas = capturarLlamadasTickets(page);
  await abrirMisTicketsInterno(page);

  const cantidadAntes = llamadas.length;
  await page.locator('#filtro-fecha-agenda').fill('2026-09-29');
  await page.locator('#filtro-fecha-agenda').dispatchEvent('change');

  await expect.poll(() => llamadas.length, {
    message: 'esperando la recarga disparada por el filtro "Fecha de agenda"',
  }).toBeGreaterThan(cantidadAntes);

  expect(llamadas[llamadas.length - 1].get('P_FECHA_AGENDA')).toBe('2026-09-29');
});

// Change: ba-filtro-agendado-a-mis-tickets-interno (ver openspec/changes/ba-filtro-agendado-a-mis-tickets-interno).
// Cubre la capability misTicketsInterno/filtro-agendado-a-desarrollador: el filtro "Agendado a"
// (select_agendado_a) envía P_AGENDADO_A, el listado resultante refleja el filtrado del backend
// (mockeado acá para simular el EXISTS por CUALQUIER agenda del ticket, no solo la última), el
// contador de filtros activos, la persistencia en la URL y la limpieza vía "Limpiar filtros".
test('el filtro "Agendado a" selecciona un desarrollador, envía P_AGENDADO_A y el listado resultante refleja el filtrado (incluye ticket con agenda histórica de ese desarrollador)', async ({ page }) => {
  const COD_DESARROLLADOR = 555;
  const llamadas = [];

  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';
    if (!bodyIncluyeMetodo(postData, 'PROC_GET_TICKETS_ADMIN_PORTAL')) {
      await route.continue();
      return;
    }
    const params = new URLSearchParams(postData);
    llamadas.push(params);

    // Ticket 9202: su última agenda es de OTRO desarrollador (AGENDA_COD_USUARIO 777), pero
    // según el spec debe seguir apareciendo al filtrar por COD_DESARROLLADOR porque tiene una
    // agenda histórica de ese desarrollador (el EXISTS del procedure no se limita a la última).
    const agendadoA = params.get('P_AGENDADO_A');
    const tickets = agendadoA === String(COD_DESARROLLADOR)
      ? [filaTicket({ COD_RECLAMO: 9202, NRO_TICKET: 9202, AGENDA_COD_USUARIO: 777 })]
      : [
          filaTicket({ COD_RECLAMO: 9201, NRO_TICKET: 9201 }),
          filaTicket({ COD_RECLAMO: 9202, NRO_TICKET: 9202, AGENDA_COD_USUARIO: 777 }),
        ];

    await route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify({ resultado: { Table: tickets }, codError: 0, error: '', tipo: 'dataset' }),
    });
  });

  await abrirMisTicketsInterno(page);
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9201' })).toBeVisible();

  const cantidadAntes = llamadas.length;
  await page.evaluate((cod) => {
    JKSelectInstances['select_agendado_a'].selectItem(cod, 'Desarrollador de prueba');
  }, COD_DESARROLLADOR);

  await expect.poll(() => llamadas.length, {
    message: 'esperando la recarga disparada por el filtro "Agendado a"',
  }).toBeGreaterThan(cantidadAntes);
  expect(Number(llamadas[llamadas.length - 1].get('P_AGENDADO_A'))).toBe(COD_DESARROLLADOR);

  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9201' })).toHaveCount(0);
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9202' })).toBeVisible();

  // Change: ba-switch-activos-cerrados-mistickets -- el contador ahora cuenta directo (7 badges
  // por defecto) + 1 por "Agendado a", en vez de solo diferencias contra el default.
  await expect(page.locator('.contador-filtros')).toHaveText('8');
});

test('el filtro "Agendado a" persiste en la URL al recargar y "Limpiar filtros" lo resetea junto con el contador', async ({ page }) => {
  const COD_DESARROLLADOR = 555;
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);

  await abrirMisTicketsInterno(page);

  const urlConFiltro = new URL(page.url());
  urlConFiltro.searchParams.set('agendadoA', `${COD_DESARROLLADOR}|Desarrollador de prueba`);
  await page.goto(urlConFiltro.toString(), { waitUntil: 'networkidle' });

  await expect(page.locator('#select_agendado_a')).toHaveValue(String(COD_DESARROLLADOR));
  // Change: ba-switch-activos-cerrados-mistickets -- contador directo: 7 badges por defecto + 1
  // por "Agendado a" = 8 (antes: solo diferencias contra el default, sin contar el default en sí).
  await expect(page.locator('.contador-filtros')).toHaveText('8');

  await page.locator('#BTN_LIMPIAR').click();

  await expect(page.locator('#select_agendado_a')).toHaveValue('');
  await expect(page.locator('.contador-filtros')).toHaveText('7');
  expect(new URL(page.url()).searchParams.has('agendadoA')).toBe(false);
});

// Change: ba-fix-limpiar-filtros-selects-ajax (ver openspec/changes/ba-fix-limpiar-filtros-selects-ajax).
// Bug: BTN_LIMPIAR_CLICK usaba selectItem("") para vaciar los selects AJAX, lo que los dejaba
// vacíos pero con el input de búsqueda en readonly+disabled -- el usuario tenía que hacer click
// manual en la "x" del select para poder volver a escribir/buscar. clean() sí restaura el modo
// editable con foco de escritura, de forma equivalente a ese click manual en la "x".
test('"Limpiar filtros" deja el select AJAX "Responsable" vacío y editable de inmediato, sin click adicional en la "x"', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await page.evaluate(() => {
    JKSelectInstances['select-responsable'].selectItem(1, 'Responsable Prueba');
  });
  await expect(page.locator('#select-responsable')).toHaveValue('1');

  await page.locator('#BTN_LIMPIAR').click();

  await expect(page.locator('#select-responsable')).toHaveValue('');
  const inputBusqueda = page.locator('#select-responsable_JKSEARCH');
  await expect(inputBusqueda).toBeEnabled();
  await expect(inputBusqueda).not.toHaveAttribute('readonly', /.*/);
  await inputBusqueda.fill('cualquier texto de busqueda');
  await expect(inputBusqueda).toHaveValue('cualquier texto de busqueda');
});

test('un ticket con agenda muestra la columna AGENDA con datos, uno sin agenda muestra "SIN ASIGNAR" en azul', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9101,
      NRO_TICKET: 9101,
      AGENDA_EVENTO: 'Visita tecnica programada',
      AGENDA_FECHA: FECHA_FUTURA,
      AGENDA_COD_USUARIO: 555,
    }),
    filaTicket({
      COD_RECLAMO: 9102,
      NRO_TICKET: 9102,
      AGENDA_EVENTO: null,
      AGENDA_FECHA: null,
      AGENDA_COD_USUARIO: null,
    }),
  ]);

  await abrirMisTicketsInterno(page);

  const filaConAgenda = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9101' });
  await expect(filaConAgenda).toContainText('Visita tecnica programada');

  // Change: ba-columna-presupuesto-mistickets-interno -- acotado a la columna AGENDA por índice
  // (en vez de un locator genérico "span.text-primary con SIN ASIGNAR"): la columna PRESUPUESTO
  // nueva también muestra "SIN ASIGNAR" en azul cuando el ticket no tiene ningún presupuesto
  // asociado, y esta fila no define ningún TIENE_PRESUPUESTO_*, así que ambas celdas matchean.
  const filaSinAgenda = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9102' });
  const indiceAgenda = await indiceColumnaGrilla(page, 'ULTIMA AGENDA');
  const sinAsignarAgenda = filaSinAgenda.locator(`td:nth-child(${indiceAgenda}) span.text-primary`, { hasText: 'SIN ASIGNAR' });
  await expect(sinAsignarAgenda).toBeVisible();
});

// Change: ba-agenda-color-vencimiento-dot-usuario (ver openspec/changes/
// ba-agenda-color-vencimiento-dot-usuario). Cubre misTicketsInterno/listado-agenda-tickets
// (color de texto por vencimiento + dot de pertenencia) y misTicketsInterno/vista-reducida-grilla
// (mismo dot visible sin el ícono). BAUTISTAR (usuario con el que loguea este spec, ver
// credenciales.default en playwright/local/CREAR.json) tiene COD_USUARIO 34 (confirmado contra
// DESARROLLO en agendaEventoTickets.spec.js), así que se usa ese código para las agendas "propias".
const COD_USUARIO_LOGUEADO = 34;
const COD_USUARIO_OTRO = 777;
const FECHA_FUTURA = new Date(Date.now() + 1000 * 60 * 60 * 24 * 30).toISOString();
const FECHA_PASADA = new Date(Date.now() - 1000 * 60 * 60 * 24 * 30).toISOString();

// Más tarde el mismo día de hoy -- esFechaHoy(...) la considera "hoy" y esFechaVencida(...) la
// considera "a fecha" (todavía no vencida), igual que el caso manual que pide verificar la task 1.1.
function fechaMasTardeHoy() {
  const d = new Date();
  d.setHours(23, 59, 59, 0);
  return d.toISOString();
}

// Hoy pero a una hora que ya pasó (00:01) -- caso del ticket real #74817 reportado por el
// desarrollador: vencía hoy pero la columna lo mostraba en rojo porque la implementación inicial
// comparaba datetime completo en vez de día calendario. esFechaVencida(...) SHALL seguir
// considerándola "a fecha" (verde) mientras el día no haya pasado, sin importar la hora.
function fechaMasTempranoHoy() {
  const d = new Date();
  d.setHours(0, 1, 0, 0);
  return d.toISOString();
}

test('el texto de la agenda se colorea en verde si está a fecha y en rojo si está vencida', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9111,
      NRO_TICKET: 9111,
      AGENDA_EVENTO: 'Agenda a fecha',
      AGENDA_FECHA: FECHA_FUTURA,
      AGENDA_COD_USUARIO: COD_USUARIO_OTRO,
    }),
    filaTicket({
      COD_RECLAMO: 9112,
      NRO_TICKET: 9112,
      AGENDA_EVENTO: 'Agenda vencida',
      AGENDA_FECHA: FECHA_PASADA,
      AGENDA_COD_USUARIO: COD_USUARIO_OTRO,
    }),
    filaTicket({
      COD_RECLAMO: 9113,
      NRO_TICKET: 9113,
      AGENDA_EVENTO: 'Agenda de hoy con hora pasada',
      AGENDA_FECHA: fechaMasTempranoHoy(),
      AGENDA_COD_USUARIO: COD_USUARIO_OTRO,
    }),
  ]);

  await abrirMisTicketsInterno(page);

  const filaAFecha = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9111' });
  await expect(filaAFecha.locator('span.text-success', { hasText: 'Agenda a fecha' })).toBeVisible();

  const filaVencida = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9112' });
  await expect(filaVencida.locator('span.text-danger', { hasText: 'Agenda vencida' })).toBeVisible();

  const filaHoyHoraPasada = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9113' });
  await expect(filaHoyHoraPasada.locator('span.text-success', { hasText: 'Agenda de hoy con hora pasada' })).toBeVisible();
});

test('el dot sobre el ícono de agenda: azul si la agenda es propia, morado si además vence hoy, ausente si es ajena (modo normal)', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9121,
      NRO_TICKET: 9121,
      AGENDA_EVENTO: 'Agenda propia',
      AGENDA_FECHA: FECHA_FUTURA,
      AGENDA_COD_USUARIO: COD_USUARIO_LOGUEADO,
    }),
    filaTicket({
      COD_RECLAMO: 9122,
      NRO_TICKET: 9122,
      AGENDA_EVENTO: 'Agenda propia de hoy',
      AGENDA_FECHA: fechaMasTardeHoy(),
      AGENDA_COD_USUARIO: COD_USUARIO_LOGUEADO,
    }),
    filaTicket({
      COD_RECLAMO: 9123,
      NRO_TICKET: 9123,
      AGENDA_EVENTO: 'Agenda ajena',
      AGENDA_FECHA: FECHA_FUTURA,
      AGENDA_COD_USUARIO: COD_USUARIO_OTRO,
    }),
  ]);

  await abrirMisTicketsInterno(page);

  // El tooltip vive en el contenedor "d-flex align-items-center gap-2" (ícono+dot+texto), no en el
  // propio <span> del dot (8x8px, objetivo de hover poco confiable superpuesto al ícono).
  const filaPropia = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9121' });
  await expect(filaPropia.locator('.dot-agenda-usuario')).toHaveAttribute('style', /#5B8FD9/);
  await expect(filaPropia.locator('[data-bs-toggle="tooltip"]')).toHaveAttribute('title', 'Agenda del usuario actual');

  const filaPropiaHoy = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9122' });
  await expect(filaPropiaHoy.locator('.dot-agenda-usuario')).toHaveAttribute('style', /#9B7FD9/);
  await expect(filaPropiaHoy.locator('[data-bs-toggle="tooltip"]')).toHaveAttribute('title', 'Agenda del usuario actual, vence hoy');

  const filaAjena = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9123' });
  await expect(filaAjena.locator('.dot-agenda-usuario')).toHaveCount(0);
  await expect(filaAjena.locator('[data-bs-toggle="tooltip"]')).toHaveCount(0);
});

test('el dot de pertenencia al usuario actual sigue visible en modo reducido, aunque el ícono de agenda esté oculto', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9131,
      NRO_TICKET: 9131,
      AGENDA_EVENTO: 'Agenda propia',
      AGENDA_FECHA: FECHA_FUTURA,
      AGENDA_COD_USUARIO: COD_USUARIO_LOGUEADO,
    }),
    filaTicket({
      COD_RECLAMO: 9132,
      NRO_TICKET: 9132,
      AGENDA_EVENTO: 'Agenda propia de hoy',
      AGENDA_FECHA: fechaMasTardeHoy(),
      AGENDA_COD_USUARIO: COD_USUARIO_LOGUEADO,
    }),
    filaTicket({
      COD_RECLAMO: 9133,
      NRO_TICKET: 9133,
      AGENDA_EVENTO: 'Agenda ajena',
      AGENDA_FECHA: FECHA_FUTURA,
      AGENDA_COD_USUARIO: COD_USUARIO_OTRO,
    }),
  ]);

  await abrirMisTicketsInterno(page);
  await page.locator('#chk_modo_reducido').check();

  const filaPropia = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '9131' });
  await expect(filaPropia.locator('.icon-calendar')).toHaveCount(0);
  const dotPropia = filaPropia.locator('.dot-agenda-usuario');
  await expect(dotPropia).toHaveAttribute('style', /#5B8FD9/);
  await expect(dotPropia).toHaveAttribute('title', 'Agenda del usuario actual');

  const filaPropiaHoy = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '9132' });
  await expect(filaPropiaHoy.locator('.dot-agenda-usuario')).toHaveAttribute('style', /#9B7FD9/);

  // Sin dot, pero el layout reserva el mismo espacio (8x8px) para que el texto arranque alineado
  // con el de las filas que sí tienen dot.
  const filaAjena = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '9133' });
  await expect(filaAjena.locator('.dot-agenda-usuario')).toHaveCount(0);
  const espacioReservado = filaAjena.locator('div.d-flex.align-items-center.gap-1 > span:first-child');
  await expect(espacioReservado).toHaveAttribute('style', /width:8px/);
});

// Change: ba-badges-multiseleccion-misticketsinterno. Badges de estado como selección múltiple
// acumulativa (unión de estados activos) y filtros secundarios siempre visibles, sin panel
// flotante ni BTN_FILTROS (ver specs misTicketsInterno/badges-estado-multiseleccion y
// misTicketsInterno/filtros-siempre-visibles).
const BADGES_DEFAULT_ACTIVOS = [
  'badge-tramite', 'badge-iniciados', 'badge-iniciados-tramite',
  'badge-pendientes', 'badge-agendados', 'badge-presupuesto-aprobados',
];
const BADGES_DEFAULT_INACTIVOS = ['badge-cancelados', 'badge-finalizados'];

test('carga inicial: quedan activos los 6 badges por defecto, salvo "Cancelado" y "Finalizados"', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  for (const id of BADGES_DEFAULT_ACTIVOS) {
    await expect(page.locator(`#${id}`)).toHaveClass(/badge-activo/);
  }
  for (const id of BADGES_DEFAULT_INACTIVOS) {
    await expect(page.locator(`#${id}`)).not.toHaveClass(/badge-activo/);
  }
});

test('no se renderiza "badge-todos" ni "BTN_FILTROS"', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await expect(page.locator('#badge-todos')).toHaveCount(0);
  await expect(page.locator('#BTN_FILTROS')).toHaveCount(0);
});

test('marcar un badge inactivo lo activa sin desmarcar los que ya estaban activos', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await page.locator('#badge-cancelados').click();

  await expect(page.locator('#badge-cancelados')).toHaveClass(/badge-activo/);
  // Los que ya estaban activos por defecto siguen activos -- selección múltiple acumulativa, no
  // toggle excluyente.
  await expect(page.locator('#badge-tramite')).toHaveClass(/badge-activo/);
  await expect(page.locator('#badge-agendados')).toHaveClass(/badge-activo/);
});

test('desmarcar un badge activo lo desactiva sin afectar a los demás', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await page.locator('#badge-pendientes').click();

  await expect(page.locator('#badge-pendientes')).not.toHaveClass(/badge-activo/);
  await expect(page.locator('#badge-tramite')).toHaveClass(/badge-activo/);
  await expect(page.locator('#badge-agendados')).toHaveClass(/badge-activo/);
});

test('el listado filtra por la unión de los badges de estado activos', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({ COD_RECLAMO: 9301, NRO_TICKET: 9301, ESTADO: 'EN TRÁMITE' }),
    filaTicket({ COD_RECLAMO: 9302, NRO_TICKET: 9302, ESTADO: 'AGENDADO' }),
    filaTicket({ COD_RECLAMO: 9303, NRO_TICKET: 9303, ESTADO: 'PENDIENTE' }),
  ]);
  await abrirMisTicketsInterno(page);

  // Los 3 están en el set por defecto -- confirmamos que arrancan los 3 visibles antes de acotar.
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9301' })).toBeVisible();
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9302' })).toBeVisible();
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9303' })).toBeVisible();

  // Deja activos únicamente "En trámite" y "Agendados" (unión de 2 estados).
  await page.locator('#badge-iniciados').click();
  await page.locator('#badge-iniciados-tramite').click();
  await page.locator('#badge-pendientes').click();
  await page.locator('#badge-presupuesto-aprobados').click();

  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9301' })).toBeVisible();
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9302' })).toBeVisible();
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9303' })).toHaveCount(0);
});

test('con cero badges de estado activos, la grilla queda vacía sin error en consola', async ({ page }) => {
  const llamadas = [];
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_TICKETS_ADMIN_PORTAL')) {
      llamadas.push(postData);
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [filaTicket()] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });

  await abrirMisTicketsInterno(page);
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9001' })).toBeVisible();

  // Se mide a partir de acá (no desde la carga inicial) porque la página ya emite ruido de
  // consola ajeno a este feature (ej. integraciones externas no disponibles en el entorno de
  // test) -- lo que importa es que DESACTIVAR los badges no agregue errores nuevos.
  const erroresNuevos = [];
  page.on('console', (msg) => { if (msg.type() === 'error') erroresNuevos.push(msg.text()); });
  page.on('pageerror', (err) => erroresNuevos.push(err.message));

  // Un click por badge, esperando la recarga de cada uno antes del siguiente (en vez de disparar
  // los 6 clicks en ráfaga) para que el estado final no dependa de en qué orden resuelven las
  // respuestas mockeadas bajo carga.
  for (const id of BADGES_DEFAULT_ACTIVOS) {
    const cantidadAntes = llamadas.length;
    await page.locator(`#${id}`).click();
    await expect.poll(() => llamadas.length).toBeGreaterThan(cantidadAntes);
  }

  await expect(page.locator('#GRID_MISTICKETS tbody tr')).toHaveCount(0);
  expect(erroresNuevos).toEqual([]);
});

// Change: ba-switch-activos-cerrados-mistickets -- el contador ahora suma cada badge de ESTADO
// activo (más "Presupuesto pendiente", activo por defecto) sin importar si coincide con el
// default, en vez de solo las diferencias contra él (con el switch Todos/Ninguno y el botón
// Cancelado/Finalizado, contar solo diferencias quedaba confuso: por defecto mostraba 0 aunque 6
// badges + presupuesto pendiente estuvieran marcados).
test('el contador de "Limpiar filtros" suma cada badge de estado activo (incluido "Presupuesto pendiente") y los filtros secundarios', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  // Por defecto: 6 badges de estado + "Presupuesto pendiente" = 7.
  await expect(page.locator('.contador-filtros')).toHaveText('7');

  // Desmarcar "Pendientes" resta 1 (queda en 6) + 1 filtro secundario (Responsable) = 7.
  await page.locator('#badge-pendientes').click();
  await page.evaluate(() => {
    JKSelectInstances['select-responsable'].selectItem(1, 'Responsable Prueba');
  });

  await expect(page.locator('.contador-filtros')).toHaveText('7');

  await page.locator('#BTN_LIMPIAR').click();

  await expect(page.locator('.contador-filtros')).toHaveText('7');
  for (const id of BADGES_DEFAULT_ACTIVOS) {
    await expect(page.locator(`#${id}`)).toHaveClass(/badge-activo/);
  }
  for (const id of BADGES_DEFAULT_INACTIVOS) {
    await expect(page.locator(`#${id}`)).not.toHaveClass(/badge-activo/);
  }
});

test('el contador de "Limpiar filtros" se oculta solo cuando no queda ningún filtro activo (switch en "ninguno" y sin filtros secundarios)', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await page.locator(SWITCH_TODO_NINGUNO).click();
  await expect(page.locator(SWITCH_TODO_NINGUNO)).toHaveClass(/activo/);
  await page.locator(SWITCH_TODO_NINGUNO).click();

  await expect(page.locator('.contador-filtros')).toBeHidden();
});

// Change: ba-mis-tickets-interno-vista-reducida (ver openspec/changes/ba-mis-tickets-interno-vista-reducida).
// Cubre la capability misTicketsInterno/vista-reducida-grilla: el checkbox chk_modo_reducido
// alterna el formato de GRID_MISTICKETS (NRO sin prefijo #T-, truncado+tooltip en
// ASUNTO/CLIENTE/RESPONSABLE/AGENDA, icono oculto en AGENDA, ACTUALIZADO sin prefijo "hace",
// "SIN ASIGNAR" -> "-"), sin pegarle de nuevo al webservice y sin acoplarse al mecanismo de
// filtros (BTN_LIMPIAR). tiempoTranscurrido(...) es un global de plataforma no definido en los
// archivos ya tomados de este formulario (ver design.md) y NO es stubeable vía
// page.addInitScript(() => { window.tiempoTranscurrido = ... }): la plataforma lo declara con
// const/let a nivel global en un script propio, lo que crea un binding léxico que "gana" por sobre
// la propiedad de window para cualquier referencia sin calificar dentro de FORM_SCRIPTS.js -- el
// stub nunca se usa. Por eso estos tests no fijan el valor exacto que devuelve, sino que comparan
// el texto de la celda ACTUALIZADO antes/después de togglear el checkbox, verificando solo que se
// le quita el prefijo "hace "/"Hace " (case-insensitive, como hace la regex /^hace\s+/i del
// código real) sin asumir qué dice el resto del string.
async function indiceColumnaGrilla(page, titulo) {
  const encabezados = await page.locator('#GRID_MISTICKETS thead th').allTextContents();
  return encabezados.findIndex((t) => t.trim() === titulo) + 1;
}

test('con chk_modo_reducido destildado (default) la grilla mantiene el formato normal: NRO con prefijo #T-, AGENDA con icono, ACTUALIZADO con prefijo "hace"', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9401,
      NRO_TICKET: 9401,
      AGENDA_EVENTO: 'Visita tecnica',
      AGENDA_FECHA: '2026-10-05T15:30:00',
      AGENDA_COD_USUARIO: 1,
    }),
  ]);
  await abrirMisTicketsInterno(page);

  await expect(page.locator('#chk_modo_reducido')).not.toBeChecked();

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '9401' });
  await expect(fila).toContainText('#T-9401');
  await expect(fila.locator('.icon-calendar')).toHaveCount(1);

  const indiceActualizado = await indiceColumnaGrilla(page, 'ACTUALIZADO');
  await expect(fila.locator(`td:nth-child(${indiceActualizado})`)).toHaveText(/^hace\s+/i);

  await expect(fila.locator('span.vista-reducida-truncado')).toHaveCount(0);
});

test('tildar chk_modo_reducido compacta NRO, trunca ASUNTO/CLIENTE/RESPONSABLE/AGENDA con tooltip, oculta el icono de AGENDA, quita el prefijo "hace" de ACTUALIZADO y muestra "-" para RESPONSABLE/TIPO/PRIORIDAD sin asignar', async ({ page }) => {
  const asuntoLargo = 'Texto de asunto muy largo que en modo reducido deberia truncarse con elipsis y mostrar tooltip con el texto completo';
  const clienteLargo = 'Cliente de prueba con un nombre bastante largo';

  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9402,
      NRO_TICKET: 9402,
      ASUNTO: asuntoLargo,
      CLIENTE: clienteLargo,
      COD_USUARIO_RESPONSABLE: null,
      RESPONSABLE: null,
      TIPO_SISTEMA: null,
      PRIORIDAD: null,
      AGENDA_EVENTO: 'Visita tecnica programada',
      AGENDA_FECHA: '2026-10-05T15:30:00',
      AGENDA_COD_USUARIO: 1,
    }),
  ]);
  await abrirMisTicketsInterno(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '9402' });
  const indiceActualizado = await indiceColumnaGrilla(page, 'ACTUALIZADO');
  const celdaActualizado = fila.locator(`td:nth-child(${indiceActualizado})`);

  const textoActualizadoNormal = (await celdaActualizado.textContent()).trim();
  expect(textoActualizadoNormal).toMatch(/^hace\s+/i);

  await page.locator('#chk_modo_reducido').check();

  // NRO sin prefijo #T-
  await expect(fila).toContainText('9402');
  await expect(fila).not.toContainText('#T-9402');

  // AGENDA sin icono
  await expect(fila.locator('.icon-calendar')).toHaveCount(0);

  // ACTUALIZADO sin prefijo "hace"/"Hace" -- mismo texto de antes, menos ese prefijo
  await expect(celdaActualizado).toHaveText(textoActualizadoNormal.replace(/^hace\s+/i, ''));

  // RESPONSABLE/TIPO/PRIORIDAD sin asignar -> "-" (ya no "SIN ASIGNAR")
  await expect(fila).not.toContainText('SIN ASIGNAR');
  await expect(fila.locator(`span.vista-reducida-truncado[title="-"]`)).toHaveCount(1); // RESPONSABLE

  const indiceTipo = await indiceColumnaGrilla(page, 'TIPO');
  const indicePrioridad = await indiceColumnaGrilla(page, 'PRIORIDAD');
  await expect(fila.locator(`td:nth-child(${indiceTipo})`)).toHaveText('-');
  await expect(fila.locator(`td:nth-child(${indicePrioridad})`)).toHaveText('-');

  // Truncado + tooltip (Bootstrap data-bs-toggle="tooltip" + title) en ASUNTO y CLIENTE
  await expect(fila.locator(`span.vista-reducida-truncado[title="${asuntoLargo}"]`)).toHaveCount(1);
  await expect(fila.locator(`span.vista-reducida-truncado[title="${clienteLargo}"]`)).toHaveCount(1);

  // AGENDA mantiene las 2 líneas (evento + fecha), cada una truncada por separado, con un único
  // tooltip combinado en el <div> que las envuelve.
  await expect(fila.locator('span.vista-reducida-truncado-agenda', { hasText: 'Visita tecnica programada' })).toHaveCount(1);
  await expect(fila.locator('div[data-bs-toggle="tooltip"][title*="Visita tecnica programada"]')).toHaveCount(1);
});

test('"Limpiar filtros" no destilda chk_modo_reducido ni lo cuenta en el contador de filtros activos', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  // Change: ba-switch-activos-cerrados-mistickets -- el contador ya no se oculta en el estado por
  // defecto (cuenta 7: 6 badges de estado + "Presupuesto pendiente"); lo que este test cubre es que
  // chk_modo_reducido específicamente NO suma al contador ni se destilda con "Limpiar filtros".
  await page.locator('#chk_modo_reducido').check();
  await expect(page.locator('.contador-filtros')).toHaveText('7');

  await page.locator('#BTN_LIMPIAR').click();

  await expect(page.locator('#chk_modo_reducido')).toBeChecked();
  await expect(page.locator('.contador-filtros')).toHaveText('7');
});

// Change: ba-centralizar-colores-badges-stat-cards (ver openspec/changes/
// ba-centralizar-colores-badges-stat-cards). Cubre la capability
// shared/centralizacion-estilos-badges-stat-cards sobre 170421179-misTicketsInterno: el badge de
// ESTADO de cada fila de GRID_MISTICKETS se arma en armarFilasGrilla() con
// `getEstiloEstado(el.ESTADO)` (mecanismo centralizado de la Plantilla "Portal de Tickets"), sin
// mapa de color propio -- no se migró código porque ya usaba el helper centralizado antes de este
// change (ver tasks.md, 4.6).
test('el badge de ESTADO de una fila de la grilla resuelve a una clase de color del esquema centralizado', async ({ page }) => {
  // ESTADO default de filaTicket() ('EN TRÁMITE') está en ESTADOS_BADGE_DEFAULT (el set de
  // filtros activo por defecto, ver más arriba), así que la fila se pinta sin necesidad de tocar
  // ningún badge de filtro.
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9001' });
  await expect(fila.locator('.badgeEstado')).toHaveClass(/badge-(azul|verde|rojo|amarillo|morado|ambar|critica)/);
});

// Change: ba-badges-estado-tickets (ver openspec/changes/ba-badges-estado-tickets). Cubre la
// capability shared/centralizacion-estilos-badges-stat-cards: cada uno de los 9 valores vigentes de
// ESTADOS_RECLAMOS (relevados vía query_database en la tarea 1.2 del change) resuelve, en
// getEstiloEstado (plantilla.js, compartida por toda la plataforma), a una clase badge-* real, nunca
// al fallback `_default` (clase genérica "badge" sin familia de color). No hay un caso "legacy" que
// cubrir acá: el ticket (RECLAMOS) nunca guarda el ESTADO como texto suelto -- siempre lo resuelve
// vía COD_RESULTADO_RECLAMO -> COD_ESTADO_RECLAMO -> ESTADO contra el catálogo vigente (sin columna
// ACTIVO/soft-delete en ESTADOS_RECLAMOS), así que no puede existir un ticket con un ESTADO fuera
// del catálogo actual.
//
// Se evalúa getEstiloEstado(...) directamente en el contexto de la página (en vez de armar tickets
// mockeados y buscar un badge en la grilla) porque la UI de la grilla de misTicketsInterno ya no
// pinta un badge de color por fila para el ESTADO (fusionó esa columna con RESULTADO/"próxima
// acción" en otro change, ajeno a este): el locator `.badgeEstado` que usaban los tests viejos de
// este archivo (ver el test "el badge de ESTADO..." más arriba) ya no matchea nada en la grilla
// real. Lo que de verdad importa para este fix -- que el mapeo de la Plantilla cubra los 9 valores
// -- se verifica igual de bien (y de forma más directa) contra la función en sí.
test('cada valor vigente de ESTADOS_RECLAMOS resuelve a una clase badge-* real en getEstiloEstado, no al fallback _default', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  const ESTADOS_VIGENTES = [
    'EN TRÁMITE', 'FINALIZADO', 'NUEVO', 'INICIADO Y EN TRÁMITE', 'PRESUPUESTO APROBADO',
    'AGENDADO', 'RESUELTO', 'CANCELADO', 'ESPERANDO SU RESPUESTA',
  ];

  const badges = await page.evaluate((estados) => estados.map((e) => getEstiloEstado(e).badge), ESTADOS_VIGENTES);

  for (let i = 0; i < ESTADOS_VIGENTES.length; i++) {
    expect(badges[i], `ESTADO "${ESTADOS_VIGENTES[i]}" debe tener una clase badge-* propia`).toMatch(
      /^badge-(azul|verde|rojo|amarillo|morado|ambar|critica)$/
    );
  }
});

// Change: ba-tickets-loading-component-performance (ver openspec/changes/
// ba-tickets-loading-component-performance). Cubre misTicketsInterno/overlay-carga-componentes: la
// grilla (cargarTickets(), con el guard idLlamadaGlobal/miLlamada ya existente), el panel de stat
// cards y el banner de actividad reciente muestran su propio overlay mientras su llamada está en
// curso, de forma independiente entre los 3.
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
    // fallback() (no continue()): con varios mockearWebserviceConDelay apilados en el mismo test
    // (ver "se ocultan de forma independiente"), continue() manda la request directo a la red real
    // salteando los handlers registrados ANTES -- fallback() sí los encadena correctamente.
    await route.fallback();
  });
}

test('el overlay de la grilla aparece mientras PROC_GET_TICKETS_ADMIN_PORTAL está en curso y se oculta al renderizar', async ({ page }) => {
  // Delay subido de 500 a 2000ms (ver nota de flakiness más abajo, misma causa): margen insuficiente
  // contra la latencia variable del servidor real (telemedicina.jakemate.net) hacía que a veces el
  // overlay ya se hubiera ocultado antes de que el assert empezara a pollear.
  await mockearWebserviceConDelay(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()], 2000);
  const apertura = abrirMisTicketsInterno(page);

  const overlay = page.locator('#_GRID_GRID_MISTICKETS .spinner-carga-overlay');
  // Timeout ampliado: abrirMisTicketsInterno() incluye todo el flujo de login antes de llegar a
  // esta página, que puede tardar más que el timeout default de expect() (5s).
  await expect(overlay).toBeVisible({ timeout: 20000 });
  await expect(overlay).toHaveCount(0);

  await apertura;
});

test('el overlay de la grilla reaparece y se oculta de nuevo al cambiar un filtro', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await mockearWebserviceConDelay(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()], 2000);
  await page.evaluate(() => {
    JKSelectInstances['select-responsable'].selectItem(1, 'Responsable Prueba');
  });

  const overlay = page.locator('#_GRID_GRID_MISTICKETS .spinner-carga-overlay');
  await expect(overlay).toBeVisible();
  await expect(overlay).toHaveCount(0);
});

test('el overlay del panel de stat cards aparece mientras PROC_GET_DASH_TICKETS_ADMIN está en curso y se oculta al resolver', async ({ page }) => {
  await mockearWebserviceConDelay(page, 'PROC_GET_DASH_TICKETS_ADMIN', [{}], 2000);
  const apertura = abrirMisTicketsInterno(page);

  const overlay = page.locator('#CONTROL_FORM_17042217 .spinner-carga-overlay');
  await expect(overlay).toBeVisible({ timeout: 20000 });
  await expect(overlay).toHaveCount(0);

  await apertura;
});

test('el overlay del banner de actividad reciente aparece mientras PROC_GET_ACTIVIDAD_RECIENTE está en curso y se oculta al resolver', async ({ page }) => {
  await mockearWebserviceConDelay(page, 'PROC_GET_ACTIVIDAD_RECIENTE', [
    { COD_RECLAMO: 1, TEXTO_HITO: 'Actividad de prueba', TIPO_HITO: 'MENSAJE' },
  ], 2000);
  const apertura = abrirMisTicketsInterno(page);

  const overlay = page.locator('#banner-notificacion .spinner-carga-overlay');
  await expect(overlay).toBeVisible({ timeout: 20000 });
  await expect(overlay).toHaveCount(0);

  await apertura;
});

// Change: ba-pintar-fila-presupuesto-pendiente-mistickets (Tarea JKmate #6310). Cubre la
// capability misTicketsInterno/fila-presupuesto-pendiente: la fila se pinta con #fffdf0 cuando
// TIENE_PRESUPUESTO_PENDIENTE del registro es verdadero, sin importar su ESTADO.
//
// TIENE_PRESUPUESTO_PENDIENTE lo calcula PROC_GET_TICKETS_ADMIN_PORTAL (SP, ver
// db-scripts/misTicketsInterno/aplicados/20261009-agregar-tiene-presupuesto-pendiente.sql) -- desde
// el cliente (que acá mockea la respuesta del webservice) los 2 escenarios de spec.md "ticket sin
// presupuestos" y "ticket con presupuestos pero ninguno pendiente" son indistinguibles: ambos
// llegan como TIENE_PRESUPUESTO_PENDIENTE = 0/ausente. Por eso estos tests cubren únicamente los 2
// escenarios observables desde el front (0/ausente -> no se pinta, 1 -> se pinta con #fffdf0), que
// son los 2 escenarios reales del Requirement "Pintado de fila" en spec.md; el criterio SQL en sí
// ya se verificó manualmente contra la base en la tarea 1.1/2.1 del change.
// FuncionesGrillas.pintarFila puede aplicar el color de fondo al <tr> o a sus <td> hijos (el fondo
// no es heredable por CSS) -- se chequea la fila y, si no, el primer <td>, para no depender de cuál
// de los dos use la implementación de plataforma.
async function colorDeFondo(fila) {
  return fila.evaluate((tr) => {
    const propio = getComputedStyle(tr).backgroundColor;
    if (propio !== 'rgba(0, 0, 0, 0)' && propio !== 'transparent') return propio;
    const celda = tr.querySelector('td');
    return celda ? getComputedStyle(celda).backgroundColor : propio;
  });
}

test('una fila con TIENE_PRESUPUESTO_PENDIENTE no la pinta con #fffdf0', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({ COD_RECLAMO: 9501, NRO_TICKET: 9501, TIENE_PRESUPUESTO_PENDIENTE: 0 }),
  ]);
  await abrirMisTicketsInterno(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9501' });
  await expect(fila).toBeVisible();
  expect(await colorDeFondo(fila)).not.toBe('rgb(255, 253, 240)');
});

test('una fila con TIENE_PRESUPUESTO_PENDIENTE = 1 se pinta con #fffdf0, sin importar el ESTADO', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({ COD_RECLAMO: 9502, NRO_TICKET: 9502, ESTADO: 'FINALIZADO', TIENE_PRESUPUESTO_PENDIENTE: 1 }),
  ]);
  // Change: ba-badges-multiseleccion-misticketsinterno -- "FINALIZADO" está fuera del set de
  // badges activos por defecto, así que hay que activarlo para que la fila llegue a renderizarse.
  await abrirMisTicketsInterno(page);
  await page.locator('#badge-finalizados').click();
  await expect.poll(async () =>
    page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9502' }).count()
  ).toBeGreaterThan(0);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9502' });
  expect(await colorDeFondo(fila)).toBe('rgb(255, 253, 240)');
});

// Change: ba-fix-grid-loading-scroll-zindex. El overlay "caballo" ya no debe bloquear el scroll
// (ni vía overflow-x:hidden ni vía la clase que aplicaba ese estilo) mientras está visible sobre
// la grilla.
test('la grilla no queda con overflow-x:hidden mientras el overlay "caballo" está visible', async ({ page }) => {
  await mockearWebserviceConDelay(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()], 2000);
  const apertura = abrirMisTicketsInterno(page);

  const overlay = page.locator('#_GRID_GRID_MISTICKETS .spinner-carga-overlay');
  await expect(overlay).toBeVisible({ timeout: 20000 });

  // El scroll horizontal real ocurre en ".dataTables_wrapper.dt-bootstrap4 > .row:nth-child(2)"
  // (ver plantilla.js - mostrarSpinnerCarga), no en .dataTables_scrollBody (que de por sí trae
  // overflow-x:hidden propio de DataTables, ajeno a este fix).
  const wrapperScrollHorizontal = page
    .locator('#_GRID_GRID_MISTICKETS .dataTables_wrapper.dt-bootstrap4 > .row:nth-child(2)')
    .first();
  await expect(wrapperScrollHorizontal).not.toHaveClass(/spinner-carga-bloqueando-scroll/);
  expect(await wrapperScrollHorizontal.evaluate((el) => getComputedStyle(el).overflowX)).not.toBe('hidden');

  await expect(overlay).toHaveCount(0);
  await apertura;
});

// Change: ba-fix-grid-loading-overlay-position (Tarea JKmate #6316). El overlay "caballo" debe
// cubrir el bloque completo de la grilla (header + body + paginación), no solo el ".row" de scroll
// del body -- resolverContenedorGrilla ahora resuelve ".dataTables_wrapper" en vez de ".row". Al
// quedar fuera del elemento que tiene overflow-x:auto (".row:nth-child(2)", que es un descendiente
// del wrapper, nunca el wrapper en sí), el overlay tampoco se desplaza durante el scroll horizontal.
//
// Importante: en la PRIMERA carga de la grilla (abrirMisTicketsInterno sin datos previos) DataTables
// todavía no inicializó -- no existe ningún ".dataTables_wrapper" en toda la página todavía (el
// markup es apenas el <table> plano envuelto en ".table-responsive"), así que
// resolverContenedorGrilla cae en su fallback (usar el contenedor tal cual), que es el
// comportamiento correcto para ese caso (confirmado con un dump del DOM real durante la
// implementación: 0 elementos ".dataTables_wrapper" en la página en ese momento). El fix de este
// change solo es observable en un RE-fetch posterior (ej. cambiar un filtro), con la grilla ya
// renderizada por DataTables de una carga previa -- mismo patrón que el test de arriba ("el overlay
// de la grilla reaparece...").
test('el overlay "caballo" queda dentro de .dataTables_wrapper (no de .dataTables_scroll) al recargar por un filtro', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await mockearWebserviceConDelay(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()], 2000);
  await page.evaluate(() => {
    JKSelectInstances['select-responsable'].selectItem(1, 'Responsable Prueba');
  });

  const overlay = page.locator('#_GRID_GRID_MISTICKETS .spinner-carga-overlay');
  await expect(overlay).toBeVisible({ timeout: 10000 });

  const overlayEsHijoDirectoDelWrapper = await overlay.evaluate((el) =>
    el.parentElement?.classList.contains('dataTables_wrapper')
  );
  expect(overlayEsHijoDirectoDelWrapper).toBe(true);

  const overlayDentroDeScroll = await overlay.evaluate((el) =>
    el.closest('.dataTables_scroll') !== null
  );
  expect(overlayDentroDeScroll).toBe(false);

  await expect(overlay).toHaveCount(0);
});

// Change: ba-fix-grid-loading-overlay-position (Tarea JKmate #6316, ampliación de alcance). El
// overlay heredaba z-index:100000 del #spinner/#spinner-grilla original, por encima de cualquier
// modal de Bootstrap (~1050) -- .spinner-carga-overlay ahora lo baja a 1000 vía CSS. Se verifica el
// computedStyle en vez de abrir un modal real (ningún flujo de este formulario abre uno sobre la
// grilla), que es lo que efectivamente controla el apilamiento frente a `.modal`/`.modal-backdrop`.
test('el overlay "caballo" nunca queda con z-index por encima del de un modal', async ({ page }) => {
  await mockearWebserviceConDelay(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()], 2000);
  const apertura = abrirMisTicketsInterno(page);

  const overlay = page.locator('#_GRID_GRID_MISTICKETS .spinner-carga-overlay');
  await expect(overlay).toBeVisible({ timeout: 20000 });

  const zIndex = await overlay.evaluate((el) => getComputedStyle(el).zIndex);
  expect(Number(zIndex)).toBeLessThan(1040); // por debajo de .modal-backdrop/.modal (~1040/1050)

  await expect(overlay).toHaveCount(0);
  await apertura;
});

// Change: ba-switch-activos-cerrados-mistickets (ver openspec/changes/
// ba-switch-activos-cerrados-mistickets). Cubre misTicketsInterno/switch-activos-cerrados: un
// switch "Todos/Ninguno" (solo iconos check/x, sin texto) que marca/desmarca los 8 badges de
// ESTADO de un saque más "Presupuesto pendiente" (tratado como uno más de los badges por defecto,
// no como una dimensión aparte), y un botón "Cancelado/Finalizado" que fija el filtro al set
// {FINALIZADO, CANCELADO} (desmarcando "Presupuesto pendiente") y, tocado de nuevo, revierte al
// set por defecto -- sin tocar fechaDesde/fechaHasta. Ambos widgets derivan su estado visual de
// estadosFiltroActivos/presupuestoPendienteActivo (nunca un booleano propio), igual que ya hacía
// sincronizarClasesBadges().
const SWITCH_TODO_NINGUNO = '#switch-todo-ninguno';
const BTN_CANCELADO_FINALIZADO = '#BTN_CANCELADO_FINALIZADO';

test('el switch "Todos/Ninguno" arranca en "ninguno" (apagado) por defecto, sin "filtro" en la URL', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await expect(page.locator(SWITCH_TODO_NINGUNO)).not.toHaveClass(/activo/);
  expect(new URL(page.url()).searchParams.has('filtro')).toBe(false);
});

test('activar el switch marca los 8 badges de estado y "Presupuesto pendiente"', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await page.locator('#filtro-fecha-desde').fill('2026-01-01');
  await page.locator('#filtro-fecha-desde').dispatchEvent('change');

  await page.locator(SWITCH_TODO_NINGUNO).click();

  await expect(page.locator(SWITCH_TODO_NINGUNO)).toHaveClass(/activo/);
  for (const id of [...BADGES_DEFAULT_ACTIVOS, ...BADGES_DEFAULT_INACTIVOS, 'badge-presupuesto-pendiente']) {
    await expect(page.locator(`#${id}`)).toHaveClass(/badge-activo/);
  }

  const url = new URL(page.url());
  expect(url.searchParams.get('filtro')?.split(',').sort()).toEqual(
    ['AGENDADO', 'CANCELADO', 'EN TRÁMITE', 'FINALIZADO', 'INICIADO', 'INICIADO Y EN TRÁMITE', 'PENDIENTE', 'PRESUPUESTO APROBADO', 'PRESUPUESTO_PENDIENTE'].sort()
  );
  // No toca fechaDesde/fechaHasta.
  expect(url.searchParams.get('fechaDesde')).toBe('2026-01-01');
});

test('desactivar el switch desmarca todos los badges de estado y "Presupuesto pendiente"', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await page.locator(SWITCH_TODO_NINGUNO).click();
  await expect(page.locator(SWITCH_TODO_NINGUNO)).toHaveClass(/activo/);

  await page.locator(SWITCH_TODO_NINGUNO).click();

  await expect(page.locator(SWITCH_TODO_NINGUNO)).not.toHaveClass(/activo/);
  for (const id of [...BADGES_DEFAULT_ACTIVOS, ...BADGES_DEFAULT_INACTIVOS, 'badge-presupuesto-pendiente']) {
    await expect(page.locator(`#${id}`)).not.toHaveClass(/badge-activo/);
  }
  expect(new URL(page.url()).searchParams.get('filtro')).toBe('');
});

test('tocar un badge individual con el switch en "todos" lo vuelve a mostrar en "ninguno"', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await page.locator(SWITCH_TODO_NINGUNO).click();
  await expect(page.locator(SWITCH_TODO_NINGUNO)).toHaveClass(/activo/);

  await page.locator('#badge-pendientes').click();

  await expect(page.locator(SWITCH_TODO_NINGUNO)).not.toHaveClass(/activo/);
});

test('el botón "Cancelado/Finalizado" fija el filtro a ese set, desmarca "Presupuesto pendiente" y se resalta; tocado de nuevo revierte al default', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await expect(page.locator('#badge-presupuesto-pendiente')).toHaveClass(/badge-activo/);

  await page.locator(BTN_CANCELADO_FINALIZADO).click();

  await expect(page.locator(BTN_CANCELADO_FINALIZADO)).toHaveClass(/btn-primary/);
  await expect(page.locator('#badge-finalizados')).toHaveClass(/badge-activo/);
  await expect(page.locator('#badge-cancelados')).toHaveClass(/badge-activo/);
  await expect(page.locator('#badge-presupuesto-pendiente')).not.toHaveClass(/badge-activo/);
  for (const id of BADGES_DEFAULT_ACTIVOS) {
    await expect(page.locator(`#${id}`)).not.toHaveClass(/badge-activo/);
  }
  expect(new URL(page.url()).searchParams.get('filtro')).toBe('FINALIZADO,CANCELADO');

  await page.locator(BTN_CANCELADO_FINALIZADO).click();

  await expect(page.locator(BTN_CANCELADO_FINALIZADO)).not.toHaveClass(/btn-primary/);
  await expect(page.locator('#badge-presupuesto-pendiente')).toHaveClass(/badge-activo/);
  for (const id of BADGES_DEFAULT_ACTIVOS) {
    await expect(page.locator(`#${id}`)).toHaveClass(/badge-activo/);
  }
});

// Tarea JKmate #6318: un link externo con un `filtro` puntual (ej. abm/dashboardTicketsInterno,
// stat-card "Finalizados", que navega a misTicketsInterno?filtro=FINALIZADO) reemplaza también
// "Presupuesto pendiente" en vez de arrastrarlo de yapa -- "Presupuesto pendiente" vive DENTRO del
// mismo parámetro `filtro` (token PRESUPUESTO_PENDIENTE), nunca en un parámetro separado.
test('cargar con un `filtro` externo que no incluye el token de presupuesto pendiente lo deja desmarcado', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  const urlConFiltro = new URL(page.url());
  urlConFiltro.searchParams.set('filtro', 'FINALIZADO');
  await page.goto(urlConFiltro.toString(), { waitUntil: 'networkidle' });

  await expect(page.locator('#badge-finalizados')).toHaveClass(/badge-activo/);
  await expect(page.locator('#badge-presupuesto-pendiente')).not.toHaveClass(/badge-activo/);
});

test('activar "Presupuesto pendiente" agrega su token a `filtro`; desactivarlo lo quita, sin un parámetro separado', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  // Por defecto ya viene activo -- lo desactivamos primero.
  await page.locator('#badge-presupuesto-pendiente').click();
  await expect(page.locator('#badge-presupuesto-pendiente')).not.toHaveClass(/badge-activo/);
  expect(new URL(page.url()).searchParams.get('filtro')).not.toContain('PRESUPUESTO_PENDIENTE');
  expect(new URL(page.url()).searchParams.has('presuPendiente')).toBe(false);

  await page.locator('#badge-presupuesto-pendiente').click();
  await expect(page.locator('#badge-presupuesto-pendiente')).toHaveClass(/badge-activo/);
  expect(new URL(page.url()).searchParams.get('filtro')).toContain('PRESUPUESTO_PENDIENTE');
  expect(new URL(page.url()).searchParams.has('presuPendiente')).toBe(false);
});

test('clickear la stat-card "Cerrados" NO deja el switch en "todos" ni el botón "Cancelado/Finalizado" resaltado (set distinto de ambos)', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await page.locator('#stat-cerrados-semana').click();

  // La stat-card fija FINALIZADO+CANCELADO igual que el botón, pero además pisa fechaDesde/fechaHasta
  // -- el estado de ESTADO coincide con el botón, así que el botón SÍ debe resaltarse.
  await expect(page.locator(BTN_CANCELADO_FINALIZADO)).toHaveClass(/btn-primary/);
  await expect(page.locator(SWITCH_TODO_NINGUNO)).not.toHaveClass(/activo/);
});

// shared/icono-circulo-badge-filtro-activo: solo el badge de filtro ACTIVO muestra el icono "x"
// dentro de un circulo (CSS puro via ::before sobre .badge-filtro.badge-activo) -- los demas badges
// de filtro no llevan icono (ajustado tras revisión visual, ver specs/shared/
// icono-circulo-badge-filtro-activo/spec.md).
test('solo el badge de filtro activo muestra el icono "x" dentro de un circulo', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  const backgroundImageDe = (id) => page.locator(`#${id}`).evaluate(
    (el) => getComputedStyle(el, '::before').backgroundImage
  );

  // "En trámite" está activo por defecto -> debe tener el icono dentro de un círculo.
  await expect.poll(() => backgroundImageDe('badge-tramite')).toContain('data:image/svg+xml');

  // "Finalizados" está inactivo por defecto -> sin icono.
  expect(await backgroundImageDe('badge-finalizados')).toBe('none');
});

test('los overlays de la grilla, el panel de stat cards y el banner se ocultan de forma independiente', async ({ page }) => {
  // Delays bien separados (no 300/800/1300) a propósito: el overhead acumulado de IPC de
  // Playwright entre aserciones sucesivas puede comerse cientos de ms, y un gap chico entre
  // delays puede hacer que una aserción "sigue visible" se evalúe después de que ese overlay ya
  // se ocultó solo, sin que haya ningún bug real de por medio.
  await mockearWebserviceConDelay(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()], 2000);
  await mockearWebserviceConDelay(page, 'PROC_GET_DASH_TICKETS_ADMIN', [{}], 5000);
  await mockearWebserviceConDelay(page, 'PROC_GET_ACTIVIDAD_RECIENTE', [
    { COD_RECLAMO: 1, TEXTO_HITO: 'Actividad de prueba', TIPO_HITO: 'MENSAJE' },
  ], 9000);
  const apertura = abrirMisTicketsInterno(page);

  const overlayGrilla = page.locator('#_GRID_GRID_MISTICKETS .spinner-carga-overlay');
  const overlayStats = page.locator('#CONTROL_FORM_17042217 .spinner-carga-overlay');
  const overlayBanner = page.locator('#banner-notificacion .spinner-carga-overlay');

  await expect(overlayGrilla).toBeVisible({ timeout: 20000 });
  await expect(overlayStats).toBeVisible({ timeout: 20000 });
  await expect(overlayBanner).toBeVisible({ timeout: 20000 });

  await expect(overlayGrilla).toHaveCount(0);
  await expect(overlayStats).toBeVisible();
  await expect(overlayBanner).toBeVisible();

  await expect(overlayStats).toHaveCount(0, { timeout: 10000 });
  await expect(overlayBanner).toBeVisible();

  await expect(overlayBanner).toHaveCount(0, { timeout: 10000 });
  await apertura;
});

// Change: ba-columna-presupuesto-mistickets-interno (Tarea JKmate #6328). Cubre
// misTicketsInterno/columna-presupuesto (columna PRESUPUESTO: dots en vista reducida, texto
// apilado en vista normal, solo los estados presentes, orden de columnas) y la ampliación de
// misTicketsInterno/fila-presupuesto-pendiente a 5 niveles de prioridad de pintado (pendiente >
// aprobado+rechazado combinados > solo aprobado > solo rechazado > ninguno).
function celdaPresupuesto(fila, indicePresupuesto) {
  return fila.locator(`td:nth-child(${indicePresupuesto})`);
}

test('el orden final de columnas termina en ULTIMA AGENDA, PRESUPUESTO, ACTUALIZADO', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  const encabezados = (await page.locator('#GRID_MISTICKETS thead th').allTextContents())
    .map((t) => t.trim())
    .filter(Boolean);
  const indiceAgenda = encabezados.indexOf('ULTIMA AGENDA');
  const indicePresupuesto = encabezados.indexOf('PRESUPUESTO');
  const indiceActualizado = encabezados.indexOf('ACTUALIZADO');

  expect(indiceAgenda).toBeGreaterThanOrEqual(0);
  expect(indicePresupuesto).toBe(indiceAgenda + 1);
  expect(indiceActualizado).toBe(indicePresupuesto + 1);
});

test('vista normal: la celda PRESUPUESTO muestra solo los estados presentes, apilados y coloreados, y "SIN ASIGNAR" sin ninguno', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9601, NRO_TICKET: 9601,
      TIENE_PRESUPUESTO_PENDIENTE: 1, TIENE_PRESUPUESTO_APROBADO: 1, TIENE_PRESUPUESTO_RECHAZADO: 0,
    }),
    filaTicket({
      COD_RECLAMO: 9602, NRO_TICKET: 9602,
      TIENE_PRESUPUESTO_PENDIENTE: 0, TIENE_PRESUPUESTO_APROBADO: 0, TIENE_PRESUPUESTO_RECHAZADO: 1,
    }),
    filaTicket({
      COD_RECLAMO: 9603, NRO_TICKET: 9603,
      TIENE_PRESUPUESTO_PENDIENTE: 0, TIENE_PRESUPUESTO_APROBADO: 0, TIENE_PRESUPUESTO_RECHAZADO: 0,
    }),
  ]);
  await abrirMisTicketsInterno(page);

  const indicePresupuesto = await indiceColumnaGrilla(page, 'PRESUPUESTO');

  const filaDosEstados = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9601' });
  const celdaDosEstados = celdaPresupuesto(filaDosEstados, indicePresupuesto);
  await expect(celdaDosEstados).toContainText('Pendiente');
  await expect(celdaDosEstados).toContainText('Aprobado');
  await expect(celdaDosEstados).not.toContainText('Rechazado');

  const filaUnEstado = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9602' });
  const celdaUnEstado = celdaPresupuesto(filaUnEstado, indicePresupuesto);
  await expect(celdaUnEstado).toContainText('Rechazado');
  await expect(celdaUnEstado).not.toContainText('Pendiente');
  await expect(celdaUnEstado).not.toContainText('Aprobado');

  const filaSinEstados = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9603' });
  const celdaSinEstados = celdaPresupuesto(filaSinEstados, indicePresupuesto);
  await expect(celdaSinEstados.locator('span.text-primary', { hasText: 'SIN ASIGNAR' })).toBeVisible();
  await expect(celdaSinEstados.locator('.dot-presupuesto')).toHaveCount(0);
});

test('vista reducida: la celda PRESUPUESTO muestra un dot por estado presente, con tooltip, y "-" sin estados', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9611, NRO_TICKET: 9611,
      TIENE_PRESUPUESTO_PENDIENTE: 1, TIENE_PRESUPUESTO_APROBADO: 1, TIENE_PRESUPUESTO_RECHAZADO: 1,
    }),
    filaTicket({
      COD_RECLAMO: 9612, NRO_TICKET: 9612,
      TIENE_PRESUPUESTO_PENDIENTE: 0, TIENE_PRESUPUESTO_APROBADO: 1, TIENE_PRESUPUESTO_RECHAZADO: 0,
    }),
    filaTicket({
      COD_RECLAMO: 9613, NRO_TICKET: 9613,
      TIENE_PRESUPUESTO_PENDIENTE: 0, TIENE_PRESUPUESTO_APROBADO: 0, TIENE_PRESUPUESTO_RECHAZADO: 0,
    }),
  ]);
  await abrirMisTicketsInterno(page);
  await page.locator('#chk_modo_reducido').check();

  const indicePresupuesto = await indiceColumnaGrilla(page, 'PRESUPUESTO');

  const filaTresEstados = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '9611' });
  const celdaTresEstados = celdaPresupuesto(filaTresEstados, indicePresupuesto);
  await expect(celdaTresEstados.locator('.dot-presupuesto')).toHaveCount(3);
  await expect(celdaTresEstados.locator('.dot-presupuesto[title="Pendiente"]')).toHaveCount(1);
  await expect(celdaTresEstados.locator('.dot-presupuesto[title="Aprobado"]')).toHaveCount(1);
  await expect(celdaTresEstados.locator('.dot-presupuesto[title="Rechazado"]')).toHaveCount(1);

  const filaUnEstado = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '9612' });
  const celdaUnEstado = celdaPresupuesto(filaUnEstado, indicePresupuesto);
  await expect(celdaUnEstado.locator('.dot-presupuesto')).toHaveCount(1);
  await expect(celdaUnEstado.locator('.dot-presupuesto[title="Aprobado"]')).toHaveCount(1);

  const filaSinEstados = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '9613' });
  const celdaSinEstados = celdaPresupuesto(filaSinEstados, indicePresupuesto);
  await expect(celdaSinEstados.locator('.dot-presupuesto')).toHaveCount(0);
  await expect(celdaSinEstados).toHaveText('-');
});

// Prioridad de pintado de fila (misTicketsInterno/fila-presupuesto-pendiente, MODIFIED): un único
// color por fila, pendiente > aprobado+rechazado combinados (naranja) > solo aprobado (verde) >
// solo rechazado (rojo) > ninguno (sin pintado). El caso "solo pendiente" ya está cubierto arriba
// (ba-pintar-fila-presupuesto-pendiente-mistickets); acá se agregan los 4 casos nuevos.
test('prioridad de pintado de fila: aprobado+rechazado combinados (sin pendiente) se pinta naranja', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9621, NRO_TICKET: 9621,
      TIENE_PRESUPUESTO_PENDIENTE: 0, TIENE_PRESUPUESTO_APROBADO: 1, TIENE_PRESUPUESTO_RECHAZADO: 1,
    }),
  ]);
  await abrirMisTicketsInterno(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9621' });
  expect(await colorDeFondo(fila)).toBe('rgb(243, 156, 18)');
});

test('prioridad de pintado de fila: pendiente manda sobre aprobado+rechazado combinados', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9622, NRO_TICKET: 9622,
      TIENE_PRESUPUESTO_PENDIENTE: 1, TIENE_PRESUPUESTO_APROBADO: 1, TIENE_PRESUPUESTO_RECHAZADO: 1,
    }),
  ]);
  await abrirMisTicketsInterno(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9622' });
  expect(await colorDeFondo(fila)).toBe('rgb(255, 253, 240)');
});

test('prioridad de pintado de fila: único presupuesto aprobado se pinta verde', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9623, NRO_TICKET: 9623,
      TIENE_PRESUPUESTO_PENDIENTE: 0, TIENE_PRESUPUESTO_APROBADO: 1, TIENE_PRESUPUESTO_RECHAZADO: 0,
    }),
  ]);
  await abrirMisTicketsInterno(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9623' });
  expect(await colorDeFondo(fila)).toBe('rgb(215, 255, 229)');
});

test('prioridad de pintado de fila: único presupuesto rechazado se pinta rojo', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9624, NRO_TICKET: 9624,
      TIENE_PRESUPUESTO_PENDIENTE: 0, TIENE_PRESUPUESTO_APROBADO: 0, TIENE_PRESUPUESTO_RECHAZADO: 1,
    }),
  ]);
  await abrirMisTicketsInterno(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9624' });
  expect(await colorDeFondo(fila)).toBe('rgb(255, 230, 229)');
});

test('prioridad de pintado de fila: sin ningún presupuesto no se pinta ninguno de los colores de presupuesto', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({
      COD_RECLAMO: 9625, NRO_TICKET: 9625,
      TIENE_PRESUPUESTO_PENDIENTE: 0, TIENE_PRESUPUESTO_APROBADO: 0, TIENE_PRESUPUESTO_RECHAZADO: 0,
    }),
  ]);
  await abrirMisTicketsInterno(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9625' });
  const color = await colorDeFondo(fila);
  expect(['rgb(255, 253, 240)', 'rgb(243, 156, 18)', 'rgb(215, 255, 229)', 'rgb(255, 230, 229)']).not.toContain(color);
});

// Change: ba-fix-filtros-stat-cards-mistickets-interno (Tarea JKmate #6378). Cubre la capability
// misTicketsInterno/filtros-stat-cards: "Sin movimiento" une con "Presupuesto pendiente" (OR), "Por
// agendar" acepta ESTADO="PRESUPUESTO APROBADO" o el flag y excluye cualquier agenda cargada
// (vencida o vigente) vía AGENDA_FECHA, y "Nuevos" también marca "Presupuesto pendiente" como
// activo. El toggle on/off de las 3 vuelve al estado por defecto (6 badges + "Presupuesto
// pendiente", ver BADGES_DEFAULT_ACTIVOS/INACTIVOS más arriba).
test('clickear "Sin movimiento" incluye un ticket con TIENE_PRESUPUESTO_PENDIENTE=1 fuera de los estados default y marca el badge correspondiente', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({ COD_RECLAMO: 9701, NRO_TICKET: 9701, ESTADO: 'CANCELADO', TIENE_PRESUPUESTO_PENDIENTE: 1 }),
    filaTicket({ COD_RECLAMO: 9702, NRO_TICKET: 9702, ESTADO: 'FINALIZADO', TIENE_PRESUPUESTO_PENDIENTE: 0 }),
  ]);
  await abrirMisTicketsInterno(page);

  await page.locator('#stat-sin-movimiento').click();

  await expect(page.locator('#badge-presupuesto-pendiente')).toHaveClass(/badge-activo/);
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9701' })).toBeVisible();
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9702' })).toHaveCount(0);
});

test('clickear "Sin movimiento" de nuevo (toggle) vuelve al filtro por defecto', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await page.locator('#stat-sin-movimiento').click();
  await page.locator('#stat-sin-movimiento').click();

  for (const id of BADGES_DEFAULT_ACTIVOS) {
    await expect(page.locator(`#${id}`)).toHaveClass(/badge-activo/);
  }
  for (const id of BADGES_DEFAULT_INACTIVOS) {
    await expect(page.locator(`#${id}`)).not.toHaveClass(/badge-activo/);
  }
  await expect(page.locator('#badge-presupuesto-pendiente')).toHaveClass(/badge-activo/);
});

test('clickear "Por agendar" acepta ESTADO="PRESUPUESTO APROBADO" sin el flag, excluye agenda vencida y vigente, incluye sin ninguna agenda, y el contador coincide con la grilla', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({ COD_RECLAMO: 9711, NRO_TICKET: 9711, ESTADO: 'PRESUPUESTO APROBADO', TIENE_PRESUPUESTO_APROBADO: 0, AGENDA_FECHA: null }),
    filaTicket({ COD_RECLAMO: 9712, NRO_TICKET: 9712, ESTADO: 'EN TRÁMITE', TIENE_PRESUPUESTO_APROBADO: 1, AGENDA_FECHA: FECHA_PASADA }),
    filaTicket({ COD_RECLAMO: 9713, NRO_TICKET: 9713, ESTADO: 'EN TRÁMITE', TIENE_PRESUPUESTO_APROBADO: 1, AGENDA_FECHA: FECHA_FUTURA }),
    filaTicket({ COD_RECLAMO: 9714, NRO_TICKET: 9714, ESTADO: 'EN TRÁMITE', TIENE_PRESUPUESTO_APROBADO: 1, AGENDA_FECHA: null }),
    filaTicket({ COD_RECLAMO: 9715, NRO_TICKET: 9715, ESTADO: 'EN TRÁMITE', TIENE_PRESUPUESTO_APROBADO: 0, AGENDA_FECHA: null }),
  ]);
  await abrirMisTicketsInterno(page);

  await page.locator('#stat-por-agendar').click();

  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9711' })).toBeVisible();
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9712' })).toHaveCount(0);
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9713' })).toHaveCount(0);
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9714' })).toBeVisible();
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9715' })).toHaveCount(0);

  await expect(page.locator('#GRID_MISTICKETS tbody tr')).toHaveCount(2);
  await expect(page.locator('#stat-por-agendar')).toHaveText('2');
});

test('clickear "Por agendar" de nuevo (toggle) vuelve al filtro por defecto', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await page.locator('#stat-por-agendar').click();
  await page.locator('#stat-por-agendar').click();

  for (const id of BADGES_DEFAULT_ACTIVOS) {
    await expect(page.locator(`#${id}`)).toHaveClass(/badge-activo/);
  }
  for (const id of BADGES_DEFAULT_INACTIVOS) {
    await expect(page.locator(`#${id}`)).not.toHaveClass(/badge-activo/);
  }
  await expect(page.locator('#badge-presupuesto-pendiente')).toHaveClass(/badge-activo/);
});

test('clickear "Nuevos" marca el badge de "Presupuesto pendiente" sin alterar el resto del resultado', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({ COD_RECLAMO: 9721, NRO_TICKET: 9721, ESTADO: 'CANCELADO' }),
  ]);
  await abrirMisTicketsInterno(page);

  await page.locator('#stat-nuevos').click();

  await expect(page.locator('#badge-presupuesto-pendiente')).toHaveClass(/badge-activo/);
  for (const id of [...BADGES_DEFAULT_ACTIVOS, ...BADGES_DEFAULT_INACTIVOS]) {
    await expect(page.locator(`#${id}`)).toHaveClass(/badge-activo/);
  }
  await expect(page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9721' })).toBeVisible();
});

test('clickear "Nuevos" de nuevo (toggle) vuelve al filtro por defecto', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await page.locator('#stat-nuevos').click();
  await page.locator('#stat-nuevos').click();

  for (const id of BADGES_DEFAULT_ACTIVOS) {
    await expect(page.locator(`#${id}`)).toHaveClass(/badge-activo/);
  }
  for (const id of BADGES_DEFAULT_INACTIVOS) {
    await expect(page.locator(`#${id}`)).not.toHaveClass(/badge-activo/);
  }
  await expect(page.locator('#badge-presupuesto-pendiente')).toHaveClass(/badge-activo/);
});

// Change: ba-click-nro-ticket-abre-detalle (ver openspec/changes/ba-click-nro-ticket-abre-detalle).
// Cubre misTicketsInterno/click-numero-ticket-abre-detalle-interno: el número de ticket de la grilla
// (el.COD_RECLAMO en armarFilasGrilla()) reusa los mismos handlers verTicket/abrirTicketNuevaPestana
// que ya usaba BTN_ACCIONES, así que clickearlo navega al mismo detalle interno que el botón de
// acciones de esa fila.
test('click en el número de ticket de la grilla abre el detalle interno del ticket', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  const numeroTicket = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9001' }).locator('span', { hasText: '#T-9001' });
  await numeroTicket.click();

  await page.waitForURL((url) => url.pathname === '/abm/detalleTicketInterno' && url.searchParams.get('nroTicket') === '9001');
});

test('el número de ticket de la grilla se muestra con cursor de puntero', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  const numeroTicket = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '#T-9001' }).locator('span', { hasText: '#T-9001' });
  await expect(numeroTicket).toHaveCSS('cursor', 'pointer');
});

// Change: ba-limpiar-estilos-card-bandeja-grid-pendientes (ver openspec/changes/
// ba-limpiar-estilos-card-bandeja-grid-pendientes). Cubre
// misTicketsInterno/grid-mis-pendientes-ancho-completo: #contenedor-mis-pendientes siempre
// renderiza 5 cards fijas (ver MIS_PENDIENTES/renderizarCardsMisPendientes en FORM_SCRIPTS.js), que
// no es múltiplo de las columnas de ningún breakpoint vigente (row-cols-md-3/row-cols-xl-6), así
// que basta con mockear PROC_GET_CONTEO_MIS_PENDIENTES con cualquier valor para forzar el render.
function mockearConteoMisPendientes(page) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';
    if (bodyIncluyeMetodo(postData, 'PROC_GET_TICKETS_ADMIN_PORTAL')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [filaTicket()] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    if (bodyIncluyeMetodo(postData, 'PROC_GET_CONTEO_MIS_PENDIENTES')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({
          resultado: { Table: [{ CANT_ASIGNADOS: 3, CANT_EN_GESTION: 1, CANT_AGENDA_HOY: 0, CANT_SIN_MOVIMIENTO: 2, CANT_FINALIZADOS_MES: 4 }] },
          codError: 0, error: '', tipo: 'dataset',
        }),
      });
      return;
    }
    await route.continue();
  });
}

async function entrarSolapaMisPendientes(page) {
  await abrirMisTicketsInterno(page);
  await page.locator('#selector-solapas-vista button[data-solapa="mias"]').click();
  const contenedor = page.locator('#contenedor-mis-pendientes');
  await expect(contenedor.locator('> .col')).toHaveCount(5);
  return contenedor;
}

// Asserta que el último `.col` (DOM order, última posición de la última fila armada por
// flex-wrap) llega hasta el borde derecho del contenedor -- si quedara un hueco "fantasma" al
// final de la fila, el último `.col` terminaría antes de ese borde.
async function ultimaColumnaOcupaAnchoCompleto(page, contenedor) {
  const cards = contenedor.locator('> .col');
  const contRect = await contenedor.boundingBox();
  const lastRect = await cards.last().boundingBox();
  expect(lastRect.x + lastRect.width).toBeGreaterThanOrEqual(contRect.x + contRect.width - 2);
}

test('solapa "Mis pendientes" en breakpoint angosto (md): las 5 cards ocupan el 100% del ancho sin hueco al final de la fila', async ({ page }) => {
  await page.setViewportSize({ width: 900, height: 800 });
  mockearConteoMisPendientes(page);
  const contenedor = await entrarSolapaMisPendientes(page);
  await ultimaColumnaOcupaAnchoCompleto(page, contenedor);
});

test('solapa "Mis pendientes" en breakpoint ancho (xl): las 5 cards ocupan el 100% del ancho sin hueco al final de la fila', async ({ page }) => {
  await page.setViewportSize({ width: 1400, height: 900 });
  mockearConteoMisPendientes(page);
  const contenedor = await entrarSolapaMisPendientes(page);
  await ultimaColumnaOcupaAnchoCompleto(page, contenedor);
});

test('.card-bandeja-trabajo ya no tiene border ni transition en sus estilos computados', async ({ page }) => {
  mockearConteoMisPendientes(page);
  const contenedor = await entrarSolapaMisPendientes(page);

  const estilos = await contenedor.locator('> .col').first().evaluate((el) => {
    const s = getComputedStyle(el.querySelector('.card-bandeja-trabajo'));
    return { borderWidth: s.borderWidth, transitionDuration: s.transitionDuration, cursor: s.cursor };
  });

  expect(estilos.cursor).toBe('pointer');
  // Antes del fix la regla declaraba `transition: border-color .15s ease, background-color .15s
  // ease`, lo que dejaba transitionDuration en "0.15s, 0.15s" -- al quitarla, vuelve al valor
  // inicial "0s".
  expect(estilos.transitionDuration).toBe('0s');
  // Antes del fix declaraba `border: 2px solid transparent` -- al quitarla, el borderWidth deja de
  // ser 2px (cae al default de Bootstrap para .card, no a un valor fijo que convenga hardcodear acá).
  expect(estilos.borderWidth).not.toBe('2px');
});

// Cubre la solapa "Equipo" (#contenedor-bandejas-trabajo): mismo fix de grid, con una cantidad de
// bandejas que tampoco completa una fila (BANDEJAS_CERRADOS tiene 2 claves, ver FORM_SCRIPTS.js --
// ni múltiplo de 3 (md) ni de 6 (xl)), y confirma que el click para activar/desactivar el filtro
// por bandeja sigue sin regresión.
test('solapa "Equipo": una cantidad de bandejas que no completa la fila (Cerrados) ocupa el 100% del ancho sin hueco, sin romper el click de filtro por bandeja', async ({ page }) => {
  await page.setViewportSize({ width: 1400, height: 900 });
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [filaTicket()]);
  await abrirMisTicketsInterno(page);

  await page.locator('#selector-mostrar button[data-mostrar="cerrados"]').click();

  const contenedor = page.locator('#contenedor-bandejas-trabajo');
  await expect(contenedor.locator('> .col')).toHaveCount(2);
  await ultimaColumnaOcupaAnchoCompleto(page, contenedor);

  const primeraBandeja = contenedor.locator('[data-bandeja]').first();
  await primeraBandeja.click();
  await expect(primeraBandeja).toHaveClass(/stat-card-filtro-activo/);
  await primeraBandeja.click();
  await expect(primeraBandeja).not.toHaveClass(/stat-card-filtro-activo/);
});

// Change: ba-agregar-tipo-ticket-grilla-mistickets (Tarea JKmate #6688). Cubre la capability
// misTicketsInterno/columna-tipo-ticket-grilla: la columna "Tipo" muestra el Tipo Sistema (como
// hoy) y, cuando viene cargado, una segunda línea con el Tipo de Ticket (TIPO_TICKET, vía
// RECLAMOS.COD_TIPO_TICKET -> TIPOS_TICKET) con clase "small text-muted" (armarFilasGrilla() en
// FORM_SCRIPTS.js -- ver design.md, no es un evento ONPINTARCELDA de columna).
test('la columna "Tipo" muestra el Tipo de Ticket en una segunda línea cuando viene cargado', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({ COD_RECLAMO: 9501, NRO_TICKET: 9501, TIPO_SISTEMA: 'GAS', TIPO_TICKET: 'CONSULTA DE USO' }),
  ]);
  await abrirMisTicketsInterno(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '9501' });
  const indiceTipo = await indiceColumnaGrilla(page, 'TIPO');
  const celdaTipo = fila.locator(`td:nth-child(${indiceTipo})`);

  await expect(celdaTipo).toContainText('GAS');
  await expect(celdaTipo.locator('div.small.text-muted', { hasText: 'CONSULTA DE USO' })).toBeVisible();
});

test('la columna "Tipo" no muestra una segunda línea vacía cuando el Tipo de Ticket es nulo', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({ COD_RECLAMO: 9502, NRO_TICKET: 9502, TIPO_SISTEMA: 'GAS', TIPO_TICKET: null }),
  ]);
  await abrirMisTicketsInterno(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '9502' });
  const indiceTipo = await indiceColumnaGrilla(page, 'TIPO');
  const celdaTipo = fila.locator(`td:nth-child(${indiceTipo})`);

  await expect(celdaTipo).toContainText('GAS');
  await expect(celdaTipo.locator('div.small.text-muted')).toHaveCount(0);
});

test('la columna "Tipo" muestra solo el Tipo de Ticket (formato "small text-muted") cuando no hay Tipo Sistema', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({ COD_RECLAMO: 9503, NRO_TICKET: 9503, TIPO_SISTEMA: null, TIPO_TICKET: 'RECLAMO POR FACTURACION' }),
  ]);
  await abrirMisTicketsInterno(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '9503' });
  const indiceTipo = await indiceColumnaGrilla(page, 'TIPO');
  const celdaTipo = fila.locator(`td:nth-child(${indiceTipo})`);

  await expect(celdaTipo.locator('div.small.text-muted', { hasText: 'RECLAMO POR FACTURACION' })).toBeVisible();
  await expect(celdaTipo.locator('span')).toHaveCount(0);
});

test('la columna "Tipo" muestra "-" cuando no llega ni Tipo Sistema ni Tipo de Ticket', async ({ page }) => {
  await mockearWebservice(page, 'PROC_GET_TICKETS_ADMIN_PORTAL', [
    filaTicket({ COD_RECLAMO: 9504, NRO_TICKET: 9504, TIPO_SISTEMA: null, TIPO_TICKET: null }),
  ]);
  await abrirMisTicketsInterno(page);

  const fila = page.locator('#GRID_MISTICKETS tbody tr', { hasText: '9504' });
  const indiceTipo = await indiceColumnaGrilla(page, 'TIPO');
  const celdaTipo = fila.locator(`td:nth-child(${indiceTipo})`);

  await expect(celdaTipo).toHaveText('-');
});

// Change: ba-animar-indicador-selector-tabs -- cubre misTicketsInterno/animacion-indicador-selector-
// vistas sobre las dos instancias de .selector-mostrar-grupo de este formulario
// (#selector-solapas-vista y #selector-mostrar). Compara `left` del indicador contra el
// `offsetLeft` del botón recién activado (vía posicionarIndicadorSelectorMostrar en
// FORM_SCRIPTS.js), no un snapshot visual.
test('selector-solapas-vista: clickear "Mis pendientes" mueve el indicador sobre ese botón y le pasa la clase active', async ({ page }) => {
  await abrirMisTicketsInterno(page);

  const boton = page.locator('#selector-solapas-vista button[data-solapa="mias"]');
  await boton.click();
  await expect(boton).toHaveClass(/active/);

  const { left, offsetLeft, width, offsetWidth } = await page.locator('#selector-solapas-vista').evaluate((grupo, selector) => {
    const indicador = grupo.querySelector('.selector-mostrar-indicador');
    const activo = grupo.querySelector(selector);
    return {
      left: indicador.style.left,
      width: indicador.style.width,
      offsetLeft: activo.offsetLeft + 'px',
      offsetWidth: activo.offsetWidth + 'px',
    };
  }, 'button[data-solapa="mias"]');

  expect(left).toBe(offsetLeft);
  expect(width).toBe(offsetWidth);
});

test('selector-mostrar (Abiertos/Cerrados): clickear "Cerrados" mueve el indicador sobre ese botón y le pasa la clase active', async ({ page }) => {
  await abrirMisTicketsInterno(page);

  const boton = page.locator('#selector-mostrar button[data-mostrar="cerrados"]');
  await boton.click();
  await expect(boton).toHaveClass(/active/);

  const { left, offsetLeft, width, offsetWidth } = await page.locator('#selector-mostrar').evaluate((grupo, selector) => {
    const indicador = grupo.querySelector('.selector-mostrar-indicador');
    const activo = grupo.querySelector(selector);
    return {
      left: indicador.style.left,
      width: indicador.style.width,
      offsetLeft: activo.offsetLeft + 'px',
      offsetWidth: activo.offsetWidth + 'px',
    };
  }, 'button[data-mostrar="cerrados"]');

  expect(left).toBe(offsetLeft);
  expect(width).toBe(offsetWidth);
});
