'use strict';

// Lectura del manifiesto versionado de formularios a smoke-testear.
//
// El manifiesto se genera desde el catálogo de procesos de UNA base (design D4),
// así que es una lista de CANDIDATOS: qué formulario está realmente disponible en
// cada entorno se resuelve en tiempo de corrida (helpers/disponibilidad.js).

const fs = require('node:fs');
const path = require('node:path');

const RUTA_MANIFIESTO = path.join(__dirname, '..', 'formularios.json');

function leerManifiesto(ruta = RUTA_MANIFIESTO) {
  if (!fs.existsSync(ruta)) {
    throw new Error(
      `No existe ${ruta}. Regeneralo siguiendo "Regenerar el manifiesto de formularios" ` +
        'en playwright/README.md.'
    );
  }
  const manifiesto = JSON.parse(fs.readFileSync(ruta, 'utf-8'));
  if (!Array.isArray(manifiesto.formularios)) {
    throw new Error(`${ruta} no tiene un array "formularios".`);
  }
  return manifiesto;
}

/**
 * Identificador con el que los helpers nombran un formulario:
 * `<COD_PROCESO_SISTEMA>-<proceso>`, donde `proceso` es lo que va después de
 * `/abm/` en la URL. Es el mismo formato que usan los specs puntuales.
 */
function idFormulario(entrada) {
  return `${entrada.codProcesoSistema}-${entrada.proceso}`;
}

/** Los formularios que el ritual genérico debe ejercitar. */
function formulariosDelRitualGenerico(ruta = RUTA_MANIFIESTO) {
  return leerManifiesto(ruta).formularios.filter(
    (formulario) => !formulario.excluirDelRitualGenerico
  );
}

module.exports = {
  RUTA_MANIFIESTO,
  leerManifiesto,
  formulariosDelRitualGenerico,
  idFormulario,
};
