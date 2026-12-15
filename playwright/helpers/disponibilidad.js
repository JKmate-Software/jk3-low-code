'use strict';

// ¿Este formulario está disponible en este entorno? (design D6)
//
// Resultado del spike de la task 5.1, medido contra DESARROLLO navegando directo
// a /abm/<formulario>:
//
//   - Formulario INEXISTENTE en esa base: HTTP 200 (no 404) con una página de
//     error que dice literalmente "No existe el ABM solicitado" y en la que NO
//     está el input oculto #abm-proceso que arma todo formulario real.
//     Señal inequívoca -> detección en runtime, sin configuración por entorno.
//
//   - Usuario SIN PERMISO: no produce ninguna señal. Con un usuario no admin
//     (ES_ADMIN = 0) y sin ACCESO según PERMISOS_EFECTIVOS_PROCESO_W, los
//     formularios abrieron igual. En JK3 el permiso gobierna el MENÚ, no la ruta
//     /abm/: no hay nada que detectar, y por eso el spec de este change no tiene
//     un escenario de omisión por permiso.
//
// Regla dura de D6: ante una señal que no se reconoce con certeza como "no
// disponible", el test FALLA. Un falso fallo es ruido; un falso omitido es una
// regresión que nadie ve.

const { test } = require('@playwright/test');

const { MOTIVO_NO_DISPONIBLE } = require('./motivos');

// Texto con que JK3 responde cuando el proceso no existe en la base.
const TEXTO_ABM_INEXISTENTE = 'No existe el ABM solicitado';

// Input oculto que JK3 renderiza en todo formulario real.
const SEL_MARCADOR_FORMULARIO = '#abm-proceso';

/**
 * Decide si la página abierta corresponde a un formulario que no existe en esta
 * base. Solo devuelve true ante la señal conocida y completa: página de error con
 * el texto exacto y sin el marcador de formulario.
 */
async function esAbmInexistente(page) {
  const tieneMarcador = (await page.locator(SEL_MARCADOR_FORMULARIO).count()) > 0;
  if (tieneMarcador) {
    return false;
  }
  const texto = await page.evaluate(() => (document.body ? document.body.innerText : '')).catch(() => '');
  return texto.includes(TEXTO_ABM_INEXISTENTE);
}

/**
 * Omite el test, con motivo explícito, si el formulario no existe en la base del
 * entorno activo. Si la página no es un formulario pero tampoco trae la señal
 * conocida, NO omite: deja que el test siga y falle donde corresponde.
 *
 * @returns {Promise<boolean>} true si omitió.
 */
async function saltarSiFormularioNoDisponible(page, formulario, entorno) {
  if (!(await esAbmInexistente(page))) {
    return false;
  }
  test.skip(
    true,
    `${MOTIVO_NO_DISPONIBLE}: '${formulario}' no existe en la base del entorno ` +
      `${entorno} (JK3 respondió "${TEXTO_ABM_INEXISTENTE}").`
  );
  return true;
}

module.exports = {
  esAbmInexistente,
  saltarSiFormularioNoDisponible,
  TEXTO_ABM_INEXISTENTE,
  SEL_MARCADOR_FORMULARIO,
};
