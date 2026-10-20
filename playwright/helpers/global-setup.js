'use strict';

// globalSetup de la suite (design D7 + D8).
//
// Por cada project (= entorno):
//   1. Chequea con una petición liviana y timeout corto que su baseUrl responde, y
//      registra el resultado en el estado de la corrida. Un entorno caído se detecta
//      una vez acá, no una vez por test esperando el timeout de navegación.
//   2. Si responde, abre UNA sesión con su usuario default y la persiste, para que
//      los tests de ese entorno partan de esa sesión en vez de loguearse cada uno.

const { chromium } = require('@playwright/test');

const { escribirEstado } = require('./estado-corrida');
const { MOTIVO_INALCANZABLE } = require('./motivos');
const { guardarSesion, limpiarSesiones } = require('./sesiones');
const { iniciarSesion } = require('./login');

const TIMEOUT_PREFLIGHT_MS = 5000;

async function responde(baseUrl) {
  try {
    const respuesta = await fetch(`${baseUrl}/account/login`, {
      method: 'GET',
      redirect: 'manual',
      signal: AbortSignal.timeout(TIMEOUT_PREFLIGHT_MS),
    });
    // Cualquier respuesta HTTP sirve como prueba de vida: lo que se está
    // descartando acá es el host caído / puerto cerrado, no un error de la app.
    return { alcanzable: true, status: respuesta.status };
  } catch (error) {
    return { alcanzable: false, detalle: error.message || String(error) };
  }
}

module.exports = async function globalSetup(config) {
  // Sesiones de una corrida anterior no valen: pueden ser de otro usuario o estar
  // vencidas, y el costo de rehacer un login por entorno es despreciable.
  limpiarSesiones();

  const estado = { generado: new Date().toISOString(), entornos: {} };

  for (const project of config.projects || []) {
    const metadata = project.metadata || {};
    const nombre = metadata.entorno || project.name;
    const baseUrl = metadata.baseUrl;

    if (!baseUrl) {
      estado.entornos[nombre] = {
        alcanzable: false,
        motivo: `${MOTIVO_INALCANZABLE}: el project '${nombre}' no declara baseUrl`,
      };
      continue;
    }

    const chequeo = await responde(baseUrl);
    if (!chequeo.alcanzable) {
      estado.entornos[nombre] = {
        alcanzable: false,
        baseUrl,
        motivo: `${MOTIVO_INALCANZABLE}: ${baseUrl} no respondió en ${TIMEOUT_PREFLIGHT_MS} ms (${chequeo.detalle})`,
      };
      console.warn(`[preflight] ${nombre}: ${estado.entornos[nombre].motivo}`);
      continue;
    }

    const usuarioDefault = (metadata.credenciales || {}).default;
    if (!usuarioDefault) {
      estado.entornos[nombre] = {
        alcanzable: true,
        baseUrl,
        sesionInicial: false,
        motivo: `playwright/local/${nombre}.json no define credenciales.default`,
      };
      continue;
    }

    // Un solo login por entorno acá; los tests reaplican esta sesión.
    const browser = await chromium.launch();
    try {
      const context = await browser.newContext();
      const page = await context.newPage();
      await iniciarSesion(page, baseUrl, usuarioDefault);
      await guardarSesion(context, nombre, usuarioDefault.usuario);
      await context.close();
      estado.entornos[nombre] = {
        alcanzable: true,
        baseUrl,
        sesionInicial: true,
        usuarioSesion: usuarioDefault.usuario,
      };
      console.log(`[preflight] ${nombre}: ok (sesión abierta como ${usuarioDefault.usuario})`);
    } catch (error) {
      // El entorno responde pero el login falló: NO es "entorno inalcanzable".
      // Se deja sin sesión cacheada y cada test se loguea por su cuenta; si el
      // login sigue fallando, el test falla, que es lo correcto.
      estado.entornos[nombre] = {
        alcanzable: true,
        baseUrl,
        sesionInicial: false,
        motivo: `No se pudo abrir la sesión inicial: ${error.message || error}`,
      };
      console.warn(`[preflight] ${nombre}: ${estado.entornos[nombre].motivo}`);
    } finally {
      await browser.close();
    }
  }

  escribirEstado(estado);
};
