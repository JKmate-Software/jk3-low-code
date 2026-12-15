#!/usr/bin/env node
// Wrapper para correr los tests de Playwright usando el node_modules local del
// repo (instalado con `npm install` en el disco real, ver README.md).

const path = require('node:path');
const { spawnSync } = require('node:child_process');

const {
  resumirCorrida,
  EXIT_OK,
  EXIT_FALLAS,
  EXIT_ENTORNO_INALCANZABLE,
} = require('./helpers/reporte');

const repoRoot = path.join(__dirname, '..');
const localNodeModules = path.join(repoRoot, 'node_modules');
// Se invoca cli.js directamente con `node`, no el shim .bin/playwright.cmd:
// pasar por el .cmd hace que Playwright cargue dos instancias distintas de
// @playwright/test y tire "did not expect test() to be called here".
const playwrightCli = path.join(
  localNodeModules,
  '@playwright',
  'test',
  'cli.js'
);

const configPath = path.join(__dirname, 'playwright.config.js');
const extraArgs = process.argv.slice(2);

const result = spawnSync(
  process.execPath,
  [playwrightCli, 'test', `--config=${configPath}`, ...extraArgs],
  { stdio: 'inherit' }
);

if (result.error) {
  if (result.error.code === 'ENOENT') {
    console.error(
      `No se encontró @playwright/test en ${localNodeModules}.\n` +
        'Correr `npm install` en la carpeta real del repo (nunca vía Z:\\...) — ver README.md.'
    );
  } else {
    console.error(result.error);
  }
  process.exit(EXIT_FALLAS);
}

const statusPlaywright = result.status ?? EXIT_FALLAS;

// Un entorno caído no es una regresión: si la corrida no tuvo ninguna falla de
// aserción pero sí entornos inalcanzables, se sale con un código propio para que
// eso sea distinguible sin leer el reporte (design D8).
const resumen = resumirCorrida();
if (resumen && resumen.entornosInalcanzables.length > 0) {
  console.error(
    `\nEntorno(s) inalcanzable(s) en esta corrida: ${resumen.entornosInalcanzables.join(', ')}.` +
      '\nSus tests quedaron omitidos, no fallidos.'
  );
  if (resumen.fallados === 0) {
    console.error(`Exit code ${EXIT_ENTORNO_INALCANZABLE} (entorno inalcanzable, sin fallas de aserción).`);
    process.exit(EXIT_ENTORNO_INALCANZABLE);
  }
  console.error(`Además hubo ${resumen.fallados} test(s) fallido(s): exit code ${EXIT_FALLAS}.`);
  process.exit(EXIT_FALLAS);
}

process.exit(statusPlaywright === 0 ? EXIT_OK : statusPlaywright);
