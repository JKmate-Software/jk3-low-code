const fs = require('fs');
const path = require('path');

function resolveCredenciales(config, formulario) {
  const porFormulario = config.credenciales && config.credenciales.porFormulario;
  if (formulario && porFormulario && porFormulario[formulario]) {
    return porFormulario[formulario];
  }
  return config.credenciales.default;
}

// Un override por formulario puede incluir su propio `baseUrl` (ej. un portal de
// cliente servido en un host/puerto distinto al de la instancia admin) -- si no lo
// trae, se usa el `baseUrl` de nivel instancia como siempre.
function resolveBaseUrl(config, credenciales) {
  return credenciales.baseUrl || config.baseUrl;
}

function loadConfig(instancia) {
  const configPath = path.join(__dirname, '..', 'local', `${instancia}.json`);
  if (!fs.existsSync(configPath)) {
    throw new Error(
      `No existe ${configPath}. Creá ese archivo con { baseUrl, credenciales } ` +
      `(ver docs/testing/playwright-config.md).`
    );
  }
  return JSON.parse(fs.readFileSync(configPath, 'utf-8'));
}

// El Portal de Tickets cliente dispara redirects propios por JS (ej. un setTimeout tras mostrar un
// mensaje, mismo patrón que otros formularios de este repo) que pueden seguir disparándose después
// de que la red ya está idle -- un goto nuestro puede competir con esos y abortar (net::ERR_ABORTED).
// Reintenta hasta `intentos` veces, tolerando solo ese error puntual.
async function gotoConReintento(page, url, opciones, intentos = 3) {
  for (let intento = 1; intento <= intentos; intento++) {
    try {
      await page.goto(url, opciones);
      return;
    } catch (error) {
      if (intento === intentos || !String(error).includes('ERR_ABORTED')) throw error;
      await page.waitForTimeout(1500);
    }
  }
}

async function completarFormularioLogin({ page, usuario, clave, selectorUsuario, selectorClave, selectorBoton }) {
  const campoUsuario = selectorUsuario ? page.locator(selectorUsuario) : page.getByPlaceholder('Usuario');
  await campoUsuario.fill(usuario);
  await page.locator(selectorClave).fill(clave);
  const botonIngresar = selectorBoton ? page.locator(selectorBoton) : page.getByRole('button', { name: 'Ingresar' });
  await botonIngresar.click();
}

// `credencialesOverride`: bloque de credenciales completo (usuario/clave/baseUrl/loginPath/
// selectores) a usar en lugar del resuelto por `formulario` en `credenciales.porFormulario` --
// útil cuando un mismo formulario necesita más de un usuario real de prueba según el caso (ej.
// distintos roles para un mismo DE_CREAR), sin duplicar el flujo completo de login (incluida la
// resolución del modal "Seleccion de cliente") en cada spec. Acepta cualquier bloque ya presente
// en `credenciales.porFormulario`/`credenciales.admin` de otro formulario, o uno ad-hoc.
async function abrirFormulario({ page, instancia, formulario, credencialesOverride }) {
  const config = loadConfig(instancia);
  const credenciales = credencialesOverride || resolveCredenciales(config, formulario);
  const { usuario, clave } = credenciales;
  const baseUrl = resolveBaseUrl(config, credenciales);
  // Un override por formulario puede además apuntar a un flujo de login distinto del genérico
  // /account/login (ej. el Portal de Tickets cliente loguea contra el formulario JK3
  // /abm/loginAtencionTickets, con sus propios ids #LOGIN/#PASSWORD/#INICIAR -- ver
  // playwright/local/CREAR.json, credenciales.porFormulario).
  const loginPath = credenciales.loginPath || '/account/login';
  const selectorUsuario = credenciales.selectorUsuario;
  const selectorClave = credenciales.selectorClave || '#tbPassword';
  const selectorBoton = credenciales.selectorBoton;

  // El Portal de Tickets cliente (override con loginPath propio) necesita loguearse DOS VECES, en
  // este orden exacto (confirmado por el desarrollador, ver memoria project-login-test-cliente):
  // primero el login genérico en la home ('/', formulario estándar getByPlaceholder('Usuario')/
  // #tbPassword/botón "Ingresar"), y recién después, ya con esa sesión abierta, loguearse de nuevo
  // en `loginPath` con los selectores propios del override (#LOGIN/#PASSWORD/#INICIAR) -- sin este
  // segundo login el usuario queda autenticado para navegar la app pero sin el contexto de cliente
  // completo (ej. COD_CLIENTE resuelve 0 en vez del cliente real). El goto a `loginPath` puede
  // competir con un redirect propio del server tras el primer login y abortar (net::ERR_ABORTED) --
  // por eso se tolera ese error puntual y se reintenta una vez. El submit del segundo login no
  // necesariamente navega a otra URL (puede resolverse por AJAX sin cambiar el pathname) -- por eso
  // acá solo se espera a que la red se asiente, no un cambio de URL.
  if (credenciales.loginPath) {
    await page.goto(`${baseUrl}/`, { waitUntil: 'networkidle' });
    await completarFormularioLogin({ page, usuario, clave, selectorClave: '#tbPassword' });
    await page.waitForURL((url) => !url.pathname.startsWith('/account/login'), { timeout: 15000 });

    await gotoConReintento(page, `${baseUrl}${loginPath}`, { waitUntil: 'networkidle' });
    await completarFormularioLogin({ page, usuario, clave, selectorUsuario, selectorClave, selectorBoton });
    await page.waitForLoadState('networkidle');
    // Deja pasar un redirect propio del server/JS que pueda dispararse recién después de que la red
    // ya está idle (ver nota de gotoConReintento), antes de navegar nosotros.
    await page.waitForTimeout(1500);
  } else {
    await page.goto(`${baseUrl}${loginPath}`, { waitUntil: 'networkidle' });
    await completarFormularioLogin({ page, usuario, clave, selectorUsuario, selectorClave, selectorBoton });
  }

  // Un usuario logueado puede estar vinculado a más de un cliente (ej. PRUEBASTICKET en el Portal
  // de Tickets): en ese caso aparece un modal "Seleccion de cliente" (SELECT AJAX) que hay que
  // resolver antes de poder continuar. Si el usuario tiene un único cliente asociado, este modal
  // no aparece y seguimos de largo.
  const modalSeleccionCliente = page.locator('.modal:has-text("Seleccion de cliente")');
  try {
    await modalSeleccionCliente.waitFor({ state: 'visible', timeout: 3000 });
    await page.locator('#ddlClienteUsuario_JKBTNCARET').click();
    await page.locator('#ddlClienteUsuario_JKMENU li').first().click();
    await page.locator('#CONTROL_FORM_1704248').click();
  } catch {
    // No apareció el modal dentro del timeout -- no había nada que resolver.
  }

  // Tras el click (o tras el login genérico, en el caso sin override), la app dispara su propio
  // redirect cliente (fuera de la página de login). Hay que esperarlo ANTES de navegar nosotros, si
  // no el goto siguiente puede competir con ese redirect y Chromium lo aborta (net::ERR_ABORTED).
  // Con override de loginPath no se exige este cambio de URL (ver nota arriba: el segundo login
  // puede resolverse sin navegar) -- el goto final de abajo igual lleva a la página correcta.
  if (!credenciales.loginPath) {
    await page.waitForURL((url) => !url.pathname.startsWith(loginPath) && !url.pathname.startsWith('/account/login'), { timeout: 15000 });
  }

  // 'load' (no 'networkidle') en este goto final: un formulario puede embeber contenido de
  // terceros con actividad de red continua (ej. el iframe de YouTube de la modal "Novedades" en
  // dashboardTicketsCliente, que no deja de hacer requests de fondo) y 'networkidle' nunca se
  // cumple en ese caso -- confirmado en vivo, colgaba el test bien por encima del timeout de 30s.
  // 'load' alcanza para que los specs puedan localizar/esperar sus propios controles después.
  const nombreSinPrefijo = formulario.replace(/^\d+-/, '');
  await gotoConReintento(page, `${baseUrl}/abm/${nombreSinPrefijo}`, { waitUntil: 'load' });
  return page;
}

module.exports = { abrirFormulario, loadConfig, gotoConReintento };
