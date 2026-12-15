const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1125813953-misManuales';

// Manual piloto real "Funeraria" (COD_MANUAL=1) con su modulo "Configuracion Inicial"
// (COD_MODULO=12) y 3 ayudas vinculadas via MODULOS_AYUDAS (ORDEN 1-3), confirmado por
// query_database antes de escribir este spec (ver openspec/changes/fl-manuales-onboarding).
const COD_AYUDA_CB_SUCURSAL = 112346;

// Otra ayuda del mismo modulo "Configuracion Inicial" (ORDEN=3), usada para el caso de click en
// "Abrir" porque CB Sucursal queda marcada "Completada" de forma permanente en la base apenas
// corre el test "marcar una ayuda como completada..." (no hay forma de desmarcarla) - confirmado
// por query_database antes de escribir este spec.
const COD_AYUDA_TIPO_SERVICIO = 11174398;
const NOMBRE_AYUDA_TIPO_SERVICIO = 'Tipo Servicio';

// Manual de prueba dedicado con ALCANCE='E' (db-scripts/mis_manuales/aplicados/
// 20260915-manual-prueba-e2e-alcance-empresa.sql) - no es contenido real de onboarding.
const COD_MANUAL_ALCANCE_EMPRESA = 2;
const COD_AYUDA_MODULO_ALCANCE_EMPRESA = 112346; // misma ayuda CB Sucursal, reusada como vinculo de prueba

// Usuario existente distinto del usuario de test logueado (confirmado via query_database sobre
// USUARIOS), usado unicamente como parametro I_COD_USUARIO de PROC_GET_MANUALES_USUARIO para
// verificar la semantica de ALCANCE='E' sin necesitar loguearse como un segundo usuario real.
const OTRO_COD_USUARIO = 617;

test.beforeEach(async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
});

async function invocarWebservice(page, nombreMetodo, params) {
  return page.evaluate(
    ({ nombreMetodo, params }) =>
      new Promise((resolve, reject) => {
        WebserviceJKMT.Ejecutar(nombreMetodo, params, resolve, reject, true);
      }),
    { nombreMetodo, params }
  );
}

test('ve el manual Funeraria con su modulo y ayudas listadas', async ({ page }) => {
  const tarjetaManual = page.locator('#htmlMisManuales [data-manual="Funeraria"]');
  await expect(tarjetaManual).toBeVisible();
  await expect(tarjetaManual).toContainText('Configuración Inicial');

  const filaAyuda = tarjetaManual.locator('[data-ayuda="CB Sucursal"]');
  await expect(filaAyuda).toBeVisible();
});

test('marcar una ayuda como completada actualiza el badge y la barra de progreso del modulo', async ({ page }) => {
  // Efecto secundario intencional y reproducible (PROC_INS_PROGRESO_AYUDA hace upsert): deja al
  // usuario de test con esta ayuda piloto marcada como completada. Correr este spec de nuevo no
  // rompe nada, solo vuelve a marcarla.
  const codUsuarioActual = await page.evaluate(() => _cod_usuario);
  await invocarWebservice(page, 'PROC_INS_PROGRESO_AYUDA', {
    I_COD_USUARIO: codUsuarioActual,
    I_COD_AYUDA_ASISTIDA_JK3: COD_AYUDA_CB_SUCURSAL,
  });

  await page.reload({ waitUntil: 'networkidle' });

  // Acotado a la tarjeta "Funeraria": la misma ayuda (CB Sucursal) tambien esta vinculada al
  // manual de prueba ALCANCE=E (ver COD_AYUDA_MODULO_ALCANCE_EMPRESA), asi que sin este scope
  // el locator matchea 2 filas iguales en la pagina.
  const tarjetaManual = page.locator('#htmlMisManuales [data-manual="Funeraria"]');
  const filaAyuda = tarjetaManual.locator('[data-ayuda="CB Sucursal"]');
  await expect(filaAyuda.locator('[data-estado-badge]')).toHaveText('Completada');

  const barraProgresoModulo = tarjetaManual.locator('[data-barra-progreso-modulo]').first();
  const ancho = await barraProgresoModulo.evaluate((el) => parseFloat(el.style.width));
  expect(ancho).toBeGreaterThan(0);
});

test('ve la tarjeta "Seguí por acá" y los conteos de filtros del usuario piloto', async ({ page }) => {
  const resultados = await invocarWebservice(page, 'PROC_GET_MANUALES_USUARIO', {
    I_COD_USUARIO: await page.evaluate(() => _cod_usuario),
  });
  const manualesUnicos = new Map();
  for (const fila of resultados) {
    manualesUnicos.set(fila.COD_MANUAL, fila.PORC_MANUAL);
  }
  const primerManualPendiente = [...manualesUnicos.entries()].find(([, porc]) => porc !== 100);
  test.skip(!primerManualPendiente, 'El usuario piloto no tiene manuales pendientes');
  const nombrePrimerManualPendiente = resultados.find(
    (fila) => fila.COD_MANUAL === primerManualPendiente[0]
  ).NOMBRE_MANUAL;

  const pendientes = [...manualesUnicos.values()].filter((porc) => porc !== 100).length;
  const completados = manualesUnicos.size - pendientes;

  const tarjetaSeguir = page.locator('.mm-seguir-card');
  await expect(tarjetaSeguir).toBeVisible();
  await expect(tarjetaSeguir.locator('.mm-seguir-nombre')).toHaveText(nombrePrimerManualPendiente);

  await expect(page.locator('.mm-filtros')).toContainText(`Pendientes (${pendientes})`);
  await expect(page.locator('.mm-filtros')).toContainText(`Completados (${completados})`);
});

test('click en "Abrir" de una ayuda pendiente abre la ayuda asistida real en pestaña nueva', async ({ page }) => {
  const tarjetaManual = page.locator('#htmlMisManuales [data-manual="Funeraria"]');
  const filaAyuda = tarjetaManual.locator(`[data-ayuda="${NOMBRE_AYUDA_TIPO_SERVICIO}"]`);
  await expect(filaAyuda.locator('.mm-ayuda-accion')).toHaveText('Abrir');

  const [popup] = await Promise.all([
    page.waitForEvent('popup'),
    filaAyuda.locator('.mm-ayuda-accion').click(),
  ]);
  await popup.waitForLoadState('domcontentloaded');
  // COD_AYUDA_TIPO_SERVICIO (11174398) apunta a PROCESOS_SISTEMAS.PROCESO='abm/tipo_servicio',
  // confirmado por query_database antes de escribir este spec.
  expect(popup.url()).toContain(`/abm/tipo_servicio?ayuda=${COD_AYUDA_TIPO_SERVICIO}&step=0&estado=2`);
  await popup.close();
});

test('click en "Repasar" de una ayuda completada abre la misma ayuda asistida real', async ({ page }) => {
  const codUsuarioActual = await page.evaluate(() => _cod_usuario);
  await invocarWebservice(page, 'PROC_INS_PROGRESO_AYUDA', {
    I_COD_USUARIO: codUsuarioActual,
    I_COD_AYUDA_ASISTIDA_JK3: COD_AYUDA_CB_SUCURSAL,
  });
  await page.reload({ waitUntil: 'networkidle' });

  const tarjetaManual = page.locator('#htmlMisManuales [data-manual="Funeraria"]');
  const filaAyuda = tarjetaManual.locator('[data-ayuda="CB Sucursal"]');
  await expect(filaAyuda.locator('.mm-ayuda-accion')).toHaveText('Repasar');

  const [popup] = await Promise.all([
    page.waitForEvent('popup'),
    filaAyuda.locator('.mm-ayuda-accion').click(),
  ]);
  await popup.waitForLoadState('domcontentloaded');
  expect(popup.url()).toContain(`/abm/sucursales?ayuda=${COD_AYUDA_CB_SUCURSAL}&step=0&estado=2`);
  await popup.close();
});

test('click en el resto de la fila de ayuda no dispara ninguna accion', async ({ page }) => {
  const tarjetaManual = page.locator('#htmlMisManuales [data-manual="Funeraria"]');
  const filaAyuda = tarjetaManual.locator('[data-ayuda="CB Sucursal"]');

  let seAbrioPopup = false;
  page.once('popup', () => {
    seAbrioPopup = true;
  });

  await filaAyuda.locator('.mm-ayuda-titulo').click();
  await filaAyuda.locator('[data-estado-badge]').click();
  await filaAyuda.locator('.mm-ayuda-circulo').click();
  await page.waitForTimeout(500);

  expect(seAbrioPopup).toBe(false);
  expect(page.url()).toContain('/abm/misManuales');
});

test('click en el filtro "Pendientes" deja visibles solo las tarjetas de manuales pendientes', async ({ page }) => {
  await page.locator('.mm-filtro[data-filtro="pendiente"]').click();

  const tarjetas = page.locator('#htmlMisManuales .mm-manual-card');
  const total = await tarjetas.count();
  for (let i = 0; i < total; i++) {
    const tarjeta = tarjetas.nth(i);
    if (await tarjeta.evaluate((el) => el.dataset.estado === 'pendiente')) {
      await expect(tarjeta).toBeVisible();
    } else {
      await expect(tarjeta).toBeHidden();
    }
  }
});

test('click en el filtro "Completados" deja visibles solo las tarjetas de manuales completados', async ({ page }) => {
  await page.locator('.mm-filtro[data-filtro="completado"]').click();

  const tarjetas = page.locator('#htmlMisManuales .mm-manual-card');
  const total = await tarjetas.count();
  for (let i = 0; i < total; i++) {
    const tarjeta = tarjetas.nth(i);
    if (await tarjeta.evaluate((el) => el.dataset.estado === 'completado')) {
      await expect(tarjeta).toBeVisible();
    } else {
      await expect(tarjeta).toBeHidden();
    }
  }
});

test('click en "Todos" tras aplicar un filtro vuelve a mostrar todas las tarjetas', async ({ page }) => {
  await page.locator('.mm-filtro[data-filtro="pendiente"]').click();
  await page.locator('.mm-filtro[data-filtro="todos"]').click();

  const tarjetas = page.locator('#htmlMisManuales .mm-manual-card');
  const total = await tarjetas.count();
  for (let i = 0; i < total; i++) {
    await expect(tarjetas.nth(i)).toBeVisible();
  }
});

test('el filtro clickeado queda resaltado y los demas pierden el resaltado', async ({ page }) => {
  const filtroPendientes = page.locator('.mm-filtro[data-filtro="pendiente"]');
  const filtroTodos = page.locator('.mm-filtro[data-filtro="todos"]');
  const filtroCompletados = page.locator('.mm-filtro[data-filtro="completado"]');

  await expect(filtroTodos).toHaveClass(/mm-filtro-activo/);

  await filtroPendientes.click();
  await expect(filtroPendientes).toHaveClass(/mm-filtro-activo/);
  await expect(filtroTodos).not.toHaveClass(/mm-filtro-activo/);
  await expect(filtroCompletados).not.toHaveClass(/mm-filtro-activo/);
});

test('manual ALCANCE=E completado por el usuario logueado se ve completo para otro usuario', async ({ page }) => {
  const codUsuarioActual = await page.evaluate(() => _cod_usuario);
  test.skip(
    codUsuarioActual === OTRO_COD_USUARIO,
    'OTRO_COD_USUARIO coincide con el usuario de test logueado, elegir otro COD_USUARIO'
  );

  await invocarWebservice(page, 'PROC_INS_PROGRESO_AYUDA', {
    I_COD_USUARIO: codUsuarioActual,
    I_COD_AYUDA_ASISTIDA_JK3: COD_AYUDA_MODULO_ALCANCE_EMPRESA,
  });

  const resultados = await invocarWebservice(page, 'PROC_GET_MANUALES_USUARIO', {
    I_COD_USUARIO: OTRO_COD_USUARIO,
  });
  const filaManualAlcanceEmpresa = resultados.find((fila) => fila.COD_MANUAL === COD_MANUAL_ALCANCE_EMPRESA);

  expect(filaManualAlcanceEmpresa).toBeTruthy();
  expect(filaManualAlcanceEmpresa.PORC_MANUAL).toBe(100);
});
