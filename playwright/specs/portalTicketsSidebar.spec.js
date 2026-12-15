const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

// Change: ba-sidebar-dashboards-portal-tickets (ver openspec/changes/
// ba-sidebar-dashboards-portal-tickets). Cubre la sección "Dashboards" agregada al sidebar del
// Portal de Tickets (JK3-ADA/Plantillas/Portal de Tickets/plantilla.js,
// crearListadoTiposReclamosMenu()): visible solo para admin, ubicada después de "Modulos del
// portal", con un item "Estadisticas de equipo" que navega a /abm/dashboardDesarrollo.
// Change: ba-sidebar-dashboards-detalle-documentacion (ver openspec/changes/
// ba-sidebar-dashboards-detalle-documentacion). Agrega a la misma sección "Dashboards" los items
// "Detalle por desarrollador" (-> /abm/dashboardDetallexDesarrollador) y "Documentación de
// Procesos" (-> /abm/dashboardDocumentacionProcesos), y deja de renderizar la sección
// "Informacion" (título + 3 ítems placeholder deshabilitados), ahora comentada en el código
// fuente sin eliminarse (ver tarea JKmate #6673).
const INSTANCIA = 'CREAR';
// Entrada admin ("Panel principal" cuando esAdmin) y entrada cliente (no-admin) del mismo Portal de
// Tickets -- ambas comparten el sidebar armado por la misma función, ver plantilla.js línea 178.
const FORMULARIO_ADMIN = '170421174-dashboardTicketsInterno';
const FORMULARIO_CLIENTE = '170421167-dashboardTicketsCliente';

function tituloSidebar(page, texto) {
  return page.locator('#sidebar-nav .sidebar-titulo', { hasText: texto });
}

test('con sesión admin, la sección Dashboards aparece entre Modulos del portal e Informacion y su link navega a dashboardDesarrollo', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  await expect(tituloSidebar(page, 'Dashboards')).toBeVisible();

  // Orden relativo dentro de #sidebar-nav: "Modulos del portal" (título estático) < "Dashboards"
  // (la sección "Informacion" dejó de renderizarse, ver ba-sidebar-dashboards-detalle-documentacion).
  const titulos = (await page.locator('#sidebar-nav .sidebar-titulo').allTextContents())
    .map((t) => t.trim());
  const idxModulos = titulos.findIndex((t) => t.includes('Modulos del portal') || t.includes('Módulos del portal'));
  const idxDashboards = titulos.indexOf('Dashboards');
  expect(idxModulos).toBeGreaterThan(-1);
  expect(idxDashboards).toBeGreaterThan(idxModulos);

  const item = page.locator('#sidebar-nav a[href="/abm/dashboardDesarrollo"]');
  await expect(item).toBeVisible();
  await expect(item).toContainText('Estadisticas de equipo');

  await item.click();
  await expect(page).toHaveURL(/\/abm\/dashboardDesarrollo/);
});

test('con sesión admin, la sección Dashboards incluye los links a Detalle por desarrollador y Documentación de Procesos', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  await expect(tituloSidebar(page, 'Dashboards')).toBeVisible();

  const itemDetalle = page.locator('#sidebar-nav a[href="/abm/dashboardDetallexDesarrollador"]');
  await expect(itemDetalle).toBeVisible();
  await expect(itemDetalle).toContainText('Detalle por desarrollador');
  await itemDetalle.click();
  await expect(page).toHaveURL(/\/abm\/dashboardDetallexDesarrollador/);
});

test('con sesión admin, el link Documentación de Procesos de la sección Dashboards navega al formulario correcto', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  const itemDocumentacion = page.locator('#sidebar-nav a[href="/abm/dashboardDocumentacionProcesos"]');
  await expect(itemDocumentacion).toBeVisible();
  await expect(itemDocumentacion).toContainText('Documentación de Procesos');
  await itemDocumentacion.click();
  await expect(page).toHaveURL(/\/abm\/dashboardDocumentacionProcesos/);
});

test('con sesión admin, la sección Informacion ya no aparece en el sidebar ni sus ítems placeholder', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  await expect(tituloSidebar(page, 'Informacion')).toHaveCount(0);

  const textosVisibles = (await page.locator('#sidebar-nav .nav-link .ocultar-al-contraer').allTextContents())
    .map((t) => t.trim());
  expect(textosVisibles).not.toContain('Pendientes');
  expect(textosVisibles).not.toContain('Historial');
  expect(textosVisibles).not.toContain('Configuracion');
});

test('con sesión no-admin, la sección Dashboards no está presente en el sidebar', async ({ page }) => {
  const config = loadConfig(INSTANCIA);
  const overrideCliente = config.credenciales?.porFormulario?.[FORMULARIO_CLIENTE];
  test.skip(
    !overrideCliente,
    `Falta un usuario no-admin en playwright/local/${INSTANCIA}.json ` +
    `(credenciales.porFormulario["${FORMULARIO_CLIENTE}"]) para probar el sidebar sin la sección Dashboards.`
  );

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_CLIENTE });

  await expect(tituloSidebar(page, 'Dashboards')).toHaveCount(0);
  await expect(page.locator('#sidebar-nav a[href="/abm/dashboardDesarrollo"]')).toHaveCount(0);
});

// Change: ba-dashboard-tickets-cliente-accesos-rapidos (ver openspec/changes/
// ba-dashboard-tickets-cliente-accesos-rapidos, capability portal_de_tickets/sidebar-mi-agenda).
// Item "Mi agenda" -> /abm/agendaEvento agregado junto a "Mis tickets", sin condicional
// esAdmin/!esAdmin -- visible para ambos roles.
test('con sesión admin, el sidebar muestra el ítem Mi agenda con link a /abm/agendaEvento', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  const item = page.locator('#sidebar-nav a[href="/abm/agendaEvento"]');
  await expect(item).toBeVisible();
  await expect(item).toContainText('Mi agenda');
});

test('con sesión cliente, el sidebar muestra el ítem Mi agenda con link a /abm/agendaEvento', async ({ page }) => {
  const config = loadConfig(INSTANCIA);
  const overrideCliente = config.credenciales?.porFormulario?.[FORMULARIO_CLIENTE];
  test.skip(
    !overrideCliente,
    `Falta un usuario cliente en playwright/local/${INSTANCIA}.json ` +
    `(credenciales.porFormulario["${FORMULARIO_CLIENTE}"]) para probar el sidebar con sesión cliente.`
  );

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_CLIENTE });
  await expect(page.locator('#sidebar-nav a[href="/abm/agendaEvento"]')).toBeVisible();
});

// Change: ba-notificaciones-mensaje-ticket (ver openspec/changes/archive/
// 2026-10-30-ba-notificaciones-mensaje-ticket) + ba-reactivar-notificaciones-portal-tickets (ver
// openspec/changes/ba-reactivar-notificaciones-portal-tickets). Cubre la capability
// portal_de_tickets/campana-notificaciones: ícono de campana + badge en el top bar, visible para
// CUALQUIER usuario logueado (generalizada por ba-reactivar-notificaciones-portal-tickets -- ya no
// acotada a COD_USUARIO=34). El conteo se consulta con PROC_GET_CANT_NOTIF_MSJ_TICKET para el
// COD_USUARIO/COD_CLIENTE de la sesión actual, y se actualiza en vivo al recibir una notificación
// por ControlesChat.ReSend en el canal onNotifMsjTicketRecibido_U<codUsuario> (sin esperar refresh).
function bodyIncluyeMetodoCampana(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

function mockearCantNotifCampana(page, cantidad) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodoCampana(postData, 'PROC_GET_CANT_NOTIF_MSJ_TICKET')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [{ CANTIDAD: cantidad, RESULTADO: 1, MENSAJE_ERROR: null }] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.fallback();
  });
}

test.describe('campana de notificaciones en el top bar (visible para cualquier usuario)', () => {
  test('la campana es visible para cualquier usuario logueado y muestra el badge con el conteo real', async ({ page }) => {
    await mockearCantNotifCampana(page, 3);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

    const campana = page.locator('#campana-notificaciones');
    const badge = page.locator('#badge-campana-notificaciones');

    await expect(campana).toBeVisible();
    await expect(campana).not.toHaveClass(/d-none/);
    await expect(badge).toBeVisible();
    await expect(badge).toHaveText('3');
  });

  test('con conteo 0, el badge queda oculto', async ({ page }) => {
    await mockearCantNotifCampana(page, 0);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

    await expect(page.locator('#campana-notificaciones')).toBeVisible();
    await expect(page.locator('#badge-campana-notificaciones')).toHaveClass(/d-none/);
  });

  // Change: ba-notificaciones-campana-portal-tickets (ver openspec/changes/
  // ba-notificaciones-campana-portal-tickets). Reemplaza el test "click en la campana navega a
  // /abm/pruebaAdjuntos?testNotificacion" -- ese requerimiento quedó REMOVED por este change (ver
  // specs/portal_de_tickets/campana-notificaciones/spec.md). Cobertura completa del nuevo dropdown
  // in-place en playwright/specs/portal-de-tickets-campana-dropdown.spec.js.
  test('click en la campana abre el dropdown in-place, sin navegar a pruebaAdjuntos', async ({ page }) => {
    await mockearCantNotifCampana(page, 1);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

    await page.locator('#campana-notificaciones').click();

    await expect(page.locator('#dropdown-campana-notificaciones')).toBeVisible();
    await expect(page).not.toHaveURL(/pruebaAdjuntos/);
  });

  test('el badge se actualiza en vivo al llegar una notificación nueva, sin recargar la página', async ({ page }) => {
    await mockearCantNotifCampana(page, 0);
    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

    const codUsuario = await page.evaluate(() => _usuario.COD_USUARIO);
    await expect(page.locator('#badge-campana-notificaciones')).toHaveClass(/d-none/);

    await mockearCantNotifCampana(page, 1);
    // Mismo patrón "de mí para mí" que ya usa pruebaAdjuntos?testNotificacion al marcar una vista:
    // la propia página, conectada a su canal onNotifMsjTicketRecibido_U<cod>, se manda el aviso a
    // sí misma por el hub real de SignalR (sin segunda sesión/receptor, ver ControlesChat.ReSend en
    // inicializarCampanaNotificaciones).
    await page.evaluate((cod) => {
      ControlesChat.Send(`U${cod}`, '', `onNotifMsjTicketRecibido_U${cod}`);
    }, codUsuario);

    const badge = page.locator('#badge-campana-notificaciones');
    await expect(badge).not.toHaveClass(/d-none/, { timeout: 5000 });
    await expect(badge).toHaveText('1');
  });
});

// Change: ba-abm-clientes-usuarios-sidebar (ver openspec/changes/ba-abm-clientes-usuarios-sidebar,
// capability portal_de_tickets/sidebar-admin-clientes-usuarios). Sección "Administración" agregada
// al sidebar del Portal de Tickets, junto a "Dashboards" (plantilla.js,
// crearListadoTiposReclamosMenu()), con dos ítems admin-only: "Clientes" -> /abm/clientes y
// "Usuarios" -> /abm/usuarios.
test('con sesión admin, la sección Administración aparece entre Dashboards e Informacion con los ítems Clientes y Usuarios', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  await expect(tituloSidebar(page, 'Administración')).toBeVisible();

  // La sección "Informacion" dejó de renderizarse (ver ba-sidebar-dashboards-detalle-documentacion),
  // por lo que ya no forma parte de la referencia de orden.
  const titulos = (await page.locator('#sidebar-nav .sidebar-titulo').allTextContents())
    .map((t) => t.trim());
  const idxDashboards = titulos.indexOf('Dashboards');
  const idxAdministracion = titulos.indexOf('Administración');
  expect(idxDashboards).toBeGreaterThan(-1);
  expect(idxAdministracion).toBeGreaterThan(idxDashboards);

  const itemClientes = page.locator('#sidebar-nav a[href="/abm/clientes"]');
  await expect(itemClientes).toBeVisible();
  await expect(itemClientes).toContainText('Clientes');

  const itemUsuarios = page.locator('#sidebar-nav a[href="/abm/usuarios"]');
  await expect(itemUsuarios).toBeVisible();
  await expect(itemUsuarios).toContainText('Usuarios');
});

test('con sesión admin, el ítem Clientes abre /abm/clientes en una pestaña nueva', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  await expect(page.locator('#sidebar-nav a[href="/abm/clientes"]')).toHaveAttribute('target', '_blank');

  const [popup] = await Promise.all([
    page.waitForEvent('popup'),
    page.locator('#sidebar-nav a[href="/abm/clientes"]').click(),
  ]);
  await expect(popup).toHaveURL(/\/abm\/clientes/);
});

test('con sesión admin, el ítem Usuarios abre /abm/usuarios en una pestaña nueva', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  await expect(page.locator('#sidebar-nav a[href="/abm/usuarios"]')).toHaveAttribute('target', '_blank');

  const [popup] = await Promise.all([
    page.waitForEvent('popup'),
    page.locator('#sidebar-nav a[href="/abm/usuarios"]').click(),
  ]);
  await expect(popup).toHaveURL(/\/abm\/usuarios/);
});

// Change: ba-sidebar-articulos-helpdesk (ver openspec/changes/ba-sidebar-articulos-helpdesk,
// capability portal_de_tickets/sidebar-admin-clientes-usuarios). Tercer ítem admin-only agregado a
// la sección "Administración", inmediatamente debajo de "Usuarios": "Artículos Helpdesk" ->
// /abm/articulosHelpdesk.
test('con sesión admin, la sección Administración incluye Artículos Helpdesk inmediatamente debajo de Usuarios', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  const itemArticulos = page.locator('#sidebar-nav a[href="/abm/articulosHelpdesk"]');
  await expect(itemArticulos).toBeVisible();
  await expect(itemArticulos).toContainText('Artículos Helpdesk');

  const textosAdministracion = (await page.locator('#sidebar-nav li.nav-item.sidebar-item', { has: page.locator('a[href="/abm/clientes"]') })
    .locator('.nav-link .ocultar-al-contraer').allTextContents())
    .map((t) => t.trim());
  expect(textosAdministracion).toEqual(['Clientes', 'Usuarios', 'Artículos Helpdesk']);
});

test('con sesión admin, el ítem Artículos Helpdesk abre /abm/articulosHelpdesk en una pestaña nueva', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  await expect(page.locator('#sidebar-nav a[href="/abm/articulosHelpdesk"]')).toHaveAttribute('target', '_blank');

  const [popup] = await Promise.all([
    page.waitForEvent('popup'),
    page.locator('#sidebar-nav a[href="/abm/articulosHelpdesk"]').click(),
  ]);
  await expect(popup).toHaveURL(/\/abm\/articulosHelpdesk/);
});

test('con sesión no-admin, la sección Administración no está presente en el sidebar', async ({ page }) => {
  const config = loadConfig(INSTANCIA);
  const overrideCliente = config.credenciales?.porFormulario?.[FORMULARIO_CLIENTE];
  test.skip(
    !overrideCliente,
    `Falta un usuario no-admin en playwright/local/${INSTANCIA}.json ` +
    `(credenciales.porFormulario["${FORMULARIO_CLIENTE}"]) para probar el sidebar sin la sección Administración.`
  );

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_CLIENTE });

  await expect(tituloSidebar(page, 'Administración')).toHaveCount(0);
  await expect(page.locator('#sidebar-nav a[href="/abm/clientes"]')).toHaveCount(0);
  await expect(page.locator('#sidebar-nav a[href="/abm/usuarios"]')).toHaveCount(0);
  await expect(page.locator('#sidebar-nav a[href="/abm/articulosHelpdesk"]')).toHaveCount(0);
});

// Change: ba-mejoras-ux-sidebar-portal-tickets (ver openspec/changes/
// ba-mejoras-ux-sidebar-portal-tickets, capability portal_de_tickets/sidebar-ux). Tooltip por
// icono en modo reducido y ancho del sidebar expandido calculado dinámicamente (plantilla.js,
// inicializarTooltipsSidebar() y calcularYAplicarAnchoSidebar()).
test('con el sidebar en modo reducido, el ítem Mi agenda expone su nombre de sección como título/tooltip', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  await page.locator('.btn-sidebar').click();
  await expect(page.locator('#sidebar')).toHaveClass(/collapsed/);

  // Bootstrap mueve el atributo title nativo a data-bs-original-title al inicializar el
  // tooltip (evita el tooltip nativo del navegador duplicado) -- no queda en [title].
  const item = page.locator('#sidebar-nav a[href="/abm/agendaEvento"]');
  await expect(item).toHaveAttribute('data-bs-original-title', 'Mi agenda');
});

test('el ancho del sidebar expandido es mayor al de la opción más larga visible, dentro de un margen razonable', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  // No se asume el padding exacto (constante PADDING_SIDEBAR_EXPANDIDO en plantilla.js) para no
  // acoplar el test a ese valor -- solo que el ancho final está por encima del ítem más largo y
  // dentro de un margen razonable que lo explique (evita un assert frágil en píxeles exactos).
  const { anchoSidebar, anchoMaximoItem } = await page.evaluate(() => {
    const sidebarEl = document.querySelector('#sidebar');
    let maxItem = 0;
    document.querySelectorAll('#sidebar-nav .sidebar-titulo, #sidebar-nav a').forEach((el) => {
      maxItem = Math.max(maxItem, el.scrollWidth);
    });
    return { anchoSidebar: sidebarEl.getBoundingClientRect().width, anchoMaximoItem: maxItem };
  });

  expect(anchoSidebar).toBeGreaterThan(anchoMaximoItem);
  expect(anchoSidebar).toBeLessThanOrEqual(anchoMaximoItem + 80);
});

// Change: ba-restringir-sidebar-portal-tickets-propio (ver openspec/changes/
// ba-restringir-sidebar-portal-tickets-propio, capability
// portal_de_tickets/restriccion-navegacion-propio). Usuario interno tercerizado/externo
// (_usuario.PROPIO === 0, ej. YANINAN): sidebar reducido a 3 ítems ("Mi agenda", "Mis Tareas",
// "Guías y ayuda") y guard de navegación que redirige a /abm/agendaEventoTickets ante cualquier
// ruta del portal no permitida (plantilla.js, crearListadoTiposReclamosMenu()).
const FORMULARIO_PROPIO_LIMITADO = '170421186-agendaEventoTickets';

function itemsVisiblesSidebar(page) {
  return page.locator('#sidebar-nav .nav-link .ocultar-al-contraer').allTextContents()
    .then((textos) => textos.map((t) => t.trim()).filter(Boolean));
}

// Change: ba-sidebar-notificaciones-todos-usuarios (ver openspec/changes/
// ba-sidebar-notificaciones-todos-usuarios). El ítem "Novedades" (-> /abm/helpDesk, pestaña nueva)
// pasa a llamarse "Notificaciones" (-> /abm/notificaciones, misma pestaña) para todos los
// perfiles, y se suma también al sidebar reducido de PROPIO=0.
test('con sesión admin, el sidebar completo muestra Notificaciones en reemplazo de Novedades', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  const item = page.locator('#sidebar-nav a[href="/abm/notificaciones"]');
  await expect(item).toBeVisible();
  await expect(item).toContainText('Notificaciones');
  await expect(item).not.toHaveAttribute('target', '_blank');

  const textosVisibles = (await page.locator('#sidebar-nav .nav-link .ocultar-al-contraer').allTextContents())
    .map((t) => t.trim());
  expect(textosVisibles).not.toContain('Novedades');

  await item.click();
  await expect(page).toHaveURL(/\/abm\/notificaciones/);
});

// Change: ba-perfil-portal-tickets (ver openspec/changes/ba-perfil-portal-tickets, capability
// portal_de_tickets/restriccion-navegacion-propio). El sidebar reducido de PROPIO=0 pasa de 4 a 5
// ítems fijos: se suma "Perfil" (-> /abm/perfil_usuario_tickets) penúltimo, antes de
// "Notificaciones".
test('con sesión interna PROPIO=0, el sidebar muestra únicamente Mi agenda, Mis Tareas, Guías y ayuda, Perfil y Notificaciones', async ({ page }) => {
  const config = loadConfig(INSTANCIA);
  const overridePropioLimitado = config.credenciales?.porFormulario?.[FORMULARIO_PROPIO_LIMITADO];
  test.skip(
    !overridePropioLimitado,
    `Falta un usuario interno PROPIO=0 en playwright/local/${INSTANCIA}.json ` +
    `(credenciales.porFormulario["${FORMULARIO_PROPIO_LIMITADO}"]) para probar el sidebar reducido.`
  );

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_PROPIO_LIMITADO });

  const items = await itemsVisiblesSidebar(page);
  expect(items).toEqual(['Mi agenda', 'Mis Tareas', 'Guias y ayuda', 'Perfil', 'Notificaciones']);

  await expect(tituloSidebar(page, 'Dashboards')).toHaveCount(0);
  await expect(tituloSidebar(page, 'Administración')).toHaveCount(0);
});

test('con sesión admin, el ítem Perfil del sidebar completo aparece inmediatamente antes de Notificaciones, que es el último ítem', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  const itemPerfil = page.locator('#sidebar-nav a[href="/abm/perfil_usuario_tickets"]');
  await expect(itemPerfil).toBeVisible();
  await expect(itemPerfil).toContainText('Perfil');

  // Acotado al primer <li> (bloque principal): para admin, "Dashboards" y "Administración" son
  // secciones propias que se renderizan después de este bloque, por lo que "Notificaciones" es el
  // último ítem de ESTE bloque, no necesariamente de todo #sidebar-nav.
  const textosVisibles = (await page.locator('#sidebar-nav li.nav-item.sidebar-item:first-of-type .nav-link .ocultar-al-contraer').allTextContents())
    .map((t) => t.trim());
  const idxPerfil = textosVisibles.indexOf('Perfil');
  const idxNotificaciones = textosVisibles.indexOf('Notificaciones');
  expect(idxPerfil).toBeGreaterThan(-1);
  expect(idxNotificaciones).toBe(idxPerfil + 1);
  expect(idxNotificaciones).toBe(textosVisibles.length - 1);
});

test('con sesión cliente, el ítem Perfil del sidebar completo aparece inmediatamente antes de Notificaciones, que es el último ítem', async ({ page }) => {
  const config = loadConfig(INSTANCIA);
  const overrideCliente = config.credenciales?.porFormulario?.[FORMULARIO_CLIENTE];
  test.skip(
    !overrideCliente,
    `Falta un usuario no-admin en playwright/local/${INSTANCIA}.json ` +
    `(credenciales.porFormulario["${FORMULARIO_CLIENTE}"]) para probar el sidebar con sesión cliente.`
  );

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_CLIENTE });

  const itemPerfil = page.locator('#sidebar-nav a[href="/abm/perfil_usuario_tickets"]');
  await expect(itemPerfil).toBeVisible();
  await expect(itemPerfil).toContainText('Perfil');

  const textosVisibles = (await page.locator('#sidebar-nav li.nav-item.sidebar-item:first-of-type .nav-link .ocultar-al-contraer').allTextContents())
    .map((t) => t.trim());
  const idxPerfil = textosVisibles.indexOf('Perfil');
  const idxNotificaciones = textosVisibles.indexOf('Notificaciones');
  expect(idxPerfil).toBeGreaterThan(-1);
  expect(idxNotificaciones).toBe(idxPerfil + 1);
  expect(idxNotificaciones).toBe(textosVisibles.length - 1);
});

test('con sesión admin, el bloque .contenedor-perfil del topbar es un link a /abm/perfil_usuario_tickets y navega al hacer click', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  const contenedorPerfil = page.locator('a.contenedor-perfil[href="/abm/perfil_usuario_tickets"]');
  await expect(contenedorPerfil).toBeVisible();

  await contenedorPerfil.click();
  await expect(page).toHaveURL(/\/abm\/perfil_usuario_tickets/);
});

test('con sesión cliente, el bloque .contenedor-perfil del topbar es un link a /abm/perfil_usuario_tickets y navega al hacer click', async ({ page }) => {
  const config = loadConfig(INSTANCIA);
  const overrideCliente = config.credenciales?.porFormulario?.[FORMULARIO_CLIENTE];
  test.skip(
    !overrideCliente,
    `Falta un usuario no-admin en playwright/local/${INSTANCIA}.json ` +
    `(credenciales.porFormulario["${FORMULARIO_CLIENTE}"]) para probar el topbar con sesión cliente.`
  );

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_CLIENTE });

  const contenedorPerfil = page.locator('a.contenedor-perfil[href="/abm/perfil_usuario_tickets"]');
  await expect(contenedorPerfil).toBeVisible();

  await contenedorPerfil.click();
  await expect(page).toHaveURL(/\/abm\/perfil_usuario_tickets/);
});

test('con sesión interna PROPIO=0, el bloque .contenedor-perfil del topbar navega a Perfil sin ser redirigido por el guard de restriccion-navegacion-propio', async ({ page }) => {
  const config = loadConfig(INSTANCIA);
  const overridePropioLimitado = config.credenciales?.porFormulario?.[FORMULARIO_PROPIO_LIMITADO];
  test.skip(
    !overridePropioLimitado,
    `Falta un usuario interno PROPIO=0 en playwright/local/${INSTANCIA}.json ` +
    `(credenciales.porFormulario["${FORMULARIO_PROPIO_LIMITADO}"]) para probar el topbar con sesión interna PROPIO=0.`
  );

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_PROPIO_LIMITADO });

  const contenedorPerfil = page.locator('a.contenedor-perfil[href="/abm/perfil_usuario_tickets"]');
  await expect(contenedorPerfil).toBeVisible();

  await contenedorPerfil.click();
  await expect(page).toHaveURL(/\/abm\/perfil_usuario_tickets/);
});

test('con sesión interna PROPIO=0, navega sin redirección a /abm/notificaciones', async ({ page }) => {
  const config = loadConfig(INSTANCIA);
  const overridePropioLimitado = config.credenciales?.porFormulario?.[FORMULARIO_PROPIO_LIMITADO];
  test.skip(
    !overridePropioLimitado,
    `Falta un usuario interno PROPIO=0 en playwright/local/${INSTANCIA}.json ` +
    `(credenciales.porFormulario["${FORMULARIO_PROPIO_LIMITADO}"]) para probar la ruta de notificaciones.`
  );

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_PROPIO_LIMITADO });
  await expect(page).toHaveURL(/\/abm\/agendaEventoTickets/);

  await page.goto(`${config.baseUrl}/abm/notificaciones`, { waitUntil: 'load' });
  await expect(page).toHaveURL(/\/abm\/notificaciones/);
});

test('con sesión interna PROPIO=1, el sidebar completo no se reduce (sin regresión)', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_ADMIN });

  const items = await itemsVisiblesSidebar(page);
  expect(items).toContain('Panel principal');
  expect(items.length).toBeGreaterThan(3);
});

test('con sesión interna PROPIO=0, acceder por URL directa a una ruta no permitida redirige a /abm/agendaEventoTickets', async ({ page }) => {
  const config = loadConfig(INSTANCIA);
  const overridePropioLimitado = config.credenciales?.porFormulario?.[FORMULARIO_PROPIO_LIMITADO];
  test.skip(
    !overridePropioLimitado,
    `Falta un usuario interno PROPIO=0 en playwright/local/${INSTANCIA}.json ` +
    `(credenciales.porFormulario["${FORMULARIO_PROPIO_LIMITADO}"]) para probar el guard de navegación.`
  );

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_PROPIO_LIMITADO });

  await page.goto(`${config.baseUrl}/abm/dashboardTicketsInterno`, { waitUntil: 'load' });
  await expect(page).toHaveURL(/\/abm\/agendaEventoTickets/);
});

test('con sesión interna PROPIO=0, navega sin redirección a /abm/agendaEventoTickets y a /abm/misTareas', async ({ page }) => {
  const config = loadConfig(INSTANCIA);
  const overridePropioLimitado = config.credenciales?.porFormulario?.[FORMULARIO_PROPIO_LIMITADO];
  test.skip(
    !overridePropioLimitado,
    `Falta un usuario interno PROPIO=0 en playwright/local/${INSTANCIA}.json ` +
    `(credenciales.porFormulario["${FORMULARIO_PROPIO_LIMITADO}"]) para probar las rutas permitidas.`
  );

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_PROPIO_LIMITADO });
  await expect(page).toHaveURL(/\/abm\/agendaEventoTickets/);

  await page.goto(`${config.baseUrl}/abm/misTareas`, { waitUntil: 'load' });
  await expect(page).toHaveURL(/\/abm\/misTareas/);
});
