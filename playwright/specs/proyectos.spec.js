const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'CREAR';
const FORMULARIO = '170771188-proyectos';

// Change: ba-crear-abm-proyectos (ver openspec/changes/ba-crear-abm-proyectos, capability
// proyectos/gestion-proyectos). Formulario nuevo abm/proyectos: cabecera bindeada nativamente a
// PROYECTOS (CAMPO, sin webservice propio) + dos grillas (DATAGRID) bindeadas via TABLA_ASOCIADA a
// PROYECTOS_MODULOS/PROYECTOS_VERTICALES. Cada grilla tiene una columna oculta adicional
// (CAMPO: COD_PROYECTO, CLAVE_PRIMARIA_ABM: 1) que vincula la fila con el proyecto en edición --
// sin ella el motor tira "Dynamic SQL Error ... does not match primary key" (ver tasks.md 3.1/5.1).
//
// Tests INDEPENDIENTES a propósito (sin test.describe.serial ni estado compartido entre tests):
// cada uno crea su propio proyecto de prueba desde cero via crearProyecto(). Así un fallo puntual
// en un escenario no tapa la verificación del resto (decisión explícita tras una sesión de debug
// donde encadenarlos en serie hacía que un solo problema bloqueara 5 tests de un saque).
//
// Selectores: una primera corrida real de este spec confirmó que los inputs de este formulario NO
// tienen nombre accesible (no hay <label for>, solo texto suelto antes del input) -- getByRole con
// {name} no encuentra nada. En cambio cada campo está envuelto en un
// <div data-NOMBRE_CONTROL="<TIPO> - #<ID_DEL_CONTROL>">, confirmado contra form.html compilado --
// se usa ese atributo (estable, generado por el compilador JK3) para ubicar el input real. Tampoco
// existe el toolbar genérico #boton-barra-guardar/#boton-barra-editar que sí usan otros specs de
// este repo (ese es un skin de ABM distinto); acá "Guardar"/"Cancelar"/"Crear" son botones de texto
// plano. Las opciones del dropdown de SELECT AJAX son <a> sueltos, mismo mecanismo SelectJKMT
// confirmado en usuarios.spec.js y verificado en vivo con Claude in Chrome para este formulario.
//
// Datos de prueba: todos registros YA existentes en la instancia CREAR (relevados con
// query_database de solo lectura):
// - Cliente: COD_CLIENTE 501518 "IMPLANTES QUIRURGICOS S.A."
// - Usuario (reusado en los 6 referentes): COD_USUARIO 7 "CHRISTIAN" (único con ese NOMBRE)
// - Módulo: COD_MODULO 4 "CENTRAL" / otro: COD_MODULO 1 "COMPRAS"
// - Vertical: COD_VERTICAL 2 "FUNERARIAS" / otra: COD_VERTICAL 1 "CEMENTERIOS PARQUES"
// Cada corrida crea uno o más PROYECTOS nuevos (COD_PROYECTO via GEN_PROYECTOS) -- no se limpia al
// final, mismo criterio que usuarios.spec.js para no depender de un teardown contra datos reales.
const NOMBRE_CLIENTE_TEST = 'IMPLANTES QUIRURGICOS S.A.';
const NOMBRE_USUARIO_TEST = 'CHRISTIAN';
const NOMBRE_MODULO_TEST = 'CENTRAL';
const NOMBRE_VERTICAL_TEST = 'FUNERARIAS';

function nombreProyectoTest(sufijo) {
  return `Proyecto Playwright ${Date.now()} ${sufijo}`;
}

// Generaliza el patrón confirmado en usuarios.spec.js para el widget SelectJKMT (reemplaza el
// <select> real de un SELECT AJAX por un <input type="text" id="<ID>_JKSEARCH"> de búsqueda). El
// dropdown de opciones (<ul class="dropdown-menu">) NO es descendiente del campo -- se appendea
// directo a <body> -- así que no sirve acotar por ancestro DOM del input (confirmado con un script
// de diagnóstico standalone contra la instancia real). Cada <a> trae sí un atributo
// `data-iteminstance="<ID>"` (el mismo ID real del control, sin el sufijo "_JKSEARCH") que identifica
// a qué campo pertenece esa opción -- necesario porque el MISMO texto puede aparecer en el dropdown
// de más de un campo a la vez (ej. dos referentes con el mismo usuario), y buscar por texto solo
// mata en "strict mode violation" (confirmado en una corrida real).
// `abrirConFlecha: true` abre el dropdown con el botón flecha (id "<ID>_JKBTNCARET") en vez de
// tipear -- necesario para listas fijas chicas (ej. ESTADO_PROYECTO, dominio de 3 valores) donde
// tipear el texto no dispara ningún filtro (confirmado manualmente y en una corrida real: tipear
// "No iniciado" nunca mostró la opción, pero abrir con la flecha sí trae la lista completa al
// toque). Para listas grandes (CLIENTES/USUARIOS) sí hace falta tipear -- ya confirmado que
// funciona -- así que no se cambia el comportamiento por defecto.
async function seleccionarEnSelectAjax(textbox, texto, { abrirConFlecha = false } = {}) {
  const pagina = textbox.page();
  const idCampo = await textbox.evaluate((el) => el.id.replace(/_JKSEARCH$/, ''));
  // data-itemtext exacto (no hasText): "CHRISTIAN" matchearía también "Christian Lehmann" por
  // substring -- confirmado en una corrida real ("strict mode violation" con 2 elementos).
  const opcion = pagina.locator(`a[data-iteminstance="${idCampo}"][data-itemtext="${texto}"]`);
  await expect(async () => {
    if (abrirConFlecha) {
      await pagina.locator(`#${idCampo}_JKBTNCARET`).click();
    } else {
      await textbox.click();
      await textbox.fill('');
      await textbox.pressSequentially(texto, { delay: 100 });
    }
    await expect(opcion).toBeVisible({ timeout: 5000 });
  }).toPass({ timeout: 45_000 });
  await opcion.click();
  await expect(textbox).toHaveValue(texto);
}

// idControl es el ID real del control (ej. "COD_CLIENTE", "NOMBRE_PROYECTO"), el mismo que se
// pasó como propiedades.ID en crear_control -- no la etiqueta visible.
function campoCabecera(page, idControl) {
  return page.locator(`[data-nombre_control$="#${idControl}"] input:not([type="hidden"])`).first();
}

function botonVisible(page, texto) {
  return page.locator(`button:visible:text-is("${texto}")`).first();
}

// El contenedor .form-group de una grilla envuelve la tabla (#idGrilla) Y los botones
// Agregar/Editar/Borrar/Guardar/Cancelar -- esos botones NO son descendientes de #idGrilla (son
// hermanos, en dos <div> alternados "fila-navegando-<cod>"/"fila-editando-<cod>", confirmado
// contra form.html). "Agregar" aparece en los dos (uno oculto según el estado), por eso hace falta
// filtrar por :visible -- igual que botonVisible pero acotado a la grilla, para no confundirse con
// el "Guardar" del toolbar general del registro completo (otro botón de texto idéntico, siempre
// visible aparte).
function contenedorGrilla(page, idGrilla) {
  return page.locator(`[data-nombre_control$="#${idGrilla}"]`);
}

function botonEnGrilla(page, idGrilla, texto) {
  return contenedorGrilla(page, idGrilla).locator(`button:visible:text-is("${texto}")`).first();
}

// Confirmado manualmente que "Crear" navega a `?estado=2&clave=&_external_=...` -- esperar ese
// cambio de URL en vez de confiar solo en el timeout de visibilidad del primer campo.
async function clickCrear(page) {
  await page.getByRole('button', { name: 'Crear', exact: true }).click();
  await page.waitForURL(/estado=2/, { timeout: 15000 });
  await expect(campoCabecera(page, 'COD_CLIENTE')).toBeVisible({ timeout: 10000 });
}

async function completarCabeceraCompleta(page, nombreProyecto) {
  await campoCabecera(page, 'NOMBRE_PROYECTO').fill(nombreProyecto);
  await seleccionarEnSelectAjax(campoCabecera(page, 'COD_CLIENTE'), NOMBRE_CLIENTE_TEST);
  await seleccionarEnSelectAjax(campoCabecera(page, 'COD_USUARIO_LIDER_JKMATE'), NOMBRE_USUARIO_TEST);
  await seleccionarEnSelectAjax(campoCabecera(page, 'COD_USUARIO_FUNCIONAL_JKMATE'), NOMBRE_USUARIO_TEST);
  await seleccionarEnSelectAjax(campoCabecera(page, 'COD_USUARIO_TECNICO_JKMATE'), NOMBRE_USUARIO_TEST);
  await seleccionarEnSelectAjax(campoCabecera(page, 'COD_USUARIO_LIDER_CLIENTE'), NOMBRE_USUARIO_TEST);
  await seleccionarEnSelectAjax(campoCabecera(page, 'COD_USUARIO_FUNCIONAL_CLIENTE'), NOMBRE_USUARIO_TEST);
  await seleccionarEnSelectAjax(campoCabecera(page, 'COD_USUARIO_TECNICO_CLIENTE'), NOMBRE_USUARIO_TEST);
  await seleccionarEnSelectAjax(campoCabecera(page, 'ESTADO_PROYECTO'), 'No iniciado', { abrirConFlecha: true });
}

// Agrega una fila a una grilla DATAGRID. `idGrilla` es el ID real del control (ej.
// "GRID_PROYECTOS_MODULOS") -- NO existe ningún texto visible "Módulos del Proyecto"/"Verticales
// del Proyecto" en la página (el TITULO del control no se renderiza como heading en este layout,
// confirmado contra form.html y una corrida real). Las celdas tampoco tienen nombre accesible
// (mismo problema que la cabecera) -- se ubican por posición dentro de la fila nueva con un
// selector genérico de input editable. Una vez completadas todas las celdas (cada una se
// deshabilita al confirmar su selección) la fila queda confirmada sola, sin un botón "Guardar" de
// grilla aparte que clickear -- confirmado en una corrida real.
async function agregarFilaGrilla({ page, idGrilla, valoresEnOrden }) {
  const tabla = page.locator(`#${idGrilla}`);
  await botonEnGrilla(page, idGrilla, 'Agregar').click();
  // Ojo: la fila "Ningún dato disponible en esta tabla" de una grilla vacía YA cuenta como 1 <tr>
  // en tbody -- al agregar la primera fila real, esa fila placeholder se reemplaza, así que el
  // conteo total de <tr> puede quedar IGUAL, no +1 (confirmado en una corrida real: esperar
  // filasAntes+1 colgaba para siempre en una grilla que arrancaba vacía). En vez de comparar
  // conteos, esperar a que la última fila tenga inputs editables (el placeholder no tiene ninguno).
  const filaNueva = tabla.locator('tbody tr').last();
  const inputs = filaNueva.locator('input:not([type="hidden"]), select');
  await expect(inputs.first()).toBeAttached({ timeout: 10000 });
  for (let i = 0; i < valoresEnOrden.length; i++) {
    await seleccionarEnSelectAjax(inputs.nth(i), valoresEnOrden[i]);
  }
  return filaNueva;
}

// Crea un proyecto nuevo de punta a punta (cabecera completa + opcionalmente una fila en cada
// grilla) y lo guarda. Devuelve el COD_PROYECTO generado. Cada test llama a esto con su propio
// nombre único -- no se comparte ningún proyecto entre tests.
async function crearProyecto(page, { nombreProyecto, conModulo = false, conVertical = false }) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await clickCrear(page);
  await completarCabeceraCompleta(page, nombreProyecto);

  if (conModulo) {
    await agregarFilaGrilla({
      page,
      idGrilla: 'GRID_PROYECTOS_MODULOS',
      valoresEnOrden: [NOMBRE_MODULO_TEST, NOMBRE_USUARIO_TEST, NOMBRE_USUARIO_TEST],
    });
  }
  if (conVertical) {
    await agregarFilaGrilla({
      page,
      idGrilla: 'GRID_PROYECTOS_VERTICALES',
      valoresEnOrden: [NOMBRE_VERTICAL_TEST],
    });
  }

  await botonVisible(page, 'Guardar').click();
  // Tras el alta, el formulario pasa a modo consulta/modificación sobre el proyecto recién creado
  // -- la URL real arma `?estado=<n>&clave=<COD_PROYECTO>`.
  await page.waitForURL(/clave=\d+/, { timeout: 15000 });
  const codProyecto = Number(new URL(page.url()).searchParams.get('clave'));
  expect(codProyecto).toBeGreaterThan(0);
  return codProyecto;
}

test('alta exitosa con todos los campos de cabecera completos', async ({ page }) => {
  const nombreProyecto = nombreProyectoTest('alta-completa');
  await crearProyecto(page, { nombreProyecto, conModulo: true, conVertical: true });

  await expect(campoCabecera(page, 'NOMBRE_PROYECTO')).toHaveValue(nombreProyecto);
  await expect(page.locator('#GRID_PROYECTOS_MODULOS').locator('tbody tr', { hasText: NOMBRE_MODULO_TEST }))
    .toBeVisible();
  await expect(page.locator('#GRID_PROYECTOS_VERTICALES').locator('tbody tr', { hasText: NOMBRE_VERTICAL_TEST }))
    .toBeVisible();
});

test('rechaza el alta si falta el cliente o algun referente', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await clickCrear(page);

  // Solo nombre -- cliente y los 6 referentes quedan sin seleccionar.
  await campoCabecera(page, 'NOMBRE_PROYECTO').fill(nombreProyectoTest('rechazado'));
  await botonVisible(page, 'Guardar').click();

  // onBeforeInsertRecord (ver eventos/ del formulario) corta el alta con BSAlert antes de llamar
  // al motor -- no debe navegar a ninguna URL con `clave=`.
  await expect(page.locator('.modal:visible, .swal2-popup:visible')).toBeVisible({ timeout: 5000 });
  await expect(page).not.toHaveURL(/clave=\d+/);
});

test('actualiza estado y avance de un proyecto existente', async ({ page }) => {
  const codProyecto = await crearProyecto(page, { nombreProyecto: nombreProyectoTest('estado-avance') });

  // estado=3 abre directo en modo edición (igual que proveedores.spec.js) -- no hace falta un
  // click en "Editar" aparte.
  await page.goto(`${page.url().split('?')[0]}?estado=3&clave=${codProyecto}`, { waitUntil: 'load' });

  await seleccionarEnSelectAjax(campoCabecera(page, 'ESTADO_PROYECTO'), 'Finalizado', { abrirConFlecha: true });
  await campoCabecera(page, 'PORCENT_AVANCE').fill('100');
  await botonVisible(page, 'Guardar').click();

  await expect(campoCabecera(page, 'ESTADO_PROYECTO')).toHaveValue('Finalizado');
  await expect(campoCabecera(page, 'PORCENT_AVANCE')).toHaveValue('100');
});

test('agrega y quita una fila de la grilla de modulos', async ({ page }) => {
  page.on('dialog', (dialog) => dialog.accept());
  const codProyecto = await crearProyecto(page, { nombreProyecto: nombreProyectoTest('grilla-modulos') });

  const idGrilla = 'GRID_PROYECTOS_MODULOS';
  const grid = page.locator(`#${idGrilla}`);

  await page.goto(`${page.url().split('?')[0]}?estado=3&clave=${codProyecto}`, { waitUntil: 'load' });
  await agregarFilaGrilla({
    page,
    idGrilla,
    valoresEnOrden: [NOMBRE_MODULO_TEST, NOMBRE_USUARIO_TEST, NOMBRE_USUARIO_TEST],
  });
  await botonVisible(page, 'Guardar').click();
  await expect(grid.locator('tbody tr', { hasText: NOMBRE_MODULO_TEST })).toBeVisible();

  await page.goto(`${page.url().split('?')[0]}?estado=3&clave=${codProyecto}`, { waitUntil: 'load' });
  await grid.locator('tbody tr', { hasText: NOMBRE_MODULO_TEST })
    .locator('input[type="radio"], input[type="checkbox"]').first().click();
  await botonEnGrilla(page, idGrilla, 'Borrar').click();
  await botonVisible(page, 'Guardar').click();

  await expect(grid.locator('tbody tr', { hasText: NOMBRE_MODULO_TEST })).toHaveCount(0);
});

test('agrega y quita una fila de la grilla de verticales', async ({ page }) => {
  page.on('dialog', (dialog) => dialog.accept());
  const codProyecto = await crearProyecto(page, { nombreProyecto: nombreProyectoTest('grilla-verticales') });

  const idGrilla = 'GRID_PROYECTOS_VERTICALES';
  const grid = page.locator(`#${idGrilla}`);

  await page.goto(`${page.url().split('?')[0]}?estado=3&clave=${codProyecto}`, { waitUntil: 'load' });
  await agregarFilaGrilla({
    page,
    idGrilla,
    valoresEnOrden: [NOMBRE_VERTICAL_TEST],
  });
  await botonVisible(page, 'Guardar').click();
  await expect(grid.locator('tbody tr', { hasText: NOMBRE_VERTICAL_TEST })).toBeVisible();

  await page.goto(`${page.url().split('?')[0]}?estado=3&clave=${codProyecto}`, { waitUntil: 'load' });
  await grid.locator('tbody tr', { hasText: NOMBRE_VERTICAL_TEST })
    .locator('input[type="radio"], input[type="checkbox"]').first().click();
  await botonEnGrilla(page, idGrilla, 'Borrar').click();
  await botonVisible(page, 'Guardar').click();

  await expect(grid.locator('tbody tr', { hasText: NOMBRE_VERTICAL_TEST })).toHaveCount(0);
});

test('consulta un proyecto existente mostrando cabecera y ambas grillas', async ({ page }) => {
  const nombreProyecto = nombreProyectoTest('consulta');
  const codProyecto = await crearProyecto(page, { nombreProyecto, conModulo: true, conVertical: true });

  await page.goto(`${page.url().split('?')[0]}?estado=1&clave=${codProyecto}`, { waitUntil: 'load' });

  await expect(campoCabecera(page, 'NOMBRE_PROYECTO')).toHaveValue(nombreProyecto);
  await expect(page.locator('#GRID_PROYECTOS_MODULOS').locator('tbody tr', { hasText: NOMBRE_MODULO_TEST }))
    .toBeVisible();
  await expect(page.locator('#GRID_PROYECTOS_VERTICALES').locator('tbody tr', { hasText: NOMBRE_VERTICAL_TEST }))
    .toBeVisible();
});
