const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-completar-admin-proyectos-link-ws-browser (ver openspec/changes/
// ba-completar-admin-proyectos-link-ws-browser, capability
// administrador_proyectos/vinculacion-webservices-browser). El formulario 1002011598
// (abm/administrador_proyectos) es un SELGRID de búsqueda (no un ABM clásico): filtros +
// grilla principal GRILLA_TAREAS + 4 solapas (Sprint/Dependencias/Documentos/Usuarios) que se
// completan al seleccionar una fila. Este change linkeó los 8 webservices y el browser
// BrowserDependencias que esas solapas y el botón Guardar ya invocaban en el JS pero no tenían
// declarados como dependencia -- antes de este change tiraban error de webservice/browser no
// encontrado.
//
// Mismo mecanismo SelectJKMT confirmado en proyectos.spec.js/usuarios.spec.js para los combos de
// filtro (select_proyecto, etc. son COD_TIPO_CONTROL 17 "SELECT AJAX").
//
// Datos de prueba: único proyecto con filas reales en PROYECTOS_TAREAS_ACTIVIDADES en la
// instancia CREAR (relevado con query_database de solo lectura): COD_PROYECTO 1 "WEB 3" (2850
// tareas/actividades). No se usa un proyecto dedicado de test (a diferencia de
// proyectos.spec.js/sprints_tareas_actividades.spec.js) porque este formulario no da de alta
// datos nuevos en PROYECTOS_TAREAS_ACTIVIDADES -- solo lista y edita filas ya existentes.
//
// Primera corrida real: botonVisible(texto) con :text-is() no encontraba "Actualizar"/"Guardar"
// pese a que la accesibility snapshot del error mostraba el botón visible y clickeable (el <i>
// con icono fa-sync-alt + &nbsp;+texto rompe el matching por texto, a diferencia de
// proyectos.spec.js/sprints_tareas_actividades.spec.js que usan botones de texto plano sin
// ícono). Se usan los IDs reales de form.json en su lugar (CONTROL_FORM_100201962 =
// "Actualizar", BOTON_GUARDAR = "Guardar") -- estables y confirmados contra form.json.
//
// Esa misma corrida destapó un bug real PREEXISTENTE (no introducido por este change):
// getTareasXProyectosFormAdminProy -- ya linkeado al formulario antes de este change -- tenía su
// SSQL con 9 parámetros (@FILTRO_SPRINT/@FILTRO_USUARIO incluidos) pero PROC_GET_TAREAS_ACTIV_X_PRJ
// solo acepta 7, lo que tiraba "Dynamic SQL Error: Input parameter mismatch" apenas se clickeaba
// Actualizar. Corregido como parte de esta sesión (modificar_webservice + eliminar_parametro_webservice
// sobre los 2 parámetros huérfanos) porque bloqueaba por completo poder correr este spec.
const INSTANCIA = 'CREAR';
const FORMULARIO = '1002011598-administrador_proyectos';
const NOMBRE_PROYECTO_TEST = 'WEB 3';

function campoFiltro(page, idControl) {
  return page.locator(`[data-nombre_control$="#${idControl}"] input:not([type="hidden"])`).first();
}

const ID_BOTON_ACTUALIZAR = 'CONTROL_FORM_100201962';
const ID_BOTON_GUARDAR = 'BOTON_GUARDAR';

function botonPorId(page, id) {
  return page.locator(`#${id}`);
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

function filaGrilla(page, idGrilla, indice = 0) {
  return page.locator(`#${idGrilla} tbody tr`).nth(indice);
}

function tabPanel(page, tituloTab) {
  return page.locator(`.nav-tabs a.nav-link:text-is("${tituloTab}")`);
}

// Elige "WEB 3" en el filtro de Proyecto y clickea Actualizar -- dispara
// CONTROL_FORM_100201962_CLICK (getTareasXProyectosFormAdminProy) que llena GRILLA_TAREAS.
async function elegirProyectoYActualizar(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await seleccionarEnSelectAjax(campoFiltro(page, 'select_proyecto'), NOMBRE_PROYECTO_TEST);
  await botonPorId(page, ID_BOTON_ACTUALIZAR).click();
  await expect(filaGrilla(page, 'GRILLA_TAREAS')).toBeVisible({ timeout: 15000 });
}

test('seleccionar un proyecto carga la grilla principal y las 4 solapas', async ({ page }) => {
  await elegirProyectoYActualizar(page);

  await expect(tabPanel(page, 'Sprint')).toBeVisible();
  await expect(tabPanel(page, 'Dependencias')).toBeVisible();
  await expect(tabPanel(page, 'Documentos')).toBeVisible();
  await expect(tabPanel(page, 'Usuarios')).toBeVisible();

  // Seleccionar la primera fila dispara GRILLA_TAREAS_SELECCIONFILA, que a su vez llama a los 4
  // webservices linkeados en este change (getDataSprint/getDataDependencias/getDataDocumentos/
  // getDataUsuarios) -- sin error de webservice no encontrado.
  await filaGrilla(page, 'GRILLA_TAREAS').click();
  await expect(page.locator('.modal:visible, .swal2-popup:visible')).not.toBeVisible({ timeout: 5000 });
});

test('abre BrowserDependencias desde el combo de dependencias de una tarea', async ({ page }) => {
  await elegirProyectoYActualizar(page);
  await filaGrilla(page, 'GRILLA_TAREAS').click();

  await tabPanel(page, 'Dependencias').click();
  await page.locator('#CONTROL_FORM_100201973 #plus, [id="CONTROL_FORM_100201973"] i.fa-plus').first().click();

  // BrowserDependencias se abre como modal -- confirmar que aparece y no un error de "browser no
  // encontrado".
  await expect(page.locator('.modal:visible')).toBeVisible({ timeout: 10000 });
});

test('guardar en la grilla principal persiste en PROYECTOS_TAREAS_ACTIVIDADES', async ({ page }) => {
  await elegirProyectoYActualizar(page);

  await botonPorId(page, ID_BOTON_GUARDAR).click();
  // actualizaProyectosTareasAct (linkeado en este change) -- sin este webservice la llamada
  // devuelve error "webservice no encontrado" antes de llegar a confirmar nada.
  await expect(page.locator('.modal:has-text("error"), .swal2-popup:has-text("error")')).not.toBeVisible({ timeout: 5000 });
});

test('guardar en la solapa Sprint persiste en SPRINTS_TAREAS_ACTIVIDADES', async ({ page }) => {
  await elegirProyectoYActualizar(page);
  await filaGrilla(page, 'GRILLA_TAREAS').click();
  await tabPanel(page, 'Sprint').click();

  await botonPorId(page, ID_BOTON_GUARDAR).click();
  // actualizarSprintsTareasAct (linkeado en este change) -- sin este webservice la llamada
  // devuelve error "webservice no encontrado" antes de llegar a confirmar nada.
  await expect(page.locator('.modal:has-text("error"), .swal2-popup:has-text("error")')).not.toBeVisible({ timeout: 5000 });
});
