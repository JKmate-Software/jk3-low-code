const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-abm-sprints-proyecto (ver openspec/changes/ba-abm-sprints-proyecto, capability
// sprints_tareas_actividades/abm-sprint-proyecto). El formulario 1111210178
// (abm/sprints_tareas_actividades) quedó repuntado de SPRINTS_TAREAS_ACTIVIDADES a
// PROYECTOS_SPRINTS durante `apply` -- ver tasks.md secciones 1-5 para el detalle completo
// (incluido un bug real encontrado y corregido en FORM_ONLOADRECORD: `prop("disabled", true)`
// sobre el combo Proyecto rompía el alta porque excluye el campo de la serialización del POST).
//
// Mismo mecanismo SelectJKMT confirmado en usuarios.spec.js/proyectos.spec.js: el <select> real de
// un SELECT AJAX se reemplaza por un <input type="text" id="<ID>_JKSEARCH">, y las opciones del
// dropdown son <a data-iteminstance="<ID>" data-itemtext="<texto>"> appendeados a <body> (no
// descendientes del campo). Mismo toolbar de texto plano ("Crear"/"Guardar"/"Cancelar"/"Editar",
// sin #boton-barra-*) que proyectos.spec.js -- ambos formularios comparten el mismo skin de ABM.
//
// Datos de prueba: "Proyecto Prueba Playwright" ya existe en la instancia CREAR (mismo proyecto
// usado para reproducir en vivo el bug de 5.1 con Claude in Chrome, COD_PROYECTO 4). ESTADO usa el
// mismo dominio ESTADO_PROYECTO que proyectos.spec.js ("No iniciado"/"Finalizado").
const INSTANCIA = 'CREAR';
const FORMULARIO = '1111210178-sprints_tareas_actividades';
const NOMBRE_PROYECTO_TEST = 'Proyecto Prueba Playwright';

function nombreSprintTest(sufijo) {
  return `Sprint Playwright ${Date.now()} ${sufijo}`;
}

// idControl es el ID real del control (ej. "COD_PROYECTO", "CONTROL_FORM_11112629"), el mismo que
// figura en form.json -- no la etiqueta visible.
function campoCabecera(page, idControl) {
  return page.locator(`[data-nombre_control$="#${idControl}"] input:not([type="hidden"])`).first();
}

function botonVisible(page, texto) {
  return page.locator(`button:visible:text-is("${texto}")`).first();
}

async function seleccionarEnSelectAjax(textbox, texto, { abrirConFlecha = false } = {}) {
  const pagina = textbox.page();
  const idCampo = await textbox.evaluate((el) => el.id.replace(/_JKSEARCH$/, ''));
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

async function clickCrear(page) {
  await page.getByRole('button', { name: 'Crear', exact: true }).click();
  await page.waitForURL(/estado=2/, { timeout: 15000 });
  await expect(campoCabecera(page, 'COD_PROYECTO')).toBeVisible({ timeout: 10000 });
}

// Crea un sprint nuevo de punta a punta (Proyecto + Nombre) y lo guarda. Devuelve el COD_SPRINT
// generado (vía el querystring `clave` que arma el motor tras el alta, igual que proyectos.spec.js).
async function crearSprint(page, { nombreSprint }) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await clickCrear(page);

  await seleccionarEnSelectAjax(campoCabecera(page, 'COD_PROYECTO'), NOMBRE_PROYECTO_TEST);
  await campoCabecera(page, 'CONTROL_FORM_11112629').fill(nombreSprint);
  await botonVisible(page, 'Guardar').click();

  await page.waitForURL(/clave=\d+/, { timeout: 15000 });
  const codSprint = Number(new URL(page.url()).searchParams.get('clave'));
  expect(codSprint).toBeGreaterThan(0);
  return codSprint;
}

test('alta exitosa de un sprint con Proyecto y Nombre completos', async ({ page }) => {
  const nombreSprint = nombreSprintTest('alta-exitosa');
  await crearSprint(page, { nombreSprint });

  await expect(campoCabecera(page, 'COD_PROYECTO')).toHaveValue(NOMBRE_PROYECTO_TEST);
  await expect(campoCabecera(page, 'CONTROL_FORM_11112629')).toHaveValue(nombreSprint);
});

test('rechaza el alta si no se selecciona un Proyecto', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await clickCrear(page);

  // Solo Nombre -- Proyecto queda sin seleccionar.
  await campoCabecera(page, 'CONTROL_FORM_11112629').fill(nombreSprintTest('rechazado'));
  await botonVisible(page, 'Guardar').click();

  // FORM_ONBEFOREINSERTRECORD (ver eventos/ del formulario) corta el alta con BSAlert antes de
  // llamar al motor -- no debe navegar a ninguna URL con `clave=`.
  await expect(page.locator('.modal:visible, .swal2-popup:visible')).toBeVisible({ timeout: 5000 });
  await expect(page).not.toHaveURL(/clave=\d+/);
});

test('edita el Estado de un sprint existente sin alterar su Proyecto', async ({ page }) => {
  const codSprint = await crearSprint(page, { nombreSprint: nombreSprintTest('editar-estado') });

  // estado=3 abre directo en modo edición (igual que proyectos.spec.js) -- no hace falta un click
  // en "Editar" aparte.
  await page.goto(`${page.url().split('?')[0]}?estado=3&clave=${codSprint}`, { waitUntil: 'load' });

  await expect(campoCabecera(page, 'COD_PROYECTO')).toHaveValue(NOMBRE_PROYECTO_TEST);
  await seleccionarEnSelectAjax(campoCabecera(page, 'CONTROL_FORM_11112634'), 'Finalizado', { abrirConFlecha: true });
  await botonVisible(page, 'Guardar').click();

  await expect(campoCabecera(page, 'CONTROL_FORM_11112634')).toHaveValue('Finalizado');
  await expect(campoCabecera(page, 'COD_PROYECTO')).toHaveValue(NOMBRE_PROYECTO_TEST);
});

// Change: ba-mostrar-nombre-browser-abm. El browser de búsqueda genérico de ABM (api/cABMForm.js,
// métodos browser()/buscar()/seleccionar()) solo mostraba NRO_REGISTRO porque
// TABLAS_SISTEMAS_BROW_ABM no tenía ninguna fila para PROYECTOS_SPRINTS (ver
// openspec/changes/ba-mostrar-nombre-browser-abm, design.md - Context). El fix fue un INSERT +
// UPDATE de datos (db-scripts/sprints_tareas_actividades/aplicados/
// 20261210-agregar_descripcion_browser_abm_proyectos_sprints.sql y
// 20261210-corregir_etiqueta_descripcion_browser_abm_proyectos_sprints.sql), no código --
// cABMForm.js es genérico y no se tocó.
//
// Markup real confirmado en vivo (no está en form.html de ningún formulario montado en este repo,
// vive en un layout fuera de este repo; no hay modal -- `#modal-brw-abm`/"Buscador de registros"
// está comentado en el template actual): `ABMForm.browser()` corre automáticamente en
// `$(document).ready`, pintando `#tabla-brw-abm` inline dentro de `#resultados-brw-abm`, ya
// dentro de un panel colapsable "Filtros" (`#buscador-brow-abm`, visible por defecto). El campo
// `#campo-busqueda-abm` solo trae la opción `DESCRIPCION` (etiqueta "Nombre" -- confirma que el
// backend usa NOMBRE_ETIQUETA de TABLAS_SISTEMAS_BROW_ABM como alias de columna, el `<th>` real
// de la grilla dice "NOMBRE"). El filtro de texto usado es `#contiene-busqueda-abm` (no
// `#valor-busqueda-abm`/`#condicion-busqueda-abm`, esos ids no existen en este template), aplicado
// con el botón `onclick="ABMForm.buscar()"`. Cada fila trae un radio `.clave-sel-abm` con
// `onclick="ABMForm.seleccionar()"` directo -- clickearlo ya dispara la selección, no hace falta
// ningún botón "Seleccionar registro" aparte (el único que existe está comentado en el template).
// ABMForm.browser() dispara una búsqueda automática en $(document).ready apenas carga la página
// (sin filtros). Si se filtra antes de que esa respuesta llegue, la respuesta tardía puede pintar
// de nuevo sobre el resultado ya filtrado y duplicar filas -- hay que esperar que termine ese draw
// inicial (una fila cualquiera en #tabla-brw-abm) antes de tocar los filtros.
async function esperarBrowserListo(page) {
  await expect(page.locator('#tabla-brw-abm tbody tr').first()).toBeVisible({ timeout: 15000 });
}

async function filtrarBrowserPorNombre(page, texto) {
  await esperarBrowserListo(page);
  await page.locator('#contiene-busqueda-abm').fill(texto);
  await page.locator('button[onclick="ABMForm.buscar()"]').click();
}

test('el browser de búsqueda muestra la columna NOMBRE (DESCRIPCION) además de NRO_REGISTRO', async ({ page }) => {
  const nombreSprint = nombreSprintTest('browser-descripcion');
  await crearSprint(page, { nombreSprint });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const encabezados = page.locator('#tabla-brw-abm thead th');
  await expect(encabezados.nth(2)).toHaveText('NOMBRE');

  await filtrarBrowserPorNombre(page, nombreSprint);

  const fila = page.locator('#tabla-brw-abm tbody tr:visible', { hasText: nombreSprint });
  await expect(fila).toHaveCount(1);
  await expect(fila.locator('td').nth(2)).toHaveText(nombreSprint);
});

test('seleccionar un registro desde el browser de búsqueda carga el registro correcto', async ({ page }) => {
  const nombreSprint = nombreSprintTest('browser-seleccionar');
  const codSprint = await crearSprint(page, { nombreSprint });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await filtrarBrowserPorNombre(page, nombreSprint);

  const fila = page.locator('#tabla-brw-abm tbody tr:visible', { hasText: nombreSprint });
  await expect(fila).toHaveCount(1);
  await fila.locator('.clave-sel-abm').click();

  await page.waitForURL(new RegExp(`clave=${codSprint}\\b`), { timeout: 15000 });
  await expect(campoCabecera(page, 'COD_PROYECTO')).toHaveValue(NOMBRE_PROYECTO_TEST);
  await expect(campoCabecera(page, 'CONTROL_FORM_11112629')).toHaveValue(nombreSprint);
});
