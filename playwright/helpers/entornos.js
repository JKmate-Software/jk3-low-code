'use strict';

// Lectura de los entornos configurados en playwright/local/<Entorno>.json.
//
// Cada archivo de esa carpeta (gitignorada, propia de cada máquina) declara UN
// entorno: su baseUrl y sus credenciales. `playwright.config.js` emite un project
// de Playwright por cada uno, así que el nombre del archivo es el nombre del
// project (DESARROLLO.json -> `--project=DESARROLLO`).
//
// Este módulo es la única puerta de entrada a esos archivos: los specs no los leen
// nunca — resuelven su entorno desde el project activo (ver helpers/login.js).

const fs = require('node:fs');
const path = require('node:path');

const DIR_LOCAL = path.join(__dirname, '..', 'local');

const MENSAJE_SIN_ENTORNOS = [
  'No hay ningún entorno de Playwright configurado en esta máquina.',
  '',
  `Se buscaron archivos *.json en: ${DIR_LOCAL}`,
  '',
  'Creá al menos un archivo playwright/local/<Entorno>.json con esta forma:',
  '',
  '  {',
  '    "baseUrl": "http://host:puerto",',
  '    "credenciales": { "default": { "usuario": "...", "clave": "..." } }',
  '  }',
  '',
  'El nombre del archivo (sin .json) es el nombre del entorno y del project de',
  'Playwright: DESARROLLO.json se corre con `npm test -- --project=DESARROLLO`.',
  '',
  'Ver docs/testing/playwright-config.md.',
].join('\n');

function validarEntorno(archivo, contenido) {
  const ref = `playwright/local/${archivo}`;
  if (!contenido || typeof contenido !== 'object') {
    throw new Error(`${ref} no contiene un objeto JSON. Ver docs/testing/playwright-config.md.`);
  }
  if (!contenido.baseUrl) {
    throw new Error(`${ref} no define "baseUrl". Ver docs/testing/playwright-config.md.`);
  }
  if (!contenido.credenciales || !contenido.credenciales.default) {
    throw new Error(
      `${ref} no define "credenciales.default" ({ usuario, clave }). ` +
        'Ver docs/testing/playwright-config.md.'
    );
  }
}

/**
 * Devuelve un entorno por cada playwright/local/*.json presente, ordenados por
 * nombre. Array vacío si la carpeta no existe o no tiene ningún .json.
 */
function leerEntornos() {
  if (!fs.existsSync(DIR_LOCAL)) {
    return [];
  }
  return fs
    .readdirSync(DIR_LOCAL)
    .filter((archivo) => archivo.toLowerCase().endsWith('.json'))
    .sort()
    .map((archivo) => {
      const ruta = path.join(DIR_LOCAL, archivo);
      let contenido;
      try {
        contenido = JSON.parse(fs.readFileSync(ruta, 'utf-8'));
      } catch (error) {
        throw new Error(`playwright/local/${archivo} no es JSON válido: ${error.message}`);
      }
      validarEntorno(archivo, contenido);
      return {
        nombre: archivo.replace(/\.json$/i, ''),
        baseUrl: String(contenido.baseUrl).replace(/\/+$/, ''),
        credenciales: contenido.credenciales,
        // Opcional: módulos activos del entorno, usado para decidir si un
        // formulario del manifiesto aplica a esta base (ver helpers/disponibilidad.js).
        modulosActivos: contenido.modulosActivos || null,
      };
    });
}

/**
 * Igual que leerEntornos(), pero falla con un mensaje explicativo si no hay
 * ninguno — así una máquina sin configurar no termina con un error opaco de
 * Playwright ("no tests found" / project inexistente).
 */
function leerEntornosOFallar() {
  const entornos = leerEntornos();
  if (entornos.length === 0) {
    throw new Error(MENSAJE_SIN_ENTORNOS);
  }
  return entornos;
}

module.exports = { leerEntornos, leerEntornosOFallar, DIR_LOCAL, MENSAJE_SIN_ENTORNOS };
