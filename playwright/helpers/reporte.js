'use strict';

// Lectura del reporte JSON de la corrida, para que run-tests.js pueda distinguir
// una corrida con entornos inalcanzables de una corrida con fallas de aserción
// (design D8).

const fs = require('node:fs');
const path = require('node:path');

const { DIR_RUNTIME } = require('./estado-corrida');
const { MOTIVO_INALCANZABLE } = require('./motivos');

const RUTA_REPORTE_JSON = path.join(DIR_RUNTIME, 'reporte.json');

// Exit codes de run-tests.js:
const EXIT_OK = 0;
const EXIT_FALLAS = 1; // el que ya devolvía Playwright ante tests fallidos
const EXIT_ENTORNO_INALCANZABLE = 78; // sin fallas de aserción, pero con entornos caídos

function recorrerSuites(suites, visitarTest) {
  for (const suite of suites || []) {
    for (const spec of suite.specs || []) {
      for (const test of spec.tests || []) {
        visitarTest(test, spec);
      }
    }
    recorrerSuites(suite.suites, visitarTest);
  }
}

/**
 * Resume el reporte JSON: cuántos tests fallaron por aserción y qué entornos
 * quedaron omitidos por estar inalcanzables.
 */
function resumirCorrida(rutaReporte = RUTA_REPORTE_JSON) {
  if (!fs.existsSync(rutaReporte)) {
    return null;
  }
  let reporte;
  try {
    reporte = JSON.parse(fs.readFileSync(rutaReporte, 'utf-8'));
  } catch {
    return null;
  }

  let fallados = 0;
  const entornosInalcanzables = new Set();

  recorrerSuites(reporte.suites, (test) => {
    const estado = test.status; // 'expected' | 'unexpected' | 'flaky' | 'skipped'
    if (estado === 'unexpected' || estado === 'flaky') {
      fallados += 1;
      return;
    }
    if (estado !== 'skipped') {
      return;
    }
    const motivos = (test.results || [])
      .flatMap((resultado) => resultado.annotations || [])
      .concat(test.annotations || [])
      .map((anotacion) => `${anotacion.type || ''} ${anotacion.description || ''}`);
    if (motivos.some((motivo) => motivo.includes(MOTIVO_INALCANZABLE))) {
      entornosInalcanzables.add(test.projectName || '(sin project)');
    }
  });

  return { fallados, entornosInalcanzables: [...entornosInalcanzables] };
}

module.exports = {
  RUTA_REPORTE_JSON,
  EXIT_OK,
  EXIT_FALLAS,
  EXIT_ENTORNO_INALCANZABLE,
  resumirCorrida,
};
