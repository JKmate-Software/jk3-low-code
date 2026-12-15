const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig, gotoConReintento } = require('../helpers/login');

// Change: ba-resaltar-sabado-domingo-calendario-agenda-eventos (ver openspec/changes/
// ba-resaltar-sabado-domingo-calendario-agenda-eventos). Cubre la capability
// agendaEventoTickets/resaltar-fin-de-semana-calendario sobre 170421186-agendaEventoTickets:
// fondo gris claro (#f5f5f5) en las columnas de sábado/domingo del CONTROL_CALENDARIO_MODAL
// (FullCalendar v4), inyectado vía <style id="estiloFinDeSemanaCalendario"> dentro de
// iniciarAgendaEventoTickets() (eventos/170421186-FORM_SCRIPTS.js).
//
// Nota sobre el color: durante la implementación se verificó (ver design.md - Risks/Trade-offs)
// que `.fc-today` en este formulario en realidad renderiza #fcf8e3 (crema), no gris -- la
// plantilla "Portal de Tickets" (COD_PLANTILLA_JK3 170424) no trae ningún CSS global que lo
// sobrescriba. El desarrollador confirmó usar #f5f5f5 para el fin de semana de todos modos, así
// que este spec NO compara contra fc-today -- verifica el valor absoluto del gris y que fc-today
// no se ve afectado cuando cae en sábado/domingo.
//
// Mocks de webservice (mismo patrón que dashboardTicketsCliente.spec.js): BAUTISTAR (COD_USUARIO
// 34, agenda propia COD_AGENDA_EVENTO 1001363 -- confirmado contra la base de DESARROLLO) no es
// cliente y tiene agenda propia, así que el formulario autoselecciona esa agenda y dispara
// cargarEventos() solo. Se mockean las 3 llamadas de la secuencia de carga para no depender del
// día de la semana real ni de datos preexistentes en la base.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421186-agendaEventoTickets';
const COD_USUARIO_BAUTISTAR = 34;
const COD_AGENDA_BAUTISTAR = 1001363;
const GRIS_FIN_DE_SEMANA = 'rgb(245, 245, 245)'; // #f5f5f5
const COLOR_EVENTO_PRUEBA = '#ff5722';
const RGB_COLOR_EVENTO_PRUEBA = 'rgb(255, 87, 34)';

function pad(n) { return String(n).padStart(2, '0'); }
function formatoFecha(d) { return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`; }

// Lunes de la semana que contiene `referencia` (firstDay: 1 en la config del calendario).
function lunesDeEstaSemana(referencia) {
  const dia = referencia.getDay(); // 0=domingo ... 6=sábado
  const diffHastaLunes = dia === 0 ? -6 : 1 - dia;
  const lunes = new Date(referencia);
  lunes.setDate(referencia.getDate() + diffHastaLunes);
  return lunes;
}

function sumarDias(fecha, dias) {
  const copia = new Date(fecha);
  copia.setDate(copia.getDate() + dias);
  return copia;
}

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

async function mockearCargaBase(page, eventos) {
  await mockearWebservice(page, 'PROC_GET_AGENDA_EVENT_DE_CREAR', [
    { COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, COD_USUARIO: COD_USUARIO_BAUTISTAR, NOMBRE: 'Bautista Rodriguez' },
  ]);
  await mockearWebservice(page, 'PROC_GET_EVT_X_USU_TICKETS', eventos);
}

async function abrirAgenda(page, eventos) {
  await mockearCargaBase(page, eventos || []);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await expect(page.locator('#calendar .fc-view')).toBeVisible();
}

test.describe('resaltado de fin de semana en el calendario', () => {
  test('en vista semanal, sábado y domingo tienen fondo gris claro (#f5f5f5) y un día de semana no', async ({ page }) => {
    await abrirAgenda(page);

    const celdaSabado = page.locator('.fc-time-grid .fc-bg td.fc-sat').first();
    const celdaDomingo = page.locator('.fc-time-grid .fc-bg td.fc-sun').first();
    const celdaLunes = page.locator('.fc-time-grid .fc-bg td.fc-mon').first();
    const headerSabado = page.locator('.fc-day-header.fc-sat').first();
    const headerDomingo = page.locator('.fc-day-header.fc-sun').first();

    await expect(celdaSabado).toHaveCSS('background-color', GRIS_FIN_DE_SEMANA);
    await expect(celdaDomingo).toHaveCSS('background-color', GRIS_FIN_DE_SEMANA);
    await expect(headerSabado).toHaveCSS('background-color', GRIS_FIN_DE_SEMANA);
    await expect(headerDomingo).toHaveCSS('background-color', GRIS_FIN_DE_SEMANA);

    const fondoLunes = await celdaLunes.evaluate((el) => getComputedStyle(el).backgroundColor);
    expect(fondoLunes).not.toBe(GRIS_FIN_DE_SEMANA);
  });

  test('si el día actual (fc-today) cae en sábado o domingo, conserva su propio color y no el gris de fin de semana', async ({ page }) => {
    await abrirAgenda(page);

    const hoyEsFinDeSemana = await page.evaluate(() => {
      const dia = new Date().getDay();
      return dia === 0 || dia === 6;
    });
    test.skip(!hoyEsFinDeSemana, 'El día actual no es sábado ni domingo en esta corrida -- no aplica el escenario "Día actual no se ve afectado".');

    const celdaHoy = page.locator('.fc-time-grid .fc-bg td.fc-today').first();
    await expect(celdaHoy).not.toHaveCSS('background-color', GRIS_FIN_DE_SEMANA);
  });

  test('un evento agendado un sábado conserva su color propio, sin quedar tapado por el gris de la columna', async ({ page }) => {
    const hoy = new Date();
    const lunes = lunesDeEstaSemana(hoy);
    const sabado = sumarDias(lunes, 5);
    const fechaSabado = formatoFecha(sabado);

    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999001,
      NOMBRE_EVENTO: 'Evento de prueba fin de semana',
      FECHA_HORA_INICIO: `${fechaSabado}T10:00:00`,
      FECHA_HORA_FIN: `${fechaSabado}T11:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
    }]);

    const evento = page.locator('.fc-event', { hasText: 'Evento de prueba fin de semana' }).first();
    await expect(evento).toBeVisible();
    await expect(evento).toHaveCSS('background-color', RGB_COLOR_EVENTO_PRUEBA);
  });

  test('en vista mensual, las columnas de sábado y domingo tienen fondo gris claro', async ({ page }) => {
    await abrirAgenda(page);

    await page.getByRole('button', { name: 'Mensual' }).click();
    await expect(page.locator('.fc-dayGridMonth-view')).toBeVisible();

    const celdaSabado = page.locator('.fc-day-grid td.fc-day.fc-sat').first();
    const celdaDomingo = page.locator('.fc-day-grid td.fc-day.fc-sun').first();
    const headerSabado = page.locator('.fc-day-header.fc-sat').first();

    await expect(celdaSabado).toHaveCSS('background-color', GRIS_FIN_DE_SEMANA);
    await expect(celdaDomingo).toHaveCSS('background-color', GRIS_FIN_DE_SEMANA);
    await expect(headerSabado).toHaveCSS('background-color', GRIS_FIN_DE_SEMANA);
  });

  test('en vista diaria posicionada en un sábado, la columna tiene fondo gris claro', async ({ page }) => {
    await abrirAgenda(page);

    // Avanza día por día (máx. 6 clicks) hasta llegar a un sábado, usando la navegación propia
    // del formulario (#linkSiguiente) -- los customButtons de FullCalendar no exponen "ir a fecha".
    await page.getByRole('button', { name: 'Diario' }).click();
    await expect(page.locator('.fc-timeGridDay-view')).toBeVisible();

    for (let i = 0; i < 6; i++) {
      const esSabado = await page.locator('.fc-time-grid .fc-bg td.fc-sat').count();
      if (esSabado > 0) break;
      await page.locator('#linkSiguiente').click();
      await page.waitForLoadState('networkidle');
    }

    const celdaSabado = page.locator('.fc-time-grid .fc-bg td.fc-sat').first();
    await expect(celdaSabado).toHaveCSS('background-color', GRIS_FIN_DE_SEMANA);
  });
});

// Change: ba-agenda-tickets-slot-30-min (ver openspec/changes/ba-agenda-tickets-slot-30-min).
// Cubre la capability agendaEventoTickets/intervalo-slots-agenda: slotDuration pasó de
// "00:10:00" a "00:30:00" en iniciarAgendaEventoTickets() -- la grilla horaria debe mostrar
// una fila cada 30 minutos entre minTime (07:00) y maxTime (20:00), en vistas semanal y diaria,
// sin romper la selección/creación de eventos.
function minutosDesdeDataTime(dataTime) {
  const [horas, minutos] = dataTime.split(':').map(Number);
  return horas * 60 + minutos;
}

async function obtenerFilasDeSlots(page) {
  return page.locator('.fc-time-grid .fc-slats tr[data-time]').evaluateAll(
    (filas) => filas.map((fila) => fila.getAttribute('data-time'))
  );
}

function verificarCadenciaDe30Minutos(dataTimes) {
  expect(dataTimes.length).toBeGreaterThan(0);
  expect(dataTimes[0]).toBe('07:00:00');

  for (let i = 1; i < dataTimes.length; i++) {
    const diferencia = minutosDesdeDataTime(dataTimes[i]) - minutosDesdeDataTime(dataTimes[i - 1]);
    expect(diferencia).toBe(30);
  }

  const ultimoMinuto = minutosDesdeDataTime(dataTimes[dataTimes.length - 1]);
  expect(ultimoMinuto).toBeLessThan(minutosDesdeDataTime('20:00:00'));

  // Sin filas intermedias cada 10 minutos: ningún data-time debe terminar en un múltiplo de 10
  // que no sea también múltiplo de 30 (ej. "07:10:00", "07:20:00").
  dataTimes.forEach((dataTime) => {
    expect(minutosDesdeDataTime(dataTime) % 30).toBe(0);
  });
}

test.describe('intervalo de slots de la grilla horaria (30 minutos)', () => {
  test('en vista semanal, la grilla muestra una fila cada 30 minutos entre 07:00 y 20:00', async ({ page }) => {
    await abrirAgenda(page);

    const dataTimes = await obtenerFilasDeSlots(page);
    verificarCadenciaDe30Minutos(dataTimes);
  });

  test('en vista diaria, la grilla muestra la misma cadencia de 30 minutos entre 07:00 y 20:00', async ({ page }) => {
    await abrirAgenda(page);

    await page.getByRole('button', { name: 'Diario' }).click();
    await expect(page.locator('.fc-timeGridDay-view')).toBeVisible();

    const dataTimes = await obtenerFilasDeSlots(page);
    verificarCadenciaDe30Minutos(dataTimes);
  });

  test('seleccionar un rango sobre la grilla sigue abriendo el modal de nuevo evento', async ({ page }) => {
    await abrirAgenda(page);

    const filas = page.locator('.fc-time-grid .fc-slats tr[data-time]');
    const primeraFila = filas.first();
    const segundaFila = filas.nth(1);

    // nth(0) es la columna del eje horario (fc-axis), no un día -- la primera columna de día
    // real es nth(1) (lunes, firstDay: 1 en la config del calendario).
    const columnaDelDia = page.locator('.fc-time-grid .fc-bg td.fc-widget-content').nth(1);
    const cajaColumna = await columnaDelDia.boundingBox();
    const cajaFilaInicio = await primeraFila.boundingBox();
    const cajaFilaFin = await segundaFila.boundingBox();

    expect(cajaColumna).not.toBeNull();
    expect(cajaFilaInicio).not.toBeNull();
    expect(cajaFilaFin).not.toBeNull();

    const x = cajaColumna.x + cajaColumna.width / 2;
    const yInicio = cajaFilaInicio.y + cajaFilaInicio.height / 2;
    const yFin = cajaFilaFin.y + cajaFilaFin.height / 2;

    await page.mouse.move(x, yInicio);
    await page.mouse.down();
    await page.mouse.move(x, yFin, { steps: 5 });
    await page.mouse.up();

    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
  });
});

// Change: ba-agenda-tickets-unificar-panel-calendario (ver openspec/changes/
// ba-agenda-tickets-unificar-panel-calendario). Cubre la capability agendaEventoTickets/
// panel-unificado-calendario: header de navegación + calendario + botones de vista agrupados en
// el PANEL "panelCalendarioAgenda", y no-regresión de click en evento/cambio de vista.
test.describe('panel unificado del calendario (header, botones de vista y no-regresión)', () => {
  test('el header del panel agrupa título, navegación de fecha y los 3 botones de vista', async ({ page }) => {
    await abrirAgenda(page);

    await expect(page.locator('#panelCalendarioAgenda-TITLE')).toHaveText('Calendario');
    await expect(page.locator('#panelCalendarioAgenda #navFechaCalendario')).toBeVisible();
    await expect(page.getByRole('button', { name: 'Mensual' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Semanal' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Diario' })).toBeVisible();
  });

  test('los 3 botones de vista cambian correctamente entre mensual, semanal y diaria', async ({ page }) => {
    await abrirAgenda(page);
    await expect(page.locator('.fc-timeGridWeek-view')).toBeVisible();

    await page.getByRole('button', { name: 'Mensual' }).click();
    await expect(page.locator('.fc-dayGridMonth-view')).toBeVisible();

    await page.getByRole('button', { name: 'Diario' }).click();
    await expect(page.locator('.fc-timeGridDay-view')).toBeVisible();

    await page.getByRole('button', { name: 'Semanal' }).click();
    await expect(page.locator('.fc-timeGridWeek-view')).toBeVisible();
  });

  test('click en un evento existente sigue abriendo el modal en modo edición', async ({ page }) => {
    const fechaHoy = formatoFecha(new Date());

    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999002,
      NOMBRE_EVENTO: 'Evento existente de prueba',
      FECHA_HORA_INICIO: `${fechaHoy}T10:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T11:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
    }]);

    // Registrado DESPUÉS de abrirAgenda (que ya dejó sus propios mocks de carga base
    // escuchando sobre el mismo endpoint): un handler de página más nuevo se evalúa ANTES que
    // uno más viejo, y `route.continue()` en un handler que no matchea manda la request directo
    // a la red real sin darle la oportunidad a un handler más viejo de interceptarla -- por eso
    // va al final (no antes de abrirAgenda) y resuelve ambos métodos en un único handler (si
    // estuvieran en dos `mockearWebservice` separados, el último registrado "se come" las
    // requests del otro antes de que éste llegue a verlas).
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVENTO_X_CODIGO')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({
            resultado: {
              Table: [{
                COD_AGENDA: COD_AGENDA_BAUTISTAR,
                EVENTO: 'Evento existente de prueba',
                DESCRIPCION: 'Descripción de prueba',
                TIEMPO_AVISO: 10,
                INTERNO: 0,
                FECHA_EVENTO: `${fechaHoy}T10:00:00`,
                FECHA_HASTA: `${fechaHoy}T11:00:00`,
                TODO_DIA: 0,
                REALIZADO: 0,
              }],
            },
            codError: 0, error: '', tipo: 'dataset',
          }),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVENTO_ASISTENTES')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.continue();
    });

    await page.locator('.fc-event', { hasText: 'Evento existente de prueba' }).first().click();

    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
    await expect(page.locator('#modalNuevoEventoLabel')).toHaveText('Editar Evento');
  });
});

// Change: ba-agenda-eventos-tickets-ventana-modoabm-scroll (ver openspec/changes/
// ba-agenda-eventos-tickets-ventana-modoabm-scroll). Cubre las 3 capabilities del change:
// agendaEventoTickets/apertura-ticket-ventana-nueva, panel-unificado-calendario (requisito agregado
// de scroll vertical de página) y vista-embebida-modoabm.
function generarAgendas(cantidad) {
  var agendas = [];
  for (var i = 1; i <= cantidad; i++) {
    agendas.push({ COD_AGENDA_EVENTO: 2000 + i, COD_USUARIO: 9000 + i, NOMBRE: 'Agenda de prueba ' + i });
  }
  return agendas;
}

async function abrirAgendaConAgendas(page, agendas, eventos) {
  await mockearWebservice(page, 'PROC_GET_AGENDA_EVENT_DE_CREAR', agendas);
  await mockearWebservice(page, 'PROC_GET_EVT_X_USU_TICKETS', eventos || []);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await expect(page.locator('#calendar .fc-view')).toBeVisible();
}

async function abrirAgendaConModoabm(page, valorModoabm) {
  await mockearCargaBase(page, []);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  if (valorModoabm !== undefined) {
    const urlActual = new URL(page.url());
    urlActual.searchParams.set('modoabm', valorModoabm);
    await page.goto(urlActual.toString(), { waitUntil: 'networkidle' });
  }
  await expect(page.locator('#calendar .fc-view')).toBeVisible();
}

test.describe('apertura del ticket asociado en pestaña nueva', () => {
  test('click en "Ver ticket" abre una pestaña nueva y la agenda conserva el modal y los filtros', async ({ page }) => {
    const fechaHoy = formatoFecha(new Date());
    const codReclamoPrueba = 555123;

    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999003,
      NOMBRE_EVENTO: 'Evento con ticket asociado',
      FECHA_HORA_INICIO: `${fechaHoy}T10:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T11:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
      COD_RECLAMO: codReclamoPrueba,
      CLIENTE_RECLAMO: 'Cliente de Prueba',
    }]);

    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVENTO_X_CODIGO')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({
            resultado: {
              Table: [{
                COD_AGENDA: COD_AGENDA_BAUTISTAR,
                EVENTO: 'Evento con ticket asociado',
                DESCRIPCION: 'Descripción de prueba',
                TIEMPO_AVISO: 10,
                INTERNO: 0,
                FECHA_EVENTO: `${fechaHoy}T10:00:00`,
                FECHA_HASTA: `${fechaHoy}T11:00:00`,
                TODO_DIA: 0,
                REALIZADO: 0,
              }],
            },
            codError: 0, error: '', tipo: 'dataset',
          }),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVENTO_ASISTENTES')) {
        await route.fulfill({
          status: 200, contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_GET_INFO_TICKET_PORTAL')) {
        await route.fulfill({
          status: 200, contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [{ CONTACTO: 'contacto@prueba.com' }] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.continue();
    });

    await page.locator('.fc-event', { hasText: 'Evento con ticket asociado' }).first().click();
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
    await expect(page.locator('#btnVerTicket')).toBeVisible();

    const [popup] = await Promise.all([
      page.waitForEvent('popup'),
      page.locator('#btnVerTicket').click(),
    ]);
    await popup.waitForLoadState('domcontentloaded').catch(() => {});
    expect(popup.url()).toContain(`/abm/detalleTicketInterno?nroTicket=${codReclamoPrueba}`);
    await popup.close();

    // La pestaña original nunca navegó: sigue con el mismo modal abierto y los mismos filtros.
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
    await expect(page.locator('#ddlAgendaPrincipal')).toHaveValue(String(COD_AGENDA_BAUTISTAR));
  });
});

test.describe('coordinación de alturas de #panelCalendarioAgenda y #panelAgendas (sin scroll de página)', () => {
  test('con suficientes agendas como para exceder el alto disponible, la página no genera scroll vertical', async ({ page }) => {
    await abrirAgendaConAgendas(page, generarAgendas(60));
    await expect(page.locator('#GRIDAGENDAS table tbody tr').first()).toBeVisible();

    const { scrollHeight, innerHeight } = await page.evaluate(() => ({
      scrollHeight: document.documentElement.scrollHeight,
      innerHeight: window.innerHeight,
    }));
    expect(scrollHeight).toBeLessThanOrEqual(innerHeight);

    const overflowY = await page.locator('#panelAgendas').evaluate((el) => getComputedStyle(el).overflowY);
    expect(overflowY).toBe('auto');
  });

  test('con pocas agendas cargadas, la página tampoco genera scroll vertical', async ({ page }) => {
    await abrirAgendaConAgendas(page, generarAgendas(2));

    const { scrollHeight, innerHeight } = await page.evaluate(() => ({
      scrollHeight: document.documentElement.scrollHeight,
      innerHeight: window.innerHeight,
    }));
    expect(scrollHeight).toBeLessThanOrEqual(innerHeight);
  });
});

test.describe('vista embebida (modoabm)', () => {
  test('con modoabm=1 se ocultan topbar/sidebar/breadcrumb/título "Mi agenda" y quedan visibles los paneles', async ({ page }) => {
    await abrirAgendaConModoabm(page, '1');

    await expect(page.locator('nav.top-bar')).toBeHidden();
    await expect(page.locator('#sidebar')).toBeHidden();
    await expect(page.locator('nav.d-flex.align-items-center.mt-3')).toBeHidden();
    await expect(page.locator('[data-nombre_control="Titulo JK3 - #TITULO_AGENDA_EVENTO_TICKETS"]')).toBeHidden();

    await expect(page.locator('#panelCalendarioAgenda')).toBeVisible();
    await expect(page.locator('#panelAgendas')).toBeVisible();
  });

  test('sin modoabm en la URL, se ve todo igual que antes del cambio', async ({ page }) => {
    await abrirAgendaConModoabm(page);

    await expect(page.locator('nav.top-bar')).toBeVisible();
    await expect(page.locator('#sidebar')).toBeVisible();
    await expect(page.locator('[data-nombre_control="Titulo JK3 - #TITULO_AGENDA_EVENTO_TICKETS"]')).toBeVisible();
  });

  test('con modoabm=0, se ve todo igual que antes del cambio', async ({ page }) => {
    await abrirAgendaConModoabm(page, '0');

    await expect(page.locator('nav.top-bar')).toBeVisible();
    await expect(page.locator('#sidebar')).toBeVisible();
    await expect(page.locator('[data-nombre_control="Titulo JK3 - #TITULO_AGENDA_EVENTO_TICKETS"]')).toBeVisible();
  });
});

// Change: ba-agendar-eventos-tareas (ver openspec/changes/ba-agendar-eventos-tareas). Cubre
// agendaEventoTickets/soporte-eventos-tarea: agendar un evento nuevo pasando nroTicket sigue
// mandando COD_RECLAMO (regresión) y agendar pasando nroTarea manda COD_ASIGNACION_JK3 en vez de
// COD_RECLAMO; y misTareas/agendar-evento-tarea - click-through: un evento de tarea abre
// abm/misTareas (el caso de ticket ya lo cubre "apertura del ticket asociado en pestaña nueva").
//
// Nota de implementación: a diferencia de abrirAgenda/mockearCargaBase (que registran varios
// page.route en secuencia para el mismo patrón), estos tests registran UN ÚNICO page.route antes
// de navegar -- un handler más nuevo se evalúa antes que uno más viejo y su route.continue() manda
// la request directa a la red real sin pasarla al handler viejo (ver comentario de la sección
// "panel unificado del calendario" más arriba), así que agregar un segundo route después de
// abrirAgenda rompería el refetch de PROC_GET_EVTOS_X_USUARIO que dispara cargarEventos() tras
// guardar. Combinar todo en un solo handler evita el problema.
const COD_ASIGNACION_PRUEBA = 777001;

function armarRespuestaWs(table) {
  return JSON.stringify({ resultado: { Table: table }, codError: 0, error: '', tipo: 'dataset' });
}

async function abrirAgendaParaGuardar(page, querystring) {
  const capturado = {};

  await page.route('**/webservice/wsmetodo', async (route) => {
    const data = route.request().postDataJSON();
    const metodo = data && data._nombreMetodo_;

    const respuestasFijas = {
      PROC_GET_AGENDA_EVENT_DE_CREAR: [
        { COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, COD_USUARIO: COD_USUARIO_BAUTISTAR, NOMBRE: 'Bautista Rodriguez' },
      ],
      PROC_GET_EVT_X_USU_TICKETS: [],
      PROC_CHECK_DISPONIB_AGENDAS: [{ COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, DISPONIBLE: 1 }],
      PROC_INS_EVENTO_ASISTENTES: [],
      GET_ASIGNACION_DESARROLLADORES: [{ NOMBRE_ASIGNACION: 'Tarea de prueba' }],
      PROC_GET_INFO_TICKET_PORTAL: [{ TITULO_TICKET: 'Ticket de prueba' }],
      PROC_GET_HITOS_TICKET_PORTAL: [],
    };

    if (metodo === 'PROC_GRABAR_EVT_TICKETS') {
      Object.assign(capturado, data);
      await route.fulfill({
        status: 200, contentType: 'application/json',
        body: armarRespuestaWs([{ RESULTADO: 1, MENSAJE_ERROR: '', COD_EVENTO_RESULTADO: 999999 }]),
      });
      return;
    }
    if (metodo && Object.prototype.hasOwnProperty.call(respuestasFijas, metodo)) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: armarRespuestaWs(respuestasFijas[metodo]) });
      return;
    }
    await route.continue();
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  const urlActual = new URL(page.url());
  Object.entries(querystring).forEach(([clave, valor]) => urlActual.searchParams.set(clave, valor));
  await page.goto(urlActual.toString(), { waitUntil: 'networkidle' });
  await expect(page.locator('#calendar .fc-view')).toBeVisible();

  return capturado;
}

// `filaInicio` (default 0, no afecta a los llamadores mockeados existentes): índice de fila dentro
// de `.fc-slats` (slots de 30' entre minTime 07:00 y maxTime 20:00 -- ver 170421186-FORM_SCRIPTS.js,
// filas válidas 0 a 24 para no salirse de ese rango). Los tests reales (sin mockear
// PROC_GRABAR_EVT_TICKETS) lo varían para no colisionar con un evento real ya agendado en el mismo
// slot por una corrida anterior.
async function seleccionarRangoEnGrilla(page, filaInicio = 0) {
  const filas = page.locator('.fc-time-grid .fc-slats tr[data-time]');
  const columnaDelDia = page.locator('.fc-time-grid .fc-bg td.fc-widget-content').nth(1);
  const filaInicioLoc = filas.nth(filaInicio);
  const filaFinLoc = filas.nth(filaInicio + 1);
  await filaInicioLoc.scrollIntoViewIfNeeded();
  const cajaColumna = await columnaDelDia.boundingBox();
  const cajaFilaInicio = await filaInicioLoc.boundingBox();
  const cajaFilaFin = await filaFinLoc.boundingBox();

  const x = cajaColumna.x + cajaColumna.width / 2;
  const yInicio = cajaFilaInicio.y + cajaFilaInicio.height / 2;
  const yFin = cajaFilaFin.y + cajaFilaFin.height / 2;

  await page.mouse.move(x, yInicio);
  await page.mouse.down();
  await page.mouse.move(x, yFin, { steps: 5 });
  await page.mouse.up();
}

test.describe('agendar un evento nuevo: ticket vs. tarea (ba-agendar-eventos-tareas)', () => {
  test('agendar desde un ticket (nroTicket) sigue mandando COD_RECLAMO y no COD_ASIGNACION_JK3 (regresión)', async ({ page }) => {
    const codReclamoPrueba = 555200;
    const capturado = await abrirAgendaParaGuardar(page, { nroTicket: String(codReclamoPrueba) });

    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
    await page.fill('#txtDescripcion', 'Descripción de prueba (ticket)');
    await page.click('#btnGuardarEvento');

    await expect.poll(() => capturado.COD_RECLAMO).toBe(String(codReclamoPrueba));
    expect(capturado.COD_ASIGNACION_JK3).toBeFalsy();
  });

  test('agendar desde una tarea (nroTarea) manda COD_ASIGNACION_JK3 y no COD_RECLAMO', async ({ page }) => {
    const capturado = await abrirAgendaParaGuardar(page, { nroTarea: String(COD_ASIGNACION_PRUEBA) });

    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
    await expect(page.locator('#txtEvento')).toHaveValue(`T#${COD_ASIGNACION_PRUEBA} - Tarea de prueba`);
    await page.fill('#txtDescripcion', 'Descripción de prueba (tarea)');
    await page.click('#btnGuardarEvento');

    await expect.poll(() => capturado.COD_ASIGNACION_JK3).toBe(String(COD_ASIGNACION_PRUEBA));
    expect(capturado.COD_RECLAMO).toBeFalsy();
  });
});

// Change: ba-reemplazar-bsalert-bsnotify-agendaeventostickets (ver openspec/changes/
// ba-reemplazar-bsalert-bsnotify-agendaeventostickets). Cubre la capability agendaEventoTickets/
// notificacion-no-bloqueante-actualizacion-evento: al guardar un evento (tanto alta como
// actualización), el mensaje de éxito ("Evento guardado exitosamente" / "Evento actualizado
// exitosamente") pasa de BSAlert (modal bloqueante) a BSNotify (toast no bloqueante) en ambos
// casos.
test.describe('reemplazo de BSAlert por BSNotify al guardar un evento (ba-reemplazar-bsalert-bsnotify-agendaeventostickets)', () => {
  test('actualizar un evento existente muestra BSNotify (toast) con "Evento actualizado exitosamente", sin modal BSAlert bloqueante', async ({ page }) => {
    const fechaHoy = formatoFecha(new Date());
    const codEventoPrueba = 999010;

    const eventoMockeado = [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: codEventoPrueba,
      NOMBRE_EVENTO: 'Evento a actualizar',
      FECHA_HORA_INICIO: `${fechaHoy}T10:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T11:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
    }];

    await abrirAgenda(page, eventoMockeado);

    // Handler único combinado (mismo motivo que "click en un evento existente..." más arriba): un
    // handler más nuevo evaluado antes que uno más viejo se come las requests que matchea. Por esa
    // misma razón, acá hay que re-servir el MISMO evento para PROC_GET_EVT_X_USU_TICKETS (no vacío):
    // si este handler llega a registrarse antes de que resuelva la carga inicial (condición de
    // carrera), una respuesta vacía haría desaparecer el evento del calendario antes de poder
    // clickearlo -- y de todos modos hace falta para el refetch que cargarEventos() dispara tras
    // guardar.
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();

      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVENTO_X_CODIGO')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: armarRespuestaWs([{
            COD_AGENDA: COD_AGENDA_BAUTISTAR,
            EVENTO: 'Evento a actualizar',
            DESCRIPCION: 'Descripción de prueba',
            TIEMPO_AVISO: 10,
            INTERNO: 0,
            FECHA_EVENTO: `${fechaHoy}T10:00:00`,
            FECHA_HASTA: `${fechaHoy}T11:00:00`,
            TODO_DIA: 0,
            REALIZADO: 0,
          }]),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVENTO_ASISTENTES')) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: armarRespuestaWs([]) });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_CHECK_DISPONIB_AGENDAS')) {
        await route.fulfill({
          status: 200, contentType: 'application/json',
          body: armarRespuestaWs([{ COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, DISPONIBLE: 1 }]),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_MODIFICAR_EVT_TICKETS')) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: armarRespuestaWs([{ RESULTADO: 1, MENSAJE_ERROR: '' }]) });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_INS_EVENTO_ASISTENTES')) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: armarRespuestaWs([]) });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVT_X_USU_TICKETS')) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: armarRespuestaWs(eventoMockeado) });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_GET_AGENDA_EVENT_DE_CREAR')) {
        await route.fulfill({
          status: 200, contentType: 'application/json',
          body: armarRespuestaWs([{ COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, COD_USUARIO: COD_USUARIO_BAUTISTAR, NOMBRE: 'Bautista Rodriguez' }]),
        });
        return;
      }
      await route.continue();
    });

    await page.locator('.fc-event', { hasText: 'Evento a actualizar' }).first().click();
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
    await expect(page.locator('#modalNuevoEventoLabel')).toHaveText('Editar Evento');

    await page.click('#btnGuardarEvento');

    await expect(page.locator('.toast, .bs-notify', { hasText: 'Evento actualizado exitosamente' })).toBeVisible();
    await expect(page.locator('#bsmsg-alert')).not.toBeVisible();
    await expect(page.locator('#modalNuevoEvento')).toBeHidden();
  });

  test('el alta de un evento nuevo también muestra BSNotify (toast) con "Evento guardado exitosamente", sin modal BSAlert bloqueante', async ({ page }) => {
    // Margen extra: la grilla puede tardar en estar lista, ver nota de "agendar desde un ticket..."
    // más abajo (mismo helper seleccionarRangoEnGrilla).
    test.setTimeout(60000);
    const capturado = await abrirAgendaParaGuardar(page, { nroTicket: '555210' });

    await expect(page.locator('.fc-time-grid .fc-bg td.fc-widget-content').first()).toBeVisible();
    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();

    // Selección explícita en vez de depender de la auto-selección por usuario logueado (que en
    // algunos entornos locales no coincide con COD_USUARIO_BAUTISTAR de los mocks) -- evita que
    // el guardado se bloquee con "Debe seleccionar la agenda principal".
    await page.selectOption('#ddlAgendaPrincipal', String(COD_AGENDA_BAUTISTAR));
    await page.fill('#txtDescripcion', 'Descripción de prueba (alta BSNotify)');
    await page.click('#btnGuardarEvento');

    await expect.poll(() => capturado.COD_RECLAMO).toBeTruthy();
    await expect(page.locator('.toast, .bs-notify', { hasText: 'Evento guardado exitosamente' })).toBeVisible();
    await expect(page.locator('#bsmsg-alert')).not.toBeVisible();
  });
});

test.describe('click-through de un evento de tarea (ba-agendar-eventos-tareas)', () => {
  // El caso de ticket ya está cubierto por "apertura del ticket asociado en pestaña nueva" más
  // arriba (sin cambios de comportamiento) -- este test cubre específicamente el caso nuevo.
  test('click en un evento de tarea asociada abre misTareas en una pestaña nueva', async ({ page }) => {
    const fechaHoy = formatoFecha(new Date());

    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999004,
      NOMBRE_EVENTO: 'Evento con tarea asociada',
      FECHA_HORA_INICIO: `${fechaHoy}T10:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T11:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
      COD_ASIGNACION_JK3: COD_ASIGNACION_PRUEBA,
    }]);

    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVENTO_X_CODIGO')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({
            resultado: {
              Table: [{
                COD_AGENDA: COD_AGENDA_BAUTISTAR,
                EVENTO: 'Evento con tarea asociada',
                DESCRIPCION: 'Descripción de prueba',
                TIEMPO_AVISO: 10,
                INTERNO: 0,
                FECHA_EVENTO: `${fechaHoy}T10:00:00`,
                FECHA_HASTA: `${fechaHoy}T11:00:00`,
                TODO_DIA: 0,
                REALIZADO: 0,
              }],
            },
            codError: 0, error: '', tipo: 'dataset',
          }),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVENTO_ASISTENTES')) {
        await route.fulfill({
          status: 200, contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.continue();
    });

    await page.locator('.fc-event', { hasText: 'Evento con tarea asociada' }).first().click();
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
    await expect(page.locator('#btnVerTicket')).toBeVisible();
    await expect(page.locator('#btnVerTicket')).toHaveText('Ver tarea');

    const [popup] = await Promise.all([
      page.waitForEvent('popup'),
      page.locator('#btnVerTicket').click(),
    ]);
    await popup.waitForLoadState('domcontentloaded').catch(() => {});
    expect(popup.url()).toContain(`/abm/misTareas?detalleT=${COD_ASIGNACION_PRUEBA}`);
    await popup.close();
  });
});

// Change: ba-agenda-tickets-autocompletar-responsable (ver openspec/changes/
// ba-agenda-tickets-autocompletar-responsable). Cubre la capability agendaEventoTickets/
// precarga-automatica-segun-origen: al agendar desde un ticket o una tarea, #txtDescripcion se
// precarga con el pedido del ticket y #ddlAgendaPrincipal se preselecciona con la agenda del
// responsable del ticket (COD_USUARIO_ASIGNADO de PROC_GET_INFO_TICKET_PORTAL) o del desarrollador
// de la tarea (COD_USUARIO de GET_ASIGNACION_DESARROLLADORES), cayendo al fallback existente
// (agenda propia del usuario logueado) cuando no hay match.
const COD_USUARIO_RESPONSABLE_TICKET = 5000;
const COD_AGENDA_RESPONSABLE_TICKET = 6000;
const COD_USUARIO_DESARROLLADOR_TAREA = 7000;
const COD_AGENDA_DESARROLLADOR_TAREA = 8000;
const PEDIDO_NORMALIZADO_PRUEBA = 'Pedido normalizado de prueba';

// Mismo patrón que abrirAgendaParaGuardar (un único page.route para no perder el refetch tras
// guardar), con las respuestas fijas por defecto pisables por caso de prueba.
async function abrirAgendaParaPrecarga(page, querystring, respuestasPersonalizadas) {
  const capturado = {};

  await page.route('**/webservice/wsmetodo', async (route) => {
    const data = route.request().postDataJSON();
    const metodo = data && data._nombreMetodo_;

    const respuestasFijas = Object.assign({
      PROC_GET_AGENDA_EVENT_DE_CREAR: [
        { COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, COD_USUARIO: COD_USUARIO_BAUTISTAR, NOMBRE: 'Bautista Rodriguez' },
      ],
      PROC_GET_EVT_X_USU_TICKETS: [],
      PROC_CHECK_DISPONIB_AGENDAS: [{ COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, DISPONIBLE: 1 }],
      PROC_INS_EVENTO_ASISTENTES: [],
      GET_ASIGNACION_DESARROLLADORES: [{ NOMBRE_ASIGNACION: 'Tarea de prueba', COD_USUARIO: null }],
      PROC_GET_INFO_TICKET_PORTAL: [{ TITULO_TICKET: 'Ticket de prueba', PEDIDO_NORMALIZADO: null, COD_USUARIO_ASIGNADO: null }],
      PROC_GET_HITOS_TICKET_PORTAL: [],
    }, respuestasPersonalizadas || {});

    if (metodo === 'PROC_GRABAR_EVT_TICKETS') {
      Object.assign(capturado, data);
      await route.fulfill({
        status: 200, contentType: 'application/json',
        body: armarRespuestaWs([{ RESULTADO: 1, MENSAJE_ERROR: '', COD_EVENTO_RESULTADO: 999999 }]),
      });
      return;
    }
    if (metodo && Object.prototype.hasOwnProperty.call(respuestasFijas, metodo)) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: armarRespuestaWs(respuestasFijas[metodo]) });
      return;
    }
    await route.continue();
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  if (querystring) {
    const urlActual = new URL(page.url());
    Object.entries(querystring).forEach(([clave, valor]) => urlActual.searchParams.set(clave, valor));
    await page.goto(urlActual.toString(), { waitUntil: 'networkidle' });
  }
  await expect(page.locator('#calendar .fc-view')).toBeVisible();

  return capturado;
}

test.describe('precarga automática de descripción y responsable según origen (ba-agenda-tickets-autocompletar-responsable)', () => {
  test('ticket con responsable asignado: Descripción se precarga con el pedido y la agenda principal con la agenda del responsable', async ({ page }) => {
    const codReclamoPrueba = 555300;
    await abrirAgendaParaPrecarga(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_AGENDA_EVENT_DE_CREAR: [
        { COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, COD_USUARIO: COD_USUARIO_BAUTISTAR, NOMBRE: 'Bautista Rodriguez' },
        { COD_AGENDA_EVENTO: COD_AGENDA_RESPONSABLE_TICKET, COD_USUARIO: COD_USUARIO_RESPONSABLE_TICKET, NOMBRE: 'Responsable del ticket' },
      ],
      PROC_GET_INFO_TICKET_PORTAL: [{
        TITULO_TICKET: 'Ticket de prueba',
        PEDIDO_NORMALIZADO: PEDIDO_NORMALIZADO_PRUEBA,
        COD_USUARIO_ASIGNADO: COD_USUARIO_RESPONSABLE_TICKET,
      }],
    });

    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();

    await expect(page.locator('#txtDescripcion')).toHaveValue(PEDIDO_NORMALIZADO_PRUEBA);
    await expect(page.locator('#ddlAgendaPrincipal')).toHaveValue(String(COD_AGENDA_RESPONSABLE_TICKET));
  });

  test('ticket sin responsable asignado: la agenda principal mantiene el fallback a la agenda propia del usuario logueado', async ({ page }) => {
    const codReclamoPrueba = 555301;
    await abrirAgendaParaPrecarga(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_INFO_TICKET_PORTAL: [{ TITULO_TICKET: 'Ticket de prueba', PEDIDO_NORMALIZADO: null, COD_USUARIO_ASIGNADO: null }],
    });

    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();

    await expect(page.locator('#ddlAgendaPrincipal')).toHaveValue(String(COD_AGENDA_BAUTISTAR));
  });

  test('tarea cuyo desarrollador tiene usuario vinculado: la agenda principal se preselecciona con la agenda de ese usuario', async ({ page }) => {
    await abrirAgendaParaPrecarga(page, { nroTarea: String(COD_ASIGNACION_PRUEBA) }, {
      PROC_GET_AGENDA_EVENT_DE_CREAR: [
        { COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, COD_USUARIO: COD_USUARIO_BAUTISTAR, NOMBRE: 'Bautista Rodriguez' },
        { COD_AGENDA_EVENTO: COD_AGENDA_DESARROLLADOR_TAREA, COD_USUARIO: COD_USUARIO_DESARROLLADOR_TAREA, NOMBRE: 'Desarrollador de la tarea' },
      ],
      GET_ASIGNACION_DESARROLLADORES: [{ NOMBRE_ASIGNACION: 'Tarea de prueba', COD_USUARIO: COD_USUARIO_DESARROLLADOR_TAREA }],
    });

    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();

    await expect(page.locator('#ddlAgendaPrincipal')).toHaveValue(String(COD_AGENDA_DESARROLLADOR_TAREA));
  });

  test('tarea cuyo desarrollador NO tiene usuario vinculado: la agenda principal mantiene el fallback existente, sin error visible', async ({ page }) => {
    await abrirAgendaParaPrecarga(page, { nroTarea: String(COD_ASIGNACION_PRUEBA) }, {
      GET_ASIGNACION_DESARROLLADORES: [{ NOMBRE_ASIGNACION: 'Tarea de prueba', COD_USUARIO: null }],
    });

    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();

    // "Sin error visible" se verifica con el fallback funcionando (abajo) y con que el modal haya
    // podido abrirse sin que BSAlert interrumpiera el flujo -- no se verifican errores de consola
    // en general: la página ya dispara ruido ajeno a este formulario ("google is not defined",
    // "CallWebService is not defined") en toda carga, no relacionado con esta feature.
    await expect(page.locator('#ddlAgendaPrincipal')).toHaveValue(String(COD_AGENDA_BAUTISTAR));
  });

  test('alta manual (sin nroTicket ni nroTarea): Descripción abre vacía y la agenda principal no se ve afectada', async ({ page }) => {
    await abrirAgendaParaPrecarga(page, null);

    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();

    await expect(page.locator('#txtDescripcion')).toHaveValue('');
    await expect(page.locator('#ddlAgendaPrincipal')).toHaveValue(String(COD_AGENDA_BAUTISTAR));
  });

  test('la preselección automática es editable: cambiar la agenda principal antes de grabar persiste la agenda finalmente elegida', async ({ page }) => {
    const codReclamoPrueba = 555302;
    const capturado = await abrirAgendaParaPrecarga(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_AGENDA_EVENT_DE_CREAR: [
        { COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, COD_USUARIO: COD_USUARIO_BAUTISTAR, NOMBRE: 'Bautista Rodriguez' },
        { COD_AGENDA_EVENTO: COD_AGENDA_RESPONSABLE_TICKET, COD_USUARIO: COD_USUARIO_RESPONSABLE_TICKET, NOMBRE: 'Responsable del ticket' },
      ],
      PROC_GET_INFO_TICKET_PORTAL: [{
        TITULO_TICKET: 'Ticket de prueba',
        PEDIDO_NORMALIZADO: PEDIDO_NORMALIZADO_PRUEBA,
        COD_USUARIO_ASIGNADO: COD_USUARIO_RESPONSABLE_TICKET,
      }],
    });

    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
    await expect(page.locator('#ddlAgendaPrincipal')).toHaveValue(String(COD_AGENDA_RESPONSABLE_TICKET));

    await page.selectOption('#ddlAgendaPrincipal', String(COD_AGENDA_BAUTISTAR));
    await page.fill('#txtDescripcion', PEDIDO_NORMALIZADO_PRUEBA);
    await page.click('#btnGuardarEvento');

    await expect.poll(() => capturado.COD_AGENDA).toBe(String(COD_AGENDA_BAUTISTAR));
  });

  test('el panel de agendas (#panelAgendas) selecciona la agenda del responsable del ticket, no la propia del usuario logueado', async ({ page }) => {
    const codReclamoPrueba = 555303;
    await abrirAgendaParaPrecarga(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_AGENDA_EVENT_DE_CREAR: [
        { COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, COD_USUARIO: COD_USUARIO_BAUTISTAR, NOMBRE: 'Bautista Rodriguez' },
        { COD_AGENDA_EVENTO: COD_AGENDA_RESPONSABLE_TICKET, COD_USUARIO: COD_USUARIO_RESPONSABLE_TICKET, NOMBRE: 'Responsable del ticket' },
      ],
      PROC_GET_INFO_TICKET_PORTAL: [{
        TITULO_TICKET: 'Ticket de prueba',
        PEDIDO_NORMALIZADO: null,
        COD_USUARIO_ASIGNADO: COD_USUARIO_RESPONSABLE_TICKET,
      }],
    });

    // window._cod_agenda_seleccionada/_cod_usuario_agenda_seleccionada son los globals que
    // cargarAgendasDeCrear/GRIDAGENDAS_SELECCIONFILA ya usaban antes de este change para saber qué
    // agenda está activa en #panelAgendas -- se verifican directo en vez de inferir del DOM de
    // DataTables, más robusto que depender de la clase 'selected' que agrega su extensión Select.
    await expect.poll(() => page.evaluate(() => window._cod_agenda_seleccionada)).toBe(COD_AGENDA_RESPONSABLE_TICKET);
    await expect.poll(() => page.evaluate(() => window._cod_usuario_agenda_seleccionada)).toBe(COD_USUARIO_RESPONSABLE_TICKET);

    // Efecto en el modal: #ddlAgendaPrincipal hereda el valor de window._cod_agenda_seleccionada
    // sin lógica propia (ver design.md - Decisions).
    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
    await expect(page.locator('#ddlAgendaPrincipal')).toHaveValue(String(COD_AGENDA_RESPONSABLE_TICKET));
  });

  test('la selección final no depende de qué llamada resuelve primero: si el ticket resuelve después que las agendas, igual termina seleccionado el responsable', async ({ page }) => {
    const codReclamoPrueba = 555304;

    // A diferencia de abrirAgendaParaPrecarga (que fulfill-ea todo casi sincrónicamente), acá se
    // demora a propósito PROC_GET_INFO_TICKET_PORTAL para forzar el escenario real que causaba el
    // bug: PROC_GET_AGENDA_EVENT_DE_CREAR (más liviana) resuelve antes, y sin la sincronización de
    // intentarAplicarAgendaInicial() (ver design.md - Decisions) la agenda propia quedaba
    // seleccionada antes de "saltar" a la del responsable.
    await page.route('**/webservice/wsmetodo', async (route) => {
      const data = route.request().postDataJSON();
      const metodo = data && data._nombreMetodo_;

      const respuestasFijas = {
        PROC_GET_AGENDA_EVENT_DE_CREAR: [
          { COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, COD_USUARIO: COD_USUARIO_BAUTISTAR, NOMBRE: 'Bautista Rodriguez' },
          { COD_AGENDA_EVENTO: COD_AGENDA_RESPONSABLE_TICKET, COD_USUARIO: COD_USUARIO_RESPONSABLE_TICKET, NOMBRE: 'Responsable del ticket' },
        ],
        PROC_GET_EVT_X_USU_TICKETS: [],
        PROC_GET_HITOS_TICKET_PORTAL: [],
      };

      if (metodo === 'PROC_GET_INFO_TICKET_PORTAL') {
        await new Promise((resolve) => setTimeout(resolve, 500));
        await route.fulfill({
          status: 200, contentType: 'application/json',
          body: armarRespuestaWs([{
            TITULO_TICKET: 'Ticket de prueba',
            PEDIDO_NORMALIZADO: null,
            COD_USUARIO_ASIGNADO: COD_USUARIO_RESPONSABLE_TICKET,
          }]),
        });
        return;
      }
      if (metodo && Object.prototype.hasOwnProperty.call(respuestasFijas, metodo)) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: armarRespuestaWs(respuestasFijas[metodo]) });
        return;
      }
      await route.continue();
    });

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
    const urlActual = new URL(page.url());
    urlActual.searchParams.set('nroTicket', String(codReclamoPrueba));
    await page.goto(urlActual.toString(), { waitUntil: 'networkidle' });
    await expect(page.locator('#calendar .fc-view')).toBeVisible();

    await expect.poll(
      () => page.evaluate(() => window._cod_agenda_seleccionada),
      { timeout: 10000 }
    ).toBe(COD_AGENDA_RESPONSABLE_TICKET);
  });
});

// Change: ba-agenda-cliente-ticket (ver openspec/changes/ba-agenda-cliente-ticket). Cubre la
// capability agendaEventoTickets/pintar-eventos-cliente-ticket: al agendar desde un ticket con
// cliente resuelto (COD_CLIENTE_TICKET de PROC_GET_INFO_TICKET_PORTAL), obtenerEventos() trae
// también los eventos de ese cliente vía PROC_GET_EVTOS_X_CLIENTE y los pinta en el color
// distintivo #17a2b8, en paralelo a los del responsable (sin cambios en ese camino) -- salvo que el
// evento del cliente pertenezca a la agenda ACTUALMENTE SELECCIONADA en #panelAgendas, caso en el
// que se pinta igual que un evento propio (ver design.md - Decisions, "Ajuste pedido por el
// desarrollador tras probar en vivo").
const COLOR_EVENTO_CLIENTE_RGB = 'rgb(23, 162, 184)'; // #17a2b8
const COD_CLIENTE_TICKET_PRUEBA = 9500;
const COD_AGENDA_OTRO_USUARIO_CLIENTE = 7700;

// Mismo patrón que abrirAgendaParaPrecarga: un único page.route, respuestas fijas pisables por
// caso de prueba, y acá además se cuentan las llamadas a PROC_GET_EVTOS_X_CLIENTE para el
// escenario de alta libre (4.3).
async function abrirAgendaConPosibleClienteTicket(page, querystring, respuestasPersonalizadas) {
  const llamadas = { PROC_GET_EVTOS_X_CLIENTE: 0 };

  await page.route('**/webservice/wsmetodo', async (route) => {
    const data = route.request().postDataJSON();
    const metodo = data && data._nombreMetodo_;

    const respuestasFijas = Object.assign({
      PROC_GET_AGENDA_EVENT_DE_CREAR: [
        { COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, COD_USUARIO: COD_USUARIO_BAUTISTAR, NOMBRE: 'Bautista Rodriguez' },
      ],
      PROC_GET_EVT_X_USU_TICKETS: [],
      PROC_GET_EVTOS_X_CLIENTE: [],
      PROC_GET_INFO_TICKET_PORTAL: [{
        TITULO_TICKET: 'Ticket de prueba', PEDIDO_NORMALIZADO: null, COD_USUARIO_ASIGNADO: null, COD_CLIENTE_TICKET: null,
      }],
      PROC_GET_HITOS_TICKET_PORTAL: [],
    }, respuestasPersonalizadas || {});

    if (metodo === 'PROC_GET_EVTOS_X_CLIENTE') {
      llamadas.PROC_GET_EVTOS_X_CLIENTE++;
    }

    if (metodo && Object.prototype.hasOwnProperty.call(respuestasFijas, metodo)) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: armarRespuestaWs(respuestasFijas[metodo]) });
      return;
    }
    await route.continue();
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  if (querystring) {
    const urlActual = new URL(page.url());
    Object.entries(querystring).forEach(([clave, valor]) => urlActual.searchParams.set(clave, valor));
    await page.goto(urlActual.toString(), { waitUntil: 'networkidle' });
  }
  await expect(page.locator('#calendar .fc-view')).toBeVisible();

  return llamadas;
}

test.describe('agenda del cliente del ticket pintada junto a la del responsable (ba-agenda-cliente-ticket)', () => {
  test('ticket con cliente que tiene eventos propios: se pintan ambos conjuntos, con 2 colores distintos', async ({ page }) => {
    const codReclamoPrueba = 555400;
    const fechaHoy = formatoFecha(new Date());

    await abrirAgendaConPosibleClienteTicket(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_INFO_TICKET_PORTAL: [{
        TITULO_TICKET: 'Ticket de prueba', PEDIDO_NORMALIZADO: null, COD_USUARIO_ASIGNADO: null,
        COD_CLIENTE_TICKET: COD_CLIENTE_TICKET_PRUEBA,
      }],
      PROC_GET_EVT_X_USU_TICKETS: [{
        COD_AGENDA: COD_AGENDA_BAUTISTAR, AGENDA: 'Bautista Rodriguez', COD_EVENTO: 999100,
        NOMBRE_EVENTO: 'Evento del responsable', FECHA_HORA_INICIO: `${fechaHoy}T09:00:00`, FECHA_HORA_FIN: `${fechaHoy}T09:30:00`,
        COLOR: COLOR_EVENTO_PRUEBA, TICKET_FINALIZADO: 0,
      }],
      PROC_GET_EVTOS_X_CLIENTE: [{
        // Agenda DISTINTA de la seleccionada (COD_AGENDA_BAUTISTAR) -- si no, este evento se vería
        // azul (ver escenario "en la agenda seleccionada" más abajo), no cian.
        COD_AGENDA: COD_AGENDA_OTRO_USUARIO_CLIENTE, AGENDA: 'Otro usuario', COD_EVENTO: 999101,
        NOMBRE_EVENTO: 'Evento del cliente', FECHA_HORA_INICIO: `${fechaHoy}T14:00:00`, FECHA_HORA_FIN: `${fechaHoy}T14:30:00`,
        TICKET_FINALIZADO: 0,
      }],
    });

    const eventoResponsable = page.locator('.fc-event', { hasText: 'Evento del responsable' }).first();
    const eventoCliente = page.locator('.fc-event', { hasText: 'Evento del cliente' }).first();
    await expect(eventoResponsable).toBeVisible();
    await expect(eventoCliente).toBeVisible();
    await expect(eventoResponsable).toHaveCSS('background-color', RGB_COLOR_EVENTO_PRUEBA);
    await expect(eventoCliente).toHaveCSS('background-color', COLOR_EVENTO_CLIENTE_RGB);
  });

  test('evento del cliente que pertenece a la agenda actualmente seleccionada se ve como un evento propio (azul), no cian', async ({ page }) => {
    const codReclamoPrueba = 555405;
    const fechaHoy = formatoFecha(new Date());

    await abrirAgendaConPosibleClienteTicket(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_INFO_TICKET_PORTAL: [{
        TITULO_TICKET: 'Ticket de prueba', PEDIDO_NORMALIZADO: null, COD_USUARIO_ASIGNADO: null,
        COD_CLIENTE_TICKET: COD_CLIENTE_TICKET_PRUEBA,
      }],
      PROC_GET_EVT_X_USU_TICKETS: [],
      PROC_GET_EVTOS_X_CLIENTE: [{
        // Misma agenda que la única disponible/seleccionada (COD_AGENDA_BAUTISTAR): este evento del
        // cliente tiene que verse azul (como propio), no cian.
        COD_AGENDA: COD_AGENDA_BAUTISTAR, AGENDA: 'Bautista Rodriguez', COD_EVENTO: 999103,
        NOMBRE_EVENTO: 'Evento del cliente en mi agenda', FECHA_HORA_INICIO: `${fechaHoy}T15:00:00`, FECHA_HORA_FIN: `${fechaHoy}T15:30:00`,
        TICKET_FINALIZADO: 0,
      }],
    });

    const evento = page.locator('.fc-event', { hasText: 'Evento del cliente en mi agenda' }).first();
    await expect(evento).toBeVisible();
    await expect(evento).toHaveCSS('background-color', 'rgb(55, 136, 216)'); // #3788d8 (default)
  });

  test('ticket con cliente sin eventos propios: el calendario solo muestra los eventos del responsable, sin error en consola', async ({ page }) => {
    const codReclamoPrueba = 555401;
    const fechaHoy = formatoFecha(new Date());
    const erroresPagina = [];
    page.on('pageerror', (err) => erroresPagina.push(err.message));

    await abrirAgendaConPosibleClienteTicket(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_INFO_TICKET_PORTAL: [{
        TITULO_TICKET: 'Ticket de prueba', PEDIDO_NORMALIZADO: null, COD_USUARIO_ASIGNADO: null,
        COD_CLIENTE_TICKET: COD_CLIENTE_TICKET_PRUEBA,
      }],
      PROC_GET_EVT_X_USU_TICKETS: [{
        COD_AGENDA: COD_AGENDA_BAUTISTAR, AGENDA: 'Bautista Rodriguez', COD_EVENTO: 999102,
        NOMBRE_EVENTO: 'Evento del responsable (sin cliente)', FECHA_HORA_INICIO: `${fechaHoy}T09:00:00`, FECHA_HORA_FIN: `${fechaHoy}T09:30:00`,
        COLOR: COLOR_EVENTO_PRUEBA, TICKET_FINALIZADO: 0,
      }],
      PROC_GET_EVTOS_X_CLIENTE: [],
    });

    await expect(page.locator('.fc-event', { hasText: 'Evento del responsable (sin cliente)' }).first()).toBeVisible();
    await expect(page.locator('.fc-event')).toHaveCount(1);
    expect(erroresPagina).toEqual([]);
  });

  test('alta libre de evento (sin nroTicket): no se dispara ninguna llamada a PROC_GET_EVTOS_X_CLIENTE', async ({ page }) => {
    const llamadas = await abrirAgendaConPosibleClienteTicket(page, null);

    await expect(page.locator('#calendar .fc-view')).toBeVisible();
    expect(llamadas.PROC_GET_EVTOS_X_CLIENTE).toBe(0);
  });
});

// Change: ba-autocompletar-descripcion-agenda-hito-chat (ver openspec/changes/
// ba-autocompletar-descripcion-agenda-hito-chat). Cubre la capability agendaEventoTickets/
// precarga-automatica-segun-origen: cuando PROC_GET_INFO_TICKET_PORTAL devuelve PEDIDO_NORMALIZADO
// nulo/vacío, #txtDescripcion cae a buscar el TEXTO_HITO del primer hito con ES_MENSAJE_CLIENTE = 1
// vía PROC_GET_HITOS_TICKET_PORTAL, en vez de quedar vacío directamente.
const TEXTO_HITO_PRUEBA = 'Hola, tengo un problema con el sistema de facturación.';

// Mismo patrón que abrirAgendaConPosibleClienteTicket: cuenta las llamadas a
// PROC_GET_HITOS_TICKET_PORTAL además de fulfill-ear según respuestasPersonalizadas.
async function abrirAgendaParaFallbackDescripcion(page, querystring, respuestasPersonalizadas) {
  const llamadas = { PROC_GET_HITOS_TICKET_PORTAL: 0 };

  await page.route('**/webservice/wsmetodo', async (route) => {
    const data = route.request().postDataJSON();
    const metodo = data && data._nombreMetodo_;

    const respuestasFijas = Object.assign({
      PROC_GET_AGENDA_EVENT_DE_CREAR: [
        { COD_AGENDA_EVENTO: COD_AGENDA_BAUTISTAR, COD_USUARIO: COD_USUARIO_BAUTISTAR, NOMBRE: 'Bautista Rodriguez' },
      ],
      PROC_GET_EVT_X_USU_TICKETS: [],
      PROC_GET_INFO_TICKET_PORTAL: [{ TITULO_TICKET: 'Ticket de prueba', PEDIDO_NORMALIZADO: null, COD_USUARIO_ASIGNADO: null }],
      PROC_GET_HITOS_TICKET_PORTAL: [],
    }, respuestasPersonalizadas || {});

    if (metodo === 'PROC_GET_HITOS_TICKET_PORTAL') {
      llamadas.PROC_GET_HITOS_TICKET_PORTAL++;
    }

    if (metodo && Object.prototype.hasOwnProperty.call(respuestasFijas, metodo)) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: armarRespuestaWs(respuestasFijas[metodo]) });
      return;
    }
    await route.continue();
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  if (querystring) {
    const urlActual = new URL(page.url());
    Object.entries(querystring).forEach(([clave, valor]) => urlActual.searchParams.set(clave, valor));
    await page.goto(urlActual.toString(), { waitUntil: 'networkidle' });
  }
  await expect(page.locator('#calendar .fc-view')).toBeVisible();

  return llamadas;
}

test.describe('fallback de descripción al primer mensaje del chat (ba-autocompletar-descripcion-agenda-hito-chat)', () => {
  test('ticket con pedido normalizado disponible: #txtDescripcion usa ese valor sin llamar a PROC_GET_HITOS_TICKET_PORTAL', async ({ page }) => {
    const codReclamoPrueba = 555500;
    const llamadas = await abrirAgendaParaFallbackDescripcion(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_INFO_TICKET_PORTAL: [{
        TITULO_TICKET: 'Ticket de prueba', PEDIDO_NORMALIZADO: PEDIDO_NORMALIZADO_PRUEBA, COD_USUARIO_ASIGNADO: null,
      }],
    });

    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();

    await expect(page.locator('#txtDescripcion')).toHaveValue(PEDIDO_NORMALIZADO_PRUEBA);
    expect(llamadas.PROC_GET_HITOS_TICKET_PORTAL).toBe(0);
  });

  test('ticket sin pedido normalizado y con mensaje de cliente en el chat: #txtDescripcion se precarga con el TEXTO_HITO del primer mensaje del cliente', async ({ page }) => {
    const codReclamoPrueba = 555501;
    await abrirAgendaParaFallbackDescripcion(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_HITOS_TICKET_PORTAL: [
        { TEXTO_HITO: 'Estado cambiado de Nuevo a En proceso', ES_MENSAJE_CLIENTE: 0 },
        { TEXTO_HITO: TEXTO_HITO_PRUEBA, ES_MENSAJE_CLIENTE: 1 },
        { TEXTO_HITO: 'Otra respuesta posterior del cliente', ES_MENSAJE_CLIENTE: 1 },
      ],
    });

    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();

    await expect(page.locator('#txtDescripcion')).toHaveValue(TEXTO_HITO_PRUEBA);
  });

  test('ticket sin pedido normalizado y sin ningún mensaje de cliente en el chat: #txtDescripcion queda vacío sin error', async ({ page }) => {
    const codReclamoPrueba = 555502;
    const erroresPagina = [];
    await abrirAgendaParaFallbackDescripcion(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_HITOS_TICKET_PORTAL: [
        { TEXTO_HITO: 'Estado cambiado de Nuevo a En proceso', ES_MENSAJE_CLIENTE: 0 },
      ],
    });
    page.on('pageerror', (err) => erroresPagina.push(err.message));

    await seleccionarRangoEnGrilla(page);
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();

    await expect(page.locator('#txtDescripcion')).toHaveValue('');
    expect(erroresPagina).toEqual([]);
  });
});

// Change: ba-mejorar-presentacion-eventos-calendario-agenda (ver openspec/changes/
// ba-mejorar-presentacion-eventos-calendario-agenda). Cubre la capability
// agendaEventoTickets/jerarquia-visual-contenido-evento: el contenido interno de cada evento
// (fc-content) ya no es un único nodo de texto plano -- eventRender (FullCalendar v4) arma un
// bloque con el ID destacado arriba-izquierda, el rango horario (HH:mm - HH:mm, sin fecha)
// arriba-derecha (baja de línea si no entra junto al ID, .fc-content-fila-superior con
// flex-wrap), el responsable (nombre de agenda, nunca se corta) debajo, y la descripción
// (NOMBRE_EVENTO, sin el prefijo de ID duplicado, ellipsis solo si no entra) debajo del
// responsable. Requirió además un fix de BD (PROC_GET_EVTOS_X_USUARIO/_X_CLIENTE/_X_USU_CLIENTE
// no devolvían COD_RECLAMO) -- ver db-scripts/agendaEventoTickets/aplicados/
// 20261023-agregar-cod-reclamo-salida-evtos.sql.
test.describe('jerarquía visual del contenido del evento (ba-mejorar-presentacion-eventos-calendario-agenda)', () => {
  test('evento de ticket: ID arriba-izquierda, rango horario arriba-derecha, responsable y descripción en líneas separadas debajo', async ({ page }) => {
    // Viewport ancho explícito: en el ancho default de Playwright la columna del día en vista
    // semanal puede ser angosta y hacer que el badge del ID + el rango horario no entren en la
    // misma fila (ver flex-wrap en design.md) -- este caso puntual asume pantalla de ancho normal.
    await page.setViewportSize({ width: 1600, height: 900 });
    const fechaHoy = formatoFecha(new Date());
    const codReclamoPrueba = 345435;

    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999010,
      NOMBRE_EVENTO: 'Revisar reclamo cliente',
      FECHA_HORA_INICIO: `${fechaHoy}T10:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T11:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
      COD_RECLAMO: codReclamoPrueba,
      CLIENTE_RECLAMO: 'Cliente de Prueba',
    }]);

    const evento = page.locator('.fc-event', { hasText: 'Revisar reclamo cliente' }).first();
    await expect(evento).toBeVisible();

    const bloqueId = evento.locator('.fc-event-id');
    const bloqueFecha = evento.locator('.fc-event-fecha');
    const bloqueResponsable = evento.locator('.fc-event-responsable');
    const bloqueDescripcion = evento.locator('.fc-event-descripcion');

    await expect(bloqueId).toHaveText(`#${codReclamoPrueba}`);
    await expect(bloqueFecha).toHaveText('10:00 - 11:00');
    await expect(bloqueResponsable).toHaveText('Bautista Rodriguez');
    await expect(bloqueDescripcion).toHaveText('Revisar reclamo cliente');

    // El ID y el rango horario son hermanos dentro de .fc-content-fila-superior (misma fila por
    // estructura de flexbox) -- se verifica la estructura del DOM en vez de comparar posiciones en
    // píxeles: medir boundingBox() de a uno resultó no determinístico en este entorno (reflow entre
    // llamadas sucesivas), sin relación con el CSS real. Ver flex-wrap en design.md para el caso en
    // que no entran en la misma fila.
    const estructuraFilaSuperior = await evento.locator('.fc-content-fila-superior').evaluate((el) => ({
      hijos: Array.from(el.children).map((c) => c.className),
    }));
    expect(estructuraFilaSuperior.hijos).toEqual(['fc-event-id', 'fc-event-fecha']);

    const cajaId = await bloqueId.boundingBox();
    const cajaResponsable = await bloqueResponsable.boundingBox();
    const cajaDescripcion = await bloqueDescripcion.boundingBox();
    expect(cajaId.y + cajaId.height).toBeLessThanOrEqual(cajaResponsable.y + 1);
    expect(cajaResponsable.y + cajaResponsable.height).toBeLessThanOrEqual(cajaDescripcion.y + 1);
  });

  test('descripción con el prefijo de ID ya incluido en NOMBRE_EVENTO: no se duplica en la línea de descripción', async ({ page }) => {
    const fechaHoy = formatoFecha(new Date());
    const codAsignacionPrueba = 6127;

    // Caso real detectado durante la implementación: NOMBRE_EVENTO ya trae el prefijo de ID
    // concatenado (texto autocompletado al agendar guardado tal cual).
    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999015,
      NOMBRE_EVENTO: `T#${codAsignacionPrueba} - Test PW orden kanban 1790173514418`,
      FECHA_HORA_INICIO: `${fechaHoy}T13:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T13:30:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
      COD_ASIGNACION_JK3: codAsignacionPrueba,
    }]);

    const evento = page.locator('.fc-event', { hasText: 'Test PW orden kanban' }).first();
    await expect(evento).toBeVisible();
    await expect(evento.locator('.fc-event-id')).toHaveText(`T#${codAsignacionPrueba}`);
    await expect(evento.locator('.fc-event-responsable')).toHaveText('Bautista Rodriguez');
    await expect(evento.locator('.fc-event-descripcion')).toHaveText('Test PW orden kanban 1790173514418');
  });

  test('evento de tarea: muestra T#<codigo> destacado igual que un evento de ticket', async ({ page }) => {
    const fechaHoy = formatoFecha(new Date());
    const codAsignacionPrueba = 2390;

    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999011,
      NOMBRE_EVENTO: 'Tarea de prueba',
      FECHA_HORA_INICIO: `${fechaHoy}T14:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T15:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
      COD_ASIGNACION_JK3: codAsignacionPrueba,
    }]);

    const evento = page.locator('.fc-event', { hasText: 'Tarea de prueba' }).first();
    await expect(evento).toBeVisible();
    await expect(evento.locator('.fc-event-id')).toHaveText(`T#${codAsignacionPrueba}`);
  });

  test('evento sin ticket ni tarea asociados: no deja un hueco vacío donde iría el ID', async ({ page }) => {
    const fechaHoy = formatoFecha(new Date());

    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999012,
      NOMBRE_EVENTO: 'Evento sin ticket ni tarea',
      FECHA_HORA_INICIO: `${fechaHoy}T16:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T17:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
    }]);

    const evento = page.locator('.fc-event', { hasText: 'Evento sin ticket ni tarea' }).first();
    await expect(evento).toBeVisible();
    await expect(evento.locator('.fc-event-id')).toHaveCount(0);
    await expect(evento.locator('.fc-event-fecha')).not.toHaveText('');
  });

  test('evento con color propio (tarea) conserva su color de fondo tras el nuevo render del contenido', async ({ page }) => {
    // Nota: ya no hay un evento con TICKET_FINALIZADO=1 para probar esto -- ba-agenda-evento-cliente-
    // modal-refactor filtra esos eventos directo en el SP (nunca llegan al JS), y el branch de color
    // gris que dependía de ese campo se eliminó de mapearEventos() por quedar inalcanzable. Se usa un
    // evento de tarea (color morado propio) para seguir cubriendo que eventRender() no pisa el
    // background-color fijado por FullCalendar.
    const fechaHoy = formatoFecha(new Date());
    const codAsignacionPrueba = 345500;
    const MORADO_EVENTO_TAREA = 'rgb(126, 87, 194)'; // #7e57c2

    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999013,
      NOMBRE_EVENTO: 'Tarea ya coloreada',
      FECHA_HORA_INICIO: `${fechaHoy}T09:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T10:00:00`,
      TICKET_FINALIZADO: 0,
      COD_ASIGNACION_JK3: codAsignacionPrueba,
    }]);

    const evento = page.locator('.fc-event', { hasText: 'Tarea ya coloreada' }).first();
    await expect(evento).toBeVisible();
    await expect(evento).toHaveCSS('background-color', MORADO_EVENTO_TAREA);
    await expect(evento.locator('.fc-event-id')).toHaveText(`T#${codAsignacionPrueba}`);
  });

  test('click en el evento sigue abriendo el modal de edición tras el nuevo render del contenido', async ({ page }) => {
    const fechaHoy = formatoFecha(new Date());

    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999014,
      NOMBRE_EVENTO: 'Evento click tras jerarquía visual',
      FECHA_HORA_INICIO: `${fechaHoy}T11:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T12:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
    }]);

    // abrirModalEditarEvento() pide PROC_GET_EVENTO_X_CODIGO (y cargarAsistentesDelEvento pide
    // PROC_GET_EVENTO_ASISTENTES) antes de mostrar el modal -- sin mockearlas, el click no llega a
    // abrir nada. Un único handler combinado con `route.continue()` como fallback (no 2
    // `mockearWebservice` separados): registrar 2 handlers nuevos después de `abrirAgenda` hace que
    // el último "se coma" cualquier método que no matchee (lo manda directo a la red real en vez de
    // caer al handler más viejo), rompiendo también las llamadas base de carga de agendas/eventos --
    // mismo gotcha ya documentado en "click en un evento existente sigue abriendo el modal en modo
    // edición" más arriba.
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVENTO_X_CODIGO')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({
            resultado: {
              Table: [{
                COD_AGENDA: COD_AGENDA_BAUTISTAR,
                EVENTO: 'Evento click tras jerarquía visual',
                DESCRIPCION: '',
                TIEMPO_AVISO: 10,
                INTERNO: 0,
                FECHA_EVENTO: `${fechaHoy}T11:00:00`,
                FECHA_HASTA: `${fechaHoy}T12:00:00`,
                TODO_DIA: 0,
                REALIZADO: 0,
              }],
            },
            codError: 0, error: '', tipo: 'dataset',
          }),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVENTO_ASISTENTES')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.continue();
    });

    await page.locator('.fc-event', { hasText: 'Evento click tras jerarquía visual' }).first().click();
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
  });
});

// Change: ba-agenda-evento-cliente-modal-refactor (ver openspec/changes/
// ba-agenda-evento-cliente-modal-refactor). Cubre la capability agendaEventoTickets/
// cliente-visible-modal-detalle-evento: al abrir el detalle de un evento (click sobre un evento
// existente), mostrarOrigenEvento() pobla #txtClienteTicket con extendedProps.clienteReclamo, que
// mapearEventos() ya trae en CLIENTE_RECLAMO (columna agregada en el SP de origen vía join a
// RECLAMOS/CLIENTES -- ver db-scripts/agendaEventoTickets/aplicados/).
test.describe('cliente del ticket visible en el modal de detalle de evento (ba-agenda-evento-cliente-modal-refactor)', () => {
  // Mismo patrón que "click en un evento existente sigue abriendo el modal en modo edición" y
  // "click en el evento sigue abriendo el modal..." de arriba: un único page.route adicional,
  // registrado DESPUÉS de abrirAgenda, resolviendo PROC_GET_EVENTO_X_CODIGO, PROC_GET_EVENTO_ASISTENTES
  // y PROC_GET_INFO_TICKET_PORTAL (esta última la dispara cargarContactoTicket tras mostrarOrigenEvento).
  async function mockearAperturaDetalle(page, { descripcionEvento, fechaHoy }) {
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVENTO_X_CODIGO')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({
            resultado: {
              Table: [{
                COD_AGENDA: COD_AGENDA_BAUTISTAR,
                EVENTO: descripcionEvento,
                DESCRIPCION: '',
                TIEMPO_AVISO: 10,
                INTERNO: 0,
                FECHA_EVENTO: `${fechaHoy}T10:00:00`,
                FECHA_HASTA: `${fechaHoy}T11:00:00`,
                TODO_DIA: 0,
                REALIZADO: 0,
              }],
            },
            codError: 0, error: '', tipo: 'dataset',
          }),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_GET_EVENTO_ASISTENTES')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_GET_INFO_TICKET_PORTAL')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [{ CONTACTO: '' }] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.continue();
    });
  }

  test('evento con ticket y cliente resuelto: el modal muestra el nombre del cliente en #txtClienteTicket', async ({ page }) => {
    const fechaHoy = formatoFecha(new Date());
    const codReclamoPrueba = 345600;

    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999020,
      NOMBRE_EVENTO: 'Evento con cliente resuelto',
      FECHA_HORA_INICIO: `${fechaHoy}T10:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T11:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
      COD_RECLAMO: codReclamoPrueba,
      CLIENTE_RECLAMO: 'Cliente de Prueba SA',
    }]);

    await mockearAperturaDetalle(page, { descripcionEvento: 'Evento con cliente resuelto', fechaHoy });

    await page.locator('.fc-event', { hasText: 'Evento con cliente resuelto' }).first().click();
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
    await expect(page.locator('#txtClienteTicket')).toHaveValue('Cliente de Prueba SA');
  });

  test('evento sin ticket asociado: #txtClienteTicket queda vacío sin error', async ({ page }) => {
    const fechaHoy = formatoFecha(new Date());
    const erroresPagina = [];
    page.on('pageerror', (err) => erroresPagina.push(err.message));

    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999021,
      NOMBRE_EVENTO: 'Evento sin ticket asociado',
      FECHA_HORA_INICIO: `${fechaHoy}T13:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T14:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
    }]);

    await mockearAperturaDetalle(page, { descripcionEvento: 'Evento sin ticket asociado', fechaHoy });

    await page.locator('.fc-event', { hasText: 'Evento sin ticket asociado' }).first().click();
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
    await expect(page.locator('#txtClienteTicket')).toHaveValue('');
    expect(erroresPagina).toEqual([]);
  });
});

// Change: ba-layout-calendario-agenda-eventos-tickets (ver openspec/changes/
// ba-layout-calendario-agenda-eventos-tickets). Cubre la capability agendaEventoTickets/
// panel-agendas-oculto-ancho-completo: cliente (DE_CREAR=0) y operador interno no-propio
// (DE_CREAR=1, PROPIO=0) ocultan #panelAgendas y expanden el panel real de
// #panelCalendarioAgenda (`[data-nombre_control="PANEL - #panelCalendarioAgenda"]`) a col-12 --
// antes el ancho se aplicaba por error sobre #CONTROL_CALENDARIO_MODAL (control interno de
// FullCalendar), dejando un hueco vacío donde estaba #panelAgendas. El operador "propio"
// (PROPIO=1, caso ya existente con YANINAN) no cambia.
//
// Usuarios reales de prueba (instancia CREAR, confirmados por el desarrollador):
// - PROPIO=0: USUARIOPRO/123 (mismo usuario que credenciales.admin en playwright/local/CREAR.json).
// - DE_CREAR=0 (cliente): PRUEBASTICKET/1, el mismo usuario de portal que dashboardTicketsCliente/
//   misTickets (credenciales.porFormulario['170421167-dashboardTicketsCliente']), con su propio
//   loginPath (/abm/loginAtencionTickets) y selectores -- por eso se reutiliza ese bloque entero de
//   credenciales (vía abrirFormulario credencialesOverride) en lugar de armar uno nuevo a mano.
const PANEL_CALENDARIO_AGENDA_SELECTOR = '[data-nombre_control="PANEL - #panelCalendarioAgenda"]';

async function abrirAgendaConCredenciales(page, credencialesOverride, eventos) {
  await mockearCargaBase(page, eventos || []);
  // El caso cliente dispara PROC_GET_EVTOS_X_USU_CLIENTE en vez de PROC_GET_EVT_X_USU_TICKETS --
  // se mockea también acá (sin eventos) para no depender de datos reales de la base de DESARROLLO.
  await mockearWebservice(page, 'PROC_GET_EVTOS_X_USU_CLIENTE', eventos || []);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO, credencialesOverride });
  await expect(page.locator('#calendar .fc-view')).toBeVisible();
}

test.describe('panel de agendas oculto y calendario a ancho completo (ba-layout-calendario-agenda-eventos-tickets)', () => {
  test('operador "propio" (DE_CREAR=1, PROPIO=1): #panelAgendas sigue visible, sin cambios', async ({ page }) => {
    await abrirAgenda(page);

    await expect(page.locator('#panelAgendas')).toBeVisible();
    await expect(page.locator(PANEL_CALENDARIO_AGENDA_SELECTOR)).not.toHaveClass(/\bcol-12\b/);
  });

  test('operador no-propio (DE_CREAR=1, PROPIO=0): #panelAgendas oculto y #panelCalendarioAgenda pasa a col-12', async ({ page }) => {
    await abrirAgendaConCredenciales(page, { usuario: 'USUARIOPRO', clave: '123' });

    await expect(page.locator('#panelAgendas')).toBeHidden();
    await expect(page.locator(PANEL_CALENDARIO_AGENDA_SELECTOR)).toHaveClass(/\bcol-12\b/);
    await expect(page.locator(PANEL_CALENDARIO_AGENDA_SELECTOR)).not.toHaveClass(/\bcol-md-8\b/);
  });

  test('cliente (DE_CREAR=0): #panelAgendas oculto y #panelCalendarioAgenda pasa a col-12 (antes quedaba angosto por el bug de #CONTROL_CALENDARIO_MODAL)', async ({ page }) => {
    const config = loadConfig(INSTANCIA);
    const credencialesCliente = config.credenciales.porFormulario['170421167-dashboardTicketsCliente'];

    await abrirAgendaConCredenciales(page, credencialesCliente);

    await expect(page.locator('#panelAgendas')).toBeHidden();
    await expect(page.locator(PANEL_CALENDARIO_AGENDA_SELECTOR)).toHaveClass(/\bcol-12\b/);
    await expect(page.locator(PANEL_CALENDARIO_AGENDA_SELECTOR)).not.toHaveClass(/\bcol-md-8\b/);
  });
});

// Change: ba-mostrar-cliente-agenda-ticket (ver openspec/changes/ba-mostrar-cliente-agenda-ticket),
// actualizado por ba-reordenar-datos-agenda-ticket (ver openspec/changes/
// ba-reordenar-datos-agenda-ticket). Cubre la capability agendaEventoTickets/
// jerarquia-visual-contenido-evento, requirement "Contenido del bloque de responsable según
// contexto": el bloque `.fc-event-responsable` muestra cliente, agenda, ambos (en dos líneas) o
// queda oculto, según si hay contexto de ticket (`_codClienteTicket`) y si el evento es propio o de
// otra agenda del cliente (`extendedProps.marcadoComoCliente`).
const COD_AGENDA_OTRA_DEL_CLIENTE_RESPONSABLE = 2001;

test.describe('contenido del bloque de responsable según contexto (ba-mostrar-cliente-agenda-ticket)', () => {
  test('vista normal sin ticket muestra cliente', async ({ page }) => {
    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999010,
      NOMBRE_EVENTO: 'Evento con cliente resuelto',
      FECHA_HORA_INICIO: `${formatoFecha(new Date())}T10:00:00`,
      FECHA_HORA_FIN: `${formatoFecha(new Date())}T11:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
      COD_RECLAMO: 555401,
      CLIENTE_RECLAMO: 'Cliente de Prueba',
    }]);

    const evento = page.locator('.fc-event', { hasText: 'Evento con cliente resuelto' }).first();
    await expect(evento.locator('.fc-event-responsable')).toHaveText('Cliente de Prueba');
    await expect(evento.locator('.fc-event-responsable')).not.toHaveText('Bautista Rodriguez');
  });

  test('vista normal sin ticket y sin cliente: el bloque de responsable no está presente', async ({ page }) => {
    await abrirAgenda(page, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Bautista Rodriguez',
      COD_EVENTO: 999011,
      NOMBRE_EVENTO: 'Evento libre sin ticket',
      FECHA_HORA_INICIO: `${formatoFecha(new Date())}T10:00:00`,
      FECHA_HORA_FIN: `${formatoFecha(new Date())}T11:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
    }]);

    const evento = page.locator('.fc-event', { hasText: 'Evento libre sin ticket' }).first();
    await expect(evento.locator('.fc-event-responsable')).toHaveCount(0);
  });

  // Bloqueado (no por este change): mismo harness limitation documentado más abajo para "evento de
  // otra agenda del cliente" y confirmado también contra los 3 tests preexistentes de
  // "ba-agenda-cliente-ticket" (ninguno tocado por este change) -- los 4 fallan igual corriendo la
  // suite: intentarAplicarAgendaInicial() nunca matchea el COD_USUARIO real de la sesión fuera de un
  // iframe, así que el calendario no llega a seleccionar agenda ni a pedir eventos en el camino
  // "ticket con cliente resuelto" (dual fetch). La lógica de lineasResponsable() para este escenario
  // (evento propio con clienteReclamo resuelto) queda verificada por lectura de código (ver
  // design.md) hasta que exista un harness que simule el iframe real.
  test.fixme('vista embebida desde ticket, evento propio: el bloque de responsable muestra el cliente del ticket (ba-reordenar-datos-agenda-ticket)', async ({ page }) => {
    const codReclamoPrueba = 555410;
    const fechaHoy = formatoFecha(new Date());

    await abrirAgendaConPosibleClienteTicket(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_INFO_TICKET_PORTAL: [{
        TITULO_TICKET: 'Ticket de prueba', PEDIDO_NORMALIZADO: null, COD_USUARIO_ASIGNADO: null,
        COD_CLIENTE_TICKET: COD_CLIENTE_TICKET_PRUEBA,
      }],
      PROC_GET_EVT_X_USU_TICKETS: [{
        COD_AGENDA: COD_AGENDA_BAUTISTAR, AGENDA: 'Bautista Rodriguez', COD_EVENTO: 999012,
        NOMBRE_EVENTO: 'Evento propio del ticket', FECHA_HORA_INICIO: `${fechaHoy}T10:00:00`, FECHA_HORA_FIN: `${fechaHoy}T11:00:00`,
        COLOR: COLOR_EVENTO_PRUEBA, TICKET_FINALIZADO: 0,
        COD_RECLAMO: codReclamoPrueba, CLIENTE_RECLAMO: 'Cliente de Prueba',
      }],
      PROC_GET_EVTOS_X_CLIENTE: [],
    });

    const evento = page.locator('.fc-event', { hasText: 'Evento propio del ticket' }).first();
    await expect(evento.locator('.fc-event-responsable')).toHaveCount(1);
    await expect(evento.locator('.fc-event-responsable')).toHaveText('Cliente de Prueba');
  });

  test('vista embebida desde ticket, evento propio sin cliente resuelto: el bloque de responsable no está presente (ba-reordenar-datos-agenda-ticket)', async ({ page }) => {
    const codReclamoPrueba = 555412;
    const fechaHoy = formatoFecha(new Date());

    await abrirAgendaConPosibleClienteTicket(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_INFO_TICKET_PORTAL: [{
        TITULO_TICKET: 'Ticket de prueba', PEDIDO_NORMALIZADO: null, COD_USUARIO_ASIGNADO: null,
        COD_CLIENTE_TICKET: COD_CLIENTE_TICKET_PRUEBA,
      }],
      PROC_GET_EVT_X_USU_TICKETS: [{
        COD_AGENDA: COD_AGENDA_BAUTISTAR, AGENDA: 'Bautista Rodriguez', COD_EVENTO: 999015,
        NOMBRE_EVENTO: 'Evento propio del ticket sin cliente', FECHA_HORA_INICIO: `${fechaHoy}T10:00:00`, FECHA_HORA_FIN: `${fechaHoy}T11:00:00`,
        COLOR: COLOR_EVENTO_PRUEBA, TICKET_FINALIZADO: 0,
      }],
      PROC_GET_EVTOS_X_CLIENTE: [],
    });

    const evento = page.locator('.fc-event', { hasText: 'Evento propio del ticket sin cliente' }).first();
    await expect(evento.locator('.fc-event-responsable')).toHaveCount(0);
  });

  // Bloqueado (no por este change): en producción este formulario se abre embebido en un <iframe>
  // desde detalleTicketInterno; este test (como el resto del describe preexistente "ba-agenda-
  // cliente-ticket" más arriba) navega directo a la URL en la página top-level, sin iframe. El
  // camino "ticket con cliente resuelto" (dual fetch PROC_GET_EVT_X_USU_TICKETS +
  // PROC_GET_EVTOS_X_CLIENTE) depende de que intentarAplicarAgendaInicial() matchee el
  // COD_USUARIO real de la sesión contra _agendasDeCrear -- fuera de un iframe, ese matching no se
  // resuelve igual (confirmado: _cod_usuario en el navegador no coincide con el esperado para
  // BAUTISTAR) y el calendario nunca selecciona agenda ni pide eventos. Esto ya rompía los otros
  // 3 tests de "ba-agenda-cliente-ticket" antes de este change -- no es una regresión introducida
  // acá. La lógica de contenidoResponsable() para este escenario (evento marcadoComoCliente=true)
  // queda verificada por lectura de código (ver design.md) hasta que se arme un harness que simule
  // el iframe real.
  test.fixme('vista embebida desde ticket, evento de otra agenda del cliente: muestra cliente y agenda en dos líneas (ba-reordenar-datos-agenda-ticket)', async ({ page }) => {
    const codReclamoPrueba = 555411;
    const fechaHoy = formatoFecha(new Date());

    await abrirAgendaConPosibleClienteTicket(page, { nroTicket: String(codReclamoPrueba) }, {
      PROC_GET_INFO_TICKET_PORTAL: [{
        TITULO_TICKET: 'Ticket de prueba', PEDIDO_NORMALIZADO: null, COD_USUARIO_ASIGNADO: null,
        COD_CLIENTE_TICKET: COD_CLIENTE_TICKET_PRUEBA,
      }],
      PROC_GET_EVT_X_USU_TICKETS: [],
      PROC_GET_EVTOS_X_CLIENTE: [{
        COD_AGENDA: COD_AGENDA_OTRA_DEL_CLIENTE_RESPONSABLE, AGENDA: 'Otra agenda del cliente', COD_EVENTO: 999013,
        NOMBRE_EVENTO: 'Evento de otra agenda del mismo cliente', FECHA_HORA_INICIO: `${fechaHoy}T12:00:00`, FECHA_HORA_FIN: `${fechaHoy}T13:00:00`,
        TICKET_FINALIZADO: 0,
        COD_RECLAMO: 555402, CLIENTE_RECLAMO: 'Cliente de Prueba',
      }],
    });

    const evento = page.locator('.fc-event', { hasText: 'Evento de otra agenda del mismo cliente' }).first();
    const bloquesResponsable = evento.locator('.fc-event-responsable');
    await expect(bloquesResponsable).toHaveCount(2);
    await expect(bloquesResponsable.nth(0)).toHaveText('Cliente de Prueba');
    await expect(bloquesResponsable.nth(1)).toHaveText('Otra agenda del cliente');
  });

  test('usuario cliente del portal (DE_CREAR=0): el bloque de responsable muestra la agenda, nunca el nombre del cliente', async ({ page }) => {
    const config = loadConfig(INSTANCIA);
    const credencialesCliente = config.credenciales.porFormulario['170421167-dashboardTicketsCliente'];
    const fechaHoy = formatoFecha(new Date());

    // PROC_GET_EVTOS_X_USU_CLIENTE puede traer eventos de más de una agenda de la misma cuenta de
    // cliente -- mostrar CLIENTE_RECLAMO no sirve (siempre resuelve al mismo cliente logueado), el
    // dato útil para distinguir eventos dentro de la cuenta es la agenda (evento.AGENDA).
    await abrirAgendaConCredenciales(page, credencialesCliente, [{
      COD_AGENDA: COD_AGENDA_BAUTISTAR,
      AGENDA: 'Agenda de prueba cliente',
      COD_EVENTO: 999014,
      NOMBRE_EVENTO: 'Evento del cliente del portal',
      FECHA_HORA_INICIO: `${fechaHoy}T10:00:00`,
      FECHA_HORA_FIN: `${fechaHoy}T11:00:00`,
      COLOR: COLOR_EVENTO_PRUEBA,
      TICKET_FINALIZADO: 0,
      COD_RECLAMO: 555403,
      CLIENTE_RECLAMO: 'Cliente de Prueba',
    }]);

    const evento = page.locator('.fc-event', { hasText: 'Evento del cliente del portal' }).first();
    await expect(evento.locator('.fc-event-responsable')).toHaveText('Agenda de prueba cliente');
    await expect(evento.locator('.fc-event-responsable')).not.toHaveText('Cliente de Prueba');
  });
});

// Change: ba-notificacion-agendamiento-evento-usuario-distinto (ver openspec/changes/
// ba-notificacion-agendamiento-evento-usuario-distinto). Cubre la capability agendaEventoTickets/
// notificacion-agendamiento-desarrollador -- "Aviso en vivo al dueño de la agenda sin necesidad de
// refrescar": dos sesiones reales (sin mockear PROC_GRABAR_EVT_TICKETS ni el hub SignalR), mismo
// criterio que detalleTicketInterno.spec.js (chat en vivo) y pruebaAdjuntos.spec.js -- el objetivo es
// validar el broadcast real vía ControlesChat.Send, no solo el markup. Usa el ticket real
// COD_RECLAMO 74834 (mismo ticket abierto que detalleTicketInterno.spec.js usa para sus tests de
// chat en vivo) y las agendas reales de BAUTISTAR (COD_USUARIO 34, COD_AGENDA_EVENTO 1001363,
// credencial default) y YANINAN (COD_USUARIO 22, COD_AGENDA_EVENTO 1001362, credencial
// credenciales.porFormulario['170421186-agendaEventoTickets']) -- confirmadas contra la base de
// DESARROLLO (USUARIOS.COD_AGENDA_EVENTO).
test.describe('aviso en vivo al dueño de la agenda al agendar un evento de ticket (ba-notificacion-agendamiento-evento-usuario-distinto)', () => {
  let contextosAbiertos;

  // Mismo motivo que detalleTicketInterno.spec.js: cada test levanta sesión(es) real(es) completas
  // (login + navegación + espera a que ControlesChat.ReSend registre el listener).
  test.setTimeout(120000);

  test.beforeEach(() => {
    contextosAbiertos = [];
  });

  test.afterEach(async () => {
    for (const context of contextosAbiertos) {
      await context.close();
    }
  });

  const COD_USUARIO_YANINAN = 22;
  const COD_AGENDA_YANINAN = 1001362;
  const COD_RECLAMO_REAL = 74834;

  async function abrirSesionEnAgenda(browser, credencialesOverride) {
    const context = await browser.newContext();
    const page = await context.newPage();
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO, credencialesOverride });
    await expect(page.locator('#calendar .fc-view')).toBeVisible();
    // ControlesChat.ReSend (plantilla.js) recién registra el listener
    // onNotifMsjTicketRecibido_U<COD_USUARIO> 2000ms después de conectar -- sin esta espera, un
    // broadcast emitido antes no tiene listener del lado receptor todavía (mismo motivo documentado
    // en detalleTicketInterno.spec.js).
    await page.waitForTimeout(2500);
    return { context, page };
  }

  // Slot variable (ver comentario de seleccionarRangoEnGrilla): evita colisionar con un evento real
  // ya agendado por una corrida anterior de este mismo test en el mismo día -- filas válidas 0 a 24
  // (minTime 07:00/maxTime 20:00, slots de 30'), acá se usan pares (una hora completa) entre 08:00 y
  // 18:00.
  function filaInicioUnica() {
    return 2 + ((Math.floor(Date.now() / 1000) % 11) * 2);
  }

  // Navega (con ?nroTicket= real) y agenda un evento nuevo contra el backend real -- sin mockear
  // PROC_GRABAR_EVT_TICKETS, así se ejecuta tal cual en producción y dispara (o no) el socket real.
  async function agendarEventoReal(page, { nroTicket, codAgenda }) {
    const urlActual = new URL(page.url());
    urlActual.searchParams.set('nroTicket', String(nroTicket));
    await gotoConReintento(page, urlActual.toString(), { waitUntil: 'networkidle' });
    await expect(page.locator('#calendar .fc-view')).toBeVisible();
    await expect(page.locator('.fc-time-grid .fc-bg td.fc-widget-content').first()).toBeVisible();

    await seleccionarRangoEnGrilla(page, filaInicioUnica());
    await expect(page.locator('#modalNuevoEvento')).toBeVisible();
    await page.selectOption('#ddlAgendaPrincipal', String(codAgenda));
    await page.fill('#txtDescripcion', `Descripción de prueba (aviso en vivo ${Date.now()})`);

    const [response] = await Promise.all([
      page.waitForResponse((res) => res.request().method() === 'POST'
        && (res.request().postData() || '').includes('_nombreMetodo_=PROC_GRABAR_EVT_TICKETS')),
      page.click('#btnGuardarEvento'),
    ]);
    const body = await response.json();
    return body.resultado.Table[0];
  }

  test('agendamiento cruzado (A agenda en la agenda de B): badge de B se actualiza en vivo y el dropdown muestra la fila correcta', async ({ browser }) => {
    const config = loadConfig(INSTANCIA);
    // IMPORTANTE: playwright/local/CREAR.json ya define credenciales.porFormulario para ESTE mismo
    // formulario (170421186-agendaEventoTickets → YANINAN) -- sin override explícito, abrirFormulario
    // resuelve esa entrada en vez de credenciales.default (BAUTISTAR), dejando a "A" logueado como el
    // mismo usuario que "B" (confirmado reproduciéndolo: HUBO_NOTIF_AGENDA volvía 0 por
    // autoagendamiento real). Por eso acá "A" fuerza default explícito.
    const sesionA = await abrirSesionEnAgenda(browser, config.credenciales.default); // BAUTISTAR
    const sesionB = await abrirSesionEnAgenda(browser, config.credenciales.porFormulario[FORMULARIO]); // YANINAN
    contextosAbiertos.push(sesionA.context, sesionB.context);

    const badgeB = sesionB.page.locator('#badge-campana-notificaciones');
    const cantidadAntes = (await badgeB.isVisible().catch(() => false)) ? Number(await badgeB.textContent()) : 0;

    const resultado = await agendarEventoReal(sesionA.page, { nroTicket: COD_RECLAMO_REAL, codAgenda: COD_AGENDA_YANINAN });
    expect(resultado.HUBO_NOTIF_AGENDA).toBe(1);
    expect(resultado.COD_USUARIO_NOTIF_AGENDA).toBe(COD_USUARIO_YANINAN);

    // Sesión B no recarga la página -- el badge se actualiza solo por el broadcast real de
    // ControlesChat.Send hacia "U" + COD_USUARIO_NOTIF_AGENDA.
    await expect(badgeB).toBeVisible({ timeout: 10000 });
    await expect.poll(async () => Number(await badgeB.textContent()), { timeout: 10000 }).toBeGreaterThan(cantidadAntes);

    await sesionB.page.locator('#campana-notificaciones').click();
    const listaB = sesionB.page.locator('#lista-dropdown-campana-notificaciones');
    await expect(listaB).toContainText(`te agendó el ticket #${COD_RECLAMO_REAL}`);
    await expect(listaB.locator(`a:has-text("#${COD_RECLAMO_REAL}")`)).toHaveClass(/text-primary/);
  });

  test('autoagendamiento (A agenda en su propia agenda): no dispara ningún aviso en vivo', async ({ browser }) => {
    const config = loadConfig(INSTANCIA);
    // Mismo motivo que el test de arriba: forzar default explícito en vez de confiar en la
    // resolución automática (que para ESTE formulario resuelve a YANINAN, no a BAUTISTAR).
    const sesionA = await abrirSesionEnAgenda(browser, config.credenciales.default); // BAUTISTAR
    contextosAbiertos.push(sesionA.context);

    const resultado = await agendarEventoReal(sesionA.page, { nroTicket: COD_RECLAMO_REAL, codAgenda: COD_AGENDA_BAUTISTAR });
    expect(resultado.HUBO_NOTIF_AGENDA).toBe(0);

    await sesionA.page.locator('#campana-notificaciones').click();
    const listaA = sesionA.page.locator('#lista-dropdown-campana-notificaciones');
    await expect(listaA).not.toContainText(`te agendó el ticket #${COD_RECLAMO_REAL}`);
  });
});
