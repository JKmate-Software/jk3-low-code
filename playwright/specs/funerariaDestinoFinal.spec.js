const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '100384967-funeraria_des_fin';

// Servicios reales de PLENITEST sin observacion de destino final guardada
// (SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL IS NULL, verificado contra la instancia real).
// Dos codigos distintos: uno se usa solo para el chequeo de "vacio" (nunca se escribe en el),
// el otro para el round-trip de guardado/recarga (queda con texto de prueba tras correr el spec).
const COD_SERVICIO_SEPELIO_VACIO = '190698';
// 60646 ya tiene destino final cargado (COD_ENTIDAD_DESTINO, mismo servicio usado como fixture
// conocido por formulario_servicio_sepelios.spec.js) -- necesario para que guardarF() en
// FORM_SCRIPTS.js pueda mandar un ENTIDAD/fechas validos junto con OBSERVACIONES_DF; un servicio
// completamente en blanco (sin destino final nunca guardado, ej. 190697) hace que Insertar_Dest_Final
// devuelva codError 999 "input string was not in a correct format" -- bug preexistente del guardado
// general del formulario al omitir esos parametros opcionales, no relacionado con este change.
const COD_SERVICIO_SEPELIO_PARA_GUARDAR = '60646';

// FORM_ONLOAD.js resuelve el servicio actual via WebserviceJKMT.Sesion.obtener("PCOD_SERVICIO_SEPELIO", ...),
// que pega contra /sesiones/obtenerSesion (sesion server-side) -- NO lee querystring directamente
// (confirmado con un spec de debug: el mismo query param ?COD_SERVICIO_SEPELIO=X en la URL deja
// #lblCodSerSep vacio). Sembrar la sesion antes de navegar, mismo patron que crm_paso3.spec.js
// (/sesiones/guardarSesion).
async function sembrarServicioSeleccionado(page, baseUrl, codServicioSepelio) {
  await page.request.post(`${baseUrl}/sesiones/guardarSesion`, {
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    data: `index=PCOD_SERVICIO_SEPELIO&data=${codServicioSepelio}&_external_=0`,
  });
}

// cargarDatos() (FORM_SCRIPTS.js) es una llamada async SEPARADA que dispara recien despues de que
// #lblCodSerSep ya tiene valor (misma cadena de Sesion.obtener en FORM_ONLOAD.js, pero un paso
// despues) -- pinta txtCanCar/txtCanCor/chkMinibus/etc. desde la respuesta de Get_Ser_Calle_Ser_Sep.
// Si un test completa el fill() de esos campos antes de que esa respuesta llegue, cargarDatos()
// pisa el valor recien tipeado con el que trae la base (confirmado con un spec de debug: el POST
// de guardado salia sin el parametro que se acababa de tipear). Registrar el listener ANTES de
// abrirFormulario() (no despues) para no perder la respuesta si ya llego para cuando se llama.
async function abrirServicio(page, codServicioSepelio) {
  const { baseUrl } = loadConfig(INSTANCIA);
  await sembrarServicioSeleccionado(page, baseUrl, codServicioSepelio);
  const cargaDatosCompleta = page.waitForResponse((resp) =>
    resp.url().includes('/webservice/wsmetodo') &&
    (resp.request().postData() || '').includes('_nombreMetodo_=Get_Ser_Calle_Ser_Sep'));
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await expect(page.locator('#lblCodSerSep')).toHaveValue(codServicioSepelio, { timeout: 15000 });
  await cargaDatosCompleta;
}

test('el texto cargado en Observaciones persiste al guardar y recargar el formulario', async ({ page }) => {
  const texto = `Observacion de prueba playwright ${COD_SERVICIO_SEPELIO_PARA_GUARDAR}`;

  await abrirServicio(page, COD_SERVICIO_SEPELIO_PARA_GUARDAR);
  await page.locator('#txtObsDestFin').fill(texto);

  const [respuestaGuardado] = await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Dest_Final')),
    page.getByRole('button', { name: /Guardar Cambios/i }).click(),
  ]);
  const cuerpoGuardado = await respuestaGuardado.json();
  expect(cuerpoGuardado.codError).toBe(0);

  await abrirServicio(page, COD_SERVICIO_SEPELIO_PARA_GUARDAR);
  await expect(page.locator('#txtObsDestFin')).toHaveValue(texto);
});

test('un servicio sin observacion guardada muestra el control de Observaciones vacio', async ({ page }) => {
  await abrirServicio(page, COD_SERVICIO_SEPELIO_VACIO);
  await expect(page.locator('#txtObsDestFin')).toHaveValue('');
});

// change fl-coronas-minibus-destino-final-futuro (tarea JKmate #6012).
//
// _PRECOMPILADORES no lo declara este formulario -- lo arma un script inline del layout con la
// lista real de la instalacion (mismo mecanismo confirmado en llamada_dat_per.spec.js /
// crm_paso3.spec.js). existePrecompilador() solo llama a `_PRECOMPILADORES.indexOf(index)`
// (api/apiJKMT.js) -- alcanza con un Proxy que intercepte ese unico metodo para que responda como
// si solo existiera la lista de prueba, sin depender de que clientes con PRJ_FUTURO esten
// configurados en esta instancia.
async function forzarPrecompiladores(page, lista) {
  await page.addInitScript((valores) => {
    const real = [];
    const proxy = new Proxy(real, {
      get(target, prop, receiver) {
        if (prop === 'indexOf') {
          return (needle) => (valores.includes(needle) ? 0 : -1);
        }
        return Reflect.get(target, prop, receiver);
      },
    });
    Object.defineProperty(window, '_PRECOMPILADORES', {
      value: proxy,
      writable: false,
      configurable: false,
    });
  }, lista);
}

test('cliente PRJ_FUTURO carga Cantidad de Coronas y Utiliza Minibus, y persisten al recargar', async ({ page }) => {
  await forzarPrecompiladores(page, ['PRJ_FUTURO']);
  await abrirServicio(page, COD_SERVICIO_SEPELIO_PARA_GUARDAR);

  await expect(page.locator('#txtCanCor')).toBeVisible();
  await expect(page.locator('#chkMinibus')).toBeVisible();

  await page.locator('#txtCanCor').fill('4');
  await page.locator('#chkMinibus').check();

  const [respuestaGuardado] = await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Dest_Final_Futuro')),
    page.getByRole('button', { name: /Guardar Cambios/i }).click(),
  ]);
  const cuerpoGuardado = await respuestaGuardado.json();
  expect(cuerpoGuardado.codError).toBe(0);

  await forzarPrecompiladores(page, ['PRJ_FUTURO']);
  await abrirServicio(page, COD_SERVICIO_SEPELIO_PARA_GUARDAR);
  await expect(page.locator('#txtCanCor')).toHaveValue('4');
  await expect(page.locator('#chkMinibus')).toBeChecked();
});

test('cliente sin PRJ_FUTURO no ve Cantidad de Coronas/Utiliza Minibus, y el panel Vehiculos sigue oculto igual que antes del change', async ({ page }) => {
  await forzarPrecompiladores(page, []);
  await abrirServicio(page, COD_SERVICIO_SEPELIO_PARA_GUARDAR);

  // CONTROL_FORM_10039383 ("Cortejo y Agenda de Vehiculos") esta oculto de forma incondicional
  // para todo cliente (FORM_ONLOAD.js linea 3, preexistente, no tocada por este change) -- nunca
  // fue visible por este contenedor para clientes sin PRJ_FUTURO, ni antes ni despues del change
  // (ver correccion en spec.md). Los 2 campos nuevos heredan esa ocultacion.
  await expect(page.locator('#txtCanCor')).toBeHidden();
  await expect(page.locator('#chkMinibus')).toBeHidden();
  await expect(page.locator('#txtCanCar')).toBeHidden();
  await expect(page.locator('#ddlCor')).toBeHidden();
});

// change fl-mensaje-guardado-destino-final (tarea JKmate #6087).
//
// PROC_INGRESAR_DATOS_SERV_CALLE es un UPDATE puro (ver design.md - Decisions): una vez que un
// servicio real se guarda con destino final, deja de estar "sin destino final cargado" para
// siempre, asi que un fixture real de "alta" no seria repetible entre corridas del spec (la
// segunda corrida ya encontraria el servicio con destino final y probaria modificacion, no alta).
// Se resuelve simulando la condicion de alta en el cliente: se reusa
// COD_SERVICIO_SEPELIO_PARA_GUARDAR (60646, ya con destino/fechas cargados, evita el bug
// preexistente de codError 999 de un servicio realmente en blanco) y se pisa
// jsonData.COD_ENTIDAD_DESTINO = null justo antes de guardar -- exactamente el snapshot que
// guardarF() usa para distinguir alta/modificacion (spec.md - Scenario: Primera carga). Esto
// verifica la logica cliente de guardarF(), no un estado real de BD (decision confirmada con el
// desarrollador).
test('guardar destino final simulando primera carga inserta un mensaje con destino y fechas', async ({ page }) => {
  // Con el comportamiento actual, el mensaje diferenciado de alta (destino + fechas) ya NO se
  // inserta bajo PRJ_SANTA_ROSA (que ahora siempre usa el texto fijo "Modificar destino final",
  // ver test dedicado mas abajo) -- forzar una lista vacia es lo que hace entrar a la rama `else`
  // de guardarF() que llama a agregarMensajeModSepelio() con el mensaje diferenciado.
  await forzarPrecompiladores(page, []);
  await abrirServicio(page, COD_SERVICIO_SEPELIO_PARA_GUARDAR);
  await page.evaluate(() => { jsonData.COD_ENTIDAD_DESTINO = null; });

  const nombreDestinoEsperado = (await page.locator('#ddlDesFin_JKSEARCH').inputValue()).trim();
  const fecSalComEsperada = await page.locator('#FecSalCom').inputValue();
  const fecLogSalEsperada = await page.locator('#FecLogSal').inputValue();
  expect(nombreDestinoEsperado).not.toBe('');
  expect(fecSalComEsperada).not.toBe('');
  expect(fecLogSalEsperada).not.toBe('');

  const [respuestaGuardado, respuestaMensaje] = await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Dest_Final')),
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Mensaje_x_Fuente')),
    page.getByRole('button', { name: /Guardar Cambios/i }).click(),
  ]);
  const cuerpoGuardado = await respuestaGuardado.json();
  expect(cuerpoGuardado.codError).toBe(0);

  const payloadMensaje = decodeURIComponent((respuestaMensaje.request().postData() || '').replace(/\+/g, ' '));
  expect(payloadMensaje).toContain(nombreDestinoEsperado);
  expect(payloadMensaje).toContain(fecSalComEsperada);
  expect(payloadMensaje).toContain(fecLogSalEsperada);
});

test('guardar destino final bajo PRJ_SANTA_ROSA simulando primera carga mantiene el texto fijo, sin distinguir alta', async ({ page }) => {
  // Bajo PRJ_SANTA_ROSA, guardarF() siempre usa el texto fijo "Modificar destino final" --
  // comportamiento preexistente al change #6087, restaurado por el change actual. A diferencia
  // del test de "primera carga" de arriba (sin PRJ_SANTA_ROSA), el payload NO debe incluir el
  // destino ni las fechas.
  await forzarPrecompiladores(page, ['PRJ_SANTA_ROSA']);
  await abrirServicio(page, COD_SERVICIO_SEPELIO_PARA_GUARDAR);
  await page.evaluate(() => { jsonData.COD_ENTIDAD_DESTINO = null; });

  const nombreDestinoEsperado = (await page.locator('#ddlDesFin_JKSEARCH').inputValue()).trim();
  const fecSalComEsperada = await page.locator('#FecSalCom').inputValue();
  const fecLogSalEsperada = await page.locator('#FecLogSal').inputValue();
  expect(nombreDestinoEsperado).not.toBe('');
  expect(fecSalComEsperada).not.toBe('');
  expect(fecLogSalEsperada).not.toBe('');

  const [respuestaGuardado, respuestaMensaje] = await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Dest_Final')),
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Mensaje_x_Fuente')),
    page.getByRole('button', { name: /Guardar Cambios/i }).click(),
  ]);
  const cuerpoGuardado = await respuestaGuardado.json();
  expect(cuerpoGuardado.codError).toBe(0);

  const payloadMensaje = decodeURIComponent((respuestaMensaje.request().postData() || '').replace(/\+/g, ' '));
  expect(payloadMensaje).toContain('Modificar destino final');
  expect(payloadMensaje).not.toContain(nombreDestinoEsperado);
  expect(payloadMensaje).not.toContain(fecSalComEsperada);
  expect(payloadMensaje).not.toContain(fecLogSalEsperada);
});

test('modificar un destino final ya cargado mantiene el mensaje de modificacion', async ({ page }) => {
  await forzarPrecompiladores(page, ['PRJ_SANTA_ROSA']);
  await abrirServicio(page, COD_SERVICIO_SEPELIO_PARA_GUARDAR);

  const [respuestaGuardado, respuestaMensaje] = await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Dest_Final')),
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Mensaje_x_Fuente')),
    page.getByRole('button', { name: /Guardar Cambios/i }).click(),
  ]);
  const cuerpoGuardado = await respuestaGuardado.json();
  expect(cuerpoGuardado.codError).toBe(0);

  const payloadMensaje = decodeURIComponent((respuestaMensaje.request().postData() || '').replace(/\+/g, ' '));
  expect(payloadMensaje).toContain('Modificar destino final');
});

test('modificar un destino final ya cargado sin PRJ_SANTA_ROSA tambien mantiene el mensaje de modificacion', async ({ page }) => {
  await forzarPrecompiladores(page, []);
  await abrirServicio(page, COD_SERVICIO_SEPELIO_PARA_GUARDAR);

  const [respuestaGuardado, respuestaMensaje] = await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Dest_Final')),
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Mensaje_x_Fuente')),
    page.getByRole('button', { name: /Guardar Cambios/i }).click(),
  ]);
  const cuerpoGuardado = await respuestaGuardado.json();
  expect(cuerpoGuardado.codError).toBe(0);

  const payloadMensaje = decodeURIComponent((respuestaMensaje.request().postData() || '').replace(/\+/g, ' '));
  expect(payloadMensaje).toContain('Modificar destino final');
});

test('los 5 campos preexistentes del panel Vehiculos se siguen enviando sin cambios en el guardado', async ({ page }) => {
  // No depende de PRJ_FUTURO: CONTROL_FORM_10039383 esta oculto para todo cliente (ver test
  // anterior), asi que estos controles quedan display:none -- Playwright.fill() (incluso con
  // {force:true}) no logra tipear en un input oculto (confirmado con un spec de debug: el valor
  // quedaba vacio despues del fill). Se setea el valor via jQuery (mismo mecanismo que usa
  // guardarF() para leerlo con .val(), sin chequear visibilidad).
  //
  // Esta prueba verifica solo el PAYLOAD de guardado saliente (no hace round-trip contra la base):
  // se confirmo por separado, contra la instancia real, que CARROZA/PORTA/REMIS/FURGON_SANITARIO/
  // CANTIDAD_ACOMPANANTES no persisten en SERVICIO_SEPELIO pese a llegar bien en el payload y a que
  // el procedure devuelve exito -- bug preexistente, no tocado por este change (PROC_INGRESAR_DATOS_
  // SERV_CALLE ya seteaba estos campos exactamente igual antes de agregar CANTIDAD_CORONAS/
  // UTILIZA_MINIBUS). Confirmado con el desarrollador que ese bug queda fuera de alcance.
  await abrirServicio(page, COD_SERVICIO_SEPELIO_PARA_GUARDAR);

  await page.evaluate(() => {
    $('#txtCanCar').val('1');
    $('#txtCanFur').val('2');
    $('#txtCanPor').val('3');
    $('#txtCanAco').val('4');
    $('#txtCanRem').val('5');
  });

  const [respuestaGuardado] = await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Dest_Final')),
    page.getByRole('button', { name: /Guardar Cambios/i }).click(),
  ]);
  const payload = respuestaGuardado.request().postData() || '';
  expect(payload).toContain('CARROZA=1');
  expect(payload).toContain('FURGON_SANITARIO=2');
  expect(payload).toContain('PORTA=3');
  expect(payload).toContain('CANTIDAD_ACOMPANANTES=4');
  expect(payload).toContain('REMIS=5');
  const cuerpoGuardado = await respuestaGuardado.json();
  expect(cuerpoGuardado.codError).toBe(0);
});
