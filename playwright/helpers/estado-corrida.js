'use strict';

// Estado de la corrida escrito por globalSetup y leído por los tests y por
// run-tests.js (design D8).
//
// Guarda, por entorno, si su baseUrl respondió al chequeo previo. Un entorno
// inalcanzable no hace fallar sus tests con net::ERR_CONNECTION_TIMED_OUT uno por
// uno: quedan omitidos con motivo explícito, y los demás entornos corren igual.

const fs = require('node:fs');
const path = require('node:path');

const DIR_RUNTIME = path.join(__dirname, '..', '.runtime');
const RUTA_ESTADO = path.join(DIR_RUNTIME, 'estado-corrida.json');

const { MOTIVO_INALCANZABLE } = require('./motivos');

function escribirEstado(estado) {
  fs.mkdirSync(DIR_RUNTIME, { recursive: true });
  fs.writeFileSync(RUTA_ESTADO, JSON.stringify(estado, null, 2), 'utf-8');
}

function leerEstado() {
  if (!fs.existsSync(RUTA_ESTADO)) {
    return null;
  }
  try {
    return JSON.parse(fs.readFileSync(RUTA_ESTADO, 'utf-8'));
  } catch {
    return null;
  }
}

/**
 * Estado de un entorno puntual. Si no hay estado de corrida (ej. alguien invocó
 * el CLI de Playwright sin globalSetup), se asume alcanzable: la regla dura es no
 * omitir nada sin evidencia de que el entorno está caído.
 */
function estadoEntorno(nombre) {
  const estado = leerEstado();
  if (!estado || !estado.entornos || !estado.entornos[nombre]) {
    return { alcanzable: true, motivo: null };
  }
  return estado.entornos[nombre];
}

module.exports = {
  DIR_RUNTIME,
  RUTA_ESTADO,
  MOTIVO_INALCANZABLE,
  escribirEstado,
  leerEstado,
  estadoEntorno,
};
