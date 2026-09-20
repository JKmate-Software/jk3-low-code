'use strict';

// Caché de sesiones por dupla (entorno, usuario) — design D7.
//
// globalSetup abre una sesión por entorno con su usuario default y la persiste acá.
// Los tests la reaplican en su context en vez de completar el login uno por uno.
// Un spec que pide otro usuario (credenciales.porFormulario / porEscenario) tiene su
// propia entrada, cacheada con la misma mecánica.

const fs = require('node:fs');
const path = require('node:path');

const { DIR_RUNTIME } = require('./estado-corrida');

const DIR_SESIONES = path.join(DIR_RUNTIME, 'sesiones');

function claveSesion(entorno, usuario) {
  return `${entorno}__${usuario}`.replace(/[^A-Za-z0-9_.-]/g, '_');
}

function rutaSesion(entorno, usuario) {
  return path.join(DIR_SESIONES, `${claveSesion(entorno, usuario)}.json`);
}

async function guardarSesion(context, entorno, usuario) {
  fs.mkdirSync(DIR_SESIONES, { recursive: true });
  await context.storageState({ path: rutaSesion(entorno, usuario) });
}

function leerSesion(entorno, usuario) {
  const ruta = rutaSesion(entorno, usuario);
  if (!fs.existsSync(ruta)) {
    return null;
  }
  try {
    return JSON.parse(fs.readFileSync(ruta, 'utf-8'));
  } catch {
    return null;
  }
}

/**
 * Reaplica una sesión cacheada sobre un context nuevo: cookies y, si las hubiera,
 * las entradas de localStorage por origen. Es el equivalente en runtime de
 * `use.storageState`, que acá no sirve porque el archivo puede no existir todavía
 * (entorno inalcanzable, usuario no default) y Playwright falla la corrida entera
 * si el path declarado no existe.
 */
async function aplicarSesion(context, estado) {
  if (!estado) {
    return false;
  }
  if (Array.isArray(estado.cookies) && estado.cookies.length > 0) {
    await context.addCookies(estado.cookies);
  }
  const origins = Array.isArray(estado.origins) ? estado.origins : [];
  for (const origen of origins) {
    const entradas = origen.localStorage || [];
    if (entradas.length === 0) {
      continue;
    }
    await context.addInitScript(
      ({ origin, items }) => {
        if (window.location.origin !== origin) {
          return;
        }
        for (const item of items) {
          try {
            window.localStorage.setItem(item.name, item.value);
          } catch {
            /* localStorage no disponible en ese documento: no es un fallo del test */
          }
        }
      },
      { origin: origen.origin, items: entradas }
    );
  }
  return true;
}

function limpiarSesiones() {
  fs.rmSync(DIR_SESIONES, { recursive: true, force: true });
}

module.exports = {
  DIR_SESIONES,
  rutaSesion,
  guardarSesion,
  leerSesion,
  aplicarSesion,
  limpiarSesiones,
};
