const { test, expect } = require('@playwright/test');
const { loadConfig } = require('../helpers/login');

// Change: ba-quitar-captcha-login-portal-tickets (ver openspec/changes/
// ba-quitar-captcha-login-portal-tickets, capability loginAtencionTickets/quitar-captcha-login).
// El widget de reCAPTCHA (placeholder [RECAPTCHA] en el control HTMLBOX "mensaje",
// COD_PROCESO_SISTEMA_CONTROL 170428) se quitó del formulario: era un resabio visual sin función
// real, el envío del token ya estaba comentado en account/getLoginValido.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421166-loginAtencionTickets';

// El login del portal de tickets es servido por la misma instancia cliente que
// dashboardTicketsCliente (host/puerto distinto al de la instancia admin) -- ver
// playwright/local/CREAR.json, credenciales.porFormulario.
function resolveBaseUrl(config) {
  const override = config.credenciales?.porFormulario?.[FORMULARIO];
  return (override && override.baseUrl) || config.baseUrl;
}

async function abrirLogin(page) {
  const config = loadConfig(INSTANCIA);
  const baseUrl = resolveBaseUrl(config);
  await page.goto(`${baseUrl}/abm/loginAtencionTickets`, { waitUntil: 'networkidle' });
}

test('no renderiza ningún elemento de reCAPTCHA', async ({ page }) => {
  await abrirLogin(page);

  await expect(page.locator('.g-recaptcha')).toHaveCount(0);
  await expect(page.locator('iframe[src*="recaptcha"]')).toHaveCount(0);
  await expect(page.locator('script[src*="google.com/recaptcha"]')).toHaveCount(0);
  await expect(page.locator('#mensaje')).toBeEmpty();
});

test('muestra el título de bienvenida y el formulario de login', async ({ page }) => {
  await abrirLogin(page);

  await expect(page.getByRole('heading', { name: 'Bienvenido' })).toBeVisible();
  await expect(page.locator('#LOGIN')).toBeVisible();
  await expect(page.locator('#PASSWORD')).toBeVisible();
  await expect(page.locator('#INICIAR')).toBeVisible();
});

test('credenciales inválidas muestran el mensaje de error, sin depender de reCAPTCHA', async ({ page }) => {
  await abrirLogin(page);

  await page.locator('#LOGIN').fill('usuario_invalido_playwright');
  await page.locator('#PASSWORD').fill('clave_invalida_playwright');
  await page.locator('#INICIAR').click();

  await expect(page.locator('#alert-login-error')).toBeVisible();
  await expect(page.locator('#alert-login-error-msg')).not.toBeEmpty();
});
