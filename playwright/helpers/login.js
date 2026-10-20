'use strict';

// Login y apertura de un formulario de JK3.
//
// El entorno NO se pasa por parámetro: sale del project de Playwright activo
// (design D2). Un spec solo declara qué formulario ejercita; contra qué base corre
// lo decide la corrida (`--project=<Entorno>`, o todos los entornos si no se pasa).

const { test } = require('@playwright/test');

const { estadoEntorno } = require('./estado-corrida');
const { MOTIVO_INALCANZABLE } = require('./motivos');
const { leerSesion, aplicarSesion, guardarSesion } = require('./sesiones');
const { saltarSiFormularioNoDisponible } = require('./disponibilidad');

/**
 * Datos del entorno del project activo: { nombre, baseUrl, credenciales, modulosActivos }.
 * Reemplaza al viejo loadConfig(instancia) — misma forma de objeto (baseUrl /
 * credenciales), pero resuelta desde el project en vez de leída del disco por el spec.
 */
function entornoActivo() {
  const info = test.info();
  const project = info && info.project;
  const metadata = (project && project.metadata) || {};
  if (!metadata.entorno) {
    throw new Error(
      'El project activo no trae metadata de entorno. Los tests tienen que correr ' +
        'con playwright/playwright.config.js, que genera un project por cada ' +
        'playwright/local/<Entorno>.json (ver docs/testing/playwright-config.md).'
    );
  }
  return {
    nombre: metadata.entorno,
    baseUrl: metadata.baseUrl,
    credenciales: metadata.credenciales,
    modulosActivos: metadata.modulosActivos || null,
  };
}

/**
 * Overrides de usuario DENTRO del entorno ya resuelto: primero por escenario
 * (<formulario>:<escenario>), si no por formulario, si no el default del entorno.
 */
function resolveCredenciales(entorno, formulario, escenario) {
  const credenciales = entorno.credenciales || {};
  const porEscenario = credenciales.porEscenario;
  if (escenario && formulario && porEscenario) {
    const clave = `${formulario}:${escenario}`;
    if (porEscenario[clave]) {
      return porEscenario[clave];
    }
    throw new Error(
      `No hay credenciales para el escenario '${escenario}' del formulario '${formulario}' ` +
        `en el entorno '${entorno.nombre}'. ` +
        `Agregá credenciales.porEscenario["${clave}"] = { usuario, clave } en ` +
        `playwright/local/${entorno.nombre}.json.`
    );
  }
  const porFormulario = credenciales.porFormulario;
  if (formulario && porFormulario && porFormulario[formulario]) {
    return porFormulario[formulario];
  }
  if (!credenciales.default) {
    throw new Error(
      `playwright/local/${entorno.nombre}.json no define credenciales.default.`
    );
  }
  return credenciales.default;
}

function nombreSinPrefijo(formulario) {
  // El prefijo numérico de COD_PROCESO_SISTEMA puede ser negativo (ej. "-11185-agendaEventoTickets").
  return formulario.replace(/^-?\d+-/, '');
}

/**
 * Completa el formulario de login de JK3 en la página dada y deja la sesión abierta.
 * Se usa tanto desde abrirFormulario como desde el globalSetup que cachea sesiones.
 */
async function iniciarSesion(page, baseUrl, { usuario, clave }) {
  await page.goto(`${baseUrl}/account/login`, { waitUntil: 'networkidle' });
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
}

/**
 * Omite el test en curso, con motivo explícito, si el entorno del project activo
 * quedó marcado como caído en el chequeo previo de `globalSetup` (design D8).
 * Se llama antes de cualquier navegación: un entorno inalcanzable no cuesta el
 * timeout de navegación de cada test.
 */
function saltarSiEntornoInalcanzable(entorno) {
  const estado = estadoEntorno(entorno.nombre);
  if (estado.alcanzable === false) {
    test.skip(true, estado.motivo || `${entorno.nombre}: ${MOTIVO_INALCANZABLE}`);
  }
}

function estaEnLogin(page) {
  try {
    return new URL(page.url()).pathname.toLowerCase().startsWith('/account/login');
  } catch {
    return false;
  }
}

/**
 * Abre un formulario en el entorno del project activo.
 *
 * Parte de la sesión que `globalSetup` dejó abierta para la dupla (entorno, usuario);
 * solo completa el login si esa sesión no existe o ya venció (design D7).
 *
 * @param {object} opciones
 * @param {import('@playwright/test').Page} opciones.page
 * @param {string} opciones.formulario  nombre de carpeta del formulario (con prefijo numérico)
 * @param {string} [opciones.escenario] override de usuario declarado en credenciales.porEscenario
 */
async function abrirFormulario({ page, formulario, escenario }) {
  const entorno = entornoActivo();
  saltarSiEntornoInalcanzable(entorno);

  const credenciales = resolveCredenciales(entorno, formulario, escenario);
  const urlFormulario = `${entorno.baseUrl}/abm/${nombreSinPrefijo(formulario)}`;
  const context = page.context();

  await aplicarSesion(context, leerSesion(entorno.nombre, credenciales.usuario));

  await page.goto(urlFormulario, { waitUntil: 'networkidle' });

  // Sesión vencida, inexistente o de otro usuario: la app nos devuelve al login.
  // Se rehace el login y se refresca la caché para los tests siguientes.
  //
  // Queda anotado en el reporte: con la sesión reutilizada de globalSetup esto NO
  // debería pasar (design D7), así que cada anotación `login` es un login extra
  // sobre el único que hace el setup por entorno.
  if (estaEnLogin(page)) {
    await iniciarSesion(page, entorno.baseUrl, credenciales);
    await guardarSesion(context, entorno.nombre, credenciales.usuario);
    test.info().annotations.push({
      type: 'login',
      description: `login rehecho en ${entorno.nombre} como ${credenciales.usuario}`,
    });
    await page.goto(urlFormulario, { waitUntil: 'networkidle' });
  }

  // El formulario puede existir en la base desde la que se generó el manifiesto y
  // no en la de este entorno: eso se omite con motivo, no se falla (design D6).
  await saltarSiFormularioNoDisponible(page, formulario, entorno.nombre);

  return page;
}

module.exports = {
  abrirFormulario,
  entornoActivo,
  iniciarSesion,
  resolveCredenciales,
  nombreSinPrefijo,
  saltarSiEntornoInalcanzable,
  estaEnLogin,
};
