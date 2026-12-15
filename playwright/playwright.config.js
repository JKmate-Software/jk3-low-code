'use strict';

// Un project de Playwright por cada playwright/local/<Entorno>.json presente en
// esta máquina (design D1 del change ap-smoke-tests-multientorno).
//
// Consecuencias:
//   - `npm test` sin --project corre TODOS los entornos configurados.
//   - `npm test -- --project=HONDURAS` acota a uno.
//   - Sumar un entorno es agregar un archivo a playwright/local/, sin tocar
//     nada versionado.
//
// Ningún spec nombra un entorno: lo resuelven desde el project activo
// (ver helpers/login.js).

const { leerEntornosOFallar } = require('./helpers/entornos');
const { RUTA_REPORTE_JSON } = require('./helpers/reporte');

const entornos = leerEntornosOFallar();

module.exports = {
  testDir: './specs',
  // El ritual smoke ejercita TODOS los controles de un formulario, uno por uno:
  // un ABM grande son decenas de interacciones. Los 30 s por defecto de Playwright
  // alcanzan para una aserción puntual, no para el ritual completo.
  timeout: 120000,
  // Chequeo previo de entornos + una sesión por entorno (design D7, D8).
  globalSetup: require.resolve('./helpers/global-setup'),
  reporter: [
    ['list'],
    // Agrupa el resultado por causa: falla real / formulario no disponible /
    // entorno inalcanzable (design D8).
    [require.resolve('./helpers/reporter-resumen')],
    // run-tests.js lee este JSON para distinguir "entorno inalcanzable" de una
    // falla de aserciones y traducirlo a un exit code propio (design D8).
    ['json', { outputFile: RUTA_REPORTE_JSON }],
  ],
  projects: entornos.map((entorno) => ({
    name: entorno.nombre,
    use: {
      baseURL: entorno.baseUrl,
    },
    // Todo lo que el helper necesita para loguearse en este entorno. Los archivos
    // de local/ están gitignorados y las bases son de prueba (ver
    // docs/testing/playwright-config.md), igual que antes de este change.
    metadata: {
      entorno: entorno.nombre,
      baseUrl: entorno.baseUrl,
      credenciales: entorno.credenciales,
      modulosActivos: entorno.modulosActivos,
    },
  })),
};
