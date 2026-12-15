const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '100385005-ser_sala';

// Fixtures reales de PLENITEST: servicios de sala ya cargados (COD_SALA IS NOT NULL en
// SERVICIO_SEPELIO), confirmados por query directa antes de escribir este spec.
// - 60646 es el mismo "DEMO CAPACITACION" (macro DEMCAP) que reusa formulario_servicio_sepelios.spec.js
//   -- fixture de prueba pensada para reutilizarse, seguro escribirle OBSERVA_INST_SERV.
// - 60645 se deja sin tocar (solo lectura) para probar el caso "sin observacion cargada".
const COD_SERVICIO_CON_GUARDADO = '60646';
const COD_SERVICIO_SIN_OBSERVACION = '60645';

// Fixture para los tests de localidadsala (fl-localidad-sala-no-persiste-servicio-coordinado):
// COD_SERVICIO_CON_GUARDADO (60646) usa COD_SALA=123, cuyo domicilio propio resuelve a
// COD_LOCALIDAD_SALA=200193/ITAGUI (confirmado via PROC_GET_SALAS_SEPELIO_X_COD(123) -- el mismo
// SP que ejecuta Get_Datos_Sala). El valor guardado de SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP
// para este servicio es, de arranque, ese mismo 200193/ITAGUI -- coincidencia de los datos de
// este ambiente que esconde el bug si se prueba sin cambiarla. Por eso el primer test de abajo
// guarda deliberadamente una localidad DISTINTA a la de la sala (200134/MEDELLIN, de LOCALIDADES)
// antes de reabrir: es el caso que realmente reproduce `DDLSAL_ONSELECTITEM` pisando
// `localidadsala` con la localidad propia de la sala en vez de la del servicio.
const COD_LOCALIDAD_SALA_PROPIA = '200193';
const NOMBRE_LOCALIDAD_SALA_PROPIA = 'ITAGUI';
const COD_LOCALIDAD_SERVICIO_PRUEBA = '200134';
const NOMBRE_LOCALIDAD_SERVICIO_PRUEBA = 'MEDELLIN';

// FORM_ONLOAD.js (100385005-FORM_ONLOAD.js) resuelve el servicio a mostrar via
// WebserviceJKMT.Sesion.obtener("PCOD_SERVICIO_SEPELIO", ...) -- variable de sesion server-side,
// no querystring (ver memoria playwright-toolchain-real-path: Sesion.obtener siempre pega contra
// /sesiones/obtenerSesion, ignora ?param= en la URL). Hay que sembrarla antes de abrir el form.
async function sembrarSesion(page, baseUrl, index, valor) {
  await page.request.post(`${baseUrl}/sesiones/guardarSesion`, {
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    data: `index=${index}&data=${encodeURIComponent(valor)}&_external_=0`,
  });
}

async function abrirServicio(page, codServicioSepelio) {
  const cfg = loadConfig(INSTANCIA);
  await sembrarSesion(page, cfg.baseUrl, 'PCOD_SERVICIO_SEPELIO', codServicioSepelio);

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  // cargarGrid() (FORM_SCRIPTS.js) es lo que efectivamente pinta OBSERVA_INST_SERV a partir de
  // Get_Detalle_Ser_Sep -- esperamos el campo lblCodSerSep (poblado por el Sesion.obtener de
  // FORM_ONLOAD antes de disparar cargarGrid) en vez de un timeout fijo.
  await expect(page.locator('#lblCodSerSep')).toHaveValue(codServicioSepelio, { timeout: 15000 });
}

test('un servicio existente sin OBSERVA_INST_SERV cargado muestra el control vacio', async ({ page }) => {
  await abrirServicio(page, COD_SERVICIO_SIN_OBSERVACION);

  await expect(page.locator('#OBSERVA_INST_SERV')).toHaveValue('');
});

test('cargar una observacion de instalacion, guardar y reabrir el servicio muestra el valor persistido', async ({ page }) => {
  const observacion = `Observacion instalacion Playwright ${Date.now()}`;

  await abrirServicio(page, COD_SERVICIO_CON_GUARDADO);
  await expect(page.locator('#OBSERVA_INST_SERV')).toHaveValue('');

  // El control vive en el tabpanel "Instalación", que no es el tab activo por defecto (arranca
  // en "Sala") -- toHaveValue funciona igual sobre un elemento oculto, pero fill() necesita que
  // el tab este visible.
  // Por id de tab (CONTROL_FORM_11185805, ver form.json) en vez de por texto: "Instalación" es
  // substring de "Desinstalación" y getByRole por nombre matchea ambos tabs.
  await page.locator('#TAB_CONTROL_FORM_11185805').click();
  await page.locator('#OBSERVA_INST_SERV').fill(observacion);
  await page.locator('#CONTROL_FORM_100381314').click();
  await expect(page.locator('#bsmsg-alert')).toContainText('Información de Sala registrada');

  // Reabrimos el mismo servicio en una navegacion nueva (no solo releemos el input en memoria)
  // para probar el gap de lectura real que cierra este change: Get_Detalle_Ser_Sep debe devolver
  // OBSERVA_INST_SERV despues de PROC_GET_DETALLE_SERV_SEPELIO.
  await abrirServicio(page, COD_SERVICIO_CON_GUARDADO);
  await expect(page.locator('#OBSERVA_INST_SERV')).toHaveValue(observacion);

  // Dejamos el fixture como lo encontramos (vacio) para no romper la suposicion de este mismo
  // test en la proxima corrida.
  // Por id de tab (CONTROL_FORM_11185805, ver form.json) en vez de por texto: "Instalación" es
  // substring de "Desinstalación" y getByRole por nombre matchea ambos tabs.
  await page.locator('#TAB_CONTROL_FORM_11185805').click();
  await page.locator('#OBSERVA_INST_SERV').fill('');
  await page.locator('#CONTROL_FORM_100381314').click();
  await expect(page.locator('#bsmsg-alert')).toContainText('Información de Sala registrada');
});

// Cubre fl-localidad-sala-no-persiste-servicio-coordinado.
test('guardar una localidad distinta a la propia de la sala y reabrir conserva el valor guardado', async ({ page }) => {
  await abrirServicio(page, COD_SERVICIO_CON_GUARDADO);

  await page.evaluate(({ cod, nombre }) => {
    JKSelectInstances['localidadsala'].selectItem(cod, nombre);
  }, { cod: COD_LOCALIDAD_SERVICIO_PRUEBA, nombre: NOMBRE_LOCALIDAD_SERVICIO_PRUEBA });
  await page.locator('#CONTROL_FORM_100381314').click();
  await expect(page.locator('#bsmsg-alert')).toContainText('Información de Sala registrada');

  // Reabrimos en una navegacion nueva: esto es lo que dispara cargarGrid() -> repintado de
  // ddlSal -> ONSELECTITEM encadenado. Si el fix no estuviera, ONSELECTITEM pisaria el campo
  // con la localidad propia de la sala (COD_LOCALIDAD_SALA_PROPIA/ITAGUI), no con la guardada.
  await abrirServicio(page, COD_SERVICIO_CON_GUARDADO);
  await expect(page.locator('#localidadsala')).toHaveValue(COD_LOCALIDAD_SERVICIO_PRUEBA);
  await expect(page.locator('#localidadsala_JKSEARCH')).toHaveValue(NOMBRE_LOCALIDAD_SERVICIO_PRUEBA);

  // Dejamos el fixture como lo encontramos.
  await page.evaluate(({ cod, nombre }) => {
    JKSelectInstances['localidadsala'].selectItem(cod, nombre);
  }, { cod: COD_LOCALIDAD_SALA_PROPIA, nombre: NOMBRE_LOCALIDAD_SALA_PROPIA });
  await page.locator('#CONTROL_FORM_100381314').click();
  await expect(page.locator('#bsmsg-alert')).toContainText('Información de Sala registrada');
});

// Cubre fl-localidad-sala-no-persiste-servicio-coordinado.
test('guardar el servicio reabierto sin tocar localidadsala no cambia COD_LOCALIDAD_SALA_SEP', async ({ page }) => {
  await abrirServicio(page, COD_SERVICIO_CON_GUARDADO);
  await expect(page.locator('#localidadsala')).toHaveValue(COD_LOCALIDAD_SALA_PROPIA);

  await page.locator('#CONTROL_FORM_100381314').click();
  await expect(page.locator('#bsmsg-alert')).toContainText('Información de Sala registrada');

  await abrirServicio(page, COD_SERVICIO_CON_GUARDADO);
  await expect(page.locator('#localidadsala')).toHaveValue(COD_LOCALIDAD_SALA_PROPIA);
});
