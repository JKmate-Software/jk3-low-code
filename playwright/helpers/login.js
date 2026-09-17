const fs = require('fs');
const path = require('path');

function resolveCredenciales(config, formulario, escenario) {
  const porEscenario = config.credenciales && config.credenciales.porEscenario;
  if (escenario && formulario && porEscenario) {
    const clave = `${formulario}:${escenario}`;
    if (porEscenario[clave]) {
      return porEscenario[clave];
    }
    throw new Error(
      `No hay credenciales para el escenario '${escenario}' del formulario '${formulario}'. ` +
      `Agregá credenciales.porEscenario["${clave}"] = { usuario, clave } en tu playwright/local/<Instancia>.json.`
    );
  }
  const porFormulario = config.credenciales && config.credenciales.porFormulario;
  if (formulario && porFormulario && porFormulario[formulario]) {
    return porFormulario[formulario];
  }
  return config.credenciales.default;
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

async function abrirFormulario({ page, instancia, formulario, escenario }) {
  const config = loadConfig(instancia);
  const { usuario, clave } = resolveCredenciales(config, formulario, escenario);

  await page.goto(`${config.baseUrl}/account/login`, { waitUntil: 'networkidle' });
  await page.getByPlaceholder('Usuario').fill(usuario);
  await page.locator('#tbPassword').fill(clave);
  await page.getByRole('button', { name: 'Ingresar' }).click();

  // Algunos usuarios (según su configuración de punto de venta) disparan tras el login un
  // modal obligatorio "Seleccione una Caja" antes de dejar continuar, con una caja ya
  // preseleccionada por defecto. No todos los usuarios lo disparan, y puede tardar un poco
  // en aparecer (isVisible() no espera, por eso se usa waitFor con timeout explícito) — si
  // no aparece en ese lapso, se sigue de largo sin bloquear el resto de los usuarios.
  const dialogCajas = page.getByRole('heading', { name: 'Cajas' });
  const aparecioDialogCajas = await dialogCajas
    .waitFor({ state: 'visible', timeout: 8000 })
    .then(() => true)
    .catch(() => false);
  if (aparecioDialogCajas) {
    await page.getByRole('button', { name: 'Continuar' }).click();
    await dialogCajas.waitFor({ state: 'hidden', timeout: 8000 });
  }

  // Tras el click, la app dispara su propio redirect cliente (fuera de /account/login).
  // Hay que esperarlo ANTES de navegar nosotros, si no el goto siguiente puede
  // competir con ese redirect y Chromium lo aborta (net::ERR_ABORTED).
  await page.waitForURL((url) => !url.pathname.startsWith('/account/login'), { timeout: 15000 });

  const nombreSinPrefijo = formulario.replace(/^\d+-/, '');
  await page.goto(`${config.baseUrl}/abm/${nombreSinPrefijo}`, { waitUntil: 'networkidle' });
  return page;
}

module.exports = { abrirFormulario, loadConfig };
