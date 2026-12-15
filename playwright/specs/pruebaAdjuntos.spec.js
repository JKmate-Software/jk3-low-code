const { test, expect } = require('@playwright/test');
const { loadConfig } = require('../helpers/login');

// Change: ba-spike-chat-signalr-pruebaadjuntos (ver openspec/changes/
// ba-spike-chat-signalr-pruebaadjuntos). Cubre la capability
// pruebaAdjuntos/chat-tiempo-real-signalr sobre 170421180-pruebaAdjuntos: chat de dos usuarios
// fijos con mensajerÃ­a en tiempo real e indicador de "escribiendo" vÃ­a ControlesChat/ChatHub.
//
// A diferencia del resto de los specs del repo, acÃ¡ NO se mockea el webservice/hub -- el objetivo
// del spike es justamente validar el hub SignalR REAL de la plataforma, asÃ­ que se abren dos
// browser contexts logueados como los dos usuarios fijos del chat (sin mock de red posible sobre
// un WebSocket persistente). Credenciales reales (de prueba) pasadas directo por el desarrollador
// para este spec puntual -- no estÃ¡n en playwright/local/<Instancia>.json porque ese archivo
// resuelve una Ãºnica credencial por nombre de formulario (ver docs/testing/playwright-config.md),
// y acÃ¡ hacen falta dos sesiones distintas sobre el mismo formulario.
const INSTANCIA = 'CREAR';

const USUARIO_ADMIN = { usuario: 'BAUTISTAR', clave: '1' }; // COD_DESARROLLADOR 170421
const USUARIO_CLIENTE = { usuario: 'USUARIOPRO', clave: '123' }; // COD_DESARROLLADOR 17042111

async function loguearComoDesarrollador(browser, credenciales) {
  const config = loadConfig(INSTANCIA);
  const defaultCred = config.credenciales.default || {};
  const loginPath = defaultCred.loginPath || '/account/login';
  const selectorClave = defaultCred.selectorClave || '#tbPassword';
  const baseUrl = config.baseUrl;

  const context = await browser.newContext();
  const page = await context.newPage();

  await page.goto(`${baseUrl}${loginPath}`, { waitUntil: 'networkidle' });
  const campoUsuario = defaultCred.selectorUsuario
    ? page.locator(defaultCred.selectorUsuario)
    : page.getByPlaceholder('Usuario');
  await campoUsuario.fill(credenciales.usuario);
  await page.locator(selectorClave).fill(credenciales.clave);
  const botonIngresar = defaultCred.selectorBoton
    ? page.locator(defaultCred.selectorBoton)
    : page.getByRole('button', { name: 'Ingresar' });
  await botonIngresar.click();

  await page.waitForURL((url) => !url.pathname.startsWith(loginPath), { timeout: 15000 });

  // 'domcontentloaded', no 'networkidle': ControlesChat.ConectarServidor() del onLoad abre una
  // conexiÃ³n SignalR persistente apenas carga el formulario, asÃ­ que esperar networkidle acÃ¡
  // puede quedar colgado esperando que esa conexiÃ³n "termine" (nunca lo hace).
  await page.goto(`${baseUrl}/abm/pruebaAdjuntos`, { waitUntil: 'domcontentloaded' });
  await page.locator('#CHATTXT').waitFor({ state: 'visible', timeout: 15000 });

  return { context, page };
}

// Login sin la navegaciÃ³n final a /abm/pruebaAdjuntos (a diferencia de loguearComoDesarrollador),
// para poder instalar mocks de webservice ANTES de esa navegaciÃ³n -- a diferencia del resto de este
// archivo (chat real sin mockear), la vista ?testNotificacion de abajo sÃ­ se mockea: es un listado
// determinÃ­stico (PROC_LIST_NOTIF_MSJ_TICKET/PROC_MARCAR_*), no el hub SignalR en sÃ­.
async function loguearSinAbrirPruebaAdjuntos(browser, credenciales) {
  const config = loadConfig(INSTANCIA);
  const defaultCred = config.credenciales.default || {};
  const loginPath = defaultCred.loginPath || '/account/login';
  const selectorClave = defaultCred.selectorClave || '#tbPassword';
  const baseUrl = config.baseUrl;

  const context = await browser.newContext();
  const page = await context.newPage();

  await page.goto(`${baseUrl}${loginPath}`, { waitUntil: 'networkidle' });
  const campoUsuario = defaultCred.selectorUsuario
    ? page.locator(defaultCred.selectorUsuario)
    : page.getByPlaceholder('Usuario');
  await campoUsuario.fill(credenciales.usuario);
  await page.locator(selectorClave).fill(credenciales.clave);
  const botonIngresar = defaultCred.selectorBoton
    ? page.locator(defaultCred.selectorBoton)
    : page.getByRole('button', { name: 'Ingresar' });
  await botonIngresar.click();
  await page.waitForURL((url) => !url.pathname.startsWith(loginPath), { timeout: 15000 });

  return { context, page, baseUrl };
}

function bodyIncluyeMetodoNotif(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

function mockearWebserviceNotif(page, nombreMetodo, table) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodoNotif(postData, nombreMetodo)) {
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

// Change: ba-notificaciones-mensaje-ticket (ver openspec/changes/ba-notificaciones-mensaje-ticket).
// Cubre la capability prueba_adjuntos/vista-notificaciones-reales sobre 170421180-pruebaAdjuntos:
// listado/marcado de notificaciones REALES (NOTIF_MENSAJE_TICKET) activado por ?testNotificacion,
// en paralelo al prototipo de CHAT_PRUEBA (?notificaciones=1), sin tocarlo.
test.describe('abm/pruebaAdjuntos?testNotificacion - notificaciones reales de mensaje de ticket', () => {
  let contextoAbierto;

  test.afterEach(async () => {
    if (contextoAbierto) await contextoAbierto.close();
    contextoAbierto = undefined;
  });

  function filaNotif(overrides) {
    return Object.assign({
      COD_NOTIF_MENSAJE_TICKET: 1,
      COD_RECLAMO: 74783,
      COD_MENSAJE_CLIENTE: 555,
      NOMBRE_REMITENTE: 'Juan Perez',
      FECHA_HORA: '2026-10-28T10:00:00',
    }, overrides);
  }

  test('lista solo las notificaciones del usuario actual y oculta el chat/CHATTXT', async ({ browser }) => {
    const { context, page, baseUrl } = await loguearSinAbrirPruebaAdjuntos(browser, USUARIO_ADMIN);
    contextoAbierto = context;

    await mockearWebserviceNotif(page, 'PROC_LIST_NOTIF_MSJ_TICKET', [filaNotif({})]);
    await page.goto(`${baseUrl}/abm/pruebaAdjuntos?testNotificacion=1`, { waitUntil: 'domcontentloaded' });

    await expect(page.locator('#NOTIFLISTREAL')).toBeVisible();
    await expect(page.locator('#CHATTXT')).toHaveClass(/d-none/);
    await expect(page.locator('#NOTIFLISTREAL')).toContainText('Juan Perez');
    await expect(page.locator('#NOTIFLISTREAL')).toContainText('74783');
  });

  test('marcar una notificaciÃ³n como vista la quita del listado', async ({ browser }) => {
    const { context, page, baseUrl } = await loguearSinAbrirPruebaAdjuntos(browser, USUARIO_ADMIN);
    contextoAbierto = context;

    let marcoVista = false;
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodoNotif(postData, 'PROC_MARCAR_VISTA_NOTIF_TICKET')) {
        marcoVista = true;
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [{ RESULTADO: 1, MENSAJE_ERROR: null }] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      if (bodyIncluyeMetodoNotif(postData, 'PROC_LIST_NOTIF_MSJ_TICKET')) {
        const table = marcoVista ? [] : [filaNotif({})];
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: table }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.fallback();
    });

    await page.goto(`${baseUrl}/abm/pruebaAdjuntos?testNotificacion=1`, { waitUntil: 'domcontentloaded' });

    await expect(page.locator('#NOTIFLISTREAL')).toContainText('Juan Perez');
    await page.locator('#NOTIFLISTREAL .notif-real-visto').click();

    await expect(page.locator('#NOTIFLISTREAL')).toContainText('No tenÃ©s notificaciones nuevas.');
    expect(marcoVista).toBe(true);
  });

  test('marcar todas deja el listado en 0', async ({ browser }) => {
    const { context, page, baseUrl } = await loguearSinAbrirPruebaAdjuntos(browser, USUARIO_ADMIN);
    contextoAbierto = context;

    let marcoTodas = false;
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodoNotif(postData, 'PROC_MARCAR_TODAS_NOTIF_TICKET')) {
        marcoTodas = true;
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [{ RESULTADO: 1, MENSAJE_ERROR: null }] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      if (bodyIncluyeMetodoNotif(postData, 'PROC_LIST_NOTIF_MSJ_TICKET')) {
        const table = marcoTodas ? [] : [filaNotif({ COD_NOTIF_MENSAJE_TICKET: 1 }), filaNotif({ COD_NOTIF_MENSAJE_TICKET: 2 })];
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: table }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.fallback();
    });

    await page.goto(`${baseUrl}/abm/pruebaAdjuntos?testNotificacion=1`, { waitUntil: 'domcontentloaded' });

    await expect(page.locator('#NOTIFLISTREAL')).toContainText('Juan Perez');
    await page.locator('#NOTIFLISTREAL .notif-real-marcar-todas').click();

    await expect(page.locator('#NOTIFLISTREAL')).toContainText('No tenÃ©s notificaciones nuevas.');
    expect(marcoTodas).toBe(true);
  });

  test('?notificaciones=1 (prototipo CHAT_PRUEBA) sigue funcionando sin cambios', async ({ browser }) => {
    const { context, page, baseUrl } = await loguearSinAbrirPruebaAdjuntos(browser, USUARIO_ADMIN);
    contextoAbierto = context;

    await mockearWebserviceNotif(page, 'PROC_GET_NOTI_CHAT_PRUEBA', []);
    await page.goto(`${baseUrl}/abm/pruebaAdjuntos?notificaciones=1`, { waitUntil: 'domcontentloaded' });

    await expect(page.locator('#NOTIFLIST')).toBeVisible();
    await expect(page.locator('#NOTIFLISTREAL')).toHaveClass(/d-none/);
    await expect(page.locator('#CHATTXT')).toHaveClass(/d-none/);
  });
});

// Change: ba-pruebaadjuntos-panel-datos-personales (ver openspec/changes/
// ba-pruebaadjuntos-panel-datos-personales). Cubre las capabilities
// prueba_adjuntos/panel-datos-personales-bloqueado y prueba_adjuntos/prototipo-recorte-foto-perfil
// sobre 170421180-pruebaAdjuntos: panel "Datos personales" con 4 campos de ejemplo bloqueados, y
// visibilidad del panel de #PERFIL_FOTO condicionada a _usuario.ES_ADMIN.
test.describe('abm/pruebaAdjuntos - panel "Datos personales" y visibilidad de #PERFIL_FOTO', () => {
  let contextoAbierto;

  test.afterEach(async () => {
    if (contextoAbierto) await contextoAbierto.close();
    contextoAbierto = undefined;
  });

  test('el panel "Datos personales" se ve con los 4 campos precargados, no editables, y el de Teléfono es numérico', async ({ browser }) => {
    const { context, page, baseUrl } = await loguearSinAbrirPruebaAdjuntos(browser, USUARIO_CLIENTE);
    contextoAbierto = context;

    await page.goto(`${baseUrl}/abm/pruebaAdjuntos`, { waitUntil: 'domcontentloaded' });

    await expect(page.locator('#DATOS_PERSONALES_PANEL')).toBeVisible();

    const nombre = page.locator('#DATOS_PERSONALES_NOMBRE');
    const alias = page.locator('#DATOS_PERSONALES_ALIAS');
    const email = page.locator('#DATOS_PERSONALES_EMAIL');
    const telefono = page.locator('#DATOS_PERSONALES_TELEFONO');

    await expect(nombre).toHaveValue('Juan Pérez');
    await expect(alias).toHaveValue('jperez');
    await expect(email).toHaveValue('juan.perez@example.com');
    await expect(telefono).toHaveValue('1122334455');

    for (const campo of [nombre, alias, email, telefono]) {
      await expect(campo).toBeDisabled();
    }

    await expect(telefono).toHaveAttribute('type', 'number');
  });

  test('ambos paneles ("Datos personales" y el de #PERFIL_FOTO) ocupan ancho completo', async ({ browser }) => {
    const { context, page, baseUrl } = await loguearSinAbrirPruebaAdjuntos(browser, USUARIO_ADMIN);
    contextoAbierto = context;

    await page.goto(`${baseUrl}/abm/pruebaAdjuntos`, { waitUntil: 'domcontentloaded' });

    await expect(page.locator('div.col-12:has(#DATOS_PERSONALES_PANEL)')).toHaveCount(1);
    await expect(page.locator('div.col-12:has(#PERFIL_FOTO)')).toHaveCount(1);
  });

  test('el panel de #PERFIL_FOTO se ve cuando el usuario logueado es administrador', async ({ browser }) => {
    const { context, page, baseUrl } = await loguearSinAbrirPruebaAdjuntos(browser, USUARIO_ADMIN);
    contextoAbierto = context;

    await page.goto(`${baseUrl}/abm/pruebaAdjuntos`, { waitUntil: 'domcontentloaded' });

    await expect(page.locator('#PERFIL_FOTO')).toBeVisible();
  });

  test('el panel de #PERFIL_FOTO permanece oculto cuando el usuario logueado no es administrador', async ({ browser }) => {
    const { context, page, baseUrl } = await loguearSinAbrirPruebaAdjuntos(browser, USUARIO_CLIENTE);
    contextoAbierto = context;

    await page.goto(`${baseUrl}/abm/pruebaAdjuntos`, { waitUntil: 'domcontentloaded' });

    await expect(page.locator('#PERFIL_FOTO')).toBeHidden();
  });
});

test.describe('abm/pruebaAdjuntos - chat en tiempo real SignalR (pruebaAdjuntos/chat-tiempo-real-signalr)', () => {
  let contextosAbiertos;

  test.beforeEach(() => {
    contextosAbiertos = [];
  });

  test.afterEach(async () => {
    for (const context of contextosAbiertos) {
      await context.close();
    }
  });

  async function abrirAmbasSesiones(browser) {
    const admin = await loguearComoDesarrollador(browser, USUARIO_ADMIN);
    const cliente = await loguearComoDesarrollador(browser, USUARIO_CLIENTE);
    contextosAbiertos.push(admin.context, cliente.context);
    return { admin, cliente };
  }

  test('el receptor ve un mensaje nuevo sin recargar', async ({ browser }) => {
    const { admin, cliente } = await abrirAmbasSesiones(browser);
    const mensaje = `mensaje de prueba ${Date.now()}`;

    await admin.page.locator('#CHATTXT').fill(mensaje);
    await admin.page.locator('#CHATBTNENVIAR').click();

    // Sin ningÃºn reload del lado del cliente: el mensaje llega vÃ­a ControlesChat.Send ->
    // onMensajeChatPruebaRecibido -> repintado de CHATMSJS.
    await expect(cliente.page.locator('#CHATMSJS')).toContainText(mensaje, { timeout: 5000 });
  });

  test('el indicador de "escribiendo" aparece al tipear y desaparece al perder el foco', async ({ browser }) => {
    const { admin, cliente } = await abrirAmbasSesiones(browser);

    await expect(cliente.page.locator('#CHATESCRIBIENDO')).toHaveClass(/d-none/);

    await admin.page.locator('#CHATTXT').click();
    await admin.page.locator('#CHATTXT').pressSequentially('hola', { delay: 50 });

    // Throttle de ~600ms antes de emitir la seÃ±al (design.md).
    await expect(cliente.page.locator('#CHATESCRIBIENDO')).not.toHaveClass(/d-none/, { timeout: 2000 });

    await admin.page.locator('#CHATTXT').blur();

    await expect(cliente.page.locator('#CHATESCRIBIENDO')).toHaveClass(/d-none/, { timeout: 2000 });
  });

  test('tras enviar el mensaje, el indicador de "escribiendo" queda apagado del lado del receptor', async ({ browser }) => {
    const { admin, cliente } = await abrirAmbasSesiones(browser);

    await admin.page.locator('#CHATTXT').click();
    await admin.page.locator('#CHATTXT').pressSequentially('escribiendo un mensaje', { delay: 50 });
    await expect(cliente.page.locator('#CHATESCRIBIENDO')).not.toHaveClass(/d-none/, { timeout: 2000 });

    await admin.page.locator('#CHATTXT').fill('mensaje final de prueba');
    await admin.page.locator('#CHATBTNENVIAR').click();

    await expect(cliente.page.locator('#CHATESCRIBIENDO')).toHaveClass(/d-none/, { timeout: 3000 });
  });
});
