#!/usr/bin/env node
// Wrapper para correr los tests de Playwright usando el node_modules local del
// repo (instalado con `npm install` en el disco real, ver README.md).

const path = require('node:path');
const { spawnSync } = require('node:child_process');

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
  process.exit(1);
}

process.exit(result.status ?? 1);
