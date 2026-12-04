'use strict';

// Ritual smoke portable entre bases (design D3).
//
// Responde UNA pregunta: ¿el formulario abre y sus controles responden? Nunca
// "¿el circuito de negocio funciona?". Por eso ninguna aserción mira datos:
// se ejercita cada control que se encuentre en el DOM renderizado y se verifica
// que responda sin error, sin importar qué trajo la base de ese entorno.
//
// Los controles se descubren desde el DOM, no desde form.json: form.json vive en
// el VFS con checkout parcial por desarrollador, así que no está garantizado en la
// máquina que corre los tests — y además un control declarado que no se renderiza
// es justamente un hallazgo, no un dato faltante.
//
// Por cada tipo de control se llevan DOS números distintos:
//   - `encontrados`: controles visibles de ese tipo que el ritual reconoció.
//   - `ejercitados`: los que además estaban habilitados y se pudieron accionar.
// La diferencia importa: un ABM abre en modo consulta con todos sus controles
// `disabled`, así que ejercitar cero es el comportamiento correcto — pero
// encontrar cero significa que el ritual no reconoció nada, que es otra cosa.

const { expect } = require('@playwright/test');

const { abrirFormulario } = require('./login');

// Valor de prueba para los campos de fecha. No significa nada de negocio: solo
// tiene que ser una fecha válida en el formato que usa JK3 (dd/mm/aaaa). El input
// de fecha nativo (`type="date"`) no acepta ese formato (Chromium rechaza el fill
// con "Malformed value"), así que lleva el suyo en ISO.
const FECHA_DE_PRUEBA = '01/01/2025';
// Un <input type="date"> nativo (control INPUT DATE de JK3) solo acepta el formato ISO;
// con dd/mm/aaaa Chromium rechaza el fill ("Malformed value").
const FECHA_DE_PRUEBA_ISO = '2025-01-01';

// Valores de prueba para los campos de texto. Tampoco significan nada: se escriben
// y se restaura el valor original en el acto. Un input[type=number] no acepta texto
// (Chromium rechaza el fill), así que lleva el suyo.
const TEXTO_DE_PRUEBA = 'smoke';
const NUMERO_DE_PRUEBA = '1';

// Tope por interacción individual. El timeout del test (playwright.config.js) cubre
// el ritual completo; este acota UN control, para que uno que no se deja accionar no
// se lleve todo el presupuesto del formulario.
const TIMEOUT_INTERACCION_MS = 10000;

// Selectores de los tipos de control que genera JK3:
//   - combo:  input de búsqueda `#<ID>_JKSEARCH` con su menú `#<ID>_JKMENU`
//   - check:  checkbox nativo, casi siempre con un label Bootstrap encima
//   - fecha:  input de texto con el datepicker enganchado por clase, o input type="date" nativo
//   - texto:  input de texto/número común del formulario
//   - grilla: tabla de DataTables
const SEL_COMBO = 'input[id$="_JKSEARCH"]';
const SEL_CHECK = 'input[type="checkbox"]';
const SEL_FECHA = 'input[type="date"], input[class*="datepicker"]';
const SEL_TEXTO =
  'input[type="text"]:not([id$="_JKSEARCH"]):not([class*="datepicker"]), input[type="number"]';
const SEL_GRILLA = 'table.dataTable';

// Lo que el ritual cuenta como "error de consola" son errores de JavaScript: los
// `pageerror` (excepción no capturada) y los `console.error` que emite el propio
// código del formulario. El filtro de ruido de abajo (esErrorDeJavaScript) se aplica
// a ambos por igual.
//
// Quedan afuera los mensajes con que Chromium reporta en consola una descarga de
// recurso fallida ("Failed to load resource: ... 404"). Medido contra DESARROLLO,
// esos son idénticos en TODOS los formularios y vienen de assets de la plataforma
// que no existen en el servidor (/fullcalendar/timegrid/main.min.js y .css,
// images/footer_bg.gif): no dicen nada del formulario bajo prueba, y tomarlos como
// falla dejaría la suite entera en rojo de forma permanente. Un error del servidor
// sí se detecta, por la vía correcta: las respuestas HTTP 5xx.
const RUIDO_CARGA_DE_RECURSO = /^Failed to load resource\b/i;

// También queda afuera el aviso de versión que CKEditor 4 emite con console.error
// al inicializar un editor ("This CKEditor 4.16.0 version is not secure..."). Sale
// de la librería de la plataforma, no del código del formulario, y aparece igual en
// todo formulario que use CKEDITOR.replace (p. ej. 1111111731-articulos, campo
// INFORMACION).
const RUIDO_AVISO_VERSION_CKEDITOR = /^This CKEditor [\d.]+(?:-lts)? version is not secure\b/i;

// Y la excepción no capturada "google is not defined": la lanza el helper de mapas
// de la plataforma (api/cMapJKMT.js, que hace `new google.maps.Geocoder()`) cuando el
// script de Google Maps no está cargado, como pasa siempre en el entorno de prueba.
// Vista en 1111111704-imputyfacturacion, pero el helper está en varios formularios:
// no dice nada del formulario bajo prueba. El patrón es el mensaje exacto, así que
// "google.maps is undefined", "googleX is not defined" o cualquier otro
// ReferenceError siguen contando.
const RUIDO_GOOGLE_NO_DEFINIDO = /^google is not defined$/;

// También el aviso de Google Maps por script incluido más de una vez. Lo emite la
// propia API de Maps cuando el sitio la carga dos veces; el formulario no la incluye
// (no aparece en su form.html). Visto en 100924740-plantilla_liquidacion_haberes
// (tarea 7011). Mensaje exacto: cualquier otro error de Maps sigue contando.
const RUIDO_GOOGLE_MAPS_DUPLICADO =
  /^You have included the Google Maps JavaScript API multiple times on this page\. This may cause unexpected errors\.$/;

function esErrorDeJavaScript(texto) {
  const mensaje = String(texto).trim();
  return (
    !RUIDO_CARGA_DE_RECURSO.test(mensaje) &&
    !RUIDO_AVISO_VERSION_CKEDITOR.test(mensaje) &&
    !RUIDO_GOOGLE_NO_DEFINIDO.test(mensaje) &&
    !RUIDO_GOOGLE_MAPS_DUPLICADO.test(mensaje)
  );
}

/**
 * Engancha la observación de errores de consola y de respuestas HTTP 5xx.
 * Hay que llamarlo ANTES de navegar: lo que pasa durante la apertura del
 * formulario es parte de lo que el ritual verifica.
 */
function observarErrores(page) {
  const erroresConsola = [];
  const respuestas500 = [];

  page.on('console', (mensaje) => {
    if (mensaje.type() === 'error' && esErrorDeJavaScript(mensaje.text())) {
      erroresConsola.push(mensaje.text());
    }
  });
  page.on('pageerror', (error) => {
    const mensaje = error.message || error;
    if (esErrorDeJavaScript(mensaje)) {
      erroresConsola.push(`pageerror: ${mensaje}`);
    }
  });
  page.on('response', (respuesta) => {
    if (respuesta.status() >= 500) {
      respuestas500.push(`${respuesta.status()} ${respuesta.url()}`);
    }
  });

  return { erroresConsola, respuestas500 };
}

/**
 * Envuelve una interacción para que, si falla, el error diga QUÉ control la causó.
 * Sin esto, un control que no se deja accionar se reporta como un timeout del test
 * y hay que ir a buscar a mano cuál de los decenas de controles fue.
 */
async function acotar(promesa, elemento, accion) {
  try {
    await promesa;
  } catch (error) {
    const id = (await elemento.getAttribute('id').catch(() => null)) || '(sin id)';
    throw new Error(`No se pudo ${accion} '${id}': ${error.message || error}`);
  }
}

/** Los elementos visibles que matchean un selector, ya resueltos a locators. */
async function visibles(page, selector) {
  const locator = page.locator(selector);
  const total = await locator.count();
  const encontrados = [];
  for (let i = 0; i < total; i += 1) {
    const elemento = locator.nth(i);
    if (await elemento.isVisible()) {
      encontrados.push(elemento);
    }
  }
  return encontrados;
}

async function ejercitarCombos(page) {
  const combos = await visibles(page, SEL_COMBO);
  let ejercitados = 0;

  for (const combo of combos) {
    if (!(await combo.isEnabled())) {
      continue;
    }
    // Desplegar = enfocar el input de búsqueda y dejar que el widget arme su menú.
    // Que el menú venga sin opciones NO es una falla: en otra base ese combo puede
    // no tener nada cargado y el ritual tiene que dar el mismo resultado.
    //
    // El click va acotado: un control tapado por otro elemento deja a Playwright
    // reintentando hasta agotar el timeout del test, y entonces la falla se reporta
    // como "test timeout" sin decir qué control la causó.
    await acotar(combo.click({ timeout: TIMEOUT_INTERACCION_MS }), combo, 'desplegar el combo');
    const id = (await combo.getAttribute('id')) || '';
    const menu = page.locator(`#${id.replace(/_JKSEARCH$/, '')}_JKMENU`);
    await menu.waitFor({ state: 'attached', timeout: 5000 }).catch(() => {
      /* el widget puede no materializar el menú hasta tipear: no es una falla */
    });
    await page.keyboard.press('Escape');
    ejercitados += 1;
  }

  return { encontrados: combos.length, ejercitados };
}

/**
 * Cambia el estado de un checkbox. JK3 lo renderiza tapado por su `<label>`
 * Bootstrap, así que el click directo sobre el input queda interceptado de forma
 * intermitente: se clickea el label cuando está visible y, si igual no se puede
 * accionar, se cae al evento sintético en vez de agotar el timeout de actionability.
 */
async function togglear(check, label, usarLabel) {
  if (usarLabel) {
    await acotar(label.click({ timeout: TIMEOUT_INTERACCION_MS }), label, 'clickear el label del check');
    return;
  }
  try {
    await check.click({ timeout: TIMEOUT_INTERACCION_MS });
  } catch {
    await check.dispatchEvent('click');
  }
}

async function ejercitarChecks(page) {
  // Se excluyen los checkbox que viven dentro de una grilla: esos son selección de
  // filas, o sea datos, no controles del formulario.
  const checks = await visibles(page, `${SEL_CHECK}:not(table ${SEL_CHECK})`);
  let ejercitados = 0;

  for (const check of checks) {
    if (!(await check.isEnabled())) {
      continue;
    }
    const estadoInicial = await check.isChecked();

    // El label Bootstrap (custom-control-label) se superpone al checkbox real y le
    // intercepta el click, así que se clickea el label cuando existe.
    const id = await check.getAttribute('id');
    const label = id ? page.locator(`label[for="${id}"]`).first() : null;
    const usarLabel = label !== null && (await label.count()) > 0 && (await label.isVisible());

    await togglear(check, label, usarLabel);
    await expect(check).toBeChecked({ checked: !estadoInicial, timeout: 5000 });

    // Se devuelve al estado original: el ritual no debe dejar el formulario en una
    // configuración distinta de la que encontró.
    await togglear(check, label, usarLabel);
    await expect(check).toBeChecked({ checked: estadoInicial, timeout: 5000 });
    ejercitados += 1;
  }

  return { encontrados: checks.length, ejercitados };
}

/** Escribe un valor, verifica que el campo lo aceptó y restaura el valor original. */
async function escribirYRestaurar(campo, valor) {
  const valorOriginal = await campo.inputValue();
  await acotar(campo.fill(valor, { timeout: TIMEOUT_INTERACCION_MS }), campo, 'escribir en el campo');
  await expect(campo).not.toHaveValue('', { timeout: 5000 });
  await campo.fill(valorOriginal, { timeout: TIMEOUT_INTERACCION_MS });
}

async function ejercitarFechas(page) {
  const fechas = await visibles(page, SEL_FECHA);
  let ejercitados = 0;

  for (const fecha of fechas) {
    // Un datepicker de solo lectura (el valor se elige por el calendario) o un
    // campo deshabilitado no se cuentan como ejercitados, pero tampoco fallan:
    // son configuraciones válidas del formulario.
    if (!(await fecha.isEditable().catch(() => false))) {
      continue;
    }
    // `el.type` viene normalizado por el navegador: JK3 genera type="DATE" en mayúsculas.
    const esFechaNativa = (await fecha.evaluate((el) => el.type)) === 'date';
    await escribirYRestaurar(fecha, esFechaNativa ? FECHA_DE_PRUEBA_ISO : FECHA_DE_PRUEBA);
    ejercitados += 1;
  }

  return { encontrados: fechas.length, ejercitados };
}

async function ejercitarTextos(page) {
  const textos = await visibles(page, SEL_TEXTO);
  let ejercitados = 0;

  for (const texto of textos) {
    if (!(await texto.isEditable().catch(() => false))) {
      continue;
    }
    const tipo = (await texto.getAttribute('type')) || 'text';
    await escribirYRestaurar(
      texto,
      tipo.toLowerCase() === 'number' ? NUMERO_DE_PRUEBA : TEXTO_DE_PRUEBA
    );
    ejercitados += 1;
  }

  return { encontrados: textos.length, ejercitados };
}

async function verificarGrillas(page) {
  const grillas = await visibles(page, SEL_GRILLA);

  for (const [indice, grilla] of grillas.entries()) {
    // Se verifica que la grilla RENDERICE sus columnas. Cuántas filas trajo es dato
    // del entorno: una grilla vacía es un resultado válido.
    const columnas = await grilla.locator('thead th').count();
    const idGrilla = (await grilla.getAttribute('id')) || `#${indice}`;
    expect(
      columnas,
      `La grilla ${idGrilla} está visible pero no renderizó ninguna columna.`
    ).toBeGreaterThan(0);
  }

  return { encontrados: grillas.length, ejercitados: grillas.length };
}

function sumar(conteos, campo) {
  return Object.values(conteos).reduce((total, conteo) => total + conteo[campo], 0);
}

function describir(conteos) {
  return Object.entries(conteos)
    .map(([tipo, conteo]) => `${tipo}=${conteo.ejercitados}/${conteo.encontrados}`)
    .join(' ');
}

/**
 * Corre el ritual smoke completo sobre un formulario.
 *
 * @param {object} opciones
 * @param {import('@playwright/test').Page} opciones.page
 * @param {string} opciones.formulario nombre de carpeta del formulario (con prefijo numérico)
 * @param {string} [opciones.escenario]
 * @param {(page: import('@playwright/test').Page) => Promise<void>} [opciones.pasoPrevio]
 *        Escape hatch (design D5): el paso que el ritual genérico no puede inferir —
 *        abrir una solapa, atravesar un modal propio — antes de ejercitar los
 *        controles. Es lo único que distingue un spec puntual del genérico; todo lo
 *        demás (entornos, sesión, disponibilidad, aserciones) es el mismo mecanismo.
 * @returns {Promise<Record<string, {encontrados:number, ejercitados:number}>>}
 */
async function smokeFormulario({ page, formulario, escenario, pasoPrevio }) {
  const { erroresConsola, respuestas500 } = observarErrores(page);

  await abrirFormulario({ page, formulario, escenario });

  if (pasoPrevio) {
    await pasoPrevio(page);
  }

  const conteos = {
    combos: await ejercitarCombos(page),
    checks: await ejercitarChecks(page),
    fechas: await ejercitarFechas(page),
    textos: await ejercitarTextos(page),
    grillas: await verificarGrillas(page),
  };

  // Mitigación del riesgo R2 del design: si JK3 cambiara los selectores que genera,
  // el ritual dejaría de encontrar controles y todo pasaría en verde sin haber
  // ejercitado nada. Un formulario que abrió bien y no expone NINGÚN control de
  // ningún tipo es, hasta que se demuestre lo contrario, un ritual que no ejercitó.
  //
  // El corte es sobre los controles ENCONTRADOS, no sobre los ejercitados: un ABM
  // abre en modo consulta con todo `disabled` y ejercitar cero ahí es correcto.
  expect(
    sumar(conteos, 'encontrados'),
    `El formulario '${formulario}' abrió, pero el ritual no encontró ningún control ` +
      '(combo, check, fecha, campo de texto ni grilla). O el formulario no tiene ' +
      'controles — en ese caso marcalo con excluirDelRitualGenerico en ' +
      'playwright/formularios.json — o los selectores que genera JK3 cambiaron y el ' +
      'ritual dejó de reconocerlos.'
  ).toBeGreaterThan(0);

  expect(
    respuestas500,
    `Respuestas HTTP 5xx durante el ritual:\n${respuestas500.join('\n')}`
  ).toEqual([]);
  expect(
    erroresConsola,
    `Errores de consola durante el ritual:\n${erroresConsola.join('\n')}`
  ).toEqual([]);

  return conteos;
}

module.exports = {
  smokeFormulario,
  observarErrores,
  esErrorDeJavaScript,
  describir,
  FECHA_DE_PRUEBA,
  TEXTO_DE_PRUEBA,
  NUMERO_DE_PRUEBA,
  SEL_COMBO,
  SEL_CHECK,
  SEL_FECHA,
  SEL_TEXTO,
  SEL_GRILLA,
};
