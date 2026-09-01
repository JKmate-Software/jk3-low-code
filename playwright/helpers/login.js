const fs = require('fs');
const path = require('path');

function resolveCredenciales(config, formulario) {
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

async function abrirFormulario({ page, instancia, formulario }) {
  const config = loadConfig(instancia);
  const { usuario, clave } = resolveCredenciales(config, formulario);

  await page.goto(`${config.baseUrl}/account/login`, { waitUntil: 'networkidle' });
  await page.getByPlaceholder('Usuario').fill(usuario);
  await page.locator('#tbPassword').fill(clave);
  await page.getByRole('button', { name: 'Ingresar' }).click();
  // Tras el click, la app dispara su propio redirect cliente (fuera de /account/login).
  // Hay que esperarlo ANTES de navegar nosotros, si no el goto siguiente puede
  // competir con ese redirect y Chromium lo aborta (net::ERR_ABORTED).
  await page.waitForURL((url) => !url.pathname.startsWith('/account/login'), { timeout: 15000 });

  const nombreSinPrefijo = formulario.replace(/^\d+-/, '');
  await page.goto(`${config.baseUrl}/abm/${nombreSinPrefijo}`, { waitUntil: 'networkidle' });
  return page;
}

module.exports = { abrirFormulario, loadConfig };
