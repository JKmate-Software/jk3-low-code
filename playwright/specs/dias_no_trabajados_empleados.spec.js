const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1125015051-dias_no_trabajados_empleados';

// NOTA: estos specs no se corrieron contra ninguna instancia real -- PROC_GET_CONTROL_TRABAJO no
// existe en la base de PLENITEST (confirmado contra RDB$PROCEDURES), asi que no hay forma de
// ejercitar el formulario desde esta instancia. Ajustar FECHA_DESDE/FECHA_HASTA a un rango con
// datos conocidos (un empleado con ausencia total, uno con incumplimiento parcial y uno que
// cumplio/supero su horario) en el entorno donde se vayan a correr.
const FECHA_DESDE = '2026-08-01';
const FECHA_HASTA = '2026-08-31';

test.beforeEach(async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await page.locator('#fecha_desde').fill(FECHA_DESDE);
  await page.locator('#fecha_hasta').fill(FECHA_HASTA);
});

test('checkbox tildado: la grilla solo muestra incumplimientos de horario (ausencia total o parcial)', async ({ page }) => {
  await page.locator('#solo_dia_no_trabajados').check();
  await page.locator('#btn_listar').click();

  const filas = page.locator('#GRILLA_CONTROL_TRABAJO tbody tr');
  await expect(filas.first()).toBeVisible();

  const cantidadFilas = await filas.count();
  expect(cantidadFilas).toBeGreaterThan(0);

  // Columnas MINUTOS_TRABAJADOS / MINUTOS_A_TRABAJAR (CONTROL_GRID_11250408_3 / _4, posicion 3 y 4
  // en la grilla): con el checkbox tildado, ninguna fila visible debe tener
  // MINUTOS_TRABAJADOS >= MINUTOS_A_TRABAJAR (eso indicaria que el filtro de incumplimiento no se
  // esta aplicando).
  for (let i = 0; i < cantidadFilas; i++) {
    const fila = filas.nth(i);
    const minutosTrabajados = Number(await fila.locator('td').nth(2).innerText());
    const minutosATrabajar = Number(await fila.locator('td').nth(3).innerText());
    expect(minutosTrabajados).toBeLessThan(minutosATrabajar);
  }
});

test('checkbox destildado: la grilla muestra todos los registros del rango sin filtrar', async ({ page }) => {
  await page.locator('#btn_listar').click();

  const filas = page.locator('#GRILLA_CONTROL_TRABAJO tbody tr');
  await expect(filas.first()).toBeVisible();

  const cantidadSinFiltro = await filas.count();

  await page.locator('#solo_dia_no_trabajados').check();
  await page.locator('#btn_listar').click();
  const cantidadConFiltro = await page.locator('#GRILLA_CONTROL_TRABAJO tbody tr').count();

  // Regresion sobre ControlTrabajoEmpleados: sin el checkbox, la cantidad de filas debe ser mayor
  // o igual a la cantidad filtrada (incluye tambien empleados que cumplieron/superaron su horario).
  expect(cantidadSinFiltro).toBeGreaterThanOrEqual(cantidadConFiltro);
});
