const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// change fl-modcliente-consulta-serv-sepelio-solo-lectura (tarea JKmate #6347).
//
// No se pudo correr este spec ni explorar en vivo contra esta instancia durante la implementacion
// (no existe playwright/local/PLENITEST.json en este checkout, y el toolchain de Playwright no
// esta instalado aca -- ver playwright/README.md). Los selectores propios del rediseño
// (#tarjetasClienteSolicitante, .tarjeta-persona-modcliente, badges, botones nativos, etc) estan
// confirmados contra el form.html compilado real; los del modal generico de BrowsersJKMT.Iniciar
// (#modal-brw-frm, tests de "Limpiar") son la mejor estimacion posible sin verificacion en vivo --
// confirmar y ajustar con el toolchain real antes de dar la seccion por cerrada (ver tasks.md).
//
// El control que abria modCliente desde una fila de GRIDDETALLE (CONTROL_FORM_100381170) se
// elimino sin querer durante la implementacion y el desarrollador confirmo que no lo usa -- la
// unica via de entrada vigente es el icono "Modificar Cliente/Solicitante" (#TAB_MODCLI, dispara
// modcli() en FORM_SCRIPTS.js).

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1000110352-consulta_serv_sepelio';

// Fixtures reales de PLENITEST (tabla SERVICIO_SEPELIO), elegidos por tener cliente/solicitante en
// los dos estados que necesitan estos tests:
// - CODIGO_MISMA_PERSONA: COD_SERVICIO_SEPELIO 60646, COD_CLIENTE == COD_SOLICITANTE == 7448630
//   (FRANCO LEHMANN) -- mismo fixture que ya usa funerariaDestinoFinal.spec.js.
// - CODIGO_DISTINTOS: COD_SERVICIO_SEPELIO 60647, COD_CLIENTE 7448628 (CHRISTIAN LEHMANN),
//   COD_SOLICITANTE 7448630 (FRANCO LEHMANN).
const CODIGO_MISMA_PERSONA = '011013';
const CODIGO_DISTINTOS = '011014';

// change fl-separar-contratos-prevision-prenecesidad (Tarea JKmate #6398).
// COD_SERVICIO_SEPELIO 60644, codigo "011011" -- TIPO_SERVICIO.CONTRATOS_PREV_UTILI = 1 (verificado
// contra datos reales, mismo fixture que usa funerariaContratosPrevision.spec.js). CODIGO_DISTINTOS
// (60647) ya tiene CONTRATOS_PREV_UTILI = 0, reutilizado para el caso de "no se muestra".
const CODIGO_CON_CONTRATOS_PREVISION = '011011';

// Cliente real de PLENITEST, distinto de los dos fixtures de arriba, usado como "reemplazo" en los
// tests de "Limpiar" -- nombre y documento bien distintivos para evitar falsos positivos contra
// los apellidos "LEHMANN" de los fixtures de servicio.
const NRO_DOCUMENTO_REEMPLAZO = '900150224';
const COD_CLIENTE_REEMPLAZO = '7483545';
const NOMBRE_REEMPLAZO = 'HISPANIA';

async function abrirFormPlenitest(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

// Filtra GRIDDETALLE por Codigo (filtro exacto, ver consultarGrid() en FORM_SCRIPTS.js) y deja la
// unica fila resultante seleccionada -- condicion previa para abrir modCliente desde el icono
// "Modificar Cliente/Solicitante" (modcli() lee la fila seleccionada de la DataTable).
async function seleccionarServicio(page, codigo) {
  await page.locator('#txtCodFiltro').fill(codigo);
  await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Get_Ord_Serv_Sep')),
    page.locator('#CONTROL_FORM_100381098').click(),
  ]);
  const fila = page.locator('#GRIDDETALLE table tbody tr', { hasText: codigo });
  await expect(fila).toHaveCount(1);
  await fila.click();
}

// Abre modCliente desde el icono del menu de acciones y espera a que al menos una tarjeta termine
// de cargar (cargarDatosClienteModal/cargarDatosSolicitanteModal pegan por separado contra
// PROC_GET_CLIENTES_X_CODIGO -- esperar la tarjeta en vez del webservice evita depender de cuantas
// llamadas dispara segun si cliente/solicitante coinciden).
async function abrirModCliente(page, codigo) {
  await abrirFormPlenitest(page);
  await seleccionarServicio(page, codigo);
  await page.locator('#TAB_MODCLI').click();
  await expect(page.locator('#modCliente')).toBeVisible();
  await expect(page.locator('.tarjeta-persona-modcliente').first()).toBeVisible();
}

test('las tarjetas de cliente y solicitante no tienen ningun campo editable', async ({ page }) => {
  await abrirModCliente(page, CODIGO_DISTINTOS);
  await expect(page.locator('#tarjetasClienteSolicitante input')).toHaveCount(0);
  await expect(page.locator('#tarjetasClienteSolicitante textarea')).toHaveCount(0);
});

test('con cliente y solicitante distintos se muestran dos tarjetas separadas', async ({ page }) => {
  await abrirModCliente(page, CODIGO_DISTINTOS);

  const tarjetas = page.locator('.tarjeta-persona-modcliente');
  await expect(tarjetas).toHaveCount(2);

  const tarjetaCliente = tarjetas.filter({ has: page.locator('.badge-rol-cliente') });
  const tarjetaSolicitante = tarjetas.filter({ has: page.locator('.badge-rol-solicitante') });
  await expect(tarjetaCliente).toHaveCount(1);
  await expect(tarjetaSolicitante).toHaveCount(1);
  await expect(tarjetaCliente.locator('.tarjeta-persona-nombre')).toContainText(/CHRISTIAN/i);
  await expect(tarjetaSolicitante.locator('.tarjeta-persona-nombre')).toContainText(/FRANCO/i);

  // "misma persona" no debe aparecer cuando son personas distintas.
  await expect(page.locator('.tarjeta-info-misma')).toHaveCount(0);
});

test('con cliente y solicitante iguales se muestra una sola tarjeta unificada con el aviso de misma persona', async ({ page }) => {
  await abrirModCliente(page, CODIGO_MISMA_PERSONA);

  const tarjetas = page.locator('.tarjeta-persona-modcliente');
  await expect(tarjetas).toHaveCount(1);
  await expect(tarjetas.locator('.badge-rol-cliente')).toBeVisible();
  await expect(tarjetas.locator('.badge-rol-solicitante')).toBeVisible();

  const infoMisma = page.locator('.tarjeta-info-misma');
  await expect(infoMisma).toContainText(/misma persona/i);
  await expect(infoMisma.getByText('+ Asignar otro solicitante')).toBeVisible();
});

test('Editar datos abre el iframe de clientes_resumido con la clave y modoabm esperados', async ({ page }) => {
  await abrirModCliente(page, CODIGO_DISTINTOS);

  const codCliente = await page.locator('#hidCodCliente').inputValue();
  expect(codCliente).not.toBe('');

  const tarjetaCliente = page.locator('.tarjeta-persona-modcliente').filter({ has: page.locator('.badge-rol-cliente') });
  await tarjetaCliente.getByRole('button', { name: /Editar datos/i }).click();

  await expect(page.locator('#modCliente')).toBeHidden();
  await expect(page.locator('#MODAL_MODCLIENTERES')).toBeVisible();

  const src = await page.locator('#iframe_modcliente_resumido').getAttribute('src');
  expect(src).toContain('/abm/clientes_resumido');
  expect(src).toContain(`clave=${codCliente}`);
  expect(src).toContain('modoabm=1');

  const rol = await page.locator('#rolModCliente').inputValue();
  expect(rol).toBe('CLIENTE');
});

test('Limpiar sin ingresar ningun criterio pide completar al menos un campo', async ({ page }) => {
  await abrirModCliente(page, CODIGO_DISTINTOS);

  const tarjetaCliente = page.locator('.tarjeta-persona-modcliente').filter({ has: page.locator('.badge-rol-cliente') });
  await tarjetaCliente.getByRole('button', { name: 'Limpiar' }).click();

  await expect(page.locator('#modCliente')).toBeHidden();
  await expect(page.locator('#MODAL_BUSCAR_PERSONA')).toBeVisible();

  await page.locator('#btnConfirmarBusquedaPersonaNativo').click();
  // BSAlert() -- no se verifico en vivo el selector exacto de la notificacion, ajustar si no matchea.
  await expect(page.getByText('Ingrese al menos un criterio de búsqueda.')).toBeVisible();
  // La mini modal de busqueda sigue abierta (no se confirmo la busqueda).
  await expect(page.locator('#MODAL_BUSCAR_PERSONA')).toBeVisible();
});

test('Cancelar en el buscador de persona vuelve a mostrar modCliente sin cambios', async ({ page }) => {
  await abrirModCliente(page, CODIGO_DISTINTOS);

  const tarjetaCliente = page.locator('.tarjeta-persona-modcliente').filter({ has: page.locator('.badge-rol-cliente') });
  const nombreOriginal = await tarjetaCliente.locator('.tarjeta-persona-nombre').textContent();

  await tarjetaCliente.getByRole('button', { name: 'Limpiar' }).click();
  await expect(page.locator('#MODAL_BUSCAR_PERSONA')).toBeVisible();

  await page.locator('#btnCancelarPersonaModal').click();

  await expect(page.locator('#MODAL_BUSCAR_PERSONA')).toBeHidden();
  await expect(page.locator('#modCliente')).toBeVisible();
  await expect(tarjetaCliente.locator('.tarjeta-persona-nombre')).toHaveText(nombreOriginal || '');
});

test('Limpiar con un criterio dispara Actualizar_Cliente_SS con el cliente elegido y refresca la tarjeta', async ({ page }) => {
  await abrirModCliente(page, CODIGO_DISTINTOS);

  const tarjetaCliente = page.locator('.tarjeta-persona-modcliente').filter({ has: page.locator('.badge-rol-cliente') });
  await tarjetaCliente.getByRole('button', { name: 'Limpiar' }).click();
  await expect(page.locator('#MODAL_BUSCAR_PERSONA')).toBeVisible();

  await page.locator('#txtBuscarPersonaDoc').fill(NRO_DOCUMENTO_REEMPLAZO);
  await page.locator('#btnConfirmarBusquedaPersonaNativo').click();

  // Modal generico de BrowsersJKMT.Iniciar (mismo contenedor #modal-brw-frm que usa cualquier
  // Browser de la plataforma, ver consultageneralcliente.spec.js) -- no se verifico en vivo contra
  // esta instancia que buscarClienteBrow se abra ya filtrado por el CONDICION_NRO_DOC pasado, ni
  // que no requiera una busqueda adicional dentro del propio modal.
  const modalBrowser = page.locator('#modal-brw-frm');
  await expect(modalBrowser).toBeVisible();

  const fila = modalBrowser.locator('tbody tr', { hasText: NOMBRE_REEMPLAZO });
  await expect(fila).toHaveCount(1);
  await fila.locator('input[type=checkbox]').check();

  const [respuestaActualizar] = await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Actualizar_Cliente_SS')),
    modalBrowser.getByRole('button', { name: 'Seleccionar registro' }).click(),
  ]);
  const payload = decodeURIComponent((respuestaActualizar.request().postData() || '').replace(/\+/g, ' '));
  expect(payload).toContain(`PCOD_CLIENTE=${COD_CLIENTE_REEMPLAZO}`);

  await expect(page.locator('#modCliente')).toBeVisible();
  await expect(page.locator('#hidCodCliente')).toHaveValue(COD_CLIENTE_REEMPLAZO);
  await expect(tarjetaCliente.locator('.tarjeta-persona-nombre')).toContainText(new RegExp(NOMBRE_REEMPLAZO, 'i'));
});

test('Crear nueva persona abre /abm/clientes en una ventana nueva', async ({ page }) => {
  await abrirModCliente(page, CODIGO_DISTINTOS);

  const [popup] = await Promise.all([
    page.waitForEvent('popup'),
    page.locator('#btnCrearNuevaPersonaModCliente').click(),
  ]);
  await expect(popup).toHaveURL(/\/abm\/clientes(\?|$)/);
});

// change fl-separar-contratos-prevision-prenecesidad (Tarea JKmate #6398): boton de acceso a
// funeraria_contratos_prevision en el panel de acciones, condicionado a
// TIPO_SERVICIO.CONTRATOS_PREV_UTILI (PROC_GET_BOTONES_X_SSEP.HAB_CONTRATOS_PREVISION).
test('el servicio con CONTRATOS_PREV_UTILI muestra el boton de Contratos de Prevision', async ({ page }) => {
  await abrirFormPlenitest(page);
  await seleccionarServicio(page, CODIGO_CON_CONTRATOS_PREVISION);
  await expect(page.locator('#TAB_PREV')).toBeVisible();
});

test('el servicio sin CONTRATOS_PREV_UTILI no muestra el boton de Contratos de Prevision', async ({ page }) => {
  await abrirFormPlenitest(page);
  await seleccionarServicio(page, CODIGO_DISTINTOS);
  await expect(page.locator('#TAB_PREV')).toBeHidden();
});

test('click en el boton de Contratos de Prevision navega a funeraria_contratos_prevision', async ({ page }) => {
  await abrirFormPlenitest(page);
  await seleccionarServicio(page, CODIGO_CON_CONTRATOS_PREVISION);
  await expect(page.locator('#TAB_PREV')).toBeVisible();

  await page.locator('#TAB_PREV').click();
  await page.waitForURL(/\/abm\/funeraria_contratos_prevision/, { timeout: 15000 });
});
