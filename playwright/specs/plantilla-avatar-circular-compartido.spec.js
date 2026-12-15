const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig, gotoConReintento } = require('../helpers/login');

// Change: ba-avatar-usuario-unificado-plantilla. Cubre la capability
// portal_de_tickets/componente-avatar-circular-compartido: construirAvatarUsuario(tamano, fondo,
// nombreUsuario), agregada a la Plantilla "Portal de Tickets" (plantilla.js), se invoca en vivo vía
// page.evaluate dentro de 170421168-detalleTicket (formulario que ya carga esa plantilla) -- no hay
// mock de webservice involucrado, es una función JS pura sin llamadas a red.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421168-detalleTicket';
const NRO_TICKET = 74783;

async function mockearHitosVacios(page) {
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (postData && (postData.includes('_nombreMetodo_=PROC_GET_ADJUNTOS_TICKET_PORTAL') || postData.includes('_nombreMetodo_=PROC_GET_HITOS_TICKET_PORTAL'))) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.fallback();
  });
}

async function abrirDetalleTicket(page) {
  await mockearHitosVacios(page);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  const config = loadConfig(INSTANCIA);
  const baseUrl = (config.credenciales.porFormulario[FORMULARIO] || {}).baseUrl || config.baseUrl;
  await gotoConReintento(page, `${baseUrl}/abm/detalleTicket?nroTicket=${NRO_TICKET}`, { waitUntil: 'domcontentloaded' });
}

function evaluarAvatar(page, tamano, fondo, nombreUsuario) {
  return page.evaluate(({ tamano, fondo, nombreUsuario }) => window.construirAvatarUsuario(tamano, fondo, nombreUsuario), { tamano, fondo, nombreUsuario });
}

test.describe('construirAvatarUsuario (plantilla.js, Portal de Tickets)', () => {
  test('fondo es un color hexadecimal válido: pinta el círculo con ese color y muestra las iniciales', async ({ page }) => {
    await abrirDetalleTicket(page);

    const html = await evaluarAvatar(page, 1, '#3B82F6', 'Juan Perez');
    expect(html).toContain('background-color:#3B82F6');
    expect(html).toContain('JP');
    expect(html).not.toContain('<img');
  });

  test('fondo es un color hexadecimal con formato inválido: igual lo trata como color, sin caer a modo imagen', async ({ page }) => {
    await abrirDetalleTicket(page);

    const html = await evaluarAvatar(page, 1, '#asda', 'Juan Perez');
    expect(html).toContain('background-color:#asda');
    expect(html).toContain('JP');
    expect(html).not.toContain('<img');
  });

  test('fondo es una URL de imagen: muestra la imagen recortada, sin iniciales', async ({ page }) => {
    await abrirDetalleTicket(page);

    const html = await evaluarAvatar(page, 1, '/uploads/perfiles/170421-foto.jpg', 'Juan Perez');
    expect(html).toContain('<img');
    expect(html).toContain('/uploads/perfiles/170421-foto.jpg');
    expect(html).toContain('object-fit:cover');
    expect(html).not.toContain('JP');
  });

  test('fondo vacío o null: usa el color default #3B82F6 y muestra las iniciales', async ({ page }) => {
    await abrirDetalleTicket(page);

    const htmlVacio = await evaluarAvatar(page, 1, '', 'Juan Perez');
    expect(htmlVacio).toContain('background-color:#3B82F6');
    expect(htmlVacio).toContain('JP');

    const htmlNull = await evaluarAvatar(page, 1, null, 'Juan Perez');
    expect(htmlNull).toContain('background-color:#3B82F6');
    expect(htmlNull).toContain('JP');
  });

  test('los 3 tamaños predefinidos coinciden con diámetro y font-size exactos de los usos de referencia', async ({ page }) => {
    await abrirDetalleTicket(page);

    const tamano1 = await evaluarAvatar(page, 1, '#3B82F6', 'Juan Perez');
    expect(tamano1).toContain('width:30px;height:30px;font-size:12px;');

    const tamano2 = await evaluarAvatar(page, 2, '#3B82F6', 'Juan Perez');
    expect(tamano2).toContain('width:38px;height:38px;font-size:12px;');

    const tamano3 = await evaluarAvatar(page, 3, '#3B82F6', 'Juan Perez');
    expect(tamano3).toContain('width:64px;height:64px;font-size:22px;');
  });
});
