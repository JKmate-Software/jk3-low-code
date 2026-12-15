const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-areas-proyectos-abm-funcional (ver openspec/changes/ba-areas-proyectos-abm-funcional,
// capability areas_proyectos/abm-areas-funcional). Tarea JKmate #6969.
//
// El bug real no estaba en los controles del formulario (`NOMBRE_AREA` ya tenía la validación
// REQUERIDO corregida sin drama vía modificar_control), sino en metadata de framework: el proceso
// 1111111525 no tenia fila en la tabla TABLAS_SISTEMAS (a diferencia de ACTIVIDADES_MODELOS, que
// si la tiene) -- sin ese registro (CLAVE_PRIMARIA/GENERADOR a nivel de tabla) el motor generico de
// ABM de JK3 no arma el grid de listado/busqueda ni el alta/guardado: el formulario mostraba
// unicamente el input NOMBRE_AREA suelto, sin grid, sin boton "+ Crear" y sin forma de guardar.
// Corregido con un INSERT en TABLAS_SISTEMAS (confirmado por el desarrollador, ver
// db-scripts/areas_proyectos/aplicados/20261210-registrar-tabla-sistemas.sql) -- no se toco la
// estructura de AREAS_PROYECTOS (el trigger CRE_AREAS_PROYECTOS/GEN_AREAS_PROYECTOS ya eran
// correctos).
//
// Misma skin de ABM genérico que sprints_tareas_actividades.spec.js/proyectos.spec.js: botones de
// texto plano ("Crear"/"Guardar"/"Cancelar"/"Editar"), apertura por default en el listado (grid) con
// panel de "Filtros" (Campo/Comienza/Contiene + "Aplicar filtros"), no directo en el alta -- el
// spec.md de este change describe la apertura como si mostrara directo el campo NOMBRE_AREA, pero
// eso era una suposición de la etapa de planificación anterior al testeo real: el comportamiento
// correcto (y el que efectivamente tiene ACTIVIDADES_MODELOS, la referencia funcional del change) es
// listado primero, con "Crear" para dar de alta.
//
// NOMBRE_AREA es el único campo de la cabecera -- CONTROL_FORM_5463, sin SELECT AJAX ni combos.
const INSTANCIA = 'CREAR';
const FORMULARIO = '1111111525-areas_proyectos';

function nombreAreaTest(sufijo) {
  return `Area Playwright ${Date.now()} ${sufijo}`;
}

function campoNombreArea(page) {
  return page.locator('[data-nombre_control$="#CONTROL_FORM_5463"] input:not([type="hidden"])').first();
}

function botonVisible(page, texto) {
  return page.locator(`button:visible:text-is("${texto}")`).first();
}

// Ruido de consola ajeno a este formulario, presente en TODA carga de página `abm/` de esta
// plantilla (mismo set ya documentado en agendaEventoTickets.spec.js/
// dashboardDetallexDesarrollador.spec.js): el script global de Google Maps de la plantilla y dos
// errores de inicialización del shell, no relacionados con `areas_proyectos`.
const RUIDO_CONSOLA_SHELL = [
  'InvalidValueError: not an instance of HTMLInputElement',
  'google is not defined',
  'CallWebService is not defined',
];

function erroresConsolaInesperados(erroresConsola) {
  return erroresConsola.filter((error) => !RUIDO_CONSOLA_SHELL.some((ruido) => error.includes(ruido)));
}

async function clickCrear(page) {
  await botonVisible(page, 'Crear').click();
  await page.waitForURL(/estado=2/, { timeout: 15000 });
  await expect(campoNombreArea(page)).toBeVisible({ timeout: 10000 });
}

// Da de alta un área nueva y devuelve el COD_AREA generado (vía el querystring `clave` que arma el
// motor tras el alta, mismo mecanismo que proyectos.spec.js/sprints_tareas_actividades.spec.js).
async function crearArea(page, { nombreArea }) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await clickCrear(page);

  await campoNombreArea(page).fill(nombreArea);
  await botonVisible(page, 'Guardar').click();

  await page.waitForURL(/clave=\d+/, { timeout: 15000 });
  const codArea = Number(new URL(page.url()).searchParams.get('clave'));
  expect(codArea).toBeGreaterThan(0);
  return codArea;
}

test('abre sin errores de consola y muestra el listado con el botón Crear', async ({ page }) => {
  const erroresConsola = [];
  page.on('pageerror', (error) => erroresConsola.push(String(error)));
  page.on('console', (msg) => {
    if (msg.type() === 'error') erroresConsola.push(msg.text());
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await expect(botonVisible(page, 'Crear')).toBeVisible({ timeout: 10000 });
  await expect(page.getByRole('columnheader', { name: /^COD_AREA/ })).toBeVisible();
  await expect(page.getByRole('columnheader', { name: /^NOMBRE_AREA/ })).toBeVisible();
  expect(erroresConsolaInesperados(erroresConsola)).toEqual([]);
});

test('alta exitosa con COD_AREA autogenerado', async ({ page }) => {
  const nombreArea = nombreAreaTest('alta-exitosa');
  const codArea = await crearArea(page, { nombreArea });

  await expect(campoNombreArea(page)).toHaveValue(nombreArea);
  expect(codArea).toBeGreaterThan(0);
});

test('rechaza el alta si NOMBRE_AREA queda vacío', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await clickCrear(page);

  await botonVisible(page, 'Guardar').click();

  await expect(page.locator('.modal:visible, .swal2-popup:visible')).toBeVisible({ timeout: 5000 });
  await expect(page).not.toHaveURL(/clave=\d+/);
});

test('edita NOMBRE_AREA de un área existente sin alterar su COD_AREA', async ({ page }) => {
  const codArea = await crearArea(page, { nombreArea: nombreAreaTest('editar') });
  const nombreEditado = nombreAreaTest('editado');

  // estado=3 abre directo en modo edición (mismo mecanismo que proyectos.spec.js/
  // sprints_tareas_actividades.spec.js).
  await page.goto(`${page.url().split('?')[0]}?estado=3&clave=${codArea}`, { waitUntil: 'load' });

  await campoNombreArea(page).fill(nombreEditado);
  await botonVisible(page, 'Guardar').click();

  await expect(page).toHaveURL(new RegExp(`clave=${codArea}(&|$)`));
  await expect(campoNombreArea(page)).toHaveValue(nombreEditado);
});

test('búsqueda por NOMBRE_AREA con y sin resultados', async ({ page }) => {
  const nombreArea = nombreAreaTest('busqueda');
  await crearArea(page, { nombreArea });

  // Volver al listado (estado=0, el default de abrirFormulario).
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await page.locator('select').first().selectOption('NOMBRE_AREA');
  await page.getByLabel('Contiene').or(page.locator('input').nth(2)).fill(nombreArea);
  await botonVisible(page, 'Aplicar filtros').click();
  await expect(page.getByRole('gridcell', { name: nombreArea, exact: true })).toBeVisible({ timeout: 10000 });

  await page.locator('select').first().selectOption('NOMBRE_AREA');
  const campoContiene = page.locator('input').nth(2);
  await campoContiene.fill('');
  await campoContiene.fill('ZZZ_NO_EXISTE_PLAYWRIGHT');
  await botonVisible(page, 'Aplicar filtros').click();
  await expect(page.getByRole('gridcell', { name: nombreArea, exact: true })).not.toBeVisible();
});
