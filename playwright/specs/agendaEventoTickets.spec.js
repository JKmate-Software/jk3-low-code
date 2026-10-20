const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORM = '-11185-agendaEventoTickets';

function sumarDias(fechaYYYYMMDD, dias) {
  const d = new Date(`${fechaYYYYMMDD}T00:00:00`);
  d.setDate(d.getDate() + dias);
  return d.toISOString().slice(0, 10);
}

async function cerrarAlertaSiVisible(page) {
  const btnCerrar = page.getByRole('button', { name: 'Cerrar' });
  if (await btnCerrar.isVisible().catch(() => false)) await btnCerrar.click();
}

// Guarda el evento del modal ya completado. Este harness no limpia datos entre corridas (ver
// comentarios en cada test) y la celda clickeada puede coincidir con un evento real de la agenda o
// con uno dejado por una corrida anterior — en vez de asumir que la celda está libre, si
// PROC_CHECK_DISPONIB_AGENDAS rechaza por agenda ocupada, reintenta corriendo la fecha un día hacia
// adelante (misma hora) hasta que entre. No cierra el BSAlert() de éxito (el texto exacto varía
// entre alta/edición y algunos tests lo verifican) — quien llama a esta función es responsable de
// cerrarlo con cerrarAlertaSiVisible antes de seguir interactuando con la página.
async function guardarEvento(page, modal, { reintentarSiOcupado = true, maxIntentos = 6 } = {}) {
  for (let intento = 0; intento < maxIntentos; intento++) {
    await page.getByRole('button', { name: 'Guardar Evento' }).click();
    const alertaOcupado = page.getByText(/ya tiene un evento en ese horario/i);
    const resultado = await Promise.race([
      modal.waitFor({ state: 'hidden', timeout: 8000 }).then(() => 'guardado').catch(() => null),
      alertaOcupado.waitFor({ state: 'visible', timeout: 8000 }).then(() => 'ocupado').catch(() => null),
    ]);

    if (resultado === 'guardado') return 'guardado';
    if (resultado === 'ocupado') {
      if (!reintentarSiOcupado) return 'ocupado';
      await cerrarAlertaSiVisible(page);
      const fDesde = modal.locator('#txtFechaDesde');
      const fHasta = modal.locator('#txtFechaHasta');
      await fDesde.fill(sumarDias(await fDesde.inputValue(), 1));
      await fHasta.fill(sumarDias(await fHasta.inputValue(), 1));
      continue;
    }
    throw new Error('guardarEvento: no se resolvió a "guardado" ni a "ocupado" dentro del timeout');
  }
  throw new Error(`guardarEvento: agenda ocupada tras ${maxIntentos} reintentos corriendo la fecha`);
}

test('vista coordinación: ve el panel de agendas con la propia preseleccionada', async ({ page }) => {
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });

  await expect(page.locator('#panelAgendas')).toBeVisible();
  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });

  // Preselección automática de la agenda propia (FORM_onLoad + seleccionarFilaPorCampo).
  await expect(grid.locator('tr.selected, tr.dtr-selected')).toHaveCount(1, { timeout: 5000 });

  // El calendario carga con la agenda ya preseleccionada (sin click manual).
  await expect(page.locator('#calendar')).toBeVisible();
});

test('vista coordinación: puede cambiar a la agenda de otro usuario DE_CREAR sin restricción', async ({ page }) => {
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });

  const filas = grid.locator('table tbody tr');
  const cantidad = await filas.count();
  test.skip(cantidad < 2, 'necesita al menos 2 agendas DE_CREAR en la base de prueba para este caso');

  // Selecciona la segunda fila (una agenda que no es la propia) y confirma que el cambio no se
  // bloquea — la única fila seleccionada pasa a ser esta. DataTables Select está configurado con
  // selector: "td:first-child" (la columna de checkbox que la plataforma agrega sola) -- click en
  // cualquier otra celda no dispara selección.
  await filas.nth(1).locator('td.select-checkbox').click();
  await expect(grid.locator('tr.selected, tr.dtr-selected')).toHaveCount(1);
  await expect(grid.locator('tr.selected, tr.dtr-selected')).toContainText(await filas.nth(1).innerText());
});

test('vista cliente: no ve ningún selector de agenda', async ({ page }) => {
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'cliente' });

  await expect(page.locator('#panelAgendas')).toBeHidden();
  await expect(page.locator('#calendar')).toBeVisible();
});

test('vista cliente: seleccionar un rango en el calendario no abre el modal de nuevo evento', async ({ page }) => {
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'cliente' });

  await expect(page.locator('#calendar')).toBeVisible();
  // FullCalendar renderiza celdas de horario como .fc-slats td.fc-widget-content:not(.fc-axis) en la vista semanal.
  const celda = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').first();
  // Timeout largo: en un browser de test sin cache, el loader de FullCalendar de este formulario
  // encadena 5 scripts locales (core/daygrid/interaction/timegrid/locales) antes de renderizar.
  await expect(celda).toBeAttached({ timeout: 30000 });
  await celda.click();

  await expect(page.locator('#modalNuevoEvento')).not.toBeVisible();
});

test('alta de evento con 2 asistentes: se graba y cada asistente ve el evento en su propio calendario', async ({ page, browser }) => {
  test.setTimeout(90000);
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });
  // Preselección automática ya deja una agenda principal elegida; el evento se crea desde el
  // botón "seleccionar rango" del calendario. Índice alto y propio de este test para no chocar
  // con eventos ya creados por corridas anteriores (no hay limpieza de datos entre corridas).
  const celda = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(15);
  // Timeout largo: en un browser de test sin cache, el loader de FullCalendar de este formulario
  // encadena 5 scripts locales (core/daygrid/interaction/timegrid/locales) antes de renderizar.
  await expect(celda).toBeAttached({ timeout: 30000 });
  await celda.click();

  const modal = page.locator('#modalNuevoEvento');
  await expect(modal).toBeVisible();

  await modal.locator('#btnAgregarAsistente').click();
  await modal.locator('.ddlAsistenteDinamico').nth(0).selectOption({ index: 1 });
  await modal.locator('#btnAgregarAsistente').click();
  await modal.locator('.ddlAsistenteDinamico').nth(1).selectOption({ index: 2 });
  const nombreAsistente1 = await modal.locator('.ddlAsistenteDinamico').nth(0).locator('option:checked').innerText();

  await modal.locator('#txtEvento').fill('Evento de prueba Playwright — alta con asistentes');
  await modal.locator('#txtDescripcion').fill('Generado por playwright/specs/agendaEventoTickets.spec.js');

  // PROC_CHECK_DISPONIB_AGENDAS + PROC_GRABAR_EVENTO + PROC_INS_EVENTO_ASISTENTES corren en cadena;
  // guardarEvento reintenta con otra fecha si la celda elegida resulta estar ocupada.
  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);

  // El asistente ve el evento en SU PROPIO agendaEvento (fila-copia con su propia agenda) — se
  // abre en un contexto de browser aparte para no perder la sesión del coordinador.
  const contextoAsistente = await browser.newContext();
  const paginaAsistente = await contextoAsistente.newPage();
  await abrirFormulario({
    page: paginaAsistente,
    instancia: 'DESARROLLO',
    formulario: '1123910234-agendaEvento',
    rol: 'asistente1',
  });
  await expect(paginaAsistente.locator('#calendar')).toBeVisible();
  await expect(paginaAsistente.locator('.fc-event', { hasText: 'Evento de prueba Playwright' }))
    .toBeVisible({ timeout: 15000 });
  await contextoAsistente.close();
});

test('alta de evento con más de 2 asistentes: no hay tope de cantidad', async ({ page }) => {
  test.setTimeout(90000);
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });
  // Índice propio de este test (ver comentario en el test anterior) para no chocar con eventos
  // ya creados por corridas previas.
  const celda = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(75);
  // Timeout largo: en un browser de test sin cache, el loader de FullCalendar de este formulario
  // encadena 5 scripts locales (core/daygrid/interaction/timegrid/locales) antes de renderizar.
  await expect(celda).toBeAttached({ timeout: 30000 });
  await celda.click();

  const modal = page.locator('#modalNuevoEvento');
  await expect(modal).toBeVisible();

  // 3 asistentes (más de los 2 que permitía la UI vieja) — cada click agrega una fila nueva, sin
  // ningún tope numérico en el JS ni en el HTML del modal.
  await modal.locator('#btnAgregarAsistente').click();
  await modal.locator('.ddlAsistenteDinamico').nth(0).selectOption({ index: 1 });
  await modal.locator('#btnAgregarAsistente').click();
  await modal.locator('.ddlAsistenteDinamico').nth(1).selectOption({ index: 2 });
  await modal.locator('#btnAgregarAsistente').click();
  await modal.locator('.ddlAsistenteDinamico').nth(2).selectOption({ index: 3 });
  await expect(modal.locator('.ddlAsistenteDinamico')).toHaveCount(3);

  await modal.locator('#txtEvento').fill('Evento de prueba Playwright — 3 asistentes');
  await modal.locator('#txtDescripcion').fill('Generado por playwright/specs/agendaEventoTickets.spec.js');

  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);

  // Este harness de Playwright no tiene forma de consultar la base (ver NOTA más abajo) para
  // confirmar directamente las N+1 filas en EVENTOS/EVENTOS_USUARIOS — se verifica el mismo hecho
  // indirectamente reabriendo el evento: si PROC_GET_EVENTO_ASISTENTES devuelve las 3 filas al
  // editar, es porque PROC_INS_EVENTO_ASISTENTES las grabó bien al guardar.
  await page.locator('.fc-event', { hasText: 'Evento de prueba Playwright — 3 asistentes' }).click();
  const modalEditar = page.locator('#modalNuevoEvento');
  await expect(modalEditar).toBeVisible();
  await expect(modalEditar.locator('.ddlAsistenteDinamico')).toHaveCount(3);
});

test('intento de guardar con un asistente sin disponibilidad: el guardado se bloquea', async ({ page }) => {
  test.setTimeout(90000);
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });

  // Índice propio de este test (ver comentario en el test anterior) para no chocar con eventos
  // ya creados por corridas previas.
  const celda = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(35);
  // Timeout largo: en un browser de test sin cache, el loader de FullCalendar de este formulario
  // encadena 5 scripts locales (core/daygrid/interaction/timegrid/locales) antes de renderizar.
  await expect(celda).toBeAttached({ timeout: 30000 });

  // Primer evento, mismo horario para la agenda principal. guardarEvento puede haber corrido la
  // fecha si esta celda ya estaba ocupada — se leen fecha/hora FINALES del modal recién guardado,
  // no las que tenía antes de guardar.
  await celda.click();
  let modal = page.locator('#modalNuevoEvento');
  await modal.locator('#txtEvento').fill('Evento de prueba Playwright — ocupa horario');
  await modal.locator('#txtDescripcion').fill('Genera el conflicto para el siguiente caso');
  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);
  const fechaDesde = await modal.locator('#txtFechaDesde').inputValue();
  const horaDesde = await modal.locator('#txtHoraDesde').inputValue();
  const fechaHasta = await modal.locator('#txtFechaHasta').inputValue();
  const horaHasta = await modal.locator('#txtHoraHasta').inputValue();

  // Segundo evento en la MISMA agenda principal y el MISMO horario -> PROC_CHECK_DISPONIB_AGENDAS
  // debe devolver DISPONIBLE=0 para esa agenda, y el guardado no debe llegar a grabar nada. Abre
  // el modal desde OTRA celda (la que acabamos de ocupar ya tiene el evento del paso anterior
  // encima, bloqueando el click a la celda de fondo) y fuerza fecha/hora idénticas al primero.
  const celda2 = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(16);
  await celda2.click();
  modal = page.locator('#modalNuevoEvento');
  await modal.locator('#txtEvento').fill('Evento de prueba Playwright — debería rechazarse');
  await modal.locator('#txtDescripcion').fill('No debería llegar a grabarse');
  await modal.locator('#txtFechaDesde').fill(fechaDesde);
  await modal.locator('#txtHoraDesde').fill(horaDesde);
  await modal.locator('#txtFechaHasta').fill(fechaHasta);
  await modal.locator('#txtHoraHasta').fill(horaHasta);

  // Este guardado SÍ debe rechazarse (es el caso que el test verifica) — sin reintento.
  const resultado = await guardarEvento(page, modal, { reintentarSiOcupado: false });
  expect(resultado).toBe('ocupado');
  await expect(page.getByText(/ya tiene un evento en ese horario/i)).toBeVisible();
  await expect(modal).toBeVisible();
});

test('edición de un evento existente: guarda sin error y refleja el cambio de asistentes', async ({ page }) => {
  test.setTimeout(90000);
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });
  const celda = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(55); // índice propio, no choca con los otros tests ni con corridas previas
  // Timeout largo: en un browser de test sin cache, el loader de FullCalendar de este formulario
  // encadena 5 scripts locales (core/daygrid/interaction/timegrid/locales) antes de renderizar.
  await expect(celda).toBeAttached({ timeout: 30000 });

  await celda.click();
  let modal = page.locator('#modalNuevoEvento');
  await expect(modal.locator('#txtDescripcion')).toHaveAttribute('rows', '6');
  await modal.locator('#btnAgregarAsistente').click();
  await modal.locator('.ddlAsistenteDinamico').nth(0).selectOption({ index: 1 });
  await modal.locator('#txtEvento').fill('Evento de prueba Playwright — a editar');
  await modal.locator('#txtDescripcion').fill('Versión original');
  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);

  // Reabre el mismo evento (único con ese título en el rango visible) y cambia el asistente.
  await page.locator('.fc-event', { hasText: 'Evento de prueba Playwright — a editar' }).click();
  modal = page.locator('#modalNuevoEvento');
  await expect(modal).toBeVisible();
  await expect(modal.locator('#txtDescripcion')).toHaveValue('Versión original');
  await expect(modal.locator('#txtDescripcion')).toHaveAttribute('rows', '6');

  // Precarga sin tope: debe haber exactamente 1 fila ya cargada (la que se guardó antes).
  await expect(modal.locator('.ddlAsistenteDinamico')).toHaveCount(1);
  await modal.locator('.btnQuitarAsistente').first().click(); // quita el asistente precargado
  await modal.locator('#btnAgregarAsistente').click();
  await modal.locator('.ddlAsistenteDinamico').nth(0).selectOption({ index: 2 }); // agrega uno distinto
  await modal.locator('#txtDescripcion').fill('Versión editada por el test');
  await guardarEvento(page, modal);

  await expect(page.getByText('Evento actualizado exitosamente')).toBeVisible({ timeout: 5000 });
});

test('vista cliente: no pinta eventos marcados como internos, solo los no internos', async ({ page, browser }) => {
  test.setTimeout(90000);
  // Ticket real ya usado por otros tests de este spec (#74593, cliente PRUEBASTICKET/COD_CLIENTE
  // 501870, ver credenciales.porFormulario en playwright/local/DESARROLLO.json) — reutilizarlo evita
  // depender de datos que no existen en la base de prueba.
  const NRO_TICKET = '74593';

  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });
  // `nroTicket` en la URL taguea el evento nuevo con COD_RECLAMO (mismo mecanismo que agendaEvento,
  // ver design.md del change flc-agendaeventotickets) — no decide la vista, solo el dato del evento.
  const urlConTicket = new URL(page.url());
  urlConTicket.searchParams.set('nroTicket', NRO_TICKET);
  await page.goto(urlConTicket.toString(), { waitUntil: 'networkidle' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });

  // Índices propios de este test (ver comentario en los tests anteriores) para no chocar con
  // eventos ya creados por otros tests ni por corridas previas.
  const celdaInterno = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(95);
  const celdaNoInterno = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(96);
  // Timeout largo: en un browser de test sin cache, el loader de FullCalendar de este formulario
  // encadena 5 scripts locales (core/daygrid/interaction/timegrid/locales) antes de renderizar.
  await expect(celdaInterno).toBeAttached({ timeout: 30000 });

  await celdaInterno.click();
  let modal = page.locator('#modalNuevoEvento');
  await expect(modal).toBeVisible();
  await modal.locator('#txtEvento').fill('Evento de prueba Playwright — interno');
  await modal.locator('#txtDescripcion').fill('No debe verse en la vista de cliente');
  await modal.locator('#chkInterno').check();
  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);

  await celdaNoInterno.click();
  modal = page.locator('#modalNuevoEvento');
  await expect(modal).toBeVisible();
  await modal.locator('#txtEvento').fill('Evento de prueba Playwright — no interno');
  await modal.locator('#txtDescripcion').fill('Sí debe verse en la vista de cliente');
  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);

  // El cliente del ticket (PRUEBASTICKET) ve su calendario en un contexto de browser aparte para no
  // perder la sesión del coordinador.
  const contextoCliente = await browser.newContext();
  const paginaCliente = await contextoCliente.newPage();
  await abrirFormulario({ page: paginaCliente, instancia: 'DESARROLLO', formulario: FORM, rol: 'cliente' });
  await expect(paginaCliente.locator('#calendar')).toBeVisible();
  await expect(paginaCliente.locator('.fc-event', { hasText: 'Evento de prueba Playwright — no interno' }))
    .toBeVisible({ timeout: 15000 });
  await expect(paginaCliente.locator('.fc-event', { hasText: 'Evento de prueba Playwright — interno' }))
    .not.toBeVisible();
  await contextoCliente.close();
});

test('evento creado con ticket asociado (?nroTicket=): el calendario muestra el título con el prefijo del ticket', async ({ page }) => {
  test.setTimeout(90000);
  const NRO_TICKET = '74593';
  const TITULO = 'Evento de prueba Playwright — con ticket prefijo';

  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });
  const urlConTicket = new URL(page.url());
  urlConTicket.searchParams.set('nroTicket', NRO_TICKET);
  await page.goto(urlConTicket.toString(), { waitUntil: 'networkidle' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });

  // Índice propio de este test (ver comentario en los tests anteriores) para no chocar con
  // eventos ya creados por otros tests ni por corridas previas.
  const celda = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(115);
  // Timeout largo: en un browser de test sin cache, el loader de FullCalendar de este formulario
  // encadena 5 scripts locales (core/daygrid/interaction/timegrid/locales) antes de renderizar.
  await expect(celda).toBeAttached({ timeout: 30000 });
  await celda.click();

  const modal = page.locator('#modalNuevoEvento');
  await expect(modal).toBeVisible();
  await modal.locator('#txtEvento').fill(TITULO);
  await modal.locator('#txtDescripcion').fill('Verifica el prefijo de ticket en el título del calendario');
  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);

  await expect(page.locator('.fc-event', { hasText: `#${NRO_TICKET} - ` }).filter({ hasText: TITULO }))
    .toBeVisible({ timeout: 15000 });
});

test('modal de evento con ticket asociado (vista coordinación): muestra ticket, cliente y el botón "Ver ticket"', async ({ page }) => {
  test.setTimeout(90000);
  const NRO_TICKET = '74593';
  const TITULO = 'Evento de prueba Playwright — modal ticket coordinacion';

  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });
  const urlConTicket = new URL(page.url());
  urlConTicket.searchParams.set('nroTicket', NRO_TICKET);
  await page.goto(urlConTicket.toString(), { waitUntil: 'networkidle' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });

  const celda = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(116);
  await expect(celda).toBeAttached({ timeout: 30000 });
  await celda.click();

  const modal = page.locator('#modalNuevoEvento');
  await expect(modal).toBeVisible();
  await modal.locator('#txtEvento').fill(TITULO);
  await modal.locator('#txtDescripcion').fill('Verifica campos de ticket en la modal, vista coordinación');
  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);

  await page.locator('.fc-event', { hasText: TITULO }).click();
  const modalEditar = page.locator('#modalNuevoEvento');
  await expect(modalEditar).toBeVisible();

  await expect(modalEditar.locator('#filaTicketAsociado')).toBeVisible();
  await expect(modalEditar.locator('#txtNroTicket')).toHaveValue(NRO_TICKET);
  await expect(modalEditar.locator('#txtClienteTicket')).not.toHaveValue('');
  await expect(modalEditar.locator('#btnVerTicket')).toBeVisible();
});

test('modal de evento con ticket asociado (vista cliente): muestra ticket y cliente, SIN el botón "Ver ticket"', async ({ page, browser }) => {
  test.setTimeout(90000);
  const NRO_TICKET = '74593';
  const TITULO = 'Evento de prueba Playwright — modal ticket cliente';

  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });
  const urlConTicket = new URL(page.url());
  urlConTicket.searchParams.set('nroTicket', NRO_TICKET);
  await page.goto(urlConTicket.toString(), { waitUntil: 'networkidle' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });

  const celda = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(117);
  await expect(celda).toBeAttached({ timeout: 30000 });
  await celda.click();

  const modal = page.locator('#modalNuevoEvento');
  await expect(modal).toBeVisible();
  await modal.locator('#txtEvento').fill(TITULO);
  await modal.locator('#txtDescripcion').fill('Verifica campos de ticket en la modal, vista cliente');
  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);

  // El cliente del ticket (PRUEBASTICKET) ve su calendario en un contexto de browser aparte, igual
  // que el resto de los tests de vista cliente de este spec.
  const contextoCliente = await browser.newContext();
  const paginaCliente = await contextoCliente.newPage();
  await abrirFormulario({ page: paginaCliente, instancia: 'DESARROLLO', formulario: FORM, rol: 'cliente' });
  await expect(paginaCliente.locator('.fc-event', { hasText: TITULO })).toBeVisible({ timeout: 15000 });
  await paginaCliente.locator('.fc-event', { hasText: TITULO }).click();

  const modalCliente = paginaCliente.locator('#modalNuevoEvento');
  await expect(modalCliente).toBeVisible();
  await expect(modalCliente.locator('#filaTicketAsociado')).toBeVisible();
  await expect(modalCliente.locator('#txtNroTicket')).toHaveValue(NRO_TICKET);
  await expect(modalCliente.locator('#txtClienteTicket')).not.toHaveValue('');
  await expect(modalCliente.locator('#btnVerTicket')).toBeHidden();

  await contextoCliente.close();
});

test('modal de evento sin ticket asociado: no muestra los campos de ticket ni el botón "Ver ticket"', async ({ page }) => {
  test.setTimeout(90000);
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });

  const celda = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(118);
  await expect(celda).toBeAttached({ timeout: 30000 });
  await celda.click();

  const modal = page.locator('#modalNuevoEvento');
  await expect(modal).toBeVisible();
  // Sin ticket asociado: los campos no deberían mostrarse ni siquiera en el alta.
  await expect(modal.locator('#filaTicketAsociado')).toBeHidden();
  await expect(modal.locator('#btnVerTicket')).toBeHidden();

  await modal.locator('#txtEvento').fill('Evento de prueba Playwright — sin ticket');
  await modal.locator('#txtDescripcion').fill('Verifica que no aparecen campos de ticket sin COD_RECLAMO');
  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);

  await page.locator('.fc-event', { hasText: 'Evento de prueba Playwright — sin ticket' }).click();
  const modalEditar = page.locator('#modalNuevoEvento');
  await expect(modalEditar).toBeVisible();
  await expect(modalEditar.locator('#filaTicketAsociado')).toBeHidden();
  await expect(modalEditar.locator('#txtNroTicket')).toHaveValue('');
  await expect(modalEditar.locator('#txtClienteTicket')).toHaveValue('');
  await expect(modalEditar.locator('#btnVerTicket')).toBeHidden();
});

test('finalizar evento: el botón marca el evento como realizado y lo pinta de verde en el calendario', async ({ page }) => {
  test.setTimeout(90000);
  const TITULO = 'Evento de prueba Playwright — a finalizar';

  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });

  // Índice propio de este test (ver comentario en los tests anteriores) para no chocar con
  // eventos ya creados por otros tests ni por corridas previas.
  const celda = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(130);
  // Timeout largo: en un browser de test sin cache, el loader de FullCalendar de este formulario
  // encadena 5 scripts locales (core/daygrid/interaction/timegrid/locales) antes de renderizar.
  await expect(celda).toBeAttached({ timeout: 30000 });
  await celda.click();

  const modal = page.locator('#modalNuevoEvento');
  await expect(modal).toBeVisible();
  await modal.locator('#txtEvento').fill(TITULO);
  await modal.locator('#txtDescripcion').fill('Verifica que "Finalizar evento" marca REALIZADO=1 y pinta el evento de verde');
  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);

  const evento = page.locator('.fc-event', { hasText: TITULO });
  await expect(evento).toBeVisible({ timeout: 15000 });
  // Color propio de la agenda (AGENDA_EVENTOS.COLORWEB) antes de finalizar — no debería coincidir
  // con el verde reservado para eventos finalizados (#c8e6c9 = rgb(200, 230, 201)).
  await expect(evento).not.toHaveCSS('background-color', 'rgb(200, 230, 201)');

  await evento.click();
  const modalEditar = page.locator('#modalNuevoEvento');
  await expect(modalEditar).toBeVisible();
  await expect(modalEditar.locator('#btnFinalizarEvento')).toBeVisible();

  await modalEditar.locator('#btnFinalizarEvento').click();
  await expect(modalEditar).toBeHidden();

  // cargarEventos() recarga el calendario tras finalizar — el mismo evento ahora se pinta de verde.
  await expect(page.locator('.fc-event', { hasText: TITULO }))
    .toHaveCSS('background-color', 'rgb(200, 230, 201)', { timeout: 15000 });
});

test('reabrir un evento ya finalizado: el botón "Finalizar evento" no está visible', async ({ page }) => {
  test.setTimeout(90000);
  const TITULO = 'Evento de prueba Playwright — ya finalizado';

  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });

  // Índice propio de este test (ver comentario en los tests anteriores) para no chocar con
  // eventos ya creados por otros tests ni por corridas previas.
  const celda = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(131);
  await expect(celda).toBeAttached({ timeout: 30000 });
  await celda.click();

  const modal = page.locator('#modalNuevoEvento');
  await expect(modal).toBeVisible();
  await modal.locator('#txtEvento').fill(TITULO);
  await modal.locator('#txtDescripcion').fill('Se finaliza antes de reabrir, para verificar que el botón queda oculto');
  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);

  const evento = page.locator('.fc-event', { hasText: TITULO });
  await expect(evento).toBeVisible({ timeout: 15000 });
  await evento.click();

  let modalEditar = page.locator('#modalNuevoEvento');
  await expect(modalEditar).toBeVisible();
  await expect(modalEditar.locator('#btnFinalizarEvento')).toBeVisible();
  await modalEditar.locator('#btnFinalizarEvento').click();
  await expect(modalEditar).toBeHidden();

  // Reabre el mismo evento, ya finalizado — el botón no debe volver a aparecer.
  await page.locator('.fc-event', { hasText: TITULO }).click();
  modalEditar = page.locator('#modalNuevoEvento');
  await expect(modalEditar).toBeVisible();
  await expect(modalEditar.locator('#btnFinalizarEvento')).toBeHidden();
});

test('modal de evento con ticket asociado: el campo Contacto muestra el contacto del ticket', async ({ page }) => {
  test.setTimeout(90000);
  const NRO_TICKET = '74593';
  const TITULO = 'Evento de prueba Playwright — modal contacto ticket';

  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORM, rol: 'coordinador' });
  const urlConTicket = new URL(page.url());
  urlConTicket.searchParams.set('nroTicket', NRO_TICKET);
  await page.goto(urlConTicket.toString(), { waitUntil: 'networkidle' });

  const grid = page.locator('#GRIDAGENDAS');
  await expect(grid.locator('table tbody tr').first()).toBeAttached({ timeout: 15000 });

  const celda = page.locator('.fc-slats td.fc-widget-content:not(.fc-axis)').nth(132);
  await expect(celda).toBeAttached({ timeout: 30000 });
  await celda.click();

  const modal = page.locator('#modalNuevoEvento');
  await expect(modal).toBeVisible();
  await modal.locator('#txtEvento').fill(TITULO);
  await modal.locator('#txtDescripcion').fill('Verifica que #txtContactoTicket se completa con PROC_GET_INFO_TICKET_PORTAL.CONTACTO');
  await guardarEvento(page, modal);
  await cerrarAlertaSiVisible(page);

  await page.locator('.fc-event', { hasText: TITULO }).click();
  const modalEditar = page.locator('#modalNuevoEvento');
  await expect(modalEditar).toBeVisible();

  await expect(modalEditar.locator('#filaTicketAsociado')).toBeVisible();
  // Mismo criterio que #txtClienteTicket más arriba: el dato viene de PROC_GET_INFO_TICKET_PORTAL
  // para el ticket real de prueba (#74593, ver credenciales.porFormulario) — se verifica que se
  // completó sin fijar el valor exacto (dato de la base de prueba, puede variar entre entornos).
  await expect(modalEditar.locator('#txtContactoTicket')).not.toHaveValue('');
});

// NOTA: "Evento marcado interno con COD_RECLAMO no genera fila en MENSAJES_CLIENTES/
// DET_RECLAMOS_CLIENTES" (tasks.md 5.1) no se cubre acá — este harness de Playwright no tiene
// forma de consultar la base (no hay helper de DB en playwright/helpers/, a diferencia de
// abrirFormulario para UI), así que no puede verificar la NO inserción de esas filas de forma
// automatizada. Queda como parte de la verificación manual/Claude in Chrome (secciones 6 y 7).

test('agendaEvento (formulario existente) sigue funcionando igual — regresión', async ({ page }) => {
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: '1123910234-agendaEvento', rol: 'coordinador' });

  await expect(page.locator('#calendar')).toBeVisible();
  await expect(page.locator('#GRIDAGENDA')).toBeVisible();
  await expect(page.locator('#GRIDAGENDA table tbody tr').first()).toBeAttached({ timeout: 15000 });
});
