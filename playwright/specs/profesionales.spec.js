const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '1000010203-profesionales';

// Profesional de prueba: registro genérico ya existente en DESARROLLO (COD_PROVEEDOR 1073741826,
// "NOMBRE NOMBRE2 APELLIDO APELLIDO2"), confirmado vía PROC_GET_MEDICOS antes de escribir este spec.
// No se crea data nueva para esto - se reusa un profesional de prueba ya presente en la instancia.
const COD_PROFESIONAL_TEST = 1073741826;
const DESC_PROFESIONAL_TEST = 'NOMBRE NOMBRE2 APELLIDO APELLIDO2 | COSTO DE SERVICIO';

// Tipo de matrícula de prueba: única fila cargada manualmente por el desarrollador en
// TIPOS_MATRICULAS_MEDICOS (catálogo a propósito vacío en este change, ver design.md) - confirmado
// vía query_database antes de escribir este caso. Si se recarga el catálogo con otros datos, este
// test deja de encontrar la opción y hay que actualizar estos dos valores.
const COD_TIPO_MATRICULA_TEST = 1;
const DESC_TIPO_MATRICULA_TEST = 'MP';

test.beforeEach(async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
});

test('la seccion Matriculas se renderiza en la ficha del profesional', async ({ page }) => {
  await expect(page.getByText('Matrículas:')).toBeVisible();
  await expect(page.locator('#grillaMatriculasMedicas')).toBeVisible();
  await expect(page.locator('#btnAgregarMatricula')).toBeVisible();
  await expect(page.locator('#btnModificarMatricula')).toBeVisible();
  await expect(page.locator('#btnEliminarMatricula')).toBeVisible();
});

test('alta, edicion y baja de una matricula del profesional seleccionado', async ({ page }) => {
  page.on('console', msg => console.log('PAGE LOG:', msg.text()));
  page.on('dialog', async d => { console.log('DIALOG:', d.message()); await d.accept(); });
  // Selecciona el profesional de prueba invocando la misma API que usa el widget de búsqueda
  // (JKSelectInstances[...].selectItem), en vez de simular el tipeo en el combo AJAX - dispara
  // el mismo evento change que PROFESIONALES_ONSELECTITEM escucha.
  await page.evaluate(({ cod, desc }) => {
    JKSelectInstances['profesionales'].selectItem(cod, desc);
  }, { cod: COD_PROFESIONAL_TEST, desc: DESC_PROFESIONAL_TEST });

  await expect(page.locator('#grillaMatriculasMedicas')).toBeVisible();

  // Alta
  await page.locator('#btnAgregarMatricula').click();
  await expect(page.locator('#modalMatriculaProfesional')).toBeVisible();

  const numeroMatricula = `PW-${Date.now()}`;
  await page.locator('#matriculaModal').fill(numeroMatricula);

  // Igual que con el profesional: selecciona el tipo invocando selectItem directo (widget AJAX
  // custom, no un <select> con <option>s legibles desde el DOM).
  await page.evaluate(({ cod, desc }) => {
    JKSelectInstances['tipoMatriculaModal'].selectItem(cod, desc);
  }, { cod: COD_TIPO_MATRICULA_TEST, desc: DESC_TIPO_MATRICULA_TEST });

  await page.locator('#btnAceptarMatricula').click();
  await expect(page.locator('#modalMatriculaProfesional')).toBeHidden();

  // El alta dispara un BSAlert de éxito que queda abierto tapando la grilla hasta que se cierra.
  const alertaExito = page.locator('#bsmsg-alert');
  await expect(alertaExito).toBeVisible();
  await alertaExito.getByRole('button').first().click();
  await expect(alertaExito).toBeHidden();

  const fila = page.locator('#grillaMatriculasMedicas tbody tr', { hasText: numeroMatricula });
  await expect(fila).toHaveCount(1);

  // Modificación - misma selección por checkbox de columna "SEL".
  const numeroMatriculaMod = `${numeroMatricula}-MOD`;
  await fila.locator('td.select-checkbox').click();
  await page.waitForTimeout(300);
  await page.locator('#btnModificarMatricula').click();
  await expect(page.locator('#modalMatriculaProfesional')).toBeVisible();
  await expect(page.locator('#matriculaModal')).toHaveValue(numeroMatricula);

  await page.locator('#matriculaModal').fill(numeroMatriculaMod);
  await page.locator('#btnAceptarMatricula').click();
  await expect(page.locator('#modalMatriculaProfesional')).toBeHidden();

  const alertaMod = page.locator('#bsmsg-alert');
  if (await alertaMod.isVisible().catch(() => false)) {
    await alertaMod.getByRole('button').first().click();
  }

  const filaMod = page.locator('#grillaMatriculasMedicas tbody tr', { hasText: numeroMatriculaMod });
  await expect(filaMod).toHaveCount(1);

  // Baja - la grilla usa selección por checkbox (columna "SEL" de DataTables Select), clickear la
  // fila entera no la marca como seleccionada.
  await filaMod.locator('td.select-checkbox').click();
  await page.waitForTimeout(300); // deja que DataTables Select registre la selección antes de leerla
  await page.locator('#btnEliminarMatricula').click();

  // BSConfirm: confirmar la baja antes de que se ejecute.
  const confirmBaja = page.locator('#bsmsg-confirm');
  await expect(confirmBaja).toBeVisible();
  await confirmBaja.getByRole('button', { name: 'Si' }).click();

  // A diferencia del alta, la baja no deja un modal de éxito persistente esperando click (o se
  // autodescarta) - solo se cierra el de error si aparece.
  const alertaBaja = page.locator('#bsmsg-alert');
  if (await alertaBaja.isVisible().catch(() => false)) {
    await alertaBaja.getByRole('button').first().click();
  }

  await expect(page.locator('#grillaMatriculasMedicas tbody tr', { hasText: numeroMatriculaMod })).toHaveCount(0);
});

test('cancelar la confirmacion de baja no elimina la matricula', async ({ page }) => {
  page.on('dialog', async d => { await d.accept(); });

  await page.evaluate(({ cod, desc }) => {
    JKSelectInstances['profesionales'].selectItem(cod, desc);
  }, { cod: COD_PROFESIONAL_TEST, desc: DESC_PROFESIONAL_TEST });

  // Alta rápida de una matrícula para tener algo que intentar (no) eliminar.
  await page.locator('#btnAgregarMatricula').click();
  const numeroMatricula = `PW-${Date.now()}`;
  await page.locator('#matriculaModal').fill(numeroMatricula);
  await page.evaluate(({ cod, desc }) => {
    JKSelectInstances['tipoMatriculaModal'].selectItem(cod, desc);
  }, { cod: COD_TIPO_MATRICULA_TEST, desc: DESC_TIPO_MATRICULA_TEST });
  await page.locator('#btnAceptarMatricula').click();
  const alertaAlta = page.locator('#bsmsg-alert');
  await expect(alertaAlta).toBeVisible();
  await alertaAlta.getByRole('button').first().click();

  const fila = page.locator('#grillaMatriculasMedicas tbody tr', { hasText: numeroMatricula });
  await expect(fila).toHaveCount(1);

  // Intenta eliminar pero cancela la confirmación ("No").
  await fila.locator('td.select-checkbox').click();
  await page.waitForTimeout(300);
  await page.locator('#btnEliminarMatricula').click();
  const confirmCancelado = page.locator('#bsmsg-confirm');
  await expect(confirmCancelado).toBeVisible();
  await confirmCancelado.getByRole('button', { name: 'No' }).click();
  await expect(confirmCancelado).toBeHidden();

  // No se invocó ningún webservice - la fila sigue en la grilla.
  await expect(fila).toHaveCount(1);

  // Limpieza: ahora sí elimina de verdad para no dejar data huérfana. La fila sigue seleccionada
  // de antes (cancelar el confirm no limpia la selección) - clickear el checkbox de nuevo la
  // DESELECCIONARÍA (toggle), así que no hay que repetir ese click acá.
  await page.locator('#btnEliminarMatricula').click();
  await page.locator('#bsmsg-confirm').getByRole('button', { name: 'Si' }).click();
  const alertaLimpieza = page.locator('#bsmsg-alert');
  if (await alertaLimpieza.isVisible().catch(() => false)) {
    await alertaLimpieza.getByRole('button').first().click();
  }
  await expect(page.locator('#grillaMatriculasMedicas tbody tr', { hasText: numeroMatricula })).toHaveCount(0);
});
