const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

// Change: auto-refresco-mis-tareas (ver openspec/changes/auto-refresco-mis-tareas). Cubre el
// botón "Refrescar" manual y el polling automático cada 5 minutos del tablero de
// 170421183-misTareas, ambos apoyados en la función `recargarTareas()` ya existente, que a su vez
// invoca el webservice GET_ASIGNACION_DESARROLLADORES.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421183-misTareas';

// Change: apc-tarea-7303-horarios-sin-tarea-al-detener. Con el viewport por defecto (1280 px) las
// columnas FINALIZA DESARROLLO y FINALIZADA del kanban quedan fuera de pantalla (x > 1280) y los
// drags hacia ellas (arrastrarTarjeta usa coordenadas de mouse) se sueltan afuera sin abrir
// modal-detener. A 1920 px entran todas las columnas.
test.use({ viewport: { width: 1920, height: 1080 } });

// Detecta cuántas veces se invocó un método de webservice puntual (por `_nombreMetodo_` en el
// body POST url-encoded), sin alterar la respuesta real - mismo patrón que
// frame_medios_cobros.spec.js (espiarLlamadaWebservice), pero contando en vez de solo un booleano
// porque acá nos interesa distinguir "ya se había llamado por el onLoad" de "se llamó de nuevo".
function espiarLlamadaWebservice(page, nombreMetodo) {
  let llamadas = 0;
  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';
    if (request.method() === 'POST' && postData.includes(`_nombreMetodo_=${nombreMetodo}`)) {
      llamadas++;
    }
    // fallback, no continue: con varios espías registrados, continue() manda directo a la red y
    // los anteriores nunca ven la llamada (apc-tarea-7303).
    await route.fallback();
  });
  return () => llamadas;
}

async function abrirMisTareas(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

// Change: ba-mis-tareas-filtro-desarrollador-admin. `credenciales.default` (BAUTISTAR) no es admin
// (ES_ADMIN=0) - los escenarios que dependen de ver/usar el panel de filtros necesitan loguearse
// con `credenciales.admin` (USUARIOPRO, ES_ADMIN=1) en vez de `abrirMisTareas`.
async function abrirMisTareasComoAdmin(page) {
  const config = loadConfig(INSTANCIA);
  const { usuario, clave } = config.credenciales.admin;

  await page.goto(`${config.baseUrl}/account/login`, { waitUntil: 'networkidle' });
  await page.getByPlaceholder('Usuario').fill(usuario);
  await page.locator('#tbPassword').fill(clave);
  await page.getByRole('button', { name: 'Ingresar' }).click();
  await page.waitForURL((url) => !url.pathname.startsWith('/account/login'), { timeout: 15000 });

  const nombreSinPrefijo = FORMULARIO.replace(/^\d+-/, '');
  await page.goto(`${config.baseUrl}/abm/${nombreSinPrefijo}`, { waitUntil: 'networkidle' });
}

// Change: ba-mis-tareas-filtro-desarrollador-admin. `credencialesCliente` (playwright/local/
// CREAR.json) apunta a otro puerto/instancia con un usuario no-admin (_usuario.ES_ADMIN !== 1) -
// no se puede usar `abrirFormulario` porque asume un único `baseUrl` por instancia.
async function abrirMisTareasComoNoAdmin(page) {
  const config = loadConfig(INSTANCIA);
  const { baseUrl, usuario, clave } = config.credencialesCliente;

  await page.goto(`${baseUrl}/account/login`, { waitUntil: 'networkidle' });
  await page.getByPlaceholder('Usuario').fill(usuario);
  await page.locator('#tbPassword').fill(clave);
  await page.getByRole('button', { name: 'Ingresar' }).click();
  await page.waitForURL((url) => !url.pathname.startsWith('/account/login'), { timeout: 15000 });

  const nombreSinPrefijo = FORMULARIO.replace(/^\d+-/, '');
  await page.goto(`${baseUrl}/abm/${nombreSinPrefijo}`, { waitUntil: 'networkidle' });
}

// Change: ba-mis-tareas-filtro-desarrollador-admin (ronda de filtros por URL). Igual que
// abrirMisTareas/abrirMisTareasComoNoAdmin, pero navegando directo con querystring ya armado.
async function abrirMisTareasConQuery(page, queryString) {
  const config = loadConfig(INSTANCIA);
  const { usuario, clave } = config.credenciales.admin;

  await page.goto(`${config.baseUrl}/account/login`, { waitUntil: 'networkidle' });
  await page.getByPlaceholder('Usuario').fill(usuario);
  await page.locator('#tbPassword').fill(clave);
  await page.getByRole('button', { name: 'Ingresar' }).click();
  await page.waitForURL((url) => !url.pathname.startsWith('/account/login'), { timeout: 15000 });

  const nombreSinPrefijo = FORMULARIO.replace(/^\d+-/, '');
  await page.goto(`${config.baseUrl}/abm/${nombreSinPrefijo}?${queryString}`, { waitUntil: 'networkidle' });
}

async function abrirMisTareasComoNoAdminConQuery(page, queryString) {
  const config = loadConfig(INSTANCIA);
  const { baseUrl, usuario, clave } = config.credencialesCliente;

  await page.goto(`${baseUrl}/account/login`, { waitUntil: 'networkidle' });
  await page.getByPlaceholder('Usuario').fill(usuario);
  await page.locator('#tbPassword').fill(clave);
  await page.getByRole('button', { name: 'Ingresar' }).click();
  await page.waitForURL((url) => !url.pathname.startsWith('/account/login'), { timeout: 15000 });

  const nombreSinPrefijo = FORMULARIO.replace(/^\d+-/, '');
  await page.goto(`${baseUrl}/abm/${nombreSinPrefijo}?${queryString}`, { waitUntil: 'networkidle' });
}

// Change: ba-forzar-seleccion-descanso-mis-tareas. Helpers para dejar el tablero con una cantidad
// exacta de tareas activas en EN_CURSO antes de probar el drag que saca la única tarea en curso.
// Nunca se reduce por debajo de 1: el propio sistema garantiza "siempre una tarea activa", así que
// bajar la última fuerza elegir una tarea de descanso (justamente el flujo bajo prueba) — reducir
// solo tiene sentido cuando queda más de una activa de por medio.
function columnaKanban(page, status) {
  return page.locator(`.kanban-list[data-status="${status}"]`);
}

function tarjetasEnColumna(page, status) {
  return columnaKanban(page, status).locator('.kanban-card');
}

// Change: ba-fix-tarjetas-descanso-compartido-mis-tareas. `data-id`/las claves de window.tareasMap
// pasan a ser la clave compuesta `COD_ASIGNACION_JK3::COD_DESARROLLADOR` (misTareas/tarjetas-
// descanso-compartido), no el COD_ASIGNACION_JK3 real a secas. Los webservices y el texto de UI
// (txtNotaDet, filtro por código de tarea, etc.) siguen usando el valor real -- estos dos helpers
// resuelven uno a partir del otro sin asumir el formato de la clave.
async function codRealDeClave(page, clave) {
  return page.evaluate((k) => {
    const t = window.tareasMap && window.tareasMap[k];
    return t ? String(t.COD_ASIGNACION_JK3) : null;
  }, clave);
}

async function tareaPorCodReal(page, codReal) {
  return page.evaluate((cod) => {
    return Object.values(window.tareasMap || {}).find((t) => String(t.COD_ASIGNACION_JK3) === String(cod));
  }, codReal);
}

// SortableJS arma el drag a partir de eventos de mouse reales, con un pequeño movimiento inicial
// para detectar que arrancó el arrastre; `locator.dragTo()` de Playwright no siempre alcanza a
// disparar ese umbral (queda como un click sin efecto). Se arma el mouse down/move/up a mano, con
// un primer paso corto (arranca el drag) y una pausa antes de soltar (el listener de drop necesita
// procesar el último `dragover` antes del `mouseup`).
async function arrastrarTarjeta(page, origen, destino) {
  await origen.scrollIntoViewIfNeeded();
  const cajaOrigen = await origen.boundingBox();
  const cajaDestino = await destino.boundingBox();

  const x0 = cajaOrigen.x + cajaOrigen.width / 2;
  const y0 = cajaOrigen.y + cajaOrigen.height / 2;
  const x1 = cajaDestino.x + cajaDestino.width / 2;
  const y1 = cajaDestino.y + cajaDestino.height / 2;

  await page.mouse.move(x0, y0);
  await page.mouse.down();
  await page.mouse.move(x0 + 10, y0 + 10, { steps: 5 });
  await page.waitForTimeout(100);
  await page.mouse.move(x1, y1, { steps: 15 });
  await page.waitForTimeout(200);
  await page.mouse.up();
}

// Columnas de origen válidas para promover una tarjeta a EN_CURSO (cualquier columna no-EN_CURSO
// sirve, per la lógica de onEnd). "POR INICIAR" puede quedar vacía entre corridas de test contra
// la misma instancia real (el tablero es compartido, no se resetea entre tests), así que se
// recorren varias antes de rendirse.
const COLUMNAS_ORIGEN_POSIBLES = ['POR INICIAR', 'INICIADOS', 'REABIERTA', 'FINALIZA DESARROLLO', 'FINALIZADA'];

async function primeraTarjetaFueraDeEnCurso(page) {
  for (const status of COLUMNAS_ORIGEN_POSIBLES) {
    const card = tarjetasEnColumna(page, status).first();
    if (await card.count() > 0) return card;
  }
  throw new Error('No hay ninguna tarjeta disponible fuera de EN_CURSO para promover a EN_CURSO.');
}

// El drag no siempre engancha al primer intento (ver arrastrarTarjeta) - reintenta el arrastre
// completo (re-localizando el origen, por si el primer intento sí alcanzó a moverlo) hasta que la
// condición esperada (normalmente, que se abra el modal correspondiente) se cumpla.
async function arrastrarHastaQue(page, obtenerOrigen, destino, esperar, intentos = 3) {
  let ultimoError;
  for (let i = 0; i < intentos; i++) {
    const origen = await obtenerOrigen();
    await arrastrarTarjeta(page, origen, destino);
    try {
      await esperar();
      return;
    } catch (e) {
      ultimoError = e;
    }
  }
  throw ultimoError;
}

async function iniciarUnaTareaDesdePorIniciar(page) {
  const modalIniciar = page.locator('#modal-iniciar');
  await arrastrarHastaQue(
    page,
    () => primeraTarjetaFueraDeEnCurso(page),
    columnaKanban(page, 'EN_CURSO'),
    () => expect(modalIniciar).toBeVisible({ timeout: 3000 })
  );
  await modalIniciar.locator('#CONTROL_FORM_17042406').click();
  await expect(modalIniciar).toBeHidden();
}

// Change: ba-kanban-drag-finalizar-forzar-100. Si la tarea arrastrada tenía avance <100% y el
// destino es una columna terminal (Finalizada/Finaliza desarrollo), modal-detener abre en modo
// "Finalizar": el selector ya viene forzado a 100 y deshabilitado, no acepta `.fill()`. Cuando no
// aplica ese modo (avance ya 100%, o destino no terminal), el selector sigue editable como siempre.
async function fijarPorcentajeAvance(page, valor) {
  const input = page.locator('#txtPorcentajeAvance');
  if (await input.isDisabled()) {
    await expect(input).toHaveValue(String(valor));
    return;
  }
  await input.fill(String(valor));
}

async function detenerPrimeraTareaEnCurso(page) {
  // Solo se usa para REDUCIR de más de 1 activa a menos, así que requiereSeleccionDescanso es
  // false: no hace falta elegir tarea de descanso.
  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjetasEnColumna(page, 'EN_CURSO').first(),
    columnaKanban(page, 'FINALIZADA'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );
  await fijarPorcentajeAvance(page, 100);
  await modalDetener.locator('#CONTROL_FORM_17042411').click();
  await expect(modalDetener).toBeHidden();
}

async function asegurarCantidadDeActivas(page, cantidad) {
  // Se remide la cantidad real en EN_CURSO después de cada acción (en vez de confiar en un
  // contador local) por si el límite de tareas simultáneas del entorno ("reemplazo") hace que
  // agregar una tarea reemplace a la activa existente en lugar de sumar una nueva.
  const LIMITE_INTENTOS = 6;
  let actuales = await tarjetasEnColumna(page, 'EN_CURSO').count();
  let intentos = 0;
  while (actuales > cantidad && intentos < LIMITE_INTENTOS) {
    await detenerPrimeraTareaEnCurso(page);
    actuales = await tarjetasEnColumna(page, 'EN_CURSO').count();
    intentos++;
  }
  intentos = 0;
  while (actuales < cantidad && intentos < LIMITE_INTENTOS) {
    await iniciarUnaTareaDesdePorIniciar(page);
    actuales = await tarjetasEnColumna(page, 'EN_CURSO').count();
    intentos++;
  }
  if (actuales !== cantidad) {
    throw new Error(`No se pudo dejar EN_CURSO con ${cantidad} tarea(s) activa(s); quedó en ${actuales}.`);
  }
}

// Captura, sin alterar la respuesta real, cada llamada a un método de webservice puntual,
// devolviendo sus parámetros ya parseados (mismo patrón que espiarLlamadaWebservice, pero
// exponiendo el body para poder revisar qué parámetros concretos viajaron en el POST).
function capturarLlamadaWebservice(page, nombreMetodo) {
  const llamadas = [];
  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';
    if (request.method() === 'POST' && postData.includes(`_nombreMetodo_=${nombreMetodo}`)) {
      llamadas.push(new URLSearchParams(postData));
    }
    // fallback, no continue: ver espiarLlamadaWebservice (apc-tarea-7303).
    await route.fallback();
  });
  return llamadas;
}

// Login manual (en vez de abrirFormulario) para poder instalar el reloj falso de Playwright
// ANTES de navegar al formulario: `iniciarPollingRecargaTareas()` arranca su `setInterval` en el
// propio onLoad, así que el clock tiene que estar instalado antes de que ese script corra -
// instalarlo después de cargada la vista no tiene efecto sobre un setInterval que ya quedó
// registrado contra el reloj real (ver docs de page.clock de Playwright).
async function abrirMisTareasConClockFalso(page) {
  const config = loadConfig(INSTANCIA);
  const { usuario, clave } = config.credenciales.default;

  await page.goto(`${config.baseUrl}/account/login`, { waitUntil: 'networkidle' });
  await page.getByPlaceholder('Usuario').fill(usuario);
  await page.locator('#tbPassword').fill(clave);
  await page.getByRole('button', { name: 'Ingresar' }).click();
  await page.waitForURL((url) => !url.pathname.startsWith('/account/login'), { timeout: 15000 });

  await page.clock.install();

  const nombreSinPrefijo = FORMULARIO.replace(/^\d+-/, '');
  await page.goto(`${config.baseUrl}/abm/${nombreSinPrefijo}`, { waitUntil: 'networkidle' });
}

test('click en el botón Refrescar dispara GET_ASIGNACION_DESARROLLADORES y repinta el tablero', async ({ page }) => {
  await abrirMisTareas(page);
  const contarLlamadas = espiarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');

  const tarjetasAntes = await page.locator('.kanban-card').count();
  expect(tarjetasAntes).toBeGreaterThan(0);

  await page.locator('#BTN_REFRESCAR_TAREAS').click();

  await expect.poll(() => contarLlamadas(), {
    message: 'esperando la llamada a GET_ASIGNACION_DESARROLLADORES disparada por el botón Refrescar',
  }).toBeGreaterThan(0);

  // Mismos datos, repintado desde cero (recargarTareas() vacía .kanban-list antes de reconstruir):
  // la cantidad de tarjetas visibles tiene que seguir siendo la misma.
  await expect(page.locator('.kanban-card')).toHaveCount(tarjetasAntes);
});

test('el polling automático dispara GET_ASIGNACION_DESARROLLADORES a los 5 minutos sin interacción', async ({ page }) => {
  await abrirMisTareasConClockFalso(page);
  const contarLlamadas = espiarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');

  await page.clock.fastForward(300000);

  await expect.poll(() => contarLlamadas(), {
    message: 'esperando el ciclo de polling automático a los 300000ms',
  }).toBeGreaterThan(0);
});

test('el polling automático se omite mientras el modal de alta/edición de tarea está abierto', async ({ page }) => {
  await abrirMisTareasConClockFalso(page);

  // Abre el mismo modal que la vista usa como señal de "hay una edición en curso"
  // (#modal-agregar-tarea, ver design.md - Decisions), vía el botón "Agregar Tarea" del header -
  // no depende de que exista ninguna tarea previa.
  await page.locator('#BTN_AGREGAR_TAREA').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();

  const contarLlamadas = espiarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');

  await page.clock.fastForward(300000);

  // page.clock solo controla los timers de la página, no la latencia real de red: le damos un
  // margen para que una eventual llamada indebida termine de viajar antes de comprobar que no
  // llegó ninguna.
  await page.waitForTimeout(1000);
  expect(contarLlamadas()).toBe(0);
});

// Change: ba-forzar-seleccion-descanso-mis-tareas. Cubre el selector "Motivo de pausa"
// (CONTROL_FORM_17042416 / grillaselectasig) obligatorio al arrastrar fuera de EN_CURSO la única
// tarea activa, y el envío de COD_ASIGNACION_JK3_PAUSA a SET_DESCANSO_HORARIOS_DESA.

test('arrastrar la única tarea en curso muestra el selector "Motivo de pausa"', async ({ page }) => {
  await abrirMisTareas(page);
  await asegurarCantidadDeActivas(page, 1);

  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjetasEnColumna(page, 'EN_CURSO').first(),
    columnaKanban(page, 'FINALIZA DESARROLLO'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );
  await expect(page.locator('#CONTROL_FORM_17042416')).toBeVisible();

  // No confirmamos "Detener": solo nos interesa la visibilidad del selector en este caso.
  await modalDetener.locator('.close').click();
});

test('confirmar "Detener" sin elegir tarea de descanso avisa y no llama a SET_DESCANSO_HORARIOS_DESA', async ({ page }) => {
  await abrirMisTareas(page);
  await asegurarCantidadDeActivas(page, 1);
  const llamadas = capturarLlamadaWebservice(page, 'SET_DESCANSO_HORARIOS_DESA');

  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjetasEnColumna(page, 'EN_CURSO').first(),
    columnaKanban(page, 'FINALIZA DESARROLLO'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );
  await fijarPorcentajeAvance(page, 100);

  await modalDetener.locator('#CONTROL_FORM_17042411').click();

  await expect(page.getByText('Debes seleccionar un motivo de descanso')).toBeVisible();
  await expect(modalDetener).toBeVisible(); // sigue abierto: no se confirmó
  expect(llamadas.length).toBe(0);

  await modalDetener.locator('.close').click();
});

test('completar el flujo con una tarea de descanso elegida envía COD_ASIGNACION_JK3_PAUSA', async ({ page }) => {
  await abrirMisTareas(page);
  await asegurarCantidadDeActivas(page, 1);
  const llamadas = capturarLlamadaWebservice(page, 'SET_DESCANSO_HORARIOS_DESA');

  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjetasEnColumna(page, 'EN_CURSO').first(),
    columnaKanban(page, 'FINALIZA DESARROLLO'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );
  await fijarPorcentajeAvance(page, 100);

  const filaDescanso = page.locator('#grillaselectasig tbody tr').first();
  await expect(filaDescanso).toBeVisible();
  // El evento SeleccionFila lo dispara la celda SEL (primera columna, checkbox), no la fila
  // entera - clickear la fila en cualquier otro punto no selecciona nada.
  await filaDescanso.locator('td').first().click();

  await modalDetener.locator('#CONTROL_FORM_17042411').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a SET_DESCANSO_HORARIOS_DESA',
  }).toBeGreaterThan(0);
  expect(llamadas[0].get('COD_ASIGNACION_JK3_PAUSA')).toBeTruthy();

  // Nota: no se afirma acá que EN_CURSO quede en exactamente 1 tarjeta - esa cuenta depende del
  // estado real y compartido del tablero (otras tareas que puedan haber quedado activas de antes
  // en esta misma instancia), no de este flujo puntual. Lo que este test cubre (que el POST
  // incluya COD_ASIGNACION_JK3_PAUSA con el valor elegido) ya quedó verificado arriba.
});

test('con dos o más tareas activas, el selector "Motivo de pausa" no aparece (regresión)', async ({ page }) => {
  await abrirMisTareas(page);
  await asegurarCantidadDeActivas(page, 2);
  const llamadas = capturarLlamadaWebservice(page, 'SET_DESCANSO_HORARIOS_DESA');

  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjetasEnColumna(page, 'EN_CURSO').first(),
    columnaKanban(page, 'FINALIZA DESARROLLO'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );
  await expect(page.locator('#CONTROL_FORM_17042416')).toBeHidden();

  await fijarPorcentajeAvance(page, 100);
  await modalDetener.locator('#CONTROL_FORM_17042411').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a SET_DESCANSO_HORARIOS_DESA',
  }).toBeGreaterThan(0);
  expect(llamadas[0].has('COD_ASIGNACION_JK3_PAUSA')).toBe(false);
});

// Change: apc-tarea-7303-horarios-sin-tarea-al-detener (spec: misTareas/horarios-siempre-con-tarea).
// SET_DESCANSO_HORARIOS_DESA ahora rechaza (RESULTADO = 0 + MENSAJE, sin grabar) si no quedaría
// ninguna tarea ni descanso en curso y no vino motivo de pausa. El rechazo real depende del estado
// del tablero compartido (típicamente desactualizado), así que se simula la respuesta del SP: así
// tampoco se cierra ningún horario real al confirmar "Detener".
function simularSetDescansoHorarios(page, fila) {
  const llamadas = [];
  page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';
    if (postData.includes('_nombreMetodo_=SET_DESCANSO_HORARIOS_DESA')) {
      llamadas.push(new URLSearchParams(postData));
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [fila] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    // fallback (no continue): el resto sigue a los handlers registrados antes (espía de recargas).
    await route.fallback();
  });
  return llamadas;
}

async function detenerPrimeraEnCursoConRespuestaSimulada(page, fila) {
  await abrirMisTareas(page);
  // Con 2 activas no aparece el selector "Motivo de pausa" (caso del registro sin tarea, #7303).
  await asegurarCantidadDeActivas(page, 2);
  // Orden importante: Playwright corre primero la última ruta registrada, y el espía ('**/*') hace
  // route.continue() (va directo a la red, sin pasar por otros handlers). El mock va último para
  // atender SET_DESCANSO_HORARIOS_DESA antes que el espía.
  const contarRecargas = espiarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
  const llamadas = simularSetDescansoHorarios(page, fila);

  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjetasEnColumna(page, 'EN_CURSO').first(),
    columnaKanban(page, 'FINALIZA DESARROLLO'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );
  await fijarPorcentajeAvance(page, 100);
  await modalDetener.locator('#CONTROL_FORM_17042411').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a SET_DESCANSO_HORARIOS_DESA',
  }).toBeGreaterThan(0);
  return { modalDetener, contarRecargas };
}

test('si SET_DESCANSO_HORARIOS_DESA rechaza la detención, se muestra su MENSAJE y se recarga el tablero', async ({ page }) => {
  const MENSAJE = 'Prueba #7303: no quedaría ninguna tarea ni descanso en curso.';
  const { modalDetener, contarRecargas } = await detenerPrimeraEnCursoConRespuestaSimulada(page, { RESULTADO: 0, MENSAJE });

  await expect(page.getByText(MENSAJE)).toBeVisible();
  await expect(modalDetener).toBeHidden();
  await expect.poll(() => contarRecargas(), {
    message: 'esperando recargarTareas() (GET_ASIGNACION_DESARROLLADORES) después del rechazo',
  }).toBeGreaterThan(0);
});

test('si SET_DESCANSO_HORARIOS_DESA responde RESULTADO = 1, el modal se cierra sin aviso', async ({ page }) => {
  const { modalDetener, contarRecargas } = await detenerPrimeraEnCursoConRespuestaSimulada(page, { RESULTADO: 1, MENSAJE: '' });

  await expect(modalDetener).toBeHidden();
  await expect.poll(() => contarRecargas(), {
    message: 'esperando recargarTareas() (GET_ASIGNACION_DESARROLLADORES) después de detener',
  }).toBeGreaterThan(0);
  await expect(page.getByText('No se pudo detener la tarea')).toHaveCount(0);
});

// Change: ba-kanban-drag-finalizar-forzar-100 (spec: misTareas/finalizar-drag-columna-terminal).
// Cubre que arrastrar una tarea con avance <100% hacia una columna terminal (Finalizada/Finaliza
// desarrollo) abra modal-detener en modo "Finalizar" (botón, porcentaje forzado a 100 y bloqueado,
// nota), sin distinguir columna de origen, y que una tarea ya al 100% no fuerce ese modo.

const COLUMNAS_TERMINALES = ['FINALIZADA', 'FINALIZA DESARROLLO'];
const COLUMNAS_ORIGEN_NO_EN_CURSO = ['POR INICIAR', 'INICIADA', 'REABIERTO'];

// El tablero es real y compartido - busca, en la columna dada, la primera tarjeta cuyo AVANCE
// (window.tareasMap) cumpla el predicado, devolviendo también su AVANCE ya leído (evita una
// segunda consulta al confirmar el modo esperado del modal).
async function tarjetaConAvance(page, status, predicado) {
  const ids = await tarjetasEnColumna(page, status).evaluateAll((cards) => cards.map((c) => c.dataset.id));
  for (const id of ids) {
    const avance = await page.evaluate((cod) => {
      const t = window.tareasMap && window.tareasMap[String(cod)];
      return t ? Number(t.AVANCE || 0) : null;
    }, id);
    if (avance !== null && predicado(avance)) {
      // codReal: el COD_ASIGNACION_JK3 real (id es la clave compuesta, ver codRealDeClave arriba) --
      // lo necesitan los asserts que comparan contra texto de UI o parámetros de webservice.
      const codReal = await codRealDeClave(page, id);
      return { locator: columnaKanban(page, status).locator(`.kanban-card[data-id="${id}"]`), id, codReal, avance };
    }
  }
  return null;
}

test('arrastrar desde EN_CURSO una tarea con avance <100% a columna terminal abre modal-detener en modo "Finalizar"', async ({ page }) => {
  await abrirMisTareas(page);

  const tarjeta = await tarjetaConAvance(page, 'EN_CURSO', (a) => a < 100);
  test.skip(!tarjeta, 'No hay ninguna tarea en EN_CURSO con avance <100% en el tablero real ahora mismo.');

  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjeta.locator,
    columnaKanban(page, 'FINALIZADA'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );

  await expect(modalDetener.locator('.modal-title')).toHaveText(new RegExp('^Finalizar tarea y mover a FINALIZADA'));
  await expect(modalDetener.locator('#CONTROL_FORM_17042411')).toHaveText('Finalizar');
  const inputPorcentaje = page.locator('#txtPorcentajeAvance');
  await expect(inputPorcentaje).toHaveValue('100');
  await expect(inputPorcentaje).toBeDisabled();
  // comentado 2026-09-25 IA (tarea JKmate #6163) - tarjeta.id es la clave compuesta; txtNotaDet usa
  // el COD_ASIGNACION_JK3 real (misTareas/tarjetas-descanso-compartido).
  // await expect(page.locator('#txtNotaDet')).toHaveValue(new RegExp(`^Finalizar tarea: ${tarjeta.id}$`));
  await expect(page.locator('#txtNotaDet')).toHaveValue(new RegExp(`^Finalizar tarea: ${tarjeta.codReal}$`));

  await modalDetener.locator('.close').click();
});

test('arrastrar desde una columna distinta de EN_CURSO una tarea con avance <100% a columna terminal abre modal-detener en modo "Finalizar" y persiste al confirmar', async ({ page }) => {
  await abrirMisTareas(page);

  let tarjeta = null;
  for (const status of COLUMNAS_ORIGEN_NO_EN_CURSO) {
    tarjeta = await tarjetaConAvance(page, status, (a) => a < 100);
    if (tarjeta) break;
  }
  test.skip(!tarjeta, 'No hay ninguna tarea fuera de EN_CURSO con avance <100% en el tablero real ahora mismo.');

  // La tarea no tiene horario activo (nunca estuvo en EN_CURSO): la confirmación la inicia primero
  // (SET_TAREA_HORARIOS_DESA) y recién con ese horario recién creado la cierra
  // (SET_DESCANSO_HORARIOS_DESA) - sin este paso previo, el porcentaje/nota nunca quedaban
  // guardados (SET_ORDEN_KANBAN_ASIGNACION, usado antes acá, solo cambia la columna).
  const llamadasIniciar = capturarLlamadaWebservice(page, 'SET_TAREA_HORARIOS_DESA');
  const llamadasDescanso = capturarLlamadaWebservice(page, 'SET_DESCANSO_HORARIOS_DESA');
  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjeta.locator,
    columnaKanban(page, 'FINALIZA DESARROLLO'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );

  await expect(modalDetener.locator('.modal-title')).toHaveText(new RegExp('^Finalizar tarea y mover a FINALIZA DESARROLLO'));
  await expect(modalDetener.locator('#CONTROL_FORM_17042411')).toHaveText('Finalizar');
  const inputPorcentaje = page.locator('#txtPorcentajeAvance');
  await expect(inputPorcentaje).toHaveValue('100');
  await expect(inputPorcentaje).toBeDisabled();
  // comentado 2026-09-25 IA (tarea JKmate #6163) - mismo fix que arriba: tarjeta.codReal, no
  // tarjeta.id (misTareas/tarjetas-descanso-compartido).
  // await expect(page.locator('#txtNotaDet')).toHaveValue(new RegExp(`^Finalizar tarea: ${tarjeta.id}$`));
  await expect(page.locator('#txtNotaDet')).toHaveValue(new RegExp(`^Finalizar tarea: ${tarjeta.codReal}$`));
  // El "Motivo de pausa" (forzar-descanso-al-finalizar-unica-tarea) solo aplica al sacar de
  // EN_CURSO - acá el origen nunca es EN_CURSO, así que el panel no debe aparecer.
  await expect(page.locator('#CONTROL_FORM_17042416')).toBeHidden();

  await modalDetener.locator('#CONTROL_FORM_17042411').click();

  await expect.poll(() => llamadasDescanso.length, {
    message: 'esperando la llamada a SET_DESCANSO_HORARIOS_DESA',
  }).toBeGreaterThan(0);
  expect(llamadasIniciar.length).toBeGreaterThan(0);
  // comentado 2026-09-25 IA (tarea JKmate #6163) - SET_TAREA_HORARIOS_DESA recibe el
  // COD_ASIGNACION_JK3 real, no la clave compuesta (misTareas/tarjetas-descanso-compartido).
  // expect(llamadasIniciar[0].get('COD_ASIGNACION_JK3')).toBe(tarjeta.id);
  expect(llamadasIniciar[0].get('COD_ASIGNACION_JK3')).toBe(tarjeta.codReal);
  expect(llamadasDescanso[0].get('PORCENTAJE_FIN')).toBe('100');
  expect(llamadasDescanso[0].get('ESTADO_ASIGNACION')).toBe('FINALIZA DESARROLLO');
  await expect(modalDetener).toBeHidden();
});

// Coexistencia con misTareas/forzar-descanso-al-finalizar-unica-tarea (design.md - Decisions):
// ambos modos son ortogonales (controles distintos del mismo modal) y deben convivir sin pisarse
// cuando se arrastra la única tarea activa, con avance <100%, hacia una columna terminal.
test('arrastrar la única tarea activa con avance <100% a columna terminal muestra el selector "Motivo de pausa" junto con el modo "Finalizar"', async ({ page }) => {
  await abrirMisTareas(page);
  await asegurarCantidadDeActivas(page, 1);

  const tarjeta = await tarjetaConAvance(page, 'EN_CURSO', (a) => a < 100);
  test.skip(!tarjeta, 'La única tarea activa ya tiene avance 100% en el tablero real ahora mismo.');

  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjeta.locator,
    columnaKanban(page, 'FINALIZADA'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );

  await expect(page.locator('#CONTROL_FORM_17042416')).toBeVisible();
  await expect(modalDetener.locator('#CONTROL_FORM_17042411')).toHaveText('Finalizar');
  const inputPorcentaje = page.locator('#txtPorcentajeAvance');
  await expect(inputPorcentaje).toHaveValue('100');
  await expect(inputPorcentaje).toBeDisabled();

  // No confirmamos: solo interesa que ambos modos convivan sin pisarse.
  await modalDetener.locator('.close').click();
});

test('arrastrar una tarea ya con avance 100% a columna terminal no fuerza el modo "Finalizar"', async ({ page }) => {
  await abrirMisTareas(page);

  let tarjeta = null;
  for (const status of COLUMNAS_ORIGEN_NO_EN_CURSO) {
    tarjeta = await tarjetaConAvance(page, status, (a) => a >= 100);
    if (tarjeta) break;
  }
  test.skip(!tarjeta, 'No hay ninguna tarea fuera de EN_CURSO con avance 100% en el tablero real ahora mismo.');

  const llamadas = capturarLlamadaWebservice(page, 'SET_ORDEN_KANBAN_ASIGNACION');
  const modalDetener = page.locator('#modal-detener');

  await arrastrarTarjeta(page, tarjeta.locator, columnaKanban(page, 'FINALIZADA'));

  // Sin avance <100% de por medio, el comportamiento actual (CASO 3: persiste directo, sin modal)
  // sigue igual (Requirement "Sin cambio de comportamiento con avance ya completo").
  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a SET_ORDEN_KANBAN_ASIGNACION',
  }).toBeGreaterThan(0);
  await expect(modalDetener).toBeHidden();
});

// Change: ba-mistareas-filtros-todos-usuarios. BTN_FILTROS pasa a mostrarse siempre para
// cualquier usuario; el único control exclusivo de administradores dentro del panel es el
// selector "Desarrollador" (CONTROL_FORM_17042370) -- el resto de los filtros (Prioridad, Tipo,
// Empresa, Código de tarea, fechas) ya puede usarlos un no-admin con normalidad (ver design.md -
// Decisión 3). Reemplaza el test previo "usuario no admin no ve el botón de Filtros"
// (ba-mis-tareas-filtro-desarrollador-admin), que cubría el comportamiento anterior.

test('usuario no admin ve el botón de Filtros pero no el selector de Desarrollador, y puede filtrar por Prioridad', async ({ page }) => {
  await abrirMisTareasComoNoAdmin(page);
  await expect(page.locator('#BTN_FILTROS')).toBeVisible();

  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  await expect(page.locator('#CONTROL_FORM_17042370')).toBeHidden();

  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
  const PRIORIDAD_ALTA = 3;

  await page.evaluate((cod) => {
    JKSelectInstances['CONTROL_FORM_17042368'].selectItem(cod, 'Alta');
  }, PRIORIDAD_ALTA);

  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a GET_ASIGNACION_DESARROLLADORES disparada por el botón Buscar',
  }).toBeGreaterThan(0);
  expect(Number(llamadas[llamadas.length - 1].get('IN_PRIORIDAD'))).toBe(PRIORIDAD_ALTA);
});

test('usuario admin ve el botón de Filtros y al hacer click expande el panel', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await expect(page.locator('#BTN_FILTROS')).toBeVisible();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeHidden();

  await page.locator('#BTN_FILTROS').click();

  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  // Change: ba-sombra-panel-filtros-mistareas. El panel flotante (.filtros-popover) debe mostrar
  // una sombra de elevación que lo distinga del tablero kanban de fondo.
  const panelFlotante = page.locator('#COLLAPSE_FILTROS-COLLAPSE');
  const boxShadow = await panelFlotante.evaluate((el) => getComputedStyle(el).boxShadow);
  expect(boxShadow).not.toBe('none');
});

// Change: ba-mistareas-filtros-todos-usuarios. El selector "Desarrollador" sigue visible y
// funcional para admin sin regresión tras mover el gate de ES_ADMIN del botón al control puntual
// (ver design.md - Decisión 3).
test('admin busca tareas de un desarrollador distinto: el selector sigue visible y el filtro viaja en la llamada', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  // CONTROL_FORM_17042370 es el <input type="hidden"> que guarda el valor real; el control
  // visible es su par _JKSEARCH (mismo patrón que el resto de los selects del panel).
  await expect(page.locator('#CONTROL_FORM_17042370_JKSEARCH')).toBeVisible();

  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
  const CODIGO_DESARROLLADOR_DISTINTO = 999999;

  await page.evaluate((cod) => {
    JKSelectInstances['CONTROL_FORM_17042370'].selectItem(cod, 'Desarrollador de prueba');
  }, CODIGO_DESARROLLADOR_DISTINTO);

  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a GET_ASIGNACION_DESARROLLADORES disparada por el botón Buscar',
  }).toBeGreaterThan(0);
  expect(Number(llamadas[llamadas.length - 1].get('IN_COD_DESARROLLADOR'))).toBe(CODIGO_DESARROLLADOR_DISTINTO);
});

test('admin busca sin tocar ningún filtro: no arroja error y mantiene el desarrollador por defecto', async ({ page }) => {
  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');

  await abrirMisTareasComoAdmin(page); // dispara la primera llamada automática (onLoad)
  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada automática a GET_ASIGNACION_DESARROLLADORES del onLoad',
  }).toBeGreaterThan(0);
  const codDesarrolladorInicial = llamadas[0].get('IN_COD_DESARROLLADOR');

  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a GET_ASIGNACION_DESARROLLADORES disparada por el botón Buscar',
  }).toBeGreaterThan(1);
  expect(llamadas[llamadas.length - 1].get('IN_COD_DESARROLLADOR')).toBe(codDesarrolladorInicial);
});

test('los selects del panel (DATASET nativo y webservice) tienen opciones cargadas al abrir el panel', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  // Uno con DATASET nativo (Tipo) y uno poblado vía webservice (Empresa) - alcanza para cubrir
  // ambos mecanismos sin repetir el mismo chequeo para los seis selects del panel.
  for (const id of ['CONTROL_FORM_17042372', 'CONTROL_FORM_17042373']) {
    await expect.poll(
      () => page.locator(`#${id} option`).count(),
      { message: `esperando opciones cargadas en #${id}` }
    ).toBeGreaterThan(1); // más de 1: la opción vacía + al menos una real
  }
});

test('al abrir el panel, "Desarrollador" aparece preseleccionado en el usuario logueado (valor y texto visible)', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  await expect(page.locator('#CONTROL_FORM_17042370')).not.toHaveValue('');
  await expect(page.locator('#CONTROL_FORM_17042370_JKSEARCH')).not.toHaveValue('');
});

test('admin deselecciona el filtro de desarrollador y busca: el filtro viaja vacío (todos los desarrolladores)', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');

  await page.locator('#CONTROL_FORM_17042370').evaluate((el) => { el.value = ''; });
  await page.locator('#CONTROL_FORM_17042370_JKSEARCH').fill('');

  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a GET_ASIGNACION_DESARROLLADORES disparada por el botón Buscar',
  }).toBeGreaterThan(0);
  expect(llamadas[llamadas.length - 1].has('IN_COD_DESARROLLADOR')).toBe(false);
});

test('admin busca por un código de tarea existente: el tablero muestra solo esa tarea', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  const primeraTarjeta = page.locator('.kanban-card').first();
  await expect(primeraTarjeta).toBeVisible();
  // comentado 2026-09-25 IA (tarea JKmate #6163) - data-id es la clave compuesta; el filtro de
  // código de tarea espera el COD_ASIGNACION_JK3 real (misTareas/tarjetas-descanso-compartido).
  // const codigoTarea = await primeraTarjeta.getAttribute('data-id');
  const claveTarjeta = await primeraTarjeta.getAttribute('data-id');
  const codigoTarea = await codRealDeClave(page, claveTarjeta);

  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
  await page.locator('#INPUT_COD_TAREA_FILTRO').fill(codigoTarea);
  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a GET_ASIGNACION_DESARROLLADORES disparada por el botón Buscar',
  }).toBeGreaterThan(0);
  expect(llamadas[llamadas.length - 1].get('IN_COD_ASIGNACION_JK3')).toBe(codigoTarea);
  await expect(page.locator('.kanban-card')).toHaveCount(1);
});

test('el botón Limpiar resetea el filtro de desarrollador y busca automáticamente', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
  await page.locator('#BTN_LIMPIAR_FILTROS').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a GET_ASIGNACION_DESARROLLADORES disparada por el botón Limpiar',
  }).toBeGreaterThan(0);
  expect(llamadas[llamadas.length - 1].has('IN_COD_DESARROLLADOR')).toBe(false);
  await expect(page.locator('#CONTROL_FORM_17042370')).toHaveValue('');
});

// Change: ba-mistareas-filtro-proceso-sistema-limpiar (misTareas/filtros-panel-flotante).
test('el combo "Proceso Sistema" aparece en el panel de filtros y al buscar filtra el tablero por ese proceso', async ({ page }) => {
  await abrirMisTareas(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  const selectProceso = page.locator('#CONTROL_FORM_170772711');
  await expect(page.locator('#CONTROL_FORM_170772711_JKSEARCH')).toBeVisible();
  await expect.poll(() => selectProceso.locator('option').count(), {
    message: 'esperando opciones cargadas en el combo Proceso Sistema',
  }).toBeGreaterThan(1); // más de 1: la opción vacía + al menos una real

  const valorProceso = await selectProceso.locator('option').nth(1).getAttribute('value');
  expect(valorProceso).toBeTruthy();

  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
  await selectProceso.evaluate((el, v) => { el.value = v; }, valorProceso);
  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a GET_ASIGNACION_DESARROLLADORES disparada por el botón Buscar',
  }).toBeGreaterThan(0);
  expect(llamadas[llamadas.length - 1].get('IN_COD_PROCESO_SISTEMA')).toBe(valorProceso);
});

test('recargar con filtros en la URL como admin restaura la selección visible y el filtro aplicado', async ({ page }) => {
  const CODIGO_DESARROLLADOR_DISTINTO = '999999';
  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');

  await abrirMisTareasConQuery(
    page,
    `desarrollador=${CODIGO_DESARROLLADOR_DISTINTO}&desarrolladorNombre=${encodeURIComponent('Desarrollador de prueba')}`
  );

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada automática a GET_ASIGNACION_DESARROLLADORES del onLoad con filtros de URL',
  }).toBeGreaterThan(0);
  expect(llamadas[0].get('IN_COD_DESARROLLADOR')).toBe(CODIGO_DESARROLLADOR_DISTINTO);

  await expect(page.locator('#BTN_FILTROS')).toBeVisible();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible(); // se auto-expande cuando hay filtros en la URL
  await expect(page.locator('#CONTROL_FORM_17042370')).toHaveValue(CODIGO_DESARROLLADOR_DISTINTO);
  await expect(page.locator('#CONTROL_FORM_17042370_JKSEARCH')).toHaveValue('Desarrollador de prueba');
});

// Change: ba-mistareas-filtros-todos-usuarios. Reemplaza el test previo "un link con filtros en
// la URL para un usuario no admin no aplica ningún filtro y limpia la URL"
// (ba-mis-tareas-filtro-desarrollador-admin): ahora solo el filtro de desarrollador se ignora/
// limpia para no-admin, el resto de los filtros de la URL se restauran igual que para un admin
// (ver design.md - Decisión 2 y 4).

test('un link con un filtro no exclusivo en la URL para un usuario no admin expande el panel con ese filtro aplicado', async ({ page }) => {
  const PRIORIDAD_ALTA = '3';
  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');

  await abrirMisTareasComoNoAdminConQuery(page, `prioridad=${PRIORIDAD_ALTA}`);

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada automática a GET_ASIGNACION_DESARROLLADORES del onLoad con filtro de URL',
  }).toBeGreaterThan(0);
  expect(llamadas[0].get('IN_PRIORIDAD')).toBe(PRIORIDAD_ALTA);

  await expect(page.locator('#BTN_FILTROS')).toBeVisible();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible(); // se auto-expande cuando hay filtros en la URL
  await expect(page.locator('#CONTROL_FORM_17042368')).toHaveValue(PRIORIDAD_ALTA);
});

test('un link con el filtro de desarrollador en la URL para un usuario no admin lo ignora, limpia la URL y el tablero sigue mostrando solo las tareas propias', async ({ page }) => {
  const CODIGO_DESARROLLADOR_AJENO = '999999';
  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');

  await abrirMisTareasComoNoAdminConQuery(page, `desarrollador=${CODIGO_DESARROLLADOR_AJENO}&desarrolladorNombre=Prueba`);

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada automática a GET_ASIGNACION_DESARROLLADORES del onLoad',
  }).toBeGreaterThan(0);
  // El filtro queda forzado al propio desarrollador logueado, nunca al de la URL (ver
  // FORM_SCRIPTS.js: codDesarrolladorFiltro = esAdminMisTareas ? ... : codDesarrollador).
  expect(llamadas[0].get('IN_COD_DESARROLLADOR')).not.toBe(CODIGO_DESARROLLADOR_AJENO);

  await expect(page.locator('#BTN_FILTROS')).toBeVisible();
  await expect(page).not.toHaveURL(/desarrollador=/);
});

// Change: ba-sync-badges-mistareas (spec: misTareas/filtro-desarrollador-admin). Cubre que los
// badges "Mis tareas" (CONTROL_FORM_17042398) / "Todo el equipo" (CONTROL_FORM_17042400) reflejen
// visualmente (clase badge-activo) el filtro de desarrollador efectivamente aplicado, ya sea por
// click directo, por el botón "Buscar" del panel, o al restaurarse desde la URL al cargar.

test('click en "Mis tareas" activa ese badge y desactiva "Todo el equipo"', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const badgeMisTareas = page.locator('#CONTROL_FORM_17042398');
  const badgeTodoElEquipo = page.locator('#CONTROL_FORM_17042400');

  // Arranca desde el otro estado para que el assert no sea trivialmente cierto por el default.
  await badgeTodoElEquipo.click();
  await expect(badgeTodoElEquipo).toHaveClass(/badge-activo/);

  await badgeMisTareas.click();

  await expect(badgeMisTareas).toHaveClass(/badge-activo/);
  await expect(badgeTodoElEquipo).not.toHaveClass(/badge-activo/);
});

test('click en "Todo el equipo" activa ese badge y desactiva "Mis tareas"', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const badgeMisTareas = page.locator('#CONTROL_FORM_17042398');
  const badgeTodoElEquipo = page.locator('#CONTROL_FORM_17042400');

  // Por defecto al cargar, "Mis tareas" ya queda activo (propio desarrollador preseleccionado).
  await expect(badgeMisTareas).toHaveClass(/badge-activo/);

  await badgeTodoElEquipo.click();

  await expect(badgeTodoElEquipo).toHaveClass(/badge-activo/);
  await expect(badgeMisTareas).not.toHaveClass(/badge-activo/);
});

test('aplicar filtro con "Buscar" con el propio desarrollador seleccionado activa "Mis tareas"', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const badgeMisTareas = page.locator('#CONTROL_FORM_17042398');
  const badgeTodoElEquipo = page.locator('#CONTROL_FORM_17042400');

  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  // Arranca desde "Todo el equipo" activo para que el resultado de Buscar no sea trivial.
  await badgeTodoElEquipo.click();
  await expect(badgeTodoElEquipo).toHaveClass(/badge-activo/);

  // El panel ya trae preseleccionado el propio desarrollador (ver test de arriba) - Buscar sin
  // tocar el select alcanza para este caso.
  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect(badgeMisTareas).toHaveClass(/badge-activo/);
  await expect(badgeTodoElEquipo).not.toHaveClass(/badge-activo/);
});

test('aplicar filtro con "Buscar" sin desarrollador seleccionado activa "Todo el equipo"', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const badgeMisTareas = page.locator('#CONTROL_FORM_17042398');
  const badgeTodoElEquipo = page.locator('#CONTROL_FORM_17042400');

  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  await page.locator('#CONTROL_FORM_17042370').evaluate((el) => { el.value = ''; });
  await page.locator('#CONTROL_FORM_17042370_JKSEARCH').fill('');
  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect(badgeTodoElEquipo).toHaveClass(/badge-activo/);
  await expect(badgeMisTareas).not.toHaveClass(/badge-activo/);
});

test('aplicar filtro con "Buscar" con un desarrollador distinto no deja ningún badge activo', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const badgeMisTareas = page.locator('#CONTROL_FORM_17042398');
  const badgeTodoElEquipo = page.locator('#CONTROL_FORM_17042400');
  const CODIGO_DESARROLLADOR_DISTINTO = 999999;

  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  await page.evaluate((cod) => {
    JKSelectInstances['CONTROL_FORM_17042370'].selectItem(cod, 'Desarrollador de prueba');
  }, CODIGO_DESARROLLADOR_DISTINTO);
  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect(badgeMisTareas).not.toHaveClass(/badge-activo/);
  await expect(badgeTodoElEquipo).not.toHaveClass(/badge-activo/);
});

test('recargar con un filtro de desarrollador distinto persistido en la URL no deja ningún badge activo', async ({ page }) => {
  const badgeMisTareas = page.locator('#CONTROL_FORM_17042398');
  const badgeTodoElEquipo = page.locator('#CONTROL_FORM_17042400');
  const CODIGO_DESARROLLADOR_DISTINTO = '999999';

  await abrirMisTareasConQuery(
    page,
    `desarrollador=${CODIGO_DESARROLLADOR_DISTINTO}&desarrolladorNombre=${encodeURIComponent('Desarrollador de prueba')}`
  );

  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  await expect(badgeMisTareas).not.toHaveClass(/badge-activo/);
  await expect(badgeTodoElEquipo).not.toHaveClass(/badge-activo/);
});

// Change: ba-bloquear-mover-descanso-mis-tareas. Cubre el bloqueo con aviso al arrastrar fuera de
// EN_CURSO una tarea de descanso activa (spec: misTareas/bloqueo-mover-descanso-activo) y la
// regresión de que sacar una tarea de TRABAJO de EN_CURSO sigue sin cambios. El caso de regresión
// se corre ANTES del caso de bloqueo a propósito: convertir la única activa en un descanso (para
// probar el bloqueo) deja el tablero con un descanso activo, y terminarlo requiere iniciar una
// tarea de trabajo real (la regla que este mismo change introduce) - correrlo después evita dejar
// el tablero en un estado que el resto de la suite no sabría destrabar.

async function iniciarDescansoComoUnicaActiva(page) {
  await asegurarCantidadDeActivas(page, 1);

  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjetasEnColumna(page, 'EN_CURSO').first(),
    columnaKanban(page, 'FINALIZA DESARROLLO'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );
  await fijarPorcentajeAvance(page, 100);

  const filaDescanso = page.locator('#grillaselectasig tbody tr').first();
  await expect(filaDescanso).toBeVisible();
  // El evento SeleccionFila lo dispara la celda SEL (primera columna, checkbox), no la fila
  // entera - mismo patrón que el test de SET_DESCANSO_HORARIOS_DESA más arriba.
  await filaDescanso.locator('td').first().click();

  await modalDetener.locator('#CONTROL_FORM_17042411').click();
  await expect(modalDetener).toBeHidden();
}

// window.tareasMap no expone ES_DESCANSO como atributo del DOM de la tarjeta, así que hay que
// resolver el ID de la tarjeta de descanso consultando el mapa en el contexto de la página.
async function tarjetaDescansoEnCurso(page) {
  const ids = await tarjetasEnColumna(page, 'EN_CURSO').evaluateAll((cards) => cards.map((c) => c.dataset.id));
  for (const id of ids) {
    const esDescanso = await page.evaluate((cod) => {
      const t = window.tareasMap && window.tareasMap[String(cod)];
      return !!(t && t.ES_DESCANSO);
    }, id);
    if (esDescanso) {
      return columnaKanban(page, 'EN_CURSO').locator(`.kanban-card[data-id="${id}"]`);
    }
  }
  throw new Error('No se encontró ninguna tarea de descanso activa en EN_CURSO tras iniciarDescansoComoUnicaActiva.');
}

test('sacar la única tarea de TRABAJO de EN_CURSO sigue abriendo modal-detener con el selector obligatorio (regresión)', async ({ page }) => {
  await abrirMisTareas(page);
  await asegurarCantidadDeActivas(page, 1);

  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjetasEnColumna(page, 'EN_CURSO').first(),
    columnaKanban(page, 'FINALIZA DESARROLLO'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );
  await expect(page.locator('#CONTROL_FORM_17042416')).toBeVisible();

  // No confirmamos "Detener": deja la tarea de trabajo tal como estaba, sin convertirla en descanso.
  await modalDetener.locator('.close').click();
});

test('arrastrar la única tarea de descanso activa fuera de EN_CURSO la bloquea con aviso y no abre modal-detener', async ({ page }) => {
  await abrirMisTareas(page);
  await iniciarDescansoComoUnicaActiva(page);

  const tarjetaDescanso = await tarjetaDescansoEnCurso(page);
  const cantidadAntes = await tarjetasEnColumna(page, 'EN_CURSO').count();
  const modalDetener = page.locator('#modal-detener');

  await arrastrarTarjeta(page, tarjetaDescanso, columnaKanban(page, 'FINALIZA DESARROLLO'));

  await expect(page.getByText('Siempre debe haber una tarea activa. Inicia otra tarea antes de salir del descanso.')).toBeVisible();
  await expect(modalDetener).toBeHidden();
  await expect(tarjetasEnColumna(page, 'EN_CURSO')).toHaveCount(cantidadAntes);
});

// Change: ba-kanban-descanso-en-curso (spec: misTareas/estilo-card-descanso-en-curso). Cubre el
// estilo diferenciado de una tarjeta de descanso EN_CURSO (borde gris, sin badge de prioridad,
// timer sin línea divisoria inferior) y la regresión de que una tarea de trabajo EN_CURSO o un
// descanso pendiente/finalizado no cambian su estilo actual.

// Análogo a tarjetaDescansoEnCurso (más arriba) pero para el caso de regresión: la primera tarjeta
// EN_CURSO que NO es descanso.
async function tarjetaTrabajoEnCurso(page) {
  const ids = await tarjetasEnColumna(page, 'EN_CURSO').evaluateAll((cards) => cards.map((c) => c.dataset.id));
  for (const id of ids) {
    const esDescanso = await page.evaluate((cod) => {
      const t = window.tareasMap && window.tareasMap[String(cod)];
      return !!(t && t.ES_DESCANSO);
    }, id);
    if (!esDescanso) {
      return columnaKanban(page, 'EN_CURSO').locator(`.kanban-card[data-id="${id}"]`);
    }
  }
  return null;
}

// Análogo a tarjetaSegunEsDescanso (más abajo) pero acotado a descansos que NO están EN_CURSO
// (pendientes o finalizados), para el escenario de regresión.
async function tarjetaDescansoNoEnCurso(page) {
  const claves = await page.locator('.kanban-card').evaluateAll((cards) => cards.map((c) => c.dataset.id));
  for (const clave of claves) {
    const coincide = await page.evaluate((k) => {
      const t = window.tareasMap && window.tareasMap[k];
      if (!t) return false;
      const esDescanso = t.ES_DESCANSO === 1 || t.ES_DESCANSO === true;
      const estado = (t.ESTADO_ASIGNACION || '').trim().toUpperCase();
      return esDescanso && estado !== 'EN_CURSO';
    }, clave);
    if (coincide) return page.locator(`.kanban-card[data-id="${clave}"]`);
  }
  return null;
}

// Selector del badge de prioridad: es el único elemento de la card con ese estilo en línea
// (ver construirTarea), así que sirve para afirmar su presencia/ausencia sin depender de la
// clase concreta de prioridad (prio.badge varía según PRIORIDAD).
const SELECTOR_BADGE_PRIORIDAD = '[style*="padding: 2px 4px"]';

test('tarjeta de descanso en curso: borde gris, sin badge de prioridad y timer sin línea divisoria inferior', async ({ page }) => {
  await abrirMisTareas(page);
  await iniciarDescansoComoUnicaActiva(page);

  const tarjeta = await tarjetaDescansoEnCurso(page);
  const cardBody = tarjeta.locator('.card-body');

  await expect(cardBody).toHaveCSS('border-left-color', 'rgb(136, 136, 136)');
  await expect(cardBody.locator(SELECTOR_BADGE_PRIORIDAD)).toHaveCount(0);

  const contenedorTimer = cardBody.locator('.border-top');
  await expect(contenedorTimer).toHaveCount(1);
  await expect(contenedorTimer).not.toHaveClass(/border-bottom/);
});

test('tarjeta de tarea normal en curso mantiene el color de prioridad, el badge y ambos bordes del timer (regresión)', async ({ page }) => {
  await abrirMisTareas(page);

  const tarjeta = await tarjetaTrabajoEnCurso(page);
  test.skip(!tarjeta, 'No hay ninguna tarea de trabajo EN_CURSO en el tablero real ahora mismo.');

  const cardBody = tarjeta.locator('.card-body');
  await expect(cardBody).not.toHaveCSS('border-left-color', 'rgb(136, 136, 136)');
  await expect(cardBody.locator(SELECTOR_BADGE_PRIORIDAD)).toHaveCount(1);

  const contenedorTimer = cardBody.locator('.border-top');
  await expect(contenedorTimer).toHaveClass(/border-bottom/);
});

test('tarjeta de descanso pendiente o finalizada mantiene el color de prioridad y el badge de prioridad (regresión)', async ({ page }) => {
  await abrirMisTareas(page);

  const tarjeta = await tarjetaDescansoNoEnCurso(page);
  test.skip(!tarjeta, 'No hay ninguna tarea de descanso pendiente/finalizada en el tablero real ahora mismo.');

  const cardBody = tarjeta.locator('.card-body');
  await expect(cardBody).not.toHaveCSS('border-left-color', 'rgb(136, 136, 136)');
  await expect(cardBody.locator(SELECTOR_BADGE_PRIORIDAD)).toHaveCount(1);
});

// Change: ba-mistareas-hover-click-descanso (specs: misTareas/hover-color-card-tablero,
// misTareas/click-card-descanso-sin-detalle). Cubre que el hover sobre una card ya no fuerce el
// borde azul fijo #7A9EEB (conserva el color propio, border-left inline de construirTarea()), y
// que el click en una card de descanso NO compartido no abra el detalle (el caso de descanso
// COMPARTIDO ya está cubierto, sin cambios, por "click en el detalle de una tarjeta de descanso
// compartido..." más abajo -- ba-fix-tarjetas-descanso-compartido-mis-tareas).

const COLOR_HOVER_VIEJO = 'rgb(122, 158, 235)'; // #7A9EEB

test('hover sobre una card conserva el color de borde propio de la tarea, no el azul fijo viejo', async ({ page }) => {
  await abrirMisTareas(page);

  const tarjeta = page.locator('.kanban-card').first();
  await expect(tarjeta).toBeVisible();
  const cardBody = tarjeta.locator('.card-body');

  const colorAntes = await cardBody.evaluate((el) => getComputedStyle(el).borderLeftColor);
  expect(colorAntes).not.toBe(COLOR_HOVER_VIEJO);

  await cardBody.hover();

  const colorDurante = await cardBody.evaluate((el) => getComputedStyle(el).borderLeftColor);
  expect(colorDurante).toBe(colorAntes);
  expect(colorDurante).not.toBe(COLOR_HOVER_VIEJO);
});

// window.tareasMap no expone si un descanso es compartido como atributo del DOM -- hay que
// resolverlo en el contexto de la página contando cuántas entradas de tareasMap comparten el mismo
// COD_ASIGNACION_JK3 (mismo criterio que usa el guard de click en FORM_ONLOAD.js).
async function tarjetaDescansoNoCompartido(page) {
  const ids = await page.locator('.kanban-card').evaluateAll((cards) => cards.map((c) => c.dataset.id));
  for (const id of ids) {
    const esDescansoNoCompartido = await page.evaluate((clave) => {
      const t = window.tareasMap && window.tareasMap[clave];
      if (!t || !(t.ES_DESCANSO === 1 || t.ES_DESCANSO === true)) return false;
      const cantidad = Object.values(window.tareasMap)
        .filter((x) => x && String(x.COD_ASIGNACION_JK3) === String(t.COD_ASIGNACION_JK3)).length;
      return cantidad <= 1;
    }, id);
    if (esDescansoNoCompartido) return page.locator(`.kanban-card[data-id="${id}"]`);
  }
  return null;
}

test('click en una card de descanso NO compartido no abre el detalle de tarea', async ({ page }) => {
  await abrirMisTareas(page);

  const tarjeta = await tarjetaDescansoNoCompartido(page);
  test.skip(!tarjeta, 'No hay ningún descanso NO compartido en el tablero real ahora mismo.');

  await tarjeta.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeHidden();
});

test('click en una card de tarea normal sigue abriendo el detalle de tarea (regresión)', async ({ page }) => {
  await abrirMisTareas(page);

  const tarjeta = await tarjetaTrabajoEnCurso(page) || page.locator('.kanban-card').first();
  await expect(tarjeta).toBeVisible();

  await tarjeta.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
});

// Change: ba-fecha-compromiso-tareas. Cubre el input de fecha de compromiso (#fechaCompromisoAEA)
// del modal de alta/edición: que viaje a SET_ASIGNACION_JK3/UDP_ASIGNACION_JK3, que se precargue al
// editar una tarea existente, y que guardar sin completarlo no rompa el guardado (bug encontrado y
// corregido en la misma sesión: el evento mandaba `null` en vez de `undefined` para el campo vacío,
// que la plataforma rechaza en parámetros tipados - ver jk3-webservice-unset-param-undefined en
// memoria).
//
// COD_DESARROLLADOR/COD_DESARROLLADOR_RESP/COD_TIPO_ASIGNACION_JK3 usados abajo ya existen en una
// fila real (COD_ASIGNACION_JK3 5869) - evita depender de un catálogo hardcodeado propio del test.
const COD_DESARROLLADOR_VALIDO = '170421';
const COD_TIPO_ASIGNACION_VALIDO = '1';

async function completarCamposObligatoriosAlta(page, nombre) {
  await page.locator('#selDesAEA').evaluate((el, v) => { el.value = v; }, COD_DESARROLLADOR_VALIDO);
  await page.locator('#selDesResAEA').evaluate((el, v) => { el.value = v; }, COD_DESARROLLADOR_VALIDO);
  await page.locator('#selPrioridadAEA').evaluate((el) => { el.value = '2'; });
  await page.locator('#selTipoAEA').evaluate((el, v) => { el.value = v; }, COD_TIPO_ASIGNACION_VALIDO);
  await page.locator('#txtNombreAEA').fill(nombre);
  await page.locator('#descripcionAEA').fill('Test automatizado - fecha de compromiso');
  await page.locator('#horasEstimadasAEA').fill('1');
}

async function ubicarTarjetaPorNombreComoAdmin(page, nombre) {
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  await page.evaluate((cod) => {
    JKSelectInstances['CONTROL_FORM_17042370'].selectItem(cod, 'Desarrollador de prueba');
  }, Number(COD_DESARROLLADOR_VALIDO));
  await page.locator('#BTN_BUSCAR_FILTROS').click();

  const card = page.locator('.kanban-card', { hasText: nombre });
  await expect(card).toBeVisible();
  return card;
}

test('alta y edición de tarea sin fecha de compromiso: el input queda vacío y guarda sin error', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const llamadasAlta = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');

  await page.locator('#BTN_AGREGAR_TAREA').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  await expect(page.locator('#fechaCompromisoAEA')).toHaveValue('');

  const nombreTarea = `Test PW sin compromiso ${Date.now()}`;
  await completarCamposObligatoriosAlta(page, nombreTarea);

  await page.locator('#CONTROL_FORM_170422472').click();

  await expect.poll(() => llamadasAlta.length, {
    message: 'esperando la llamada a SET_ASIGNACION_JK3',
  }).toBeGreaterThan(0);
  expect(llamadasAlta[0].has('FECHA_COMPROMISO')).toBe(false);
  await expect(page.locator('#modal-agregar-tarea')).toBeHidden();

  const card = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

  const llamadasEdicion = capturarLlamadaWebservice(page, 'UDP_ASIGNACION_JK3');
  await page.locator('#btn-editar-informacion').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  await expect(page.locator('#fechaCompromisoAEA')).toHaveValue('');

  await page.locator('#CONTROL_FORM_170422472').click();

  await expect.poll(() => llamadasEdicion.length, {
    message: 'esperando la llamada a UDP_ASIGNACION_JK3',
  }).toBeGreaterThan(0);
  expect(llamadasEdicion[0].has('FECHA_COMPROMISO')).toBe(false);
  await expect(page.locator('#modal-agregar-tarea')).toBeHidden();

  // Nota: idealmente esta tarea de prueba se archivaría al terminar (ver
  // playwright-no-junk-task-data en memoria) pero `cambiarEstadoTarea` exige que el
  // COD_DESARROLLADOR de la sesión logueada coincida con el dueño real de la tarea
  // (misTareas/validacion-dueno-tarea) -- acá la tarea se crea a nombre de "Desarrollador de
  // prueba" (COD_DESARROLLADOR_VALIDO), no del admin logueado, así que el archivado se rechaza
  // silenciosamente. Arreglarlo bien requiere también cambiar cómo ubicarTarjetaPorNombreComoAdmin
  // localiza la tarjeta (hoy filtra por ese desarrollador puntual) -- pendiente como seguimiento
  // aparte, fuera del alcance de este change.
});

test('editar tarea existente con fecha de compromiso cargada: el input se precarga con el valor persistido', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  // La tarea 5869 pertenece al desarrollador 170421, no al admin logueado - el filtro por
  // "N° de tarea" por sí solo no alcanza porque el filtro de Desarrollador (precargado con el
  // usuario admin) sigue aplicando junto con el código; hay que cambiar también el desarrollador.
  await page.evaluate((cod) => {
    JKSelectInstances['CONTROL_FORM_17042370'].selectItem(cod, 'Desarrollador de prueba');
  }, Number(COD_DESARROLLADOR_VALIDO));
  await page.locator('#INPUT_COD_TAREA_FILTRO').fill('5869');
  await page.locator('#BTN_BUSCAR_FILTROS').click();

  // comentado 2026-09-25 IA (tarea JKmate #6163) - data-id es la clave compuesta
  // "5869::<desarrollador>", no "5869" a secas (misTareas/tarjetas-descanso-compartido).
  // const card = page.locator('.kanban-card[data-id="5869"]');
  const card = page.locator('.kanban-card[data-id^="5869::"]');
  await expect(card).toBeVisible();
  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

  await page.locator('#btn-editar-informacion').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  await expect(page.locator('#fechaCompromisoAEA')).toHaveValue('2026-09-16');
});

// Change: ba-fix-zindex-modal-agregar-tarea (tarea JKmate #6587) y ba-fix-zindex-modales-detalle-
// tarea (tarea JKmate #6594). Mecanismo ORIGINAL (reemplazado por ba-mistareas-modal-stacking-
// refresh, ver design.md de ese change): #modal-agregar-tarea y el resto de los sub-modales que se
// abren desde #modal-detalle-tarea (#modal-adjuntar-archivos-tarea, #modal-editar-desc,
// #modal-derivar, #modal-agenda-tarea) quedaban tapados por no tener z-index propio -- se fijaron
// todos en 1075 !important (CSS_AJUSTES_MISTAREAS, control 170772588), salvo #modal-elim-adjunto
// (coexiste con #modal-todos-adjuntos-carousel-tarea, va en 1085, sin cambios en este change).
//
// ba-mistareas-modal-stacking-refresh eliminó esos z-index custom (incluido el de
// #modal-detalle-tarea, 1065, y el de modal-tareas-columna, 1055): el stacking ahora surge del
// orden real de inserción en el DOM, reubicando cada modal justo después de su "padre" visual con
// `insertAfter` en su propio punto de apertura (ver FORM_SCRIPTS.js/FORM_ONLOAD.js). Los tests de
// abajo ya no comparan z-index explícitos -- verifican el orden real en el DOM
// (compareDocumentPosition) y que el click en el sub-modal no falle por estar obscurecido, que es
// la propiedad de fondo que importa (y la que Playwright exige para poder clickear un elemento).

async function expectPosteriorEnElDOM(page, selectorPosterior, selectorAnterior) {
  const esPosterior = await page.evaluate(
    ({ sPost, sAnt }) => {
      const post = document.querySelector(sPost);
      const ant = document.querySelector(sAnt);
      // DOCUMENT_POSITION_PRECEDING en `ant` relativo a `post`: `ant` viene antes, o sea `post`
      // (sPost) aparece después en el DOM.
      return !!(post.compareDocumentPosition(ant) & Node.DOCUMENT_POSITION_PRECEDING);
    },
    { sPost: selectorPosterior, sAnt: selectorAnterior }
  );
  expect(esPosterior, `${selectorPosterior} debería estar después de ${selectorAnterior} en el DOM`).toBe(true);
}

test('abrir modal-agregar-tarea con modal-detalle-tarea activo lo muestra completo y por encima (fix tarea #6587, stacking: ba-mistareas-modal-stacking-refresh)', async ({ page }) => {
  await abrirMisTareas(page);

  const tarjeta = page.locator('.kanban-card').first();
  await expect(tarjeta).toBeVisible();
  await tarjeta.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

  await page.locator('#btn-editar-informacion').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();

  await expectPosteriorEnElDOM(page, '#modal-agregar-tarea', '#modal-detalle-tarea');

  // Playwright exige que el elemento no esté tapado para poder clickearlo - si modal-agregar-tarea
  // quedara detrás de modal-detalle-tarea (bug original, y regresión real detectada en vivo durante
  // ba-mistareas-modal-stacking-refresh), este click fallaría por estar obscurecido.
  await page.locator('#modal-agregar-tarea > .modal-dialog > .modal-content > .modal-header > .close').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeHidden();
});

test('abrir solo modal-detalle-tarea (sin modal-agregar-tarea) se muestra y cierra con normalidad (regresión tarea #6587)', async ({ page }) => {
  await abrirMisTareas(page);

  const tarjeta = page.locator('.kanban-card').first();
  await expect(tarjeta).toBeVisible();
  await tarjeta.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

  await page.locator('#modal-detalle-tarea .close').first().click();
  await expect(page.locator('#modal-detalle-tarea')).toBeHidden();
});

async function abrirDetalleDePrimeraTarea(page) {
  const tarjeta = page.locator('.kanban-card').first();
  await expect(tarjeta).toBeVisible();
  await tarjeta.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
}

const MODALES_HOJA_SOBRE_DETALLE = [
  {
    nombre: '#modal-adjuntar-archivos-tarea',
    abrir: (page) => page.locator('#BUTTON_ADJ_ARCHIVOS').click(),
  },
  {
    nombre: '#modal-editar-desc',
    abrir: (page) => page.locator('button[onclick="abrirModalEdicion()"]').click(),
  },
  {
    nombre: '#modal-derivar',
    abrir: (page) => page.locator('#CONTROL_FORM_17042393').click(),
  },
  {
    nombre: '#modal-agenda-tarea',
    abrir: (page) => page.locator('#btn-ver-agenda').click(),
  },
];

for (const { nombre, abrir } of MODALES_HOJA_SOBRE_DETALLE) {
  test(`abrir ${nombre} con modal-detalle-tarea activo lo muestra completo y por encima (fix tarea #6594, stacking: ba-mistareas-modal-stacking-refresh)`, async ({ page }) => {
    await abrirMisTareas(page);
    await abrirDetalleDePrimeraTarea(page);

    await abrir(page);
    const modalHijo = page.locator(nombre);
    await expect(modalHijo).toBeVisible();

    await expectPosteriorEnElDOM(page, nombre, '#modal-detalle-tarea');

    // Igual que el test de modal-agregar-tarea: si quedara tapado detrás, este click fallaría por
    // estar obscurecido, no solo el chequeo de orden en el DOM de arriba.
    await modalHijo.locator('.modal-dialog .modal-header .close').click();
    await expect(modalHijo).toBeHidden();
  });
}

// Change: ba-mistareas-modal-stacking-refresh (spec: misTareas/zindex-modales-detalle-tarea). Sexto
// par descubierto en vivo durante la implementación, además de los cinco de design.md: la apertura
// de #modal-detalle-tarea desde GRID_TAREAS_COLUMNA de #modal-tareas-columna debe dejarlo por
// encima y, al cerrarlo, modal-tareas-columna debe quedar visible sin backdrops/restos.
test('abrir el detalle desde GRID_TAREAS_COLUMNA lo muestra por encima de modal-tareas-columna, y cerrarlo deja la columna visible sin restos', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  const primeraFila = page.locator('#GRID_TAREAS_COLUMNA table tbody tr').first();
  await primeraFila.locator('td:nth-child(10) .icon-ellipsis').click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

  await expectPosteriorEnElDOM(page, '#modal-detalle-tarea', '#modal-tareas-columna');

  // Si quedara detrás de modal-tareas-columna, este click fallaría por estar obscurecido.
  await page.locator('#modal-detalle-tarea .close').first().click();
  await expect(page.locator('#modal-detalle-tarea')).toBeHidden();

  // modal-tareas-columna sigue visible y operable (sin backdrop/resto del detalle encima).
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();
  await expect(page.locator('#GRID_TAREAS_COLUMNA')).toBeVisible();
  await page.locator('#modal-tareas-columna .close').click();
  await expect(page.locator('#modal-tareas-columna')).toBeHidden();
});

// Change: ba-fix-modal-derivar-mistareas (tarea JKmate #6618). El select "Desarrollador a
// solicitar" (#selDesDerivar) invocaba PROC_GET_DESARROLLADORES(0) -- un procedure sin parámetros
// de entrada -- y nunca cargaba opciones, rompiendo la derivación de tareas.
test('abrir #modal-derivar carga opciones en el select de desarrollador y permite seleccionar una', async ({ page }) => {
  await abrirMisTareas(page);
  await abrirDetalleDePrimeraTarea(page);

  await page.locator('#CONTROL_FORM_17042393').click();
  const modalDerivar = page.locator('#modal-derivar');
  await expect(modalDerivar).toBeVisible();

  const selectDesarrollador = modalDerivar.locator('#selDesDerivar');
  await expect.poll(
    () => selectDesarrollador.locator('option').count(),
    { message: 'esperando opciones cargadas en #selDesDerivar' }
  ).toBeGreaterThan(1); // más de 1: la opción vacía + al menos un desarrollador real

  const primeraOpcionReal = selectDesarrollador.locator('option').nth(1);
  const valorElegido = await primeraOpcionReal.getAttribute('value');
  expect(valorElegido).toBeTruthy();

  await selectDesarrollador.selectOption(valorElegido);
  await expect(selectDesarrollador).toHaveValue(valorElegido);
});

// #modal-todos-adjuntos-carousel-tarea se abre al clickear cualquier adjunto ya persistido
// (abrirCarouselTodosAdjuntosTarea en FORM_SCRIPTS.js, change ba-mistareas-carousel-adjuntos,
// reemplaza a abrirModalAdjunto / #modal-adjunto-tarea) - depende de datos reales de la tarea
// elegida, por eso el test se saltea si la primera tarea del tablero no tiene ningún adjunto
// cargado.
test('abrir #modal-todos-adjuntos-carousel-tarea con modal-detalle-tarea activo lo muestra completo y por encima (fix tarea #6594)', async ({ page }) => {
  await abrirMisTareas(page);
  await abrirDetalleDePrimeraTarea(page);

  const cardAdjunto = page.locator('#contenedor-adjuntos-ticket .card').first();
  const hayAdjunto = await cardAdjunto.count() > 0;
  test.skip(!hayAdjunto, 'La primera tarea del tablero no tiene ningún adjunto cargado.');

  await cardAdjunto.click();
  const modalCarousel = page.locator('#modal-todos-adjuntos-carousel-tarea').first();
  await expect(modalCarousel).toBeVisible();

  // ba-mistareas-modal-stacking-refresh quitó el z-index custom de #modal-detalle-tarea (1065) --
  // #modal-todos-adjuntos-carousel-tarea conserva el suyo (1075, fuera del alcance de ese change,
  // sigue bastando porque 1075 > "auto"), así que ya no tiene sentido comparar z-index numéricos
  // entre ambos. El click de abajo sigue siendo la prueba real de que no quedó tapado.
  await modalCarousel.locator('.modal-dialog .modal-header .close').click();
  await expect(modalCarousel).toBeHidden();
});

// Caso anidado: #modal-elim-adjunto (1085) por encima de #modal-todos-adjuntos-carousel-tarea
// (1075), a su vez por encima de #modal-detalle-tarea (1065). El trigger real de eliminarAdjunto()
// es el ícono de papelera de la propia tarjeta de adjunto (con stopPropagation, así que normalmente
// no coincide con el carrousel ya abierto) - para el caso anidado se abre primero el carrousel
// clickeando un adjunto y recién ahí se dispara eliminarAdjunto() en el contexto de la página, que
// es el mismo código que ejecuta el ícono de papelera (solo cambia cómo se invoca, no qué hace).
test('caso anidado: #modal-elim-adjunto sobre #modal-todos-adjuntos-carousel-tarea sobre #modal-detalle-tarea (fix tarea #6594)', async ({ page }) => {
  await abrirMisTareas(page);
  await abrirDetalleDePrimeraTarea(page);

  const cardAdjunto = page.locator('#contenedor-adjuntos-ticket .card').first();
  const hayAdjunto = await cardAdjunto.count() > 0;
  test.skip(!hayAdjunto, 'La primera tarea del tablero no tiene ningún adjunto cargado.');

  await cardAdjunto.click();
  const modalCarousel = page.locator('#modal-todos-adjuntos-carousel-tarea').first();
  await expect(modalCarousel).toBeVisible();

  await page.evaluate(() => eliminarAdjunto('adjunto-de-prueba-zindex.png', -1));
  const modalElim = page.locator('#modal-elim-adjunto');
  await expect(modalElim).toBeVisible();

  // ba-mistareas-modal-stacking-refresh quitó el z-index custom de #modal-detalle-tarea (1065) --
  // #modal-elim-adjunto (1085) y #modal-todos-adjuntos-carousel-tarea (1075) conservan el suyo
  // (fuera del alcance de ese change), así que ya no tiene sentido comparar z-index numéricos
  // contra modal-detalle-tarea. El click de "Cancelar" de abajo sigue probando que modal-elim-
  // adjunto no quedó tapado por el carrousel.
  // "Cancelar" (no "Eliminar"): COD_ARCHIVO_ASIGNACION_JK3 -1 es de prueba, no corresponde borrar
  // nada real contra la base.
  await modalElim.locator('#CONTROL_FORM_17042448').click();
  await expect(modalElim).toBeHidden();
});

// Change: ba-mis-tareas-responsable-fecha-compromiso. Cubre: (c) que el detalle muestre
// FECHA_COMPROMISO y no FECHA_HORA_CREA; (d) el punto de color de la card según los tres estados
// excluyentes de FECHA_COMPROMISO; y (e, edición) que el valor viaje a UDP_ASIGNACION_JK3 y
// persista - ahora que el bug preexistente de UDP_ASIGNACION_JK3 (nunca hacía RESULTADO = 1) ya
// está corregido en la base (ver db-scripts/misTareas/pendientes/fix-resultado-udp-asignacion-jk3.sql,
// confirmado con extract_ddl que el procedure real en CREAR ya tiene el fix aplicado).
//
// Nota: el caso de "Responsable" que originalmente vivía acá (detalle/select/avatar usando
// DESARROLLADOR_ACTUAL) quedó INVERTIDO -- ver el bloque `ba-fix-campo-responsable-mistareas` más
// abajo, que lo reemplaza con el criterio correcto (COD_DESARROLLADOR_RESP).
//
// La tarea real #5869 (usada también más arriba) pertenece al desarrollador 170421
// ("Desarrollador de prueba") y tiene FECHA_COMPROMISO cargada - se usa acá para comparar la fecha
// entre detalle y card sin depender de una tarea creada por el test.

async function ubicarTarjeta5869ComoAdmin(page) {
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  await page.evaluate((cod) => {
    JKSelectInstances['CONTROL_FORM_17042370'].selectItem(cod, 'Desarrollador de prueba');
  }, Number(COD_DESARROLLADOR_VALIDO));
  await page.locator('#INPUT_COD_TAREA_FILTRO').fill('5869');
  await page.locator('#BTN_BUSCAR_FILTROS').click();

  // comentado 2026-09-25 IA (tarea JKmate #6163) - mismo fix que arriba: data-id ya no es "5869" a
  // secas (misTareas/tarjetas-descanso-compartido).
  // const card = page.locator('.kanban-card[data-id="5869"]');
  const card = page.locator('.kanban-card[data-id^="5869::"]');
  await expect(card).toBeVisible();
  return card;
}

// Change: ba-fix-campo-responsable-mistareas (spec: misTareas/responsable-consistente-tarea).
// Tarea real #6166 (POR INICIAR): COD_DESARROLLADOR (actual) = 100012 (RGOMEZ),
// COD_DESARROLLADOR_RESP = 100132 (CLEHMANN-JK-VCS) -- distintos a propósito, para que el caso no
// sea trivialmente cierto si el fix se revirtiera.
const COD_ASIGNACION_RESPONSABLE_DISTINTO = '6166';
const COD_DESARROLLADOR_DUENO_6166 = 100012;
const NOMBRE_DESARROLLADOR_ACTUAL_6166 = 'RGOMEZ';
const COD_DESARROLLADOR_RESP_6166 = 100132;
// Change: ba-mostrar-nombre-real-asignado. COD_DESARROLLADOR_RESP_6166 (100132) tiene fila en
// USUARIOS con NOMBRE cargado ("Christian Lehmann", COD_USUARIO 10047) -- el proc ahora prioriza
// ese nombre real sobre el alias DESARROLLADORES.ALIAS ("CLEHMANN-JK-VCS") que este test esperaba
// antes del fix.
const NOMBRE_DESARROLLADOR_RESP_6166 = 'Christian Lehmann';
// Change: ba-ajustar-campos-desarrollador-mistareas. La misma tarea #6166 también tiene
// DESARROLLADOR_MOD distinto de DESARROLLADOR_ACTUAL (RGOMEZ) y de DESARROLLADOR_RESP (Christian
// Lehmann) -- los tres distintos entre sí, ideal para que este caso no sea trivialmente cierto si
// el campo nuevo o el fix del select se confundieran con cualquiera de los otros dos.
// Change: ba-mostrar-nombre-real-asignado. COD_DESARROLLADOR_MOD de esta tarea (100944) tiene fila
// en USUARIOS con NOMBRE cargado ("Atención Clientes Test", COD_USUARIO 22) -- el proc ahora
// prioriza ese nombre real sobre el alias DESARROLLADORES.ALIAS ("YLUDUENA") que este test esperaba
// antes del fix.
const NOMBRE_DESARROLLADOR_MOD_6166 = 'Atención Clientes Test';

async function ubicarTarjeta6166ComoAdmin(page) {
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  await page.evaluate((cod) => {
    JKSelectInstances['CONTROL_FORM_17042370'].selectItem(cod, 'Desarrollador de prueba');
  }, COD_DESARROLLADOR_DUENO_6166);
  await page.locator('#INPUT_COD_TAREA_FILTRO').fill(COD_ASIGNACION_RESPONSABLE_DISTINTO);
  await page.locator('#BTN_BUSCAR_FILTROS').click();

  const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_RESPONSABLE_DISTINTO}::"]`);
  await expect(card).toBeVisible();
  return card;
}

test('el avatar de la card sigue mostrando el desarrollador actual aunque difiera del responsable (regresión, fuera de alcance)', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const card = await ubicarTarjeta6166ComoAdmin(page);

  await expect(card.locator('.rounded-circle')).toHaveAttribute('title', NOMBRE_DESARROLLADOR_ACTUAL_6166);
});

test('el "Responsable" del detalle y el select "Responsable *" de edición muestran COD_DESARROLLADOR_RESP, no el desarrollador actual', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const card = await ubicarTarjeta6166ComoAdmin(page);

  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  await expect(page.locator('#responsable-ticket')).toHaveText(NOMBRE_DESARROLLADOR_RESP_6166);

  await page.locator('#btn-editar-informacion').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  await expect(page.locator('#selDesResAEA')).toHaveValue(String(COD_DESARROLLADOR_RESP_6166));
  await expect(page.locator('#selDesResAEA_JKSEARCH')).toHaveValue(NOMBRE_DESARROLLADOR_RESP_6166);
});

// Change: ba-ajustar-campos-desarrollador-mistareas (spec: misTareas/campo-desarrollador-actual-
// detalle). Nuevo campo "Desarrollador" del panel y corrección del texto visible del select
// "Desarrollador *" del modal, ambos mostrando DESARROLLADOR_ACTUAL -- usa la misma tarea #6166
// (ACTUAL=RGOMEZ, RESP=CLEHMANN-JK-VCS, MOD=YLUDUENA, los tres distintos) para que ningún caso sea
// trivialmente cierto por confundir el campo nuevo o el select con Responsable o con el
// modificador.
test('el panel muestra "Desarrollador" con el desarrollador actual y el select "Desarrollador *" del modal también, sin afectar creador/modifica/responsable', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const card = await ubicarTarjeta6166ComoAdmin(page);

  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  await expect(page.locator('#desarrollador-ticket')).toHaveText(NOMBRE_DESARROLLADOR_ACTUAL_6166);
  await expect(page.locator('#desarrollador-mod-ticket')).toHaveText(NOMBRE_DESARROLLADOR_MOD_6166);
  await expect(page.locator('#desarrollador-crea-ticket')).not.toBeEmpty();
  await expect(page.locator('#responsable-ticket')).toHaveText(NOMBRE_DESARROLLADOR_RESP_6166);

  await page.locator('#btn-editar-informacion').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  await expect(page.locator('#selDesAEA')).toHaveValue(String(COD_DESARROLLADOR_DUENO_6166));
  await expect(page.locator('#selDesAEA_JKSEARCH')).toHaveValue(NOMBRE_DESARROLLADOR_ACTUAL_6166);
  // Responsable sigue sin cambios (regresión de misTareas/responsable-consistente-tarea).
  await expect(page.locator('#selDesResAEA_JKSEARCH')).toHaveValue(NOMBRE_DESARROLLADOR_RESP_6166);
});

// Change: ba-mostrar-nombre-real-asignado (spec: misTareas/nombre-alias-planificacion-detalle).
// Tarea real #5835 (FINALIZADA): COD_DESARROLLADOR (actual) = 100005, con dos filas en USUARIOS
// (COD_USUARIO 15091 y 100005, ambas con NOMBRE "Diego Medina"/"MEDINA DIEGO") -- cubre el criterio
// de desempate (NOMBRE no nulo, menor COD_USUARIO -> "Diego Medina"). COD_DESARROLLADOR_CREA y
// COD_DESARROLLADOR_MOD = 1008410 (también con dos filas en USUARIOS, ambas "Franco Lehmann").
// COD_DESARROLLADOR_RESP es NULL en esta tarea (no aplica a este caso).
const COD_ASIGNACION_NOMBRE_REAL = '5835';
const COD_DESARROLLADOR_DUENO_5835 = 100005;
const NOMBRE_DESARROLLADOR_ACTUAL_5835 = 'Diego Medina';
const NOMBRE_DESARROLLADOR_CREA_MOD_5835 = 'Franco Lehmann';

async function ubicarTarjeta5835ComoAdmin(page) {
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  // "Limpiar filtros" (y no seleccionar un desarrollador en el filtro) a propósito: el admin
  // arranca con el filtro de Desarrollador precargado con su propio código, y seleccionar CUALQUIER
  // desarrollador en ese filtro fija codDesarrolladorFiltro (!== undefined), lo que oculta el avatar
  // de la card (condición `_usuario.ES_ADMIN === 1 && codDesarrolladorFiltro === undefined` en
  // FORM_SCRIPTS.js) -- igual que ya le pasa, sin relación con este change, al test preexistente
  // "el avatar de la card sigue mostrando el desarrollador actual..." (#6166, línea ~1556). Limpiar
  // deja codDesarrolladorFiltro en undefined para el admin, así que el avatar se sigue mostrando.
  await page.locator('#BTN_LIMPIAR_FILTROS').click();
  await page.locator('#INPUT_COD_TAREA_FILTRO').fill(COD_ASIGNACION_NOMBRE_REAL);
  await page.locator('#BTN_BUSCAR_FILTROS').click();

  const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_NOMBRE_REAL}::"]`);
  await expect(card).toBeVisible();
  return card;
}

test('el avatar de la card muestra el nombre real del desarrollador actual, no un alias/username, cuando USUARIOS tiene duplicados', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const card = await ubicarTarjeta5835ComoAdmin(page);

  await expect(card.locator('.rounded-circle')).toHaveAttribute('title', NOMBRE_DESARROLLADOR_ACTUAL_5835);
});

test('el panel de detalle muestra el nombre real de Creador y Modifica, no un alias/username, cuando USUARIOS tiene duplicados', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const card = await ubicarTarjeta5835ComoAdmin(page);

  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  await expect(page.locator('#desarrollador-ticket')).toHaveText(NOMBRE_DESARROLLADOR_ACTUAL_5835);
  await expect(page.locator('#desarrollador-crea-ticket')).toHaveText(NOMBRE_DESARROLLADOR_CREA_MOD_5835);
  await expect(page.locator('#desarrollador-mod-ticket')).toHaveText(NOMBRE_DESARROLLADOR_CREA_MOD_5835);
});

test('el detalle muestra FECHA_COMPROMISO, no la fecha de creación', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const card = await ubicarTarjeta5869ComoAdmin(page);

  // comentado 2026-09-25 IA (tarea JKmate #6163) - mismo fix que el test anterior (misTareas/
  // tarjetas-descanso-compartido).
  // const fechaCompromisoRaw = await page.evaluate(() => window.tareasMap['5869'].FECHA_COMPROMISO);
  const tarea5869ParaFecha = await tareaPorCodReal(page, '5869');
  const fechaCompromisoRaw = tarea5869ParaFecha ? tarea5869ParaFecha.FECHA_COMPROMISO : undefined;
  expect(fechaCompromisoRaw).toBeTruthy();
  const esperado = await page.evaluate((f) => formatearFecha(f), fechaCompromisoRaw);

  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  await expect(page.locator('#compromiso-ticket')).toHaveText(esperado);
});

// Change: ba-reducir-campos-obligatorios-modal-tarea (spec: misTareas/campos-obligatorios-modal-
// tarea). Cubre que el modal de alta/edición de tarea solo bloquee el guardado por Nombre,
// Descripción, Desarrollador o Tipo -- el resto (Prioridad, Responsable, Horas estimadas, Fecha de
// compromiso, Empresa, Ticket) ya no es obligatorio.

const CAMPOS_OBLIGATORIOS_MODAL_TAREA = [
  { campo: 'txtNombreAEA', mensaje: 'Debes ingresar un nombre.' },
  { campo: 'descripcionAEA', mensaje: 'Debes ingresar un descripcion.' },
  { campo: 'selDesAEA', mensaje: 'Debes seleccionar un desarrollador.' },
  { campo: 'selTipoAEA', mensaje: 'Debes seleccionar un tipo de tarea.' },
];

async function completarCamposAltaExcepto(page, nombre, campoOmitido) {
  if (campoOmitido !== 'selDesAEA') {
    await page.locator('#selDesAEA').evaluate((el, v) => { el.value = v; }, COD_DESARROLLADOR_VALIDO);
  }
  if (campoOmitido !== 'selTipoAEA') {
    await page.locator('#selTipoAEA').evaluate((el, v) => { el.value = v; }, COD_TIPO_ASIGNACION_VALIDO);
  }
  if (campoOmitido !== 'txtNombreAEA') {
    await page.locator('#txtNombreAEA').fill(nombre);
  }
  if (campoOmitido !== 'descripcionAEA') {
    await page.locator('#descripcionAEA').fill('Test automatizado - campos obligatorios reducidos');
  }
}

for (const { campo, mensaje } of CAMPOS_OBLIGATORIOS_MODAL_TAREA) {
  test(`alta de tarea: guardar sin completar ${campo} bloquea el guardado`, async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const llamadas = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');
    const nombreTarea = `Test PW obligatorios ${Date.now()}`;

    await page.locator('#BTN_AGREGAR_TAREA').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
    await completarCamposAltaExcepto(page, nombreTarea, campo);

    await page.locator('#CONTROL_FORM_170422472').click();

    await expect(page.getByText(mensaje)).toBeVisible();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
    expect(llamadas.length).toBe(0);

    await page.locator('#modal-agregar-tarea > .modal-dialog > .modal-content > .modal-header > .close').click();
  });
}

test('alta de tarea: completar solo Nombre, Descripción, Desarrollador y Tipo guarda sin error dejando el resto vacío', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const llamadas = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');
  const nombreTarea = `Test PW minimo ${Date.now()}`;

  await page.locator('#BTN_AGREGAR_TAREA').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  await completarCamposAltaExcepto(page, nombreTarea, null);

  await expect(page.locator('#selPrioridadAEA')).toHaveValue('');
  await expect(page.locator('#selDesResAEA')).toHaveValue('');
  await expect(page.locator('#horasEstimadasAEA')).toHaveValue('');
  await expect(page.locator('#fechaCompromisoAEA')).toHaveValue('');
  await expect(page.locator('#selEmpresaAEA')).toHaveValue('');
  await expect(page.locator('#txtAsignarTicket')).toHaveValue('');

  await page.locator('#CONTROL_FORM_170422472').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a SET_ASIGNACION_JK3',
  }).toBeGreaterThan(0);
  await expect(page.locator('#modal-agregar-tarea')).toBeHidden();
});

test('edición de tarea existente: guardar dejando vacíos los campos que dejaron de ser obligatorios no da error', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const llamadasAlta = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');
  const nombreTarea = `Test PW editar minimo ${Date.now()}`;

  await page.locator('#BTN_AGREGAR_TAREA').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  await completarCamposAltaExcepto(page, nombreTarea, null);
  await page.locator('#CONTROL_FORM_170422472').click();

  await expect.poll(() => llamadasAlta.length, {
    message: 'esperando la llamada a SET_ASIGNACION_JK3',
  }).toBeGreaterThan(0);
  await expect(page.locator('#modal-agregar-tarea')).toBeHidden();

  const card = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

  const llamadasEdicion = capturarLlamadaWebservice(page, 'UDP_ASIGNACION_JK3');
  await page.locator('#btn-editar-informacion').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  await expect(page.locator('#selPrioridadAEA')).toHaveValue('');
  await expect(page.locator('#selDesResAEA')).toHaveValue('');
  // HORAS_ESTIMADAS no necesariamente persiste vacío (el SP puede normalizarlo a un valor por
  // defecto) - lo que importa acá es que guardarlo vacío no bloqueó ni rompió el alta/edición.

  await page.locator('#CONTROL_FORM_170422472').click();

  await expect.poll(() => llamadasEdicion.length, {
    message: 'esperando la llamada a UDP_ASIGNACION_JK3',
  }).toBeGreaterThan(0);
  await expect(page.locator('#modal-agregar-tarea')).toBeHidden();

  // Nota: misma limitación que el test de fecha de compromiso de arriba (línea ~1215) - no se
  // archiva la tarea de prueba porque se crea a nombre de "Desarrollador de prueba", no del admin
  // logueado (misTareas/validacion-dueno-tarea).
});

// Change: ba-mis-tareas-kanban-lazy-loading. Cubre la carga progresiva (lazy loading) por columna
// del tablero: render inicial acotado a TAMANO_LOTE_KANBAN, carga del siguiente lote por scroll, y
// que el drag & drop de una tarjeta ya renderizada siga funcionando igual con la paginación activa.
// El valor de abajo debe coincidir con la constante TAMANO_LOTE_KANBAN del evento
// (eventos/170421183-FORM_SCRIPTS.js) - se hardcodea en vez de leerla, mismo criterio que el resto
// de la suite usa para otras constantes del evento (ej. los 300000ms del polling).
const TAMANO_LOTE_KANBAN = 20;

// EN_CURSO queda afuera a propósito: las tareas activas nunca pasan por kanbanPaginacion (ver
// design.md - Decisión 2), así que nunca es la columna con lotes pendientes.
const COLUMNAS_NO_ACTIVAS = ['POR INICIAR', 'INICIADA', 'REABIERTO', 'FINALIZA DESARROLLO', 'FINALIZADA'];

function badgeColumna(page, status) {
  return page.locator(`.col[data-status="${status}"] .badge-count`);
}

// El tablero es real y compartido (no se resetea entre corridas) - busca, entre las columnas
// no-activas, la primera que efectivamente tenga más tareas que TAMANO_LOTE_KANBAN según
// window.kanbanPaginacion (fuente de verdad del total real, no el DOM).
async function columnaConLotesPendientes(page) {
  for (const estadoBD of COLUMNAS_NO_ACTIVAS) {
    const totalReal = await page.evaluate((s) => {
      const p = window.kanbanPaginacion && window.kanbanPaginacion[s];
      return p ? p.tareas.length : 0;
    }, estadoBD);
    if (totalReal > TAMANO_LOTE_KANBAN) return { estadoBD, totalReal };
  }
  return null;
}

// La columna con lotes pendientes puede quedar en cualquier posición del tablero (depende de qué
// columna real tenga más de TAMANO_LOTE_KANBAN tareas en este momento) - arrastrar hacia una
// columna vecina en vez de una fija evita un drag largo que cruce columnas fuera del viewport
// visible (el `.row` del tablero scrollea horizontalmente, ver form.html).
function columnaAdyacente(estadoBD) {
  const idx = COLUMNAS_NO_ACTIVAS.indexOf(estadoBD);
  return COLUMNAS_NO_ACTIVAS[idx + 1] || COLUMNAS_NO_ACTIVAS[idx - 1];
}

test('columna con más tareas que TAMANO_LOTE_KANBAN renderiza solo el primer lote y el badge muestra el total real', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConLotesPendientes(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene actualmente más de TAMANO_LOTE_KANBAN tareas pendientes.');

  const { estadoBD, totalReal } = columna;
  await expect(tarjetasEnColumna(page, estadoBD)).toHaveCount(TAMANO_LOTE_KANBAN);
  await expect(badgeColumna(page, estadoBD)).toHaveText(String(totalReal));
});

test('scrollear una columna con lotes pendientes carga el siguiente lote sin afectar otras columnas', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConLotesPendientes(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene actualmente más de TAMANO_LOTE_KANBAN tareas pendientes.');
  const { estadoBD } = columna;

  const otraColumna = COLUMNAS_NO_ACTIVAS.find((s) => s !== estadoBD);
  const cantidadOtraAntes = await tarjetasEnColumna(page, otraColumna).count();
  const cantidadAntes = await tarjetasEnColumna(page, estadoBD).count();

  await columnaKanban(page, estadoBD).evaluate((el) => { el.scrollTop = el.scrollHeight; });

  await expect.poll(() => tarjetasEnColumna(page, estadoBD).count(), {
    message: 'esperando que el scroll dispare la carga del siguiente lote',
  }).toBeGreaterThan(cantidadAntes);

  const ids = await tarjetasEnColumna(page, estadoBD).evaluateAll((cards) => cards.map((c) => c.dataset.id));
  expect(new Set(ids).size).toBe(ids.length);

  await expect(tarjetasEnColumna(page, otraColumna)).toHaveCount(cantidadOtraAntes);
});

// Change: ba-mis-tareas-kanban-orden-persistente. El movimiento directo entre columnas (CASO 3 de
// onEnd, sin pasar por EN_CURSO) dejó de invocar CAMBIAR_ESTADO_ASIGNACION directo desde el
// cliente -- ahora invoca SET_ORDEN_KANBAN_ASIGNACION (que delega el cambio de estado en
// CAMBIAR_ESTADO_ASIGNACION del lado del servidor, en la misma transacción, ver Decisión 3 de
// design.md) para persistir estado + posición en una sola llamada. Mismos parámetros de estado
// (P_COD_ASIGNACION_JK3/P_NUEVO_ESTADO), test actualizado para reflejar el nuevo punto de entrada.
test('arrastrar una tarjeta ya renderizada entre columnas con carga progresiva activa dispara SET_ORDEN_KANBAN_ASIGNACION y actualiza los badges', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConLotesPendientes(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene actualmente más de TAMANO_LOTE_KANBAN tareas pendientes.');
  const { estadoBD: origen } = columna;
  const destino = columnaAdyacente(origen);

  const llamadas = capturarLlamadaWebservice(page, 'SET_ORDEN_KANBAN_ASIGNACION');
  const badgeOrigen = badgeColumna(page, origen);
  const badgeDestino = badgeColumna(page, destino);
  const totalOrigenAntes = Number(await badgeOrigen.textContent());
  const totalDestinoAntes = Number(await badgeDestino.textContent());

  const tarjeta = tarjetasEnColumna(page, origen).first();
  // comentado 2026-09-25 IA (tarea JKmate #6163) - data-id es la clave compuesta; el webservice
  // recibe el COD_ASIGNACION_JK3 real (misTareas/tarjetas-descanso-compartido).
  // const idTarjeta = await tarjeta.getAttribute('data-id');
  const claveTarjetaOrigen = await tarjeta.getAttribute('data-id');
  const idTarjeta = await codRealDeClave(page, claveTarjetaOrigen);

  await arrastrarTarjeta(page, tarjeta, columnaKanban(page, destino));

  // Change: ba-kanban-drag-finalizar-forzar-100. Si `destino` es terminal (Finalizada/Finaliza
  // desarrollo) y la tarjeta arrastrada tenía avance <100%, el drop ahora abre modal-detener en
  // modo "Finalizar" en vez de persistir directo - confirmarlo no afecta lo que este test cubre
  // (paginación + badges), y SET_ORDEN_KANBAN_ASIGNACION termina viajando con los mismos parámetros.
  const modalDetener = page.locator('#modal-detener');
  if (await modalDetener.isVisible().catch(() => false)) {
    await modalDetener.locator('#CONTROL_FORM_17042411').click();
  }

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a CAMBIAR_ESTADO_ASIGNACION',
  }).toBeGreaterThan(0);
  expect(llamadas[0].get('P_COD_ASIGNACION_JK3')).toBe(idTarjeta);
  expect(llamadas[0].get('P_NUEVO_ESTADO')).toBe(destino);

  await expect(badgeOrigen).toHaveText(String(totalOrigenAntes - 1));
  await expect(badgeDestino).toHaveText(String(totalDestinoAntes + 1));
});

// Change: ba-mis-tareas-kanban-orden-persistente. Cubre ASIGNACION_JK3.ORDEN_KANBAN: reorden
// dentro de una columna y mover entre columnas en una posición elegida (ambos vía
// SET_ORDEN_KANBAN_ASIGNACION, CASO 3 de onEnd), alta nueva primera en POR INICIAR
// (SET_ASIGNACION_JK3), entrar a EN_CURSO -reanudar/reemplazar- primera en INICIADA
// (SET_TAREA_HORARIOS_DESA), y que Archivados no reciba ORDEN_KANBAN. Pausar la tarea en curso
// (SET_DESCANSO_HORARIOS_DESA/SET_DESCANSO_DESARROLLADOR) queda fuera de alcance de este change
// (ver spec.md - "Fuera de alcance"), no se testea acá.

async function ordenKanbanDe(page, codAsignacion) {
  return page.evaluate((cod) => {
    const t = window.tareasMap && window.tareasMap[String(cod)];
    return t ? t.ORDEN_KANBAN : undefined;
  }, codAsignacion);
}

test('reordenar una tarjeta dentro de la misma columna persiste tras recargar', async ({ page }) => {
  await abrirMisTareas(page);

  const columna = 'REABIERTO';
  const tarjetas = tarjetasEnColumna(page, columna);
  test.skip((await tarjetas.count()) < 2, `La columna ${columna} necesita al menos 2 tarjetas para este test.`);

  const idSegunda = await tarjetas.nth(1).getAttribute('data-id');
  // comentado 2026-09-25 IA (tarea JKmate #6163) - idSegunda (clave compuesta) sigue sirviendo para
  // el chequeo de posición en el DOM tras recargar (más abajo), pero el webservice recibe el
  // COD_ASIGNACION_JK3 real (misTareas/tarjetas-descanso-compartido).
  const idSegundaReal = await codRealDeClave(page, idSegunda);
  const llamadas = capturarLlamadaWebservice(page, 'SET_ORDEN_KANBAN_ASIGNACION');

  await arrastrarTarjeta(page, tarjetas.nth(1), tarjetas.nth(0));

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a SET_ORDEN_KANBAN_ASIGNACION',
  }).toBeGreaterThan(0);
  // expect(llamadas[0].get('P_COD_ASIGNACION_JK3')).toBe(idSegunda);
  expect(llamadas[0].get('P_COD_ASIGNACION_JK3')).toBe(idSegundaReal);
  expect(llamadas[0].has('P_NUEVO_ESTADO')).toBe(false); // reorden: no cambia de columna

  await abrirMisTareas(page); // recarga completa (nueva navegación, no solo Refrescar)

  await expect(tarjetasEnColumna(page, columna).first()).toHaveAttribute('data-id', idSegunda);
});

test('mover una tarjeta a otra columna en una posición intermedia persiste tras recargar', async ({ page }) => {
  await abrirMisTareas(page);

  const origen = 'POR INICIAR';
  const destino = 'REABIERTO';
  test.skip((await tarjetasEnColumna(page, origen).count()) < 1, `La columna ${origen} necesita al menos 1 tarjeta.`);
  test.skip((await tarjetasEnColumna(page, destino).count()) < 2, `La columna ${destino} necesita al menos 2 tarjetas para soltar en una posición intermedia.`);

  const tarjetaOrigen = tarjetasEnColumna(page, origen).first();
  const idMovida = await tarjetaOrigen.getAttribute('data-id');
  const llamadas = capturarLlamadaWebservice(page, 'SET_ORDEN_KANBAN_ASIGNACION');

  await arrastrarTarjeta(page, tarjetaOrigen, tarjetasEnColumna(page, destino).nth(1));

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a SET_ORDEN_KANBAN_ASIGNACION',
  }).toBeGreaterThan(0);
  expect(llamadas[0].get('P_NUEVO_ESTADO')).toBe(destino);

  await abrirMisTareas(page);

  const idsDestino = await tarjetasEnColumna(page, destino).evaluateAll((cards) => cards.map((c) => c.dataset.id));
  const posicion = idsDestino.indexOf(idMovida);
  expect(posicion).toBeGreaterThan(-1);
  expect(posicion).toBeGreaterThan(0); // no quedó primera...
  expect(posicion).toBeLessThan(idsDestino.length - 1); // ...ni última: posición intermedia
});

test('reanudar/reemplazar la tarea en curso la deja primera en la columna INICIADA (ORDEN_KANBAN)', async ({ page }) => {
  await abrirMisTareas(page);

  const idIniciada = await (await primeraTarjetaFueraDeEnCurso(page)).getAttribute('data-id');
  const tarjetaPorId = () => page.locator(`.kanban-card[data-id="${idIniciada}"]`);

  const modalIniciar = page.locator('#modal-iniciar');
  await arrastrarHastaQue(
    page,
    () => tarjetaPorId(),
    columnaKanban(page, 'EN_CURSO'),
    () => expect(modalIniciar).toBeVisible({ timeout: 3000 })
  );
  await modalIniciar.locator('#CONTROL_FORM_17042406').click();
  await expect(modalIniciar).toBeHidden();

  await expect.poll(() => ordenKanbanDe(page, idIniciada), {
    message: 'esperando ORDEN_KANBAN de la tarea recién iniciada',
  }).toBe(0);
});

test('las tareas de la sección Archivados nunca reciben ORDEN_KANBAN (regresión)', async ({ page }) => {
  await abrirMisTareas(page);

  const archivadasConOrden = await page.evaluate(() => {
    return Object.values(window.tareasMap || {})
      .filter((t) => (t.ESTADO_ASIGNACION || '').toUpperCase() === 'ARCHIVADO')
      .filter((t) => t.ORDEN_KANBAN !== null && t.ORDEN_KANBAN !== undefined);
  });

  expect(archivadasConOrden).toEqual([]);
});

// Change: ba-mejoras-ui-tablero-mistareas (spec: misTareas/modal-detalle-columna-tablero). Cubre
// el botón icon-eye del header de cada columna: abre modal-tareas-columna con GRID_TAREAS_COLUMNA
// listando únicamente las tareas de esa columna puntual, en la misma cantidad que su indicador
// circular (ver abrirModalTareasColumna en FORM_SCRIPTS.js).
const ESTADOS_TABLERO = ['POR INICIAR', 'INICIADA', 'REABIERTO', 'EN_CURSO', 'FINALIZA DESARROLLO', 'FINALIZADA'];

async function columnaConAlgunaTarea(page) {
  for (const estadoBD of ESTADOS_TABLERO) {
    const cantidad = Number(await badgeColumna(page, estadoBD).textContent());
    if (cantidad > 0) return { estadoBD, cantidad };
  }
  return null;
}

test('click en el botón "ver" de una columna abre modal-tareas-columna con la misma cantidad de filas que su indicador y solo tareas de ese estado', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD, cantidad } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  const filas = page.locator('#GRID_TAREAS_COLUMNA table tbody tr');
  await expect(filas).toHaveCount(cantidad);

  // Orden de columnas de GRID_TAREAS_COLUMNA (change ba-mistareas-columnas-responsable-
  // desarrollador-modal-estado): SEL, Tarea, Nombre, Prioridad, Avance y horas, Responsable,
  // Desarrollador, Empresa, Compromiso, Ver detalle -- "Tarea" (COD_ASIGNACION_JK3, formateado
  // "#D-<código>") es la 2da celda.
  const codigos = await filas.locator('td:nth-child(2)').allInnerTexts();
  for (const codigoCelda of codigos) {
    const codigo = codigoCelda.trim().replace(/^#D-/, '');
    const estadoDeLaTarea = await page.evaluate((c) => {
      const tarea = window.tareasMap[c]
        || Object.values(window.tareasMap).find((t) => t && String(t.COD_ASIGNACION_JK3) === c);
      return tarea ? (tarea.ESTADO_ASIGNACION || '').trim().toUpperCase() : null;
    }, codigo);
    expect(estadoDeLaTarea).toBe(estadoBD);
  }
});

test('click en "Ver detalle" de una fila de GRID_TAREAS_COLUMNA abre el detalle de esa tarea', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  const primeraFila = page.locator('#GRID_TAREAS_COLUMNA table tbody tr').first();
  const codigoEsperado = (await primeraFila.locator('td:nth-child(2)').innerText()).trim();

  // "Ver detalle" (BTN_VER) pasó a ser la 10ma celda tras agregar Responsable/Desarrollador
  // (change ba-mistareas-columnas-responsable-desarrollador-modal-estado).
  await primeraFila.locator('td:nth-child(10) .icon-ellipsis').click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  await expect(page.locator('#modal-detalle-tarea .modal-title strong')).toHaveText(codigoEsperado);
});

// Change: ba-mistareas-columnas-responsable-desarrollador-modal-estado (spec: misTareas/modal-
// detalle-columna-tablero). Cubre las columnas "Responsable" (siempre visible, 6ta celda) y
// "Desarrollador" (7ma celda, solo admin + sin filtro de desarrollador puntual) agregadas a
// GRID_TAREAS_COLUMNA.

test('admin sin filtro de desarrollador ("Todo el equipo"): modal-tareas-columna muestra Responsable y Desarrollador solo con avatar (sin nombre en texto) y tooltip con el nombre', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  // "Mis tareas" queda activo por defecto (codDesarrolladorFiltro = propio desarrollador) -- hace
  // falta "Todo el equipo" para dejar codDesarrolladorFiltro === undefined (ver design.md).
  // Change ba-mis-tareas-filtros-popover: el toggle vive dentro del popover anclado a BTN_FILTROS,
  // hay que abrirlo antes de poder clickearlo (pre-existente, no relacionado a este change, pero
  // bloqueaba este test).
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  await page.locator('#CONTROL_FORM_17042400').click();
  await expect(page.locator('#CONTROL_FORM_17042400')).toHaveClass(/badge-activo/);

  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();
  await expect(page.locator('#modal-tareas-columna')).not.toHaveClass(/oculta-col-desarrollador/);

  // Change: ba-mistareas-grilla-columna-wrap-nombre. Avatar sin nombre en texto al lado -- el
  // nombre completo queda como tooltip nativo (title) sobre el círculo.
  const primeraFila = page.locator('#GRID_TAREAS_COLUMNA table tbody tr').first();
  const avatarResponsable = primeraFila.locator('td:nth-child(6) .rounded-circle');
  await expect(avatarResponsable).toBeVisible();
  await expect(primeraFila.locator('td:nth-child(6) span')).toHaveCount(0);
  await expect(avatarResponsable).toHaveAttribute('title', /.+/);

  const avatarDesarrollador = primeraFila.locator('td:nth-child(7) .rounded-circle');
  await expect(avatarDesarrollador).toBeVisible();
  await expect(primeraFila.locator('td:nth-child(7) span')).toHaveCount(0);
  await expect(avatarDesarrollador).toHaveAttribute('title', /.+/);
});

test('admin con el tablero filtrado a un desarrollador puntual ("Mis tareas", estado por defecto): la columna Desarrollador no se muestra (ni su header)', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await expect(page.locator('#CONTROL_FORM_17042398')).toHaveClass(/badge-activo/);

  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();
  await expect(page.locator('#modal-tareas-columna')).toHaveClass(/oculta-col-desarrollador/);
  await expect(page.locator('#GRID_TAREAS_COLUMNA table thead th').nth(6)).toBeHidden();

  // Responsable sigue visible aunque Desarrollador se oculte.
  const primeraFila = page.locator('#GRID_TAREAS_COLUMNA table tbody tr').first();
  await expect(primeraFila.locator('td:nth-child(6) .rounded-circle')).toBeVisible();
});

test('una tarea sin responsable asignado muestra "-" sin avatar en la columna Responsable', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await page.locator('#CONTROL_FORM_17042400').click(); // "Todo el equipo", por si hace falta ver otras tareas del equipo
  await expect(page.locator('#CONTROL_FORM_17042400')).toHaveClass(/badge-activo/);

  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD } = columna;

  // Busca, entre las tareas de esa columna, alguna sin responsable asignado -- si no hay ninguna
  // en el tablero real ahora mismo, se skipea (no se puede forzar el dato sin un INSERT, prohibido).
  const idSinResponsable = await page.evaluate((status) => {
    const entrada = Object.entries(window.tareasMap || {}).find(([, t]) => {
      return t && t.ESTADO_ASIGNACION === status && !t.DESARROLLADOR_RESP;
    });
    return entrada ? entrada[0] : null;
  }, estadoBD);
  test.skip(!idSinResponsable, 'Ninguna tarea de esa columna está sin responsable asignado ahora mismo.');

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  const codigoReal = await codRealDeClave(page, idSinResponsable);
  const filaSinResponsable = page.locator('#GRID_TAREAS_COLUMNA table tbody tr').filter({ hasText: `#D-${codigoReal}` });
  await expect(filaSinResponsable.locator('td:nth-child(6)')).toHaveText('-');
  await expect(filaSinResponsable.locator('td:nth-child(6) .rounded-circle')).toHaveCount(0);
});

// Change: ba-mistareas-modal-columna-header-scroll (spec: misTareas/modal-detalle-columna-tablero).
// Cubre el círculo de color antepuesto al título de modal-tareas-columna (mismo color real que ya
// pinta el header de esa columna en el tablero, ver abrirModalTareasColumna en FORM_SCRIPTS.js) y
// que el scroll vertical quede acotado a .dataTables_scrollBody de GRID_TAREAS_COLUMNA, sin
// scrollbar propio en el resto del modal (CSS_AJUSTES_MISTAREAS, control 170772588).

function colorCirculoColumna(page, estadoBD) {
  return page.locator(`.col[data-status="${estadoBD}"] .p-2.rounded-circle`).first();
}

function circuloTituloModalColumna(page) {
  return page.locator('#modal-tareas-columna .modal-title .p-2.rounded-circle');
}

async function columnaConMasTareas(page) {
  let mejor = null;
  for (const estadoBD of ESTADOS_TABLERO) {
    const cantidad = Number(await badgeColumna(page, estadoBD).textContent());
    if (cantidad > 0 && (!mejor || cantidad > mejor.cantidad)) mejor = { estadoBD, cantidad };
  }
  return mejor;
}

test('el título de modal-tareas-columna antepone el círculo con el color real de la columna de origen', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD } = columna;

  const colorEsperado = await colorCirculoColumna(page, estadoBD).evaluate((el) => getComputedStyle(el).backgroundColor);

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  await expect(circuloTituloModalColumna(page)).toHaveCSS('background-color', colorEsperado);
  // El texto del título sigue en negrita por defecto (.modal-title ya trae ese estilo) - el círculo
  // solo se antepone, no reemplaza el texto.
  await expect(page.locator('#modal-tareas-columna .modal-title')).not.toHaveText('');
});

test('el scroll vertical de modal-tareas-columna queda acotado a .dataTables_scrollBody, sin scrollbar propio en el resto del modal', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConMasTareas(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  const scrollBody = page.locator('#GRID_TAREAS_COLUMNA .dataTables_scrollBody');
  const desbordaGrilla = await scrollBody.evaluate((el) => el.scrollHeight > el.clientHeight);
  test.skip(!desbordaGrilla, 'La columna con más tareas del tablero real no alcanza a desbordar .dataTables_scrollBody ahora mismo.');

  const modalContent = page.locator('#modal-tareas-columna .modal-content');
  const desbordaModal = await modalContent.evaluate((el) => el.scrollHeight > el.clientHeight + 1);
  expect(desbordaModal).toBe(false);

  // El título (dentro de .modal-header, fuera de la grilla) tiene que seguir en el mismo lugar
  // aunque se scrollee la grilla internamente - si .modal-content tuviera scroll propio, el header
  // se movería junto con el resto del contenido al scrollear.
  const headerAntes = await page.locator('#modal-tareas-columna .modal-header').boundingBox();
  await scrollBody.evaluate((el) => { el.scrollTop = el.scrollHeight; });
  const headerDespues = await page.locator('#modal-tareas-columna .modal-header').boundingBox();
  expect(Math.abs(headerDespues.y - headerAntes.y)).toBeLessThan(1);
});

test('el círculo de color del título cambia según la columna de origen', async ({ page }) => {
  await abrirMisTareas(page);

  const columnasConTareas = [];
  for (const estadoBD of ESTADOS_TABLERO) {
    const cantidad = Number(await badgeColumna(page, estadoBD).textContent());
    if (cantidad > 0) columnasConTareas.push(estadoBD);
    if (columnasConTareas.length === 2) break;
  }
  test.skip(columnasConTareas.length < 2, 'No hay al menos dos columnas con tareas en el tablero real ahora mismo.');

  // Reabre la modal desde cada columna y confirma que el círculo refleja el color real de esa
  // columna puntual (nunca un valor fijo compartido) - hay que cerrarla entre aperturas: queda
  // como overlay fijo sobre el tablero, así que el botón .btn-ver-columna de la siguiente columna
  // quedaría tapado (pointer-events interceptados) si no se cierra primero.
  for (const estadoBD of columnasConTareas) {
    const colorEsperado = await colorCirculoColumna(page, estadoBD).evaluate((el) => getComputedStyle(el).backgroundColor);

    await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
    await expect(page.locator('#modal-tareas-columna')).toBeVisible();
    await expect(circuloTituloModalColumna(page)).toHaveCSS('background-color', colorEsperado);

    await page.locator('#modal-tareas-columna .close').click();
    await expect(page.locator('#modal-tareas-columna')).toBeHidden();
  }
});

// Change: ba-mistareas-grilla-columna-wrap-nombre (spec: misTareas/modal-detalle-columna-tablero).
// Cubre el wrap por palabra de la columna "Nombre" (NOMBRE_ASIGNACION, 3ra celda de
// GRID_TAREAS_COLUMNA) y el orden buscador-izquierda/cantidad-derecha de la barra de DataTables,
// ambos scoped a GRID_TAREAS_COLUMNA vía CSS_AJUSTES_MISTAREAS (ver form.json, control 170772588).
// El wrap se arma como <div class="celda-nombre-tarea"> propio dentro de la celda (NOMBRE_ASIGNACION
// en abrirModalTareasColumna, FORM_SCRIPTS.js) -- aplicar overflow/recorte directo sobre el <td>
// dejaba un artefacto visual (confirmado manualmente antes de este spec).
//
// Decisión explícita del desarrollador (no truncar NUNCA): el texto jamás se corta con "..." --
// si no entra en 2-3 líneas, la fila crece lo que haga falta para mostrarlo completo. Por eso NO
// se verifica un alto de fila fijo ni límite de líneas, solo que el texto completo esté presente
// y sin scroll horizontal dentro de la celda (el wrap por palabra ya lo evita en la práctica).
//
// Regresión explícita: DataTables recalcula el ancho de columna (columns.adjust()) cada vez que se
// abre el modal, y se confirmó en vivo que la 2da apertura de la misma columna angostaba "Nombre"
// mucho más que la 1ra (bug de la librería, no de este form) -- el fix fija width/max-width con
// !important en thead y tbody para que ese recálculo no lo pise; se cubre reabriendo el modal.

// Busca, entre las columnas del tablero real, una fila cuyo NOMBRE_ASIGNACION no entre en una sola
// línea al ancho real de la celda -- clona el nodo para medir el ancho que ocuparía en una sola
// línea. Cierra cada modal que no sirve antes de probar la siguiente columna (mismo criterio que
// el resto de este spec: .close, no hay overlay persistente).
async function filaConNombreQueNoEntraEnUnaLinea(page) {
  for (const estadoBD of ESTADOS_TABLERO) {
    const cantidad = Number(await badgeColumna(page, estadoBD).textContent());
    if (cantidad === 0) continue;

    await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
    await expect(page.locator('#modal-tareas-columna')).toBeVisible();

    const celdas = page.locator('#GRID_TAREAS_COLUMNA table tbody tr td:nth-child(3) .celda-nombre-tarea');
    const total = await celdas.count();
    for (let i = 0; i < total; i++) {
      const necesitaWrap = await celdas.nth(i).evaluate((el) => {
        const clone = el.cloneNode(true);
        clone.style.cssText = 'position:absolute; visibility:hidden; white-space:nowrap; display:inline-block; overflow:visible; max-width:none;';
        document.body.appendChild(clone);
        const anchoLinea = clone.scrollWidth;
        clone.remove();
        return anchoLinea > el.clientWidth;
      });
      if (necesitaWrap) {
        const textoEsperado = (await celdas.nth(i).innerText()).trim();
        await page.locator('#modal-tareas-columna .close').click();
        await expect(page.locator('#modal-tareas-columna')).toBeHidden();
        return { estadoBD, index: i, textoEsperado };
      }
    }

    await page.locator('#modal-tareas-columna .close').click();
    await expect(page.locator('#modal-tareas-columna')).toBeHidden();
  }
  return null;
}

test('el nombre de una tarea larga se muestra completo en mas de una línea, sin scroll horizontal ni truncar con "..."', async ({ page }) => {
  await abrirMisTareas(page);
  const fila = await filaConNombreQueNoEntraEnUnaLinea(page);
  test.skip(!fila, 'Ninguna tarea del tablero real tiene un nombre que no entre en una sola línea ahora mismo.');
  const { estadoBD, index, textoEsperado } = fila;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  const filaLarga = page.locator('#GRID_TAREAS_COLUMNA table tbody tr').nth(index);
  const celdaDiv = filaLarga.locator('td:nth-child(3) .celda-nombre-tarea');

  // El texto se muestra completo, nunca truncado (ni con "…" de line-clamp/text-overflow ni cortado).
  await expect(celdaDiv).toHaveText(textoEsperado);
  expect(textoEsperado).not.toContain('…');

  // Sin scroll horizontal dentro de la celda: el wrap por palabra evita que el contenido desborde
  // el ancho fijado para la columna.
  const desbordaHorizontal = await celdaDiv.evaluate((el) => el.scrollWidth > el.clientWidth + 1);
  expect(desbordaHorizontal).toBe(false);

  // Se ve en más de una línea: el alto de contenido supera el de una sola línea de texto.
  const { offsetHeight, lineHeight } = await celdaDiv.evaluate((el) => {
    const cs = getComputedStyle(el);
    return { offsetHeight: el.offsetHeight, lineHeight: parseFloat(cs.lineHeight) || 0 };
  });
  expect(offsetHeight).toBeGreaterThan(lineHeight * 1.3);
});

test('una tarea con nombre corto se ve igual que antes, sin wrap ni alteración visual', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  const celdas = page.locator('#GRID_TAREAS_COLUMNA table tbody tr td:nth-child(3) .celda-nombre-tarea');
  const total = await celdas.count();
  let indiceCorto = -1;
  for (let i = 0; i < total; i++) {
    const entraEnUnaLinea = await celdas.nth(i).evaluate((el) => el.scrollHeight <= el.clientHeight + 1);
    if (entraEnUnaLinea) { indiceCorto = i; break; }
  }
  test.skip(indiceCorto === -1, 'Ninguna tarea de esa columna tiene un nombre que entre en una sola línea ahora mismo.');

  const celdaDiv = celdas.nth(indiceCorto);
  const desbordaHorizontal = await celdaDiv.evaluate((el) => el.scrollWidth > el.clientWidth + 1);
  expect(desbordaHorizontal).toBe(false);
});

test('reabrir la misma columna no angosta la columna "Nombre" (regresión: DataTables recalcula un ancho mucho menor en la 2da apertura)', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();
  const anchoPrimeraApertura = await page.locator('#GRID_TAREAS_COLUMNA table thead th').nth(2).evaluate((el) => el.offsetWidth);

  await page.locator('#modal-tareas-columna .close').click();
  await expect(page.locator('#modal-tareas-columna')).toBeHidden();

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();
  const anchoSegundaApertura = await page.locator('#GRID_TAREAS_COLUMNA table thead th').nth(2).evaluate((el) => el.offsetWidth);

  expect(Math.abs(anchoSegundaApertura - anchoPrimeraApertura)).toBeLessThan(5);
});

// Change: ba-mistareas-buscador-orden-modal-tareas-columna. Reemplaza el test previo "en
// GRID_TAREAS_COLUMNA el buscador aparece a la izquierda y 'mostrar N registros' a la derecha"
// (tarea JKmate #6614): ese forzado de posición (order:1/order:2 sobre el dataTables_wrapper) se
// elimina en este change -- ahora se verifica lo contrario, que ya no existe ningún CSS de ese
// formulario fijando `order` sobre los hijos del wrapper de GRID_TAREAS_COLUMNA.
test('GRID_TAREAS_COLUMNA ya no fuerza el orden del dataTables_wrapper (buscador/longitud respetan el orden por defecto de DataTables)', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  const filtroLocator = page.locator('#GRID_TAREAS_COLUMNA .dataTables_filter');
  const longitudLocator = page.locator('#GRID_TAREAS_COLUMNA .dataTables_length');
  await expect(filtroLocator).toBeVisible();
  await expect(longitudLocator).toBeVisible();
  const ordenFiltro = await filtroLocator.evaluate((el) => getComputedStyle(el).order);
  const ordenLongitud = await longitudLocator.evaluate((el) => getComputedStyle(el).order);
  expect(['0', 'normal']).toContain(ordenFiltro);
  expect(['0', 'normal']).toContain(ordenLongitud);
});

// Change: ba-mistareas-buscador-orden-modal-tareas-columna (spec: misTareas/busqueda-orden-modal-
// tareas-columna). Cubre el input "Buscar" (clase barraBusquedaColumna) + select "Ordenar por"
// (CONTROL_FORM_170772642) agregados arriba de GRID_TAREAS_COLUMNA, client-side sobre
// tareasColumnaActual -- sin ninguna llamada de red, a diferencia del mismo patrón en
// #modal-archivados (que sí reconsulta GET_ASIGNACION_DESARROLLADORES).

test('al abrir modal-tareas-columna, "Ordenar por" arranca en "Mas recientes" y "Buscar" vacío', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  await expect(page.locator('#CONTROL_FORM_170772642')).toHaveValue('1');
  await expect(page.locator('#modal-tareas-columna .barraBusquedaColumna')).toHaveValue('');
});

test('cambiar "Ordenar por" a "Mas antiguos" invierte las filas de GRID_TAREAS_COLUMNA sin ninguna llamada de red', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD, cantidad } = columna;
  test.skip(cantidad < 2, 'Se necesitan al menos 2 tareas en esa columna para verificar la inversión del orden.');

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  const codigosAntes = await page.locator('#GRID_TAREAS_COLUMNA table tbody tr td:nth-child(2)').allInnerTexts();

  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
  await page.locator('#CONTROL_FORM_170772642').selectOption('2'); // "Mas antiguos"

  const filas = page.locator('#GRID_TAREAS_COLUMNA table tbody tr td:nth-child(2)');
  await expect.poll(() => filas.first().innerText(), {
    message: 'esperando que GRID_TAREAS_COLUMNA se repinte con el orden invertido',
  }).toBe(codigosAntes[codigosAntes.length - 1]);

  const codigosDespues = await filas.allInnerTexts();
  expect(codigosDespues).toEqual([...codigosAntes].reverse());
  expect(llamadas.length).toBe(0);

  // Volver a "Mas recientes" recupera el orden original.
  await page.locator('#CONTROL_FORM_170772642').selectOption('1');
  await expect.poll(() => filas.first().innerText(), {
    message: 'esperando que GRID_TAREAS_COLUMNA recupere el orden original',
  }).toBe(codigosAntes[0]);
  expect(await filas.allInnerTexts()).toEqual(codigosAntes);
});

test('escribir en "Buscar" filtra GRID_TAREAS_COLUMNA y vaciarlo restaura todas las filas', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD, cantidad } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  const primeraFila = page.locator('#GRID_TAREAS_COLUMNA table tbody tr').first();
  const codigoBuscado = (await primeraFila.locator('td:nth-child(2)').innerText()).trim().replace(/^#D-/, '');

  const buscador = page.locator('#modal-tareas-columna .barraBusquedaColumna');
  await buscador.fill(codigoBuscado);

  const filas = page.locator('#GRID_TAREAS_COLUMNA table tbody tr');
  await expect.poll(() => filas.count(), {
    message: 'esperando que el filtro deje solo las filas que matchean',
  }).toBe(1);

  await buscador.fill('');
  await expect.poll(() => filas.count(), {
    message: 'esperando que vaciar el buscador restaure todas las filas',
  }).toBe(cantidad);
});

// Busca, entre las columnas del tablero real, una fila cuya EMPRESA (RAZON_SOCIAL) no entre en una
// sola línea al ancho real de la celda -- misma lógica que filaConNombreQueNoEntraEnUnaLinea, pero
// sobre la 8va columna (SEL, Tarea, Nombre, Prioridad, Avance, Responsable, Desarrollador, Empresa).
async function filaConEmpresaQueNoEntraEnUnaLinea(page) {
  for (const estadoBD of ESTADOS_TABLERO) {
    const cantidad = Number(await badgeColumna(page, estadoBD).textContent());
    if (cantidad === 0) continue;

    await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
    await expect(page.locator('#modal-tareas-columna')).toBeVisible();

    const celdas = page.locator('#GRID_TAREAS_COLUMNA table tbody tr td:nth-child(8) .celda-empresa-tarea');
    const total = await celdas.count();
    for (let i = 0; i < total; i++) {
      const necesitaWrap = await celdas.nth(i).evaluate((el) => {
        const clone = el.cloneNode(true);
        clone.style.cssText = 'position:absolute; visibility:hidden; white-space:nowrap; display:inline-block; overflow:visible; max-width:none;';
        document.body.appendChild(clone);
        const anchoLinea = clone.scrollWidth;
        clone.remove();
        return anchoLinea > el.clientWidth;
      });
      if (necesitaWrap) {
        const textoEsperado = (await celdas.nth(i).innerText()).trim();
        await page.locator('#modal-tareas-columna .close').click();
        await expect(page.locator('#modal-tareas-columna')).toBeHidden();
        return { estadoBD, index: i, textoEsperado };
      }
    }

    await page.locator('#modal-tareas-columna .close').click();
    await expect(page.locator('#modal-tareas-columna')).toBeHidden();
  }
  return null;
}

test('una razón social larga en la columna Empresa se muestra completa, sin scroll horizontal ni truncar con "..."', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  // Change ba-mis-tareas-filtros-popover: el toggle vive dentro del popover anclado a BTN_FILTROS.
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  await page.locator('#CONTROL_FORM_17042400').click(); // "Todo el equipo": más tareas con EMPRESA cargada.
  await expect(page.locator('#CONTROL_FORM_17042400')).toHaveClass(/badge-activo/);

  const fila = await filaConEmpresaQueNoEntraEnUnaLinea(page);
  test.skip(!fila, 'Ninguna tarea del tablero real tiene una EMPRESA que no entre en una sola línea ahora mismo.');
  const { estadoBD, index, textoEsperado } = fila;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  const celdaDiv = page.locator('#GRID_TAREAS_COLUMNA table tbody tr').nth(index).locator('td:nth-child(8) .celda-empresa-tarea');
  await expect(celdaDiv).toHaveText(textoEsperado);
  expect(textoEsperado).not.toContain('…');

  const desbordaHorizontal = await celdaDiv.evaluate((el) => el.scrollWidth > el.clientWidth + 1);
  expect(desbordaHorizontal).toBe(false);
});

// Change: ba-ordenar-archivados-mistareas-por-fecha (spec: misTareas/orden-modal-archivados-por-
// fecha). Cubre que GET_ASIGNACION_DESARROLLADORES ordene las filas ARCHIVADO exclusivamente por
// FECHA_HORA_CREA (ignorando ORDEN_KANBAN/FECHA_COMPROMISO/PRIORIDAD residuales) y que el select
// "Mas recientes/Mas antiguos" (#CONTROL_FORM_170422489) dispare recargarTareas() e invierta el
// orden. Se verifica contra la respuesta real del webservice (no contra el texto relativo que
// pinta la grilla) porque GET_ASIGNACION_DESARROLLADORES muta FECHA_HORA_CREA a un string de
// tiempo transcurrido al construir las filas de GRID_ARCHIVADOS (ver FORM_SCRIPTS.js,
// recargarTareas) - comparar fechas crudas requiere leerlas de la respuesta antes de esa mutación.
// El orden visible en GRID_ARCHIVADOS se verifica aparte, comparando la secuencia de códigos
// (#D-<codigo>) contra la misma respuesta: la columna "Tarea" no es ordenable en el DataTable
// (ver cFuncionesGrillas.js recargarGrilla, columna 0 con orderable:0), así que el orden pintado
// es siempre el orden de llegada del array, sin reordenamiento propio del cliente.

function esperaRespuestaGetAsignacionDesarrolladores(page) {
  return page.waitForResponse((res) => {
    const postData = res.request().postData();
    return !!postData
      && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')
      && res.status() === 200;
  });
}

// Misma lógica de desempaquetado que WebapiJKMT.llamada (cWebapiJKMT.js): el JSON crudo envuelve
// las filas en resultado.table/resultado.Table, o directo en resultado si no es una grilla tabular.
async function filasWebservice(response) {
  const data = await response.json();
  const resultado = data.resultado;
  if (resultado && typeof resultado === 'object' && !Array.isArray(resultado)) {
    return resultado.table || resultado.Table || [];
  }
  return resultado || [];
}

// GRID_ARCHIVADOS pagina client-side (ver cFuncionesGrillas.js recargarGrilla: paging:true cuando
// data-PAGINADO="0"), así que el DOM solo expone la página actual (10 filas por default), no el
// listado completo - se compara contra un PREFIJO del orden esperado, del mismo largo que lo
// efectivamente renderizado, en vez de la lista completa.
async function codigosEnGridArchivados(page) {
  const celdas = await page.locator('#GRID_ARCHIVADOS table tbody tr td:nth-child(2)').allInnerTexts();
  return celdas.map((texto) => texto.match(/#D-(\d+)/)?.[1]).filter(Boolean);
}

async function verificarPrimeraPaginaEnOrden(page, ordenEsperado) {
  const codigosVisibles = await codigosEnGridArchivados(page);
  expect(codigosVisibles.length).toBeGreaterThan(0);
  expect(codigosVisibles).toEqual(ordenEsperado.slice(0, codigosVisibles.length));
}

test('el modal de Archivados abre ordenado por fecha descendente y el select invierte el orden (SQL, no JS)', async ({ page }) => {
  const esperaInicial = esperaRespuestaGetAsignacionDesarrolladores(page);
  await abrirMisTareas(page);
  const filasIniciales = await filasWebservice(await esperaInicial);
  const archivadasIniciales = filasIniciales.filter((f) => (f.ESTADO_ASIGNACION || '').toUpperCase() === 'ARCHIVADO');
  test.skip(archivadasIniciales.length < 2, 'Se necesitan al menos 2 tareas ARCHIVADO en la instancia real para este test.');

  // Orden por defecto (select en "1" = Mas recientes): FECHA_HORA_CREA descendente.
  const fechasIniciales = archivadasIniciales.map((f) => new Date(f.FECHA_HORA_CREA).getTime());
  expect(fechasIniciales).toEqual([...fechasIniciales].sort((a, b) => b - a));

  await page.locator('#BTN_ARCHIVADOS').click();
  await expect(page.locator('#modal-archivados')).toBeVisible();
  await expect(page.locator('#CONTROL_FORM_170422489')).toHaveValue('1');
  await verificarPrimeraPaginaEnOrden(page, archivadasIniciales.map((f) => String(f.COD_ASIGNACION_JK3)));

  const esperaInvertida = esperaRespuestaGetAsignacionDesarrolladores(page);
  await page.locator('#CONTROL_FORM_170422489').selectOption('2'); // "Mas antiguos"
  const filasInvertidas = await filasWebservice(await esperaInvertida);
  const archivadasInvertidas = filasInvertidas.filter((f) => (f.ESTADO_ASIGNACION || '').toUpperCase() === 'ARCHIVADO');

  const fechasInvertidas = archivadasInvertidas.map((f) => new Date(f.FECHA_HORA_CREA).getTime());
  expect(fechasInvertidas).toEqual([...fechasInvertidas].sort((a, b) => a - b));
  await verificarPrimeraPaginaEnOrden(page, archivadasInvertidas.map((f) => String(f.COD_ASIGNACION_JK3)));
});

// Change: ba-mistareas-archivados-detalle-desarrollador (specs: misTareas/columna-desarrollador-
// archivados, misTareas/ver-detalle-archivados). Reutiliza esperaRespuestaGetAsignacionDesarrolladores
// y filasWebservice (arriba, del change ba-ordenar-archivados-mistareas-por-fecha) para comparar
// contra el dato crudo de las tareas ARCHIVADO en vez del texto formateado por recargarTareas().

test('usuario no admin: cada fila de Archivados muestra "Ver detalle" junto a "Desarchivar" y no muestra la columna Desarrollador', async ({ page }) => {
  const esperaInicial = esperaRespuestaGetAsignacionDesarrolladores(page);
  await abrirMisTareasComoNoAdmin(page);
  const filasIniciales = await filasWebservice(await esperaInicial);
  const archivadas = filasIniciales.filter((f) => (f.ESTADO_ASIGNACION || '').toUpperCase() === 'ARCHIVADO');
  test.skip(archivadas.length < 1, 'Se necesita al menos 1 tarea ARCHIVADO en la instancia real para este test.');

  await page.locator('#BTN_ARCHIVADOS').click();
  await expect(page.locator('#modal-archivados')).toBeVisible();

  const filas = page.locator('#GRID_ARCHIVADOS table tbody tr');
  const totalFilas = await filas.count();
  expect(totalFilas).toBeGreaterThan(0);

  // Columna "Desarrollador" (5ta incluyendo SEL): oculta por CSS para no-admin (ver FORM_ONLOAD.js).
  for (const celda of await page.locator('#GRID_ARCHIVADOS tbody td:nth-child(5)').all()) {
    await expect(celda).toBeHidden();
  }

  // "Ver detalle" (icon-ellipsis) presente en cada fila.
  await expect(page.locator('#GRID_ARCHIVADOS tbody td:nth-child(6) .icon-ellipsis')).toHaveCount(totalFilas);

  const primeraFila = filas.first();
  const botonesAcciones = primeraFila.locator('td:nth-child(6) button');
  await expect(botonesAcciones).toHaveCount(2);
  await expect(botonesAcciones.nth(0).locator('.icon-ellipsis')).toBeVisible();
  await expect(botonesAcciones.nth(1)).toContainText('Desarchivar');

  await botonesAcciones.nth(0).click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  // No alcanza con "#modal-detalle-tarea .modal-title": el modal "Derivar tarea" (#modal-derivar)
  // queda anidado dentro de #modal-detalle-tarea en el DOM y tiene su propio .modal-title, así que
  // ese selector matchea 2 elementos (violación de modo estricto) - hace falta la cadena de hijos
  // directos hasta el header real para desambiguar.
  await expect(
    page.locator('#modal-detalle-tarea > .modal-dialog > .modal-content > .modal-header > .modal-title')
  ).toHaveText(`#D-${archivadas[0].COD_ASIGNACION_JK3} · ${archivadas[0].NOMBRE_ASIGNACION}`);
});

// No depende de que ya exista una tarea ARCHIVADO propia del admin en la instancia real: crea una
// (misma UI que el resto de la suite, ver completarCamposObligatoriosAlta) asignada al propio admin
// (COD_DESARROLLADOR_RESP = codDesarrollador, variable global del evento con el usuario logueado -
// no COD_DESARROLLADOR_VALIDO, que es "Desarrollador de prueba", no el admin) y la archiva
// directamente con la función cambiarEstadoTarea ya existente del evento (mismo mecanismo que usa
// el botón "Desarchivar", en sentido inverso) porque la UI no tiene ninguna acción para archivar.
// Change: ba-archivado-tareas-sin-restriccion-estado (spec: misTareas/archivar-tarea-sin-
// restriccion-estado). Crea una tarea propia del admin y la deja en su estado inicial 'POR
// INICIAR' (SET_ASIGNACION_JK3 no acepta ESTADO_ASIGNACION como parámetro - ver dependencias/
// webservices/SET_ASIGNACION_JK3.md), sin archivarla - a diferencia de
// crearYArchivarTareaPropiaAdmin, acá la archivada es justamente lo que el test ejercita vía UI.
async function crearTareaPropiaAdmin(page, sufijo) {
  const codAdmin = await page.evaluate(() => codDesarrollador);
  const llamadasAlta = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');
  const nombreTarea = `Test PW archivar sin restriccion ${sufijo} ${Date.now()}`;

  await page.locator('#BTN_AGREGAR_TAREA').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  await page.locator('#selDesAEA').evaluate((el, v) => { el.value = v; }, codAdmin);
  await page.locator('#selDesResAEA').evaluate((el, v) => { el.value = v; }, codAdmin);
  await page.locator('#selPrioridadAEA').evaluate((el) => { el.value = '2'; });
  await page.locator('#selTipoAEA').evaluate((el, v) => { el.value = v; }, COD_TIPO_ASIGNACION_VALIDO);
  await page.locator('#txtNombreAEA').fill(nombreTarea);
  await page.locator('#descripcionAEA').fill('Test automatizado - archivar sin restriccion de estado');
  await page.locator('#horasEstimadasAEA').fill('1');
  await page.locator('#CONTROL_FORM_170422472').click();

  await expect.poll(() => llamadasAlta.length, {
    message: 'esperando la llamada a SET_ASIGNACION_JK3',
  }).toBeGreaterThan(0);
  await expect(page.locator('#modal-agregar-tarea')).toBeHidden();

  const codTarea = await page.evaluate((nombre) => {
    const tarea = Object.values(window.tareasMap || {}).find((t) => t.NOMBRE_ASIGNACION === nombre);
    return tarea ? tarea.COD_ASIGNACION_JK3 : null;
  }, nombreTarea);
  expect(codTarea, `no se encontró en window.tareasMap la tarea recién creada "${nombreTarea}"`).toBeTruthy();

  return { nombreTarea, codTarea };
}

// Abre el modal de detalle de una tarjeta ya visible en el tablero (buscada por su nombre, único
// por el timestamp incluido en crearTareaPropiaAdmin) y hace click en el botón "Archivar"
// (CONTROL_FORM_17042395), devolviendo la primera fila de la respuesta real de
// CAMBIAR_ESTADO_ASIGNACION (mismo desempaquetado que filasWebservice) para poder inspeccionar
// RESULTADO sin depender de BSNotify (sin convención propia en esta suite para leer su DOM).
async function abrirDetalleYArchivar(page, nombreTarea) {
  const card = page.locator('.kanban-card', { hasText: nombreTarea }).first();
  await expect(card).toBeVisible();
  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

  const esperaRespuesta = page.waitForResponse((res) => {
    const postData = res.request().postData();
    return !!postData
      && postData.includes('_nombreMetodo_=CAMBIAR_ESTADO_ASIGNACION')
      && res.status() === 200;
  });
  await page.locator('#CONTROL_FORM_17042395').click();

  const filas = await filasWebservice(await esperaRespuesta);
  return Array.isArray(filas) ? filas[0] : filas;
}

test('archivar una tarea propia en estado "Por iniciar" desde el botón "Archivar" del modal de detalle la archiva correctamente', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const { nombreTarea, codTarea } = await crearTareaPropiaAdmin(page, 'por-iniciar');

  const estadoAntes = await page.evaluate((cod) => {
    const t = Object.values(window.tareasMap || {}).find((x) => String(x.COD_ASIGNACION_JK3) === String(cod));
    return t ? t.ESTADO_ASIGNACION : null;
  }, codTarea);
  expect((estadoAntes || '').toUpperCase()).toBe('POR INICIAR');

  const respuesta = await abrirDetalleYArchivar(page, nombreTarea);
  expect(respuesta.RESULTADO).toBe(1);

  await expect(page.locator('#modal-detalle-tarea')).toBeHidden();

  await page.locator('#BTN_ARCHIVADOS').click();
  await expect(page.locator('#modal-archivados')).toBeVisible();
  await expect(page.locator('#GRID_ARCHIVADOS').getByText(nombreTarea)).toBeVisible();
});

test('archivar una tarea propia ya "Finalizada" desde el botón "Archivar" sigue funcionando sin regresión', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const { nombreTarea, codTarea } = await crearTareaPropiaAdmin(page, 'finalizada');

  // Lleva la tarea a FINALIZADA fuera de la UI (mismo mecanismo que crearYArchivarTareaPropiaAdmin
  // usa para ARCHIVADO): el flujo bajo prueba es el botón "Archivar" desde "Finalizada", no cómo
  // se llega a "Finalizada".
  await page.evaluate((cod) => new Promise((resolve, reject) => {
    cambiarEstadoTarea(cod, 'FINALIZADA', resolve);
    setTimeout(() => reject(new Error('timeout esperando CAMBIAR_ESTADO_ASIGNACION a FINALIZADA')), 10000);
  }), codTarea);
  await page.locator('#BTN_REFRESCAR_TAREAS').click();
  await expect(page.locator('.kanban-card', { hasText: nombreTarea })).toBeVisible();

  const respuesta = await abrirDetalleYArchivar(page, nombreTarea);
  expect(respuesta.RESULTADO).toBe(1);

  await expect(page.locator('#modal-detalle-tarea')).toBeHidden();

  await page.locator('#BTN_ARCHIVADOS').click();
  await expect(page.locator('#modal-archivados')).toBeVisible();
  await expect(page.locator('#GRID_ARCHIVADOS').getByText(nombreTarea)).toBeVisible();
});

async function crearYArchivarTareaPropiaAdmin(page) {
  const codAdmin = await page.evaluate(() => codDesarrollador);
  const llamadasAlta = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');
  const nombreTarea = `Test PW archivados desarrollador ${Date.now()}`;

  await page.locator('#BTN_AGREGAR_TAREA').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  await page.locator('#selDesAEA').evaluate((el, v) => { el.value = v; }, codAdmin);
  await page.locator('#selDesResAEA').evaluate((el, v) => { el.value = v; }, codAdmin);
  await page.locator('#selPrioridadAEA').evaluate((el) => { el.value = '2'; });
  await page.locator('#selTipoAEA').evaluate((el, v) => { el.value = v; }, COD_TIPO_ASIGNACION_VALIDO);
  await page.locator('#txtNombreAEA').fill(nombreTarea);
  await page.locator('#descripcionAEA').fill('Test automatizado - columna Desarrollador en Archivados');
  await page.locator('#horasEstimadasAEA').fill('1');
  await page.locator('#CONTROL_FORM_170422472').click();

  await expect.poll(() => llamadasAlta.length, {
    message: 'esperando la llamada a SET_ASIGNACION_JK3',
  }).toBeGreaterThan(0);
  await expect(page.locator('#modal-agregar-tarea')).toBeHidden();

  const codTarea = await page.evaluate((nombre) => {
    const tarea = Object.values(window.tareasMap || {}).find((t) => t.NOMBRE_ASIGNACION === nombre);
    return tarea ? tarea.COD_ASIGNACION_JK3 : null;
  }, nombreTarea);
  expect(codTarea, `no se encontró en window.tareasMap la tarea recién creada "${nombreTarea}"`).toBeTruthy();

  await page.evaluate((cod) => new Promise((resolve, reject) => {
    cambiarEstadoTarea(cod, 'ARCHIVADO', resolve);
    setTimeout(() => reject(new Error('timeout esperando CAMBIAR_ESTADO_ASIGNACION a ARCHIVADO')), 10000);
  }), codTarea);

  return nombreTarea;
}

test('usuario admin: Archivados muestra la columna Desarrollador con el nombre correcto, sin filtro y usando "todos los desarrolladores"', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const nombreTareaSetup = await crearYArchivarTareaPropiaAdmin(page);

  const esperaInicial = esperaRespuestaGetAsignacionDesarrolladores(page);
  await page.locator('#BTN_REFRESCAR_TAREAS').click();
  const filasIniciales = await filasWebservice(await esperaInicial);
  const archivadasPropias = filasIniciales.filter((f) => (f.ESTADO_ASIGNACION || '').toUpperCase() === 'ARCHIVADO');
  expect(archivadasPropias.length, 'esperaba encontrar la tarea recién archivada en el propio filtro del admin').toBeGreaterThan(0);
  expect(archivadasPropias.some((f) => f.NOMBRE_ASIGNACION === nombreTareaSetup)).toBe(true);
  expect(archivadasPropias[0].DESARROLLADOR_ACTUAL).toBeTruthy();

  await page.locator('#BTN_ARCHIVADOS').click();
  await expect(page.locator('#modal-archivados')).toBeVisible();
  // DataTables clona el <thead> (uno interactivo visible para ordenar, otro oculto para medir
  // anchos de columna con scrollX) - ":visible" desambigua contra el clon oculto.
  await expect(page.locator('#GRID_ARCHIVADOS thead th:nth-child(5):visible')).toHaveText('Desarrollador');
  await expect(page.locator('#GRID_ARCHIVADOS tbody tr').first().locator('td:nth-child(5)')).toHaveText(
    archivadasPropias[0].DESARROLLADOR_ACTUAL
  );

  await page.locator('#modal-archivados .close').click();
  await expect(page.locator('#modal-archivados')).toBeHidden();

  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  const esperaTodos = esperaRespuestaGetAsignacionDesarrolladores(page);
  await page.locator('#CONTROL_FORM_17042370').evaluate((el) => { el.value = ''; });
  await page.locator('#CONTROL_FORM_17042370_JKSEARCH').fill('');
  await page.locator('#BTN_BUSCAR_FILTROS').click();
  const filasTodos = await filasWebservice(await esperaTodos);
  const archivadasTodos = filasTodos.filter((f) => (f.ESTADO_ASIGNACION || '').toUpperCase() === 'ARCHIVADO');
  expect(archivadasTodos.length, 'la tarea recién archivada del admin debería seguir visible sin el filtro de desarrollador').toBeGreaterThan(0);
  expect(archivadasTodos[0].DESARROLLADOR_ACTUAL).toBeTruthy();

  await page.locator('#BTN_ARCHIVADOS').click();
  await expect(page.locator('#modal-archivados')).toBeVisible();
  // DataTables clona el <thead> (uno interactivo visible para ordenar, otro oculto para medir
  // anchos de columna con scrollX) - ":visible" desambigua contra el clon oculto.
  await expect(page.locator('#GRID_ARCHIVADOS thead th:nth-child(5):visible')).toHaveText('Desarrollador');
  await expect(page.locator('#GRID_ARCHIVADOS tbody tr').first().locator('td:nth-child(5)')).toHaveText(
    archivadasTodos[0].DESARROLLADOR_ACTUAL
  );
});

// Change: ba-fix-tarjetas-descanso-compartido-mis-tareas (specs: misTareas/tarjetas-descanso-
// compartido, misTareas/carga-progresiva-tablero-kanban). Cubre que un descanso compartido por
// varios desarrolladores simultáneos muestre una tarjeta por cada uno en EN_CURSO (no colapse a 1),
// que cada tarjeta mantenga identidad propia al ver el detalle, y que una tarea normal (no
// compartida) no sufra regresión.
//
// Depende de un descanso compartido REAL y vigente en la instancia -- no se puede fabricar solo con
// la UI (requeriría dos sesiones logueadas simultáneas eligiendo el mismo motivo de descanso), así
// que se ubica dinámicamente (mismo criterio que el resto de la suite para casos reales no
// fabricables, ver tarjetaConAvance/columnaConLotesPendientes) en vez de hardcodear un
// COD_ASIGNACION_JK3 puntual (5842 al momento de implementar, pero puede cambiar entre corridas).

async function limpiarFiltroDesarrolladorComoAdmin(page) {
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  await page.locator('#CONTROL_FORM_17042370').evaluate((el) => { el.value = ''; });
  await page.locator('#CONTROL_FORM_17042370_JKSEARCH').fill('');
  await page.locator('#BTN_BUSCAR_FILTROS').click();
}

// window.tareasActivasLista trae una fila por desarrollador con horario activo (GET_ACTUAL_
// HORARIOS_DES) -- un descanso compartido aparece ahí como >1 fila con el mismo COD_ASIGNACION_JK3.
async function descansoCompartidoActivo(page) {
  return page.evaluate(() => {
    const activas = window.tareasActivasLista || [];
    const conteo = {};
    activas.forEach((t) => {
      if (t.ES_DESCANSO === 1 || t.ES_DESCANSO === true) {
        conteo[t.COD_ASIGNACION_JK3] = (conteo[t.COD_ASIGNACION_JK3] || 0) + 1;
      }
    });
    const compartido = Object.entries(conteo).find(([, cant]) => cant > 1);
    return compartido ? { cod: Number(compartido[0]), cantidad: compartido[1] } : null;
  });
}

test('descanso compartido por múltiples desarrolladores muestra una tarjeta por cada uno en EN_CURSO', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await limpiarFiltroDesarrolladorComoAdmin(page);

  const compartido = await descansoCompartidoActivo(page);
  test.skip(!compartido, 'No hay ningún descanso compartido vigente (>1 desarrollador activo) en la instancia real ahora mismo.');

  const tarjetasDelDescanso = page.locator(`.kanban-card[data-id^="${compartido.cod}::"]`);
  await expect(tarjetasDelDescanso).toHaveCount(compartido.cantidad);

  // Cada tarjeta con su propia clave compuesta -- ninguna pisa a otra (misTareas/tarjetas-descanso-
  // compartido, Requirement "Identidad propia por tarjeta de descanso compartido").
  const idsUnicos = await tarjetasDelDescanso.evaluateAll((cards) => new Set(cards.map((c) => c.dataset.id)).size);
  expect(idsUnicos).toBe(compartido.cantidad);
});

test('click en el detalle de una tarjeta de descanso compartido muestra los datos del desarrollador dueño de esa tarjeta puntual', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await limpiarFiltroDesarrolladorComoAdmin(page);

  const compartido = await descansoCompartidoActivo(page);
  test.skip(!compartido, 'No hay ningún descanso compartido vigente (>1 desarrollador activo) en la instancia real ahora mismo.');

  const tarjetasDelDescanso = page.locator(`.kanban-card[data-id^="${compartido.cod}::"]`);
  const cantidad = await tarjetasDelDescanso.count();

  for (let i = 0; i < cantidad; i++) {
    const tarjeta = tarjetasDelDescanso.nth(i);
    const clave = await tarjeta.getAttribute('data-id');
    const desarrolladorEsperado = await page.evaluate((k) => {
      const t = window.tareasMap && window.tareasMap[k];
      return t ? t.DESARROLLADOR_ACTUAL : null;
    }, clave);
    expect(desarrolladorEsperado, `tarjeta ${clave} sin DESARROLLADOR_ACTUAL en window.tareasMap`).toBeTruthy();

    await tarjeta.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
    // El detalle mostrado corresponde al desarrollador dueño de ESTA tarjeta puntual, no a otro
    // desarrollador que comparte el mismo COD_ASIGNACION_JK3 (misTareas/tarjetas-descanso-
    // compartido, Requirement "Identidad propia por tarjeta de descanso compartido").
    await expect(page.locator('#responsable-ticket')).toHaveText(desarrolladorEsperado);

    await page.locator('#modal-detalle-tarea .close').first().click();
    await expect(page.locator('#modal-detalle-tarea')).toBeHidden();
  }
});

test('una tarea normal (no compartida) sigue mostrando exactamente 1 tarjeta en EN_CURSO y su drag & drop sigue funcionando (regresión)', async ({ page }) => {
  await abrirMisTareas(page);
  await asegurarCantidadDeActivas(page, 1);

  const tarjetaActiva = tarjetasEnColumna(page, 'EN_CURSO');
  await expect(tarjetaActiva).toHaveCount(1);

  const clave = await tarjetaActiva.first().getAttribute('data-id');
  const esCompartida = await page.evaluate((k) => {
    const codAsignacion = k.split('::')[0];
    return (window.tareasActivasLista || []).filter((t) => String(t.COD_ASIGNACION_JK3) === codAsignacion).length > 1;
  }, clave);
  expect(esCompartida).toBe(false);

  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjetaActiva.first(),
    columnaKanban(page, 'FINALIZA DESARROLLO'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );
  await expect(page.locator('#CONTROL_FORM_17042416')).toBeVisible();

  // No confirmamos "Detener": deja la tarea tal como estaba, mismo criterio que el resto de la suite.
  await modalDetener.locator('.close').click();
});

// Change: ba-ocultar-icono-perfil-kanban-mistareas (spec: misTareas/icono-perfil-condicional-admin).
// Cubre la visibilidad condicional del avatar/icono de perfil en las cards del kanban
// (construirTarea, `.rounded-circle` dentro de `.kanban-card` -- ese selector, a diferencia de la
// línea 309 del mismo archivo de eventos, solo existe en las cards del tablero, no en el modal de
// detalle) según `_usuario.ES_ADMIN` y si la última búsqueda trajo tareas de todos los
// desarrolladores o de uno puntual.

test('usuario no administrador nunca ve el avatar de perfil en ninguna card del kanban', async ({ page }) => {
  await abrirMisTareasComoNoAdmin(page);
  await expect(page.locator('.kanban-card .rounded-circle')).toHaveCount(0);
});

test('admin busca con el filtro de desarrollador vacío: el avatar de perfil aparece en todas las cards', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
  await page.locator('#CONTROL_FORM_17042370').evaluate((el) => { el.value = ''; });
  await page.locator('#CONTROL_FORM_17042370_JKSEARCH').fill('');
  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a GET_ASIGNACION_DESARROLLADORES disparada por el botón Buscar',
  }).toBeGreaterThan(0);

  const cantidadTarjetas = await page.locator('.kanban-card').count();
  test.skip(cantidadTarjetas === 0, 'No hay ninguna tarea en el tablero real ahora mismo con el filtro de desarrollador vacío.');
  await expect(page.locator('.kanban-card .rounded-circle')).toHaveCount(cantidadTarjetas);
});

test('admin busca con un desarrollador puntual seleccionado (incluido el propio): ninguna card muestra el avatar de perfil', async ({ page }) => {
  await abrirMisTareasComoAdmin(page); // onLoad ya busca preseleccionado con el propio desarrollador logueado

  const cantidadTarjetas = await page.locator('.kanban-card').count();
  test.skip(cantidadTarjetas === 0, 'El desarrollador logueado no tiene tareas asignadas en el tablero real ahora mismo.');
  await expect(page.locator('.kanban-card .rounded-circle')).toHaveCount(0);
});

// Change: ba-unificar-avatar-perfil-procs. GET_ASIGNACION_DESARROLLADORES agrega
// FOTO_USUARIO_ACTUAL -- el avatar de la card del kanban (construirTarea) prioriza la foto sobre
// color+iniciales, mismo criterio que el resto del change.
test('card del kanban con FOTO_USUARIO_ACTUAL cargada muestra la imagen en vez del círculo de color + iniciales', async ({ page }) => {
  const COD_ASIGNACION_FOTO_KANBAN = 900310;
  const tareaFixture = {
    COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
    COD_ASIGNACION_JK3: COD_ASIGNACION_FOTO_KANBAN,
    NOMBRE_ASIGNACION: 'Test PW avatar kanban con foto',
    ESTADO_ASIGNACION: 'INICIADA',
    NRO_TICKET: null,
    FECHA_COMPROMISO: null,
    HORARIO_INICIO: null,
    HORARIO_FIN: null,
    HORAS_TRABAJADAS: '0:00',
    AVANCE: 0,
    DESCRIPCION: 'Fixture de test',
    PRIORIDAD: 2,
    ES_ACTUAL: 0,
    ORDEN_KANBAN: 1,
    HORAS_ESTIMADAS: 1,
    FECHA_HORA_CREA: '2026-10-22T10:00:00',
    DESARROLLADOR_CREA: 'BAUTISTAR',
    DESARROLLADOR_ACTUAL: 'Bautista Rodriguez',
    COLOR_PERFIL_JK_ACTUAL: '#FF5722',
    FOTO_USUARIO_ACTUAL: '/uploads/perfiles/170421-foto.jpg',
    DESARROLLADOR_MOD: 'BAUTISTAR',
    COD_DESARROLLADOR_ACTUAL: Number(COD_DESARROLLADOR_VALIDO),
    ES_DESCANSO: 0,
    COD_TIPO_ASIGNACION_JK3: null,
    NOMBRE_TIPO_ASIGNACION: null,
    COD_PROCESO_SISTEMA: null,
    PROCESO: null,
    COD_EMPRESA: null,
    RAZON_SOCIAL: null,
    COD_DESARROLLADOR_RESP: Number(COD_DESARROLLADOR_VALIDO),
    DESARROLLADOR_RESP: 'Bautista Rodriguez',
    COLOR_PERFIL_JK_RESP: '#FF5722',
    FOTO_USUARIO_RESP: '/uploads/perfiles/170421-foto.jpg',
    CON_DEP_ACTIVAS: 0,
    CON_DEP: 0,
    MENSAJE_SIN_LEER: 0,
  };

  await page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [tareaFixture] }) });
      return;
    }
    await route.continue();
  });

  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
  await page.locator('#CONTROL_FORM_17042370').evaluate((el) => { el.value = ''; });
  await page.locator('#CONTROL_FORM_17042370_JKSEARCH').fill('');
  await page.locator('#BTN_BUSCAR_FILTROS').click();

  const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FOTO_KANBAN}::"]`);
  await expect(card).toBeVisible();
  await expect(card.locator('img')).toHaveAttribute('src', '/uploads/perfiles/170421-foto.jpg');
  await expect(card.locator('.rounded-circle')).not.toContainText('BR');
});

// Change: ba-mis-tareas-filtros-popover. COLLAPSE_FILTROS pasó de collapse inline a panel flotante
// (popover) anclado a BTN_FILTROS, superpuesto sobre el tablero en vez de empujarlo. Estos casos son
// de solo lectura sobre datos reales (no crean ni tocan ninguna tarea) -- ver memoria
// playwright-no-junk-task-data: nunca agregar acá casos que creen/muten tareas reales.

test('abrir "Filtros" muestra el panel como overlay anclado al botón, sin desplazar el tablero kanban', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);

  const board = page.locator('#board');
  await expect(board).toBeVisible();
  const boxAntes = await board.boundingBox();

  const panel = page.locator('#COLLAPSE_FILTROS-COLLAPSE');
  await expect(panel).toBeHidden();
  await page.locator('#BTN_FILTROS').click();
  await expect(panel).toBeVisible();

  const boxDespues = await board.boundingBox();
  expect(boxDespues).toEqual(boxAntes);
});

test('el panel de filtros se cierra al clickear "Filtros" de nuevo, al clickear afuera, y al clickear "Buscar"', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const panel = page.locator('#COLLAPSE_FILTROS-COLLAPSE');

  // 1) click de nuevo en "Filtros"
  await page.locator('#BTN_FILTROS').click();
  await expect(panel).toBeVisible();
  await page.locator('#BTN_FILTROS').click();
  await expect(panel).toBeHidden();

  // 2) click afuera del panel (título estático del formulario, siempre presente y sin efecto propio)
  await page.locator('#BTN_FILTROS').click();
  await expect(panel).toBeVisible();
  await page.getByText('Administrador de tareas').click();
  await expect(panel).toBeHidden();

  // 3) click en "Buscar" dentro del panel
  await page.locator('#BTN_FILTROS').click();
  await expect(panel).toBeVisible();
  await page.locator('#BTN_BUSCAR_FILTROS').click();
  await expect(panel).toBeHidden();
});

// Change: ba-mistareas-card-descanso-sin-id (spec: misTareas/identificador-card-descanso).
// window.tareasMap no expone ES_DESCANSO como atributo del DOM de la tarjeta, así que hay que
// resolver la clave de una tarjeta puntual (de descanso o normal) consultando el mapa en el
// contexto de la página, igual que tarjetaDescansoEnCurso más arriba pero sin acotar a una columna.
async function tarjetaSegunEsDescanso(page, esDescanso) {
  const claves = await page.locator('.kanban-card').evaluateAll((cards) => cards.map((c) => c.dataset.id));
  for (const clave of claves) {
    const coincide = await page.evaluate(([k, buscado]) => {
      const t = window.tareasMap && window.tareasMap[k];
      return !!(t && !!(t.ES_DESCANSO === 1 || t.ES_DESCANSO === true) === buscado);
    }, [clave, esDescanso]);
    if (coincide) return page.locator(`.kanban-card[data-id="${clave}"]`);
  }
  return null;
}

test('card de una tarea de descanso muestra "Descanso" en vez de #D-<id>', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);

  const tarjeta = await tarjetaSegunEsDescanso(page, true);
  test.skip(!tarjeta, 'No hay ninguna tarea de descanso visible en el tablero real ahora mismo.');

  const identificador = tarjeta.locator('.text-muted.fw-bold').first();
  await expect(identificador).toHaveText('Descanso');
});

test('card de una tarea normal sigue mostrando #D-<COD_ASIGNACION_JK3> (regresión)', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);

  const tarjeta = await tarjetaSegunEsDescanso(page, false);
  test.skip(!tarjeta, 'No hay ninguna tarea normal visible en el tablero real ahora mismo.');

  const identificador = tarjeta.locator('.text-muted.fw-bold').first();
  await expect(identificador).toHaveText(/^#D-\d+$/);
});

// Change: ba-centralizar-colores-badges-stat-cards (ver openspec/changes/
// ba-centralizar-colores-badges-stat-cards). Cubre la capability
// shared/centralizacion-estilos-badges-stat-cards sobre 170421183-misTareas: antes de este change,
// `PRIORIDADES` era un mapa de color hardcodeado propio (duplicado del centralizado
// ESTILOS_PRIORIDAD de la Plantilla "Portal de Tickets" -- Hallazgo A de relevamiento.md). Ahora
// cada entrada de `PRIORIDADES` se construye tomando `badge`/`color` de `getEstiloPrioridad()`
// centralizado (FORM_SCRIPTS.js, ~línea 216-221), así que no puede haber divergido de él.
//
// No se interactúa con el tablero kanban (abrir el modal de detalle de una tarea) para esta
// prueba -- alto riesgo de fragilidad y no aporta más que verificar directamente, en el contexto
// de la página ya cargada, que la construcción sigue derivando del esquema centralizado en vez de
// volver a un mapa propio.
test('PRIORIDADES ya no es un mapa de color propio -- toma badge/color de getEstiloPrioridad centralizado', async ({ page }) => {
  await abrirMisTareas(page);

  const desalineado = await page.evaluate(() => {
    return Object.entries(PRIORIDADES).some(([codigo, valor]) => {
      const clave = CLAVE_PRIORIDAD_POR_CODIGO[codigo].clave;
      const centralizado = getEstiloPrioridad(clave);
      return valor.badge !== centralizado.badge || valor.color !== centralizado.color;
    });
  });

  expect(desalineado).toBe(false);
});

// Change: ba-fix-panel-en-curso-responsable (spec: misTareas/panel-en-curso-filtro-responsable).
// Corrección sobre la primera iteración de este change: el panel "En curso" real es la columna
// kanban EN_CURSO (`.kanban-list[data-status="EN_CURSO"]` / `#EN_CURSO`), no `grillaAsigActivas`
// (ese es el SELGRID del panel "reemplazo" del modal `modal-iniciar`, sin relación con el ticket).
// recargarTareas() (FORM_SCRIPTS.js, línea ~823) intersecta GET_ACTUAL_HORARIOS_DES (quién está
// físicamente trabajando ahora, sin dato de responsable) contra GET_ASIGNACION_DESARROLLADORES (que
// sí filtra por IN_COD_DESARROLLADOR_RESP) antes de pushear las entradas de descanso a
// `listaGeneral` -- que es lo que efectivamente arma las tarjetas de la columna EN_CURSO. Se
// mockean ambos webservices con un fixture propio (en vez de depender de qué desarrollador real
// tiene una tarea en curso ahora mismo en la instancia, dato que cambia constantemente) para
// afirmar determinísticamente qué tarjetas quedan en la columna según el filtro aplicado - mismo
// patrón de mock de respuesta que frame_medios_cobros.spec.js.
const TAREAS_EN_CURSO_FIXTURE = [
  { COD_ASIGNACION_JK3: 900101, NOMBRE_ASIGNACION: 'Descanso de prueba A', ES_DESCANSO: 1, COD_DESARROLLADOR: 900001, COD_DESARROLLADOR_RESP: 900011 },
  { COD_ASIGNACION_JK3: 900102, NOMBRE_ASIGNACION: 'Descanso de prueba B', ES_DESCANSO: 1, COD_DESARROLLADOR: 900002, COD_DESARROLLADOR_RESP: 900012 },
];

function mockearPanelEnCurso(page) {
  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ACTUAL_HORARIOS_DES')) {
      const params = new URLSearchParams(postData);
      const codDesarrollador = params.get('COD_DESARROLLADOR');
      const resultado = TAREAS_EN_CURSO_FIXTURE.filter(
        (t) => !codDesarrollador || String(t.COD_DESARROLLADOR) === codDesarrollador
      );
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado }),
      });
      return;
    }

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')) {
      const params = new URLSearchParams(postData);
      const codDesarrollador = params.get('IN_COD_DESARROLLADOR');
      const codDesarrolladorResp = params.get('IN_COD_DESARROLLADOR_RESP');
      const resultado = TAREAS_EN_CURSO_FIXTURE.filter(
        (t) => (!codDesarrollador || String(t.COD_DESARROLLADOR) === codDesarrollador)
          && (!codDesarrolladorResp || String(t.COD_DESARROLLADOR_RESP) === codDesarrolladorResp)
      );
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado }),
      });
      return;
    }

    await route.continue();
  });
}

// Lee los COD_ASIGNACION_JK3 (parte real de la clave compuesta data-id, ver claveTarea() en
// FORM_SCRIPTS.js) de las tarjetas actualmente renderizadas en la columna kanban EN_CURSO.
function codsEnColumnaEnCurso(page) {
  return page.locator('.kanban-list[data-status="EN_CURSO"] .kanban-card').evaluateAll(
    (cards) => cards.map((c) => Number(c.dataset.id.split('::')[0]))
  );
}

async function limpiarSelectDesarrollador(page, id) {
  await page.locator(`#${id}`).evaluate((el) => { el.value = ''; });
  await page.locator(`#${id}_JKSEARCH`).fill('');
}

test('columna kanban "EN CURSO" filtrada solo por Desarrollador Responsable muestra únicamente las tareas de ese responsable', async ({ page }) => {
  mockearPanelEnCurso(page);
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  await limpiarSelectDesarrollador(page, 'CONTROL_FORM_17042370');
  await page.evaluate(() => {
    JKSelectInstances['CONTROL_FORM_17042369'].selectItem(900011, 'Responsable de prueba');
  });

  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect.poll(() => codsEnColumnaEnCurso(page), {
    message: 'esperando que la columna EN_CURSO se repinte intersectando por Desarrollador Responsable',
  }).toEqual([900101]);
});

test('columna kanban "EN CURSO" filtrada solo por Desarrollador sigue mostrando únicamente la entrada de ese desarrollador (regresión)', async ({ page }) => {
  mockearPanelEnCurso(page);
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  await page.evaluate(() => {
    JKSelectInstances['CONTROL_FORM_17042370'].selectItem(900002, 'Desarrollador de prueba B');
  });

  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect.poll(() => codsEnColumnaEnCurso(page), {
    message: 'esperando que la columna EN_CURSO se repinte filtrada por Desarrollador',
  }).toEqual([900102]);
});

test('columna kanban "EN CURSO" sin ningún filtro de desarrollador aplicado muestra las entradas activas de todos los desarrolladores', async ({ page }) => {
  mockearPanelEnCurso(page);
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  await limpiarSelectDesarrollador(page, 'CONTROL_FORM_17042370');

  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect.poll(() => codsEnColumnaEnCurso(page), {
    message: 'esperando que la columna EN_CURSO muestre las entradas activas de todos los desarrolladores',
  }).toHaveLength(2);
  expect(await codsEnColumnaEnCurso(page)).toEqual(expect.arrayContaining([900101, 900102]));
});

// Change: ba-fix-campo-responsable-mistareas (spec: misTareas/filtro-desarrollador-admin). El panel
// "En curso" (tests de arriba) ya queda cubierto filtrando por Desarrollador Responsable -- este
// caso completa la verificación para el Kanban principal (todas las columnas), contra datos reales
// (no mockeados), confirmando que ambos quedan consistentes con el mismo criterio
// (COD_DESARROLLADOR_RESP).
test('filtrar por "Desarrollador responsable" deja el Kanban principal (todas las columnas) mostrando solo tareas de ese responsable', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  const llamadas = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
  await limpiarSelectDesarrollador(page, 'CONTROL_FORM_17042370');
  await page.evaluate((cod) => {
    JKSelectInstances['CONTROL_FORM_17042369'].selectItem(cod, 'Responsable de prueba');
  }, COD_DESARROLLADOR_RESP_6166);

  await page.locator('#BTN_BUSCAR_FILTROS').click();

  await expect.poll(() => llamadas.length, {
    message: 'esperando la llamada a GET_ASIGNACION_DESARROLLADORES disparada por el filtro de responsable',
  }).toBeGreaterThan(0);
  expect(Number(llamadas[llamadas.length - 1].get('IN_COD_DESARROLLADOR_RESP'))).toBe(COD_DESARROLLADOR_RESP_6166);

  const codsResp = await page.evaluate(() =>
    Object.values(window.tareasMap || {}).map((t) => Number(t.COD_DESARROLLADOR_RESP))
  );
  test.skip(codsResp.length === 0, 'No hay tareas visibles para este responsable en el tablero real ahora mismo.');
  expect(codsResp.every((c) => c === COD_DESARROLLADOR_RESP_6166)).toBe(true);
});

// Change: ba-fix-descanso-activo-finalizar-directo (spec: misTareas/preservar-descanso-activo-
// finalizar-directo). Cubre que modoFinalizarDirecto (arrastrar una tarea ajena a EN_CURSO directo
// a una columna terminal) nunca cierra ni reemplaza la tarea de descanso activa del desarrollador
// -- la deja exactamente como estaba, timer incluido -- y nunca muestra el selector "Motivo de
// pausa", haya o no un descanso activo. SET_TAREA_HORARIOS_DESA recibe IN_PRESERVAR_DESCANSO_ACTIVO
// (1 en este flujo, 0 explícito en "Iniciar tarea", que sigue cerrando el descanso como antes).

async function hayDescansoActivoEnCurso(page) {
  return page.evaluate(() => {
    return Array.isArray(window.tareaActiva)
      && window.tareaActiva.some((t) => t.ES_DESCANSO === 1 || t.ES_DESCANSO === true);
  });
}

// `iniciarDescansoComoUnicaActiva` fuerza primero `asegurarCantidadDeActivas(page, 1)` asumiendo
// que esa única activa es una tarea de TRABAJO (la arrastra fuera de EN_CURSO para abrir el
// descanso) - si el tablero real ya queda con un descanso como esa única activa (herencia de un
// test previo de esta misma suite, p.ej. "completar el flujo con una tarea de descanso elegida"),
// ese arrastre intenta mover la propia tarjeta de descanso fuera de EN_CURSO, lo cual está
// bloqueado por misTareas/bloqueo-mover-descanso-activo -- modal-detener nunca abre y el helper
// falla. Acá no hace falta forzar nada si ya hay un descanso activo (cualquiera sea la cantidad de
// activas): se verifica el estado real primero y solo se inicia uno nuevo si hace falta.
async function asegurarDescansoActivo(page) {
  if (await hayDescansoActivoEnCurso(page)) return;
  await iniciarDescansoComoUnicaActiva(page);
}

test('arrastrar una tarea ajena a EN_CURSO directo a columna terminal con un descanso activo lo deja intacto (nunca cierra ni reemplaza)', async ({ page }) => {
  await abrirMisTareas(page);
  await asegurarDescansoActivo(page);

  const descansoAntes = await page.evaluate(() => {
    const d = Array.isArray(window.tareaActiva) && window.tareaActiva.find((t) => t.ES_DESCANSO === 1 || t.ES_DESCANSO === true);
    return d ? { cod: d.COD_ASIGNACION_JK3, horarioInicio: d.HORARIO_INICIO } : null;
  });
  expect(descansoAntes).toBeTruthy();

  let tarjeta = null;
  for (const status of COLUMNAS_ORIGEN_NO_EN_CURSO) {
    tarjeta = await tarjetaConAvance(page, status, (a) => a < 100);
    if (tarjeta) break;
  }
  test.skip(!tarjeta, 'No hay ninguna tarea fuera de EN_CURSO con avance <100% en el tablero real ahora mismo.');

  const llamadasIniciar = capturarLlamadaWebservice(page, 'SET_TAREA_HORARIOS_DESA');
  const llamadasDescanso = capturarLlamadaWebservice(page, 'SET_DESCANSO_HORARIOS_DESA');
  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjeta.locator,
    columnaKanban(page, 'FINALIZA DESARROLLO'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );

  // El selector "Motivo de pausa" nunca se muestra en modoFinalizarDirecto, haya o no descanso activo.
  await expect(page.locator('#CONTROL_FORM_17042416')).toBeHidden();
  await fijarPorcentajeAvance(page, 100);

  await modalDetener.locator('#CONTROL_FORM_17042411').click();

  await expect.poll(() => llamadasDescanso.length, {
    message: 'esperando la llamada a SET_DESCANSO_HORARIOS_DESA',
  }).toBeGreaterThan(0);
  expect(llamadasIniciar.length).toBeGreaterThan(0);
  expect(llamadasIniciar[0].get('IN_PRESERVAR_DESCANSO_ACTIVO')).toBe('1');
  expect(llamadasDescanso[0].has('COD_ASIGNACION_JK3_PAUSA')).toBe(false);
  await expect(modalDetener).toBeHidden();

  // Tras recargar, la misma tarea de descanso sigue activa con el mismo HORARIO_INICIO - nunca se
  // cerró ni se reemplazó (misTareas/preservar-descanso-activo-finalizar-directo).
  await page.reload({ waitUntil: 'networkidle' });
  const descansoDespues = await page.evaluate((codEsperado) => {
    const d = Array.isArray(window.tareaActiva) && window.tareaActiva.find((t) => String(t.COD_ASIGNACION_JK3) === String(codEsperado));
    return d ? { cod: d.COD_ASIGNACION_JK3, horarioInicio: d.HORARIO_INICIO } : null;
  }, descansoAntes.cod);
  expect(descansoDespues).toBeTruthy();
  expect(descansoDespues.horarioInicio).toBe(descansoAntes.horarioInicio);
});

test('iniciar una tarea desde "Por iniciar" con un descanso activo sigue cerrando el descanso (regresión)', async ({ page }) => {
  await abrirMisTareas(page);
  await asegurarDescansoActivo(page);

  const codDescansoActivo = await page.evaluate(() => {
    const d = Array.isArray(window.tareaActiva) && window.tareaActiva.find((t) => t.ES_DESCANSO === 1 || t.ES_DESCANSO === true);
    return d ? d.COD_ASIGNACION_JK3 : null;
  });
  expect(codDescansoActivo).toBeTruthy();

  const llamadasIniciar = capturarLlamadaWebservice(page, 'SET_TAREA_HORARIOS_DESA');
  await iniciarUnaTareaDesdePorIniciar(page);

  await expect.poll(() => llamadasIniciar.length, {
    message: 'esperando la llamada a SET_TAREA_HORARIOS_DESA',
  }).toBeGreaterThan(0);
  expect(llamadasIniciar[0].get('IN_PRESERVAR_DESCANSO_ACTIVO')).toBe('0');

  // "Iniciar tarea" sí es un cambio real de foco: el descanso que estaba activo se cierra, a
  // diferencia de modoFinalizarDirecto (test de arriba).
  await page.reload({ waitUntil: 'networkidle' });
  const siguesActivo = await page.evaluate((cod) => {
    return Array.isArray(window.tareaActiva) && window.tareaActiva.some((t) => String(t.COD_ASIGNACION_JK3) === String(cod));
  }, codDescansoActivo);
  expect(siguesActivo).toBe(false);
});

// Fallback (Etapa 3 / Decisión 4 de design.md): si por algún bug ya no hay ninguna tarea de
// descanso activa en EN_CURSO al momento del arrastre, modoFinalizarDirecto vuelve a exigir el
// selector "Motivo de pausa" -- único caso en que CASO 3 lo muestra -- para no dejar al
// desarrollador en cero tareas/descanso activo en silencio.
test('arrastrar una tarea ajena a EN_CURSO directo a columna terminal sin ningún descanso activo exige elegir tarea de reemplazo antes de confirmar', async ({ page }) => {
  await abrirMisTareas(page);

  test.skip(await hayDescansoActivoEnCurso(page), 'Hay un descanso activo en el tablero real ahora mismo; este caso de control requiere que no lo haya.');

  let tarjeta = null;
  for (const status of COLUMNAS_ORIGEN_NO_EN_CURSO) {
    tarjeta = await tarjetaConAvance(page, status, (a) => a < 100);
    if (tarjeta) break;
  }
  test.skip(!tarjeta, 'No hay ninguna tarea fuera de EN_CURSO con avance <100% en el tablero real ahora mismo.');

  const llamadasDescanso = capturarLlamadaWebservice(page, 'SET_DESCANSO_HORARIOS_DESA');
  const modalDetener = page.locator('#modal-detener');
  await arrastrarHastaQue(
    page,
    () => tarjeta.locator,
    columnaKanban(page, 'FINALIZA DESARROLLO'),
    () => expect(modalDetener).toBeVisible({ timeout: 3000 })
  );

  // Caso anómalo: sin ningún descanso activo, el selector SÍ se muestra y es obligatorio (a
  // diferencia del caso normal, cubierto arriba, donde siempre queda oculto).
  await expect(page.locator('#CONTROL_FORM_17042416')).toBeVisible();
  await fijarPorcentajeAvance(page, 100);

  await modalDetener.locator('#CONTROL_FORM_17042411').click();

  await expect(page.getByText('Debes seleccionar un motivo de descanso')).toBeVisible();
  await expect(modalDetener).toBeVisible(); // sigue abierto: no se confirmó
  expect(llamadasDescanso.length).toBe(0);

  const filaDescanso = page.locator('#grillaselectasig tbody tr').first();
  await expect(filaDescanso).toBeVisible();
  // El evento SeleccionFila lo dispara la celda SEL (primera columna, checkbox), no la fila
  // entera - mismo patrón que el resto de la suite.
  await filaDescanso.locator('td').first().click();
  const codElegido = await page.locator('#txtcodasignacionjk3').inputValue();

  await modalDetener.locator('#CONTROL_FORM_17042411').click();

  await expect.poll(() => llamadasDescanso.length, {
    message: 'esperando la llamada a SET_DESCANSO_HORARIOS_DESA',
  }).toBeGreaterThan(0);
  expect(llamadasDescanso[0].get('COD_ASIGNACION_JK3_PAUSA')).toBe(codElegido);
  await expect(modalDetener).toBeHidden();
});

// =====================================================================
// Change: ba-busqueda-deeplink-mistareas (misTareas/busqueda-tiempo-real-tareas,
// misTareas/deeplink-detalle-tarea). Barra de búsqueda en tiempo real sobre window.tareasMap (sin
// consulta nueva al servidor) y deep-link ?detalleT=<COD_ASIGNACION_JK3>.
// =====================================================================

test('tipear en la barra de búsqueda filtra las tarjetas visibles del kanban', async ({ page }) => {
  await abrirMisTareas(page);

  const totalInicial = await page.locator('.kanban-card').count();
  test.skip(totalInicial === 0, 'No hay tareas en el tablero real ahora mismo para buscar.');

  const nombreTarea = await page.evaluate(() => {
    const valores = Object.values(window.tareasMap || {});
    const conNombre = valores.find((t) => t && t.NOMBRE_ASIGNACION && t.NOMBRE_ASIGNACION.trim().length >= 3);
    return conNombre ? conNombre.NOMBRE_ASIGNACION : null;
  });
  test.skip(!nombreTarea, 'Ninguna tarea cargada tiene NOMBRE_ASIGNACION utilizable como término de búsqueda.');

  const termino = nombreTarea.trim().slice(0, 3);

  await page.locator('#barraBusquedaMisTareas').fill(termino);

  await expect.poll(async () => {
    const nombres = await page.locator('.kanban-card .nombre-tarea').allTextContents();
    return nombres.length > 0 && nombres.every((n) => n.toLowerCase().includes(termino.toLowerCase()));
  }, { message: 'esperando que el tablero quede filtrado por el término tipeado' }).toBe(true);
});

test('vaciar la barra de búsqueda restaura el listado completo del kanban', async ({ page }) => {
  await abrirMisTareas(page);

  const totalInicial = await page.locator('.kanban-card').count();
  test.skip(totalInicial === 0, 'No hay tareas en el tablero real ahora mismo.');

  // Término que no matchea ninguna tarea real - vacía el tablero filtrado.
  await page.locator('#barraBusquedaMisTareas').fill('xyz-termino-sin-coincidencias-posibles-9999');
  await expect.poll(() => page.locator('.kanban-card').count(), {
    message: 'esperando que el filtro deje el tablero sin tarjetas visibles',
  }).toBe(0);

  await page.locator('#barraBusquedaMisTareas').fill('');

  await expect.poll(() => page.locator('.kanban-card').count(), {
    message: 'esperando que el tablero vuelva a mostrar las tareas tras vaciar la búsqueda',
  }).toBeGreaterThan(0);
});

// Change: ba-mistareas-filtro-proceso-sistema-limpiar (misTareas/busqueda-tiempo-real-tareas).
test('presionar "Limpiar" vacía la barra de búsqueda y restaura el listado completo del tablero', async ({ page }) => {
  await abrirMisTareas(page);

  const totalInicial = await page.locator('.kanban-card').count();
  test.skip(totalInicial === 0, 'No hay tareas en el tablero real ahora mismo.');

  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  await page.locator('#barraBusquedaMisTareas').fill('xyz-termino-sin-coincidencias-posibles-9999');
  await expect.poll(() => page.locator('.kanban-card').count(), {
    message: 'esperando que el filtro deje el tablero sin tarjetas visibles',
  }).toBe(0);

  await page.locator('#BTN_LIMPIAR_FILTROS').click();

  await expect(page.locator('#barraBusquedaMisTareas')).toHaveValue('');
  await expect.poll(() => page.locator('.kanban-card').count(), {
    message: 'esperando que el tablero vuelva a mostrar las tareas tras presionar Limpiar',
  }).toBeGreaterThan(0);
});

// Change: ba-simplificar-estado-vacio-contadores-mistareas (misTareas/estado-vacio-kanban,
// misTareas/contador-dinamico-columna-kanban).
test('el estado vacío por filtro sin coincidencias usa p-3 y el mensaje corto "Sin resultados" con icono', async ({ page }) => {
  await abrirMisTareas(page);

  const totalInicial = await page.locator('.kanban-card').count();
  test.skip(totalInicial === 0, 'No hay tareas en el tablero real ahora mismo para buscar.');

  await page.locator('#barraBusquedaMisTareas').fill('xyz-termino-sin-coincidencias-posibles-9999');
  await expect.poll(() => page.locator('.kanban-card').count(), {
    message: 'esperando que el filtro deje el tablero sin tarjetas visibles',
  }).toBe(0);

  const mensajesVacios = page.locator('.kanban-empty-msg');
  await expect(mensajesVacios.first()).toBeVisible();
  const cantidadColumnas = await page.locator('#board .col').count();
  await expect(mensajesVacios).toHaveCount(cantidadColumnas);

  for (const mensaje of await mensajesVacios.all()) {
    await expect(mensaje).toHaveClass(/\bp-3\b/);
    await expect(mensaje).not.toHaveClass(/\bp-5\b/);
    await expect(mensaje.locator('.icon-eye-off')).toBeVisible();
    await expect(mensaje).toContainText('Sin resultados');
  }
});

test('admin filtra por código de tarea: las columnas sin esa tarea muestran "Sin tareas" con p-3 e icono', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  await page.locator('#BTN_FILTROS').click();
  await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

  const primeraTarjeta = page.locator('.kanban-card').first();
  await expect(primeraTarjeta).toBeVisible();
  const claveTarjeta = await primeraTarjeta.getAttribute('data-id');
  const codigoTarea = await codRealDeClave(page, claveTarjeta);

  await page.locator('#INPUT_COD_TAREA_FILTRO').fill(codigoTarea);
  await page.locator('#BTN_BUSCAR_FILTROS').click();
  await expect(page.locator('.kanban-card')).toHaveCount(1);

  const columnasVacias = page.locator('#board .col').filter({ hasNot: page.locator('.kanban-card') });
  const cantidadVacias = await columnasVacias.count();
  test.skip(cantidadVacias === 0, 'Las columnas del tablero no quedaron vacías con este dataset real.');

  for (const columna of await columnasVacias.all()) {
    const mensaje = columna.locator('.kanban-empty-msg');
    await expect(mensaje).toHaveClass(/\bp-3\b/);
    await expect(mensaje).not.toHaveClass(/\bp-5\b/);
    await expect(mensaje).toHaveText('Sin tareas');
  }
});

test('tipear en la barra de búsqueda deja una sola tarjeta visible en una columna con varias: su badge muestra 1 y vuelve al total al limpiar', async ({ page }) => {
  await abrirMisTareas(page);

  const columnas = await page.locator('#board .col').all();
  let columnaElegida = null;
  let totalOriginal = null;
  let codigoUnico = null;

  for (const columna of columnas) {
    const cantidad = await columna.locator('.kanban-list > .kanban-card').count();
    if (cantidad < 2) continue;
    const primeraClave = await columna.locator('.kanban-list > .kanban-card').first().getAttribute('data-id');
    const cod = await codRealDeClave(page, primeraClave);
    if (!cod) continue;
    columnaElegida = columna;
    totalOriginal = cantidad;
    codigoUnico = cod;
    break;
  }
  test.skip(!columnaElegida, 'No hay ninguna columna con 2 o más tareas en el tablero real ahora mismo.');

  await page.locator('#barraBusquedaMisTareas').fill(`D-${codigoUnico}`);

  await expect.poll(() => columnaElegida.locator('.kanban-list > .kanban-card').count(), {
    message: 'esperando que el filtro deje una sola tarjeta visible en la columna elegida',
  }).toBe(1);
  await expect(columnaElegida.locator('.badge-count')).toHaveText('1');

  await page.locator('#barraBusquedaMisTareas').fill('');

  await expect.poll(() => columnaElegida.locator('.kanban-list > .kanban-card').count(), {
    message: 'esperando que la columna vuelva a mostrar el total original tras limpiar el filtro',
  }).toBe(totalOriginal);
  await expect(columnaElegida.locator('.badge-count')).toHaveText(String(totalOriginal > 99 ? '+99' : totalOriginal));
});

test('deep-link ?detalleT=<código existente> abre automáticamente el detalle de esa tarea', async ({ page }) => {
  // Primero abre el tablero sin query para relevar un código real ya cargado en esta instancia.
  await abrirMisTareas(page);
  const tarea = await page.evaluate(() => {
    const valores = Object.values(window.tareasMap || {});
    const conCodigo = valores.find((t) => t && t.COD_ASIGNACION_JK3);
    return conCodigo ? { codigo: conCodigo.COD_ASIGNACION_JK3, nombre: conCodigo.NOMBRE_ASIGNACION } : null;
  });
  test.skip(!tarea, 'No hay ninguna tarea cargada en el tablero real para armar el deep-link.');

  await abrirMisTareasConQuery(page, `detalleT=${tarea.codigo}`);

  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  await expect(
    page.locator('#modal-detalle-tarea > .modal-dialog > .modal-content > .modal-header > .modal-title')
  ).toContainText(`#D-${tarea.codigo}`);
});

test('deep-link ?detalleT=<código inexistente> carga el tablero normalmente sin error visible', async ({ page }) => {
  const codigoInexistente = 999999999;

  await abrirMisTareasConQuery(page, `detalleT=${codigoInexistente}`);

  await expect(page.locator('#modal-detalle-tarea')).toBeHidden();
  await expect(page.locator('#board')).toBeVisible();
});

// =====================================================================
// Change: ba-agendar-eventos-tareas (ver openspec/changes/ba-agendar-eventos-tareas). Cubre
// misTareas/agendar-evento-tarea: botón "Agendar" en el panel de acciones del detalle de tarea,
// visible/oculto según estado, y la modal con el iframe a agendaEventoTickets scopeado a la tarea.
// El flujo de grabado real (COD_ASIGNACION_JK3 seteado/COD_RECLAMO nulo) ya lo cubre
// agendaEventoTickets.spec.js ("agendar un evento nuevo: ticket vs. tarea") -- no se repite acá
// porque implicaría manejar el iframe embebido, y el código que corre adentro es el mismo sea
// quien sea que lo embeba.
// Nota: a diferencia de otros tests de este archivo que leen `window.tareasMap` con
// `abrirMisTareas` (credenciales default/BAUTISTAR) y después aplican el deep-link con
// `abrirMisTareasConQuery` (credenciales admin), acá se usa la MISMA sesión admin para las dos
// cosas -- BAUTISTAR y admin pueden ver tableros distintos (filtro por desarrollador, lazy loading
// por columna), así que un código sacado de un tablero puede no estar todavía cargado en
// `window.tareasMap` del otro, y el deep-link silenciosamente no abre nada (mismo comportamiento
// que "código inexistente" -- así se manifestó en la primera corrida de este spec).
test('botón "Agendar" en una tarea en curso abre la modal con el iframe scopeado a esa tarea', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const tarea = await page.evaluate(() => {
    const ESTADOS_FINAL = ['FINALIZADA', 'FINALIZA DESARROLLO', 'ARCHIVADO'];
    const valores = Object.values(window.tareasMap || {});
    const enCurso = valores.find((t) => t && t.COD_ASIGNACION_JK3
      && !ESTADOS_FINAL.includes((t.ESTADO_ASIGNACION || '').replaceAll('_', ' ').toUpperCase()));
    return enCurso ? { codigo: enCurso.COD_ASIGNACION_JK3 } : null;
  });
  test.skip(!tarea, 'No hay ninguna tarea en curso (no finalizada/archivada) en el tablero real para probar el botón "Agendar".');

  const urlActual = new URL(page.url());
  urlActual.searchParams.set('detalleT', tarea.codigo);
  await page.goto(urlActual.toString(), { waitUntil: 'networkidle' });
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

  const botonAgendar = page.locator('#btnAgendarTarea');
  await expect(botonAgendar).toBeVisible();
  await botonAgendar.click();

  await expect(page.locator('#modal-agenda-tarea')).toBeVisible();
  await expect(page.locator('#frameAgendaTarea')).toHaveAttribute(
    'src', `/abm/agendaEventoTickets?modoAbm=1&nroTarea=${tarea.codigo}`
  );
});

test('botón "Agendar" no se muestra en el detalle de una tarea finalizada/archivada', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const tarea = await page.evaluate(() => {
    const ESTADOS_FINAL = ['FINALIZADA', 'FINALIZA DESARROLLO', 'ARCHIVADO'];
    const valores = Object.values(window.tareasMap || {});
    const finalizada = valores.find((t) => t && t.COD_ASIGNACION_JK3
      && ESTADOS_FINAL.includes((t.ESTADO_ASIGNACION || '').replaceAll('_', ' ').toUpperCase()));
    return finalizada ? { codigo: finalizada.COD_ASIGNACION_JK3 } : null;
  });
  test.skip(!tarea, 'No hay ninguna tarea finalizada/archivada cargada en el tablero real para probar que el botón se oculta.');

  const urlActual = new URL(page.url());
  urlActual.searchParams.set('detalleT', tarea.codigo);
  await page.goto(urlActual.toString(), { waitUntil: 'networkidle' });
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  await expect(page.locator('#btnAgendarTarea').locator('xpath=..')).toBeHidden();
});

// =====================================================================
// Change: ba-mistareas-encurso-filtro-limite-permisos (specs: misTareas/filtro-desarrollador-admin,
// misTareas/validacion-dueno-tarea). (a) y (b) -- EN_CURSO respetando codDesarrolladorFiltro (un
// desarrollador puntual, o "todos" sin filtro) -- ya quedan cubiertas por los tests de
// mockearPanelEnCurso de ba-fix-panel-en-curso-responsable más arriba ("columna kanban EN CURSO
// filtrada solo por Desarrollador..." y "...sin ningún filtro..."): usan el mismo
// GET_ACTUAL_HORARIOS_DES con COD_DESARROLLADOR opcional que este change introdujo. Acá se cubren
// (c)/(d): que el límite de tareas en curso (cantidadTareasEnCursoPermitidas) se siga evaluando
// contra las activas del propio desarrollador dueño (codDesarrollador), nunca contra el total
// combinado de la vista "todos" (design.md - Decisión 3).
//
// Se invoca evaluarVisibilidadPanelReemplazo() directamente (mismo patrón de otras suites de este
// archivo que llaman funciones del evento vía page.evaluate, ej. cambiarEstadoTarea en
// crearYArchivarTareaPropiaAdmin) en vez de simular el drag completo: es la única función que decide
// el bloqueo por límite, y fijar su entrada (tareaActiva/window.tareasActivasLista,
// cantidadTareasEnCursoPermitidas) a mano evita depender de cuántas tareas reales tiene el
// desarrollador de prueba en curso ahora mismo en la instancia.

async function evaluarLimiteConFixture(page, { limite, activasPropias, activasAjenas }) {
  return page.evaluate(({ limite, activasPropias, activasAjenas }) => {
    const propias = Array.from({ length: activasPropias }, (_, i) => ({
      COD_ASIGNACION_JK3: 800000 + i,
      COD_DESARROLLADOR_TAREA: codDesarrollador,
    }));
    const ajenas = Array.from({ length: activasAjenas }, (_, i) => ({
      COD_ASIGNACION_JK3: 810000 + i,
      COD_DESARROLLADOR_TAREA: 999999, // cualquier desarrollador distinto del propio
    }));

    cantidadTareasEnCursoPermitidas = limite;
    window.tareasActivasLista = [...propias, ...ajenas];
    tareaActiva = window.tareasActivasLista;

    evaluarVisibilidadPanelReemplazo();
  }, { limite, activasPropias, activasAjenas });
}

// El panel vive dentro de modal-iniciar (oculto salvo que el modal esté abierto), así que
// toBeVisible()/toBeHidden() de Playwright (que consideran la cadena de ancestros) siempre darían
// "hidden" acá sin abrir ese modal. evaluarVisibilidadPanelReemplazo() sólo alterna el `display`
// inline del propio elemento vía jQuery .show()/.hide() -- se verifica esa propiedad calculada
// puntual (no heredada de ancestros) en vez de la visibilidad visual completa.
function panelReemplazo(page) {
  return page.locator('#CONTROL_FORM_17042426').locator('xpath=..');
}

test('en su límite de tareas en curso, el desarrollador queda bloqueado aunque la vista combinada mezcle tareas de otros desarrolladores', async ({ page }) => {
  await abrirMisTareas(page);

  // Propias = límite (2 de 2): bloqueado para el propio dueño, sin que importe cuántas ajenas
  // (vista combinada "todos") haya mezcladas en la misma lista.
  await evaluarLimiteConFixture(page, { limite: 2, activasPropias: 2, activasAjenas: 3 });

  await expect(panelReemplazo(page)).toHaveCSS('display', 'block');
});

test('por debajo del límite, el desarrollador no queda bloqueado por tareas en curso de otros desarrolladores en la vista combinada', async ({ page }) => {
  await abrirMisTareas(page);

  // Propias = 1, límite = 2: no bloqueado, aunque la vista combinada traiga varias ajenas más.
  await evaluarLimiteConFixture(page, { limite: 2, activasPropias: 1, activasAjenas: 3 });

  await expect(panelReemplazo(page)).toHaveCSS('display', 'none');
});

test('sin ninguna tarea ajena mezclada, el límite se sigue evaluando igual contra las propias (regresión de vista no-admin)', async ({ page }) => {
  await abrirMisTareas(page);

  await evaluarLimiteConFixture(page, { limite: 1, activasPropias: 1, activasAjenas: 0 });
  await expect(panelReemplazo(page)).toHaveCSS('display', 'block');

  await evaluarLimiteConFixture(page, { limite: 2, activasPropias: 1, activasAjenas: 0 });
  await expect(panelReemplazo(page)).toHaveCSS('display', 'none');
});

// Change: ba-unificar-paneles-agenda-mistareas-detalleticket (ver openspec/changes/
// ba-unificar-paneles-agenda-mistareas-detalleticket). Cubre, sobre el modal de detalle de tarea de
// 170421183-misTareas:
//   - misTareas/panel-otras-tareas-estilo-consistente: header de "Otras tareas del ticket" con
//     ícono propio (icon-list) y, cuando no hay tareas asociadas, el mensaje "No hay otras tareas
//     asociadas al ticket." en el header del panel (#otras-tareas-sin-info) -- no en el body.
//   - misTareas/panel-agenda-planificacion-tarea: panel "Agenda / planificación" filtrado por
//     COD_ASIGNACION_JK3 de la tarea abierta, SIN depender de que la tarea tenga ticket asociado
//     (ver 5.3.d/5.3.g en tasks.md -- la tarea de este fixture no tiene NRO_TICKET).
// Se mockean GET_ASIGNACION_DESARROLLADORES (arma la tarjeta kanban), PROC_GET_TAREAS_ASOCIADAS y
// PROC_GET_AGENDAS_TICKET_ADMIN (ambos invocados al abrir el modal de detalle) con un fixture
// propio, mismo patrón de mock de respuesta que mockearPanelEnCurso más arriba.
const COD_ASIGNACION_FIXTURE_PANELES = 900301;

function mockearPanelesDetalleTarea(page, { otrasTareas = [], agendas = [] } = {}) {
  const tareaFixture = {
    COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
    COD_ASIGNACION_JK3: COD_ASIGNACION_FIXTURE_PANELES,
    NOMBRE_ASIGNACION: 'Test PW paneles columna derecha',
    ESTADO_ASIGNACION: 'INICIADA',
    NRO_TICKET: null, // a propósito: la tarea NO tiene ticket asociado (ver 5.3.d/5.3.g)
    FECHA_COMPROMISO: null,
    HORARIO_INICIO: null,
    HORARIO_FIN: null,
    HORAS_TRABAJADAS: '0:00',
    AVANCE: 0,
    DESCRIPCION: 'Fixture de test',
    PRIORIDAD: 2,
    ES_ACTUAL: 0,
    ORDEN_KANBAN: 1,
    HORAS_ESTIMADAS: 1,
    FECHA_HORA_CREA: '2026-10-22T10:00:00',
    DESARROLLADOR_CREA: 'BAUTISTAR',
    DESARROLLADOR_ACTUAL: 'BAUTISTAR',
    COLOR_PERFIL_JK_ACTUAL: '#3B82F6',
    DESARROLLADOR_MOD: 'BAUTISTAR',
    COD_DESARROLLADOR_ACTUAL: Number(COD_DESARROLLADOR_VALIDO),
    ES_DESCANSO: 0,
    COD_TIPO_ASIGNACION_JK3: null,
    NOMBRE_TIPO_ASIGNACION: null,
    COD_PROCESO_SISTEMA: null,
    PROCESO: null,
    COD_EMPRESA: null,
    RAZON_SOCIAL: null,
    COD_DESARROLLADOR_RESP: Number(COD_DESARROLLADOR_VALIDO),
    DESARROLLADOR_RESP: 'BAUTISTAR',
    CON_DEP_ACTIVAS: 0,
    CON_DEP: 0,
    MENSAJE_SIN_LEER: 0,
  };

  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [tareaFixture] }),
      });
      return;
    }

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_GET_TAREAS_ASOCIADAS')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: otrasTareas }),
      });
      return;
    }

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_GET_AGENDAS_TICKET_ADMIN')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: agendas }),
      });
      return;
    }

    await route.continue();
  });
}

async function abrirDetalleTareaFixture(page) {
  const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_PANELES}::"]`);
  await expect(card).toBeVisible();
  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
}

test.describe('modal de detalle de tarea: panel "Otras tareas del ticket" y panel "Agenda / planificación"', () => {
  test('header de "Otras tareas del ticket" tiene ícono propio y, sin tareas asociadas, el mensaje vacío aparece en el header', async ({ page }) => {
    await mockearPanelesDetalleTarea(page, { otrasTareas: [], agendas: [] });
    await abrirMisTareas(page);
    await abrirDetalleTareaFixture(page);

    await expect(page.locator('#CONTROL_FORM_17042386-TITLE i.icon-list')).toBeVisible();
    const sinInfo = page.locator('#otras-tareas-sin-info');
    await expect(sinInfo).toBeVisible();
    await expect(sinInfo).toHaveText('No hay otras tareas asociadas al ticket.');
    // El mensaje va en el header, no en el body (ver nota de la task 2.2 en tasks.md).
    await expect(page.locator('#lista-pendientes')).toBeEmpty();
  });

  test('con otras tareas asociadas, el header oculta el mensaje vacío y el body lista las tareas', async ({ page }) => {
    await mockearPanelesDetalleTarea(page, {
      otrasTareas: [{
        COD_ASIGNACION_JK3: 900302,
        NOMBRE: 'Otra tarea del mismo ticket',
        RESPONSABLE: 'Bautista Rodriguez',
        ESTADO_ASIGNACION: 'INICIADA',
        HORAS_ESTIMADAS: 1,
        COLOR_PERFIL_JK: '#3B82F6',
        COD_DESARROLLADOR: 999,
      }],
      agendas: [],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaFixture(page);

    await expect(page.locator('#otras-tareas-sin-info')).toBeHidden();
    await expect(page.locator('#lista-pendientes')).toContainText('Otra tarea del mismo ticket');
  });

  test('panel "Agenda / planificación" lista agendas filtradas por la tarea aunque no tenga ticket asociado', async ({ page }) => {
    await mockearPanelesDetalleTarea(page, {
      otrasTareas: [],
      agendas: [{
        ESTA_AGENDADO: 1,
        COD_EVENTO: 1,
        COD_AGENDA: 1,
        EVENTO: 'Reunión de seguimiento',
        FECHA_EVENTO: '2026-10-25T10:00:00',
        FECHA_HASTA: '2026-10-25T11:00:00',
        TODO_DIA: 0,
        USUARIO_AGENDA: 'Bautista Rodriguez',
        COD_ASIGNACION_JK3: COD_ASIGNACION_FIXTURE_PANELES,
        COLOR_PERFIL_JK: '#FF5722',
      }],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaFixture(page);

    const panelAgenda = page.locator('#panel-agenda-tarea');
    await expect(panelAgenda).toBeVisible();
    await expect(panelAgenda.locator('#agenda-contador')).toContainText('1 actual');
    const fila = panelAgenda.locator('#agenda-lista > div').first();
    await expect(fila).toContainText('Bautista Rodriguez');
    await expect(fila.locator('.rounded-circle')).toHaveText('BR');
  });

  // Change: ba-unificar-avatar-perfil-procs. PROC_GET_AGENDAS_TICKET_ADMIN/PROC_GET_TAREAS_ASOCIADAS
  // agregan FOTO_USUARIO -- cargarInformacionAgenda()/cargarPendientes() priorizan la foto sobre
  // color+iniciales.
  test('panel "Agenda / planificación" muestra la imagen cuando la fila trae FOTO_USUARIO', async ({ page }) => {
    await mockearPanelesDetalleTarea(page, {
      otrasTareas: [],
      agendas: [{
        ESTA_AGENDADO: 1,
        COD_EVENTO: 1,
        COD_AGENDA: 1,
        EVENTO: 'Reunión de seguimiento',
        FECHA_EVENTO: '2026-10-25T10:00:00',
        FECHA_HASTA: '2026-10-25T11:00:00',
        TODO_DIA: 0,
        USUARIO_AGENDA: 'Bautista Rodriguez',
        COD_ASIGNACION_JK3: COD_ASIGNACION_FIXTURE_PANELES,
        COLOR_PERFIL_JK: '#FF5722',
        FOTO_USUARIO: '/uploads/perfiles/170421-foto.jpg',
      }],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaFixture(page);

    const fila = page.locator('#panel-agenda-tarea #agenda-lista > div').first();
    await expect(fila.locator('img')).toHaveAttribute('src', '/uploads/perfiles/170421-foto.jpg');
    await expect(fila.locator('.rounded-circle')).not.toContainText('BR');
  });

  // NRO_TICKET propio distinto de null -- a diferencia de mockearPanelesDetalleTarea (fixture
  // compartida con NRO_TICKET: null), cargarPendientes() corta temprano si `codReclamo` es falsy
  // (ver verDetalleTarea: codReclamo = tarea.NRO_TICKET ? ... : "") y nunca pide
  // PROC_GET_TAREAS_ASOCIADAS -- mock propio para no depender de esa combinación.
  test('panel "Otras tareas del ticket" muestra la imagen cuando la fila trae FOTO_USUARIO', async ({ page }) => {
    const COD_ASIGNACION_FOTO_OTRAS_TAREAS = 900304;
    const tareaFixture = {
      COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
      COD_ASIGNACION_JK3: COD_ASIGNACION_FOTO_OTRAS_TAREAS,
      NOMBRE_ASIGNACION: 'Test PW otras tareas con foto',
      ESTADO_ASIGNACION: 'INICIADA',
      NRO_TICKET: '74783',
      FECHA_COMPROMISO: null,
      HORARIO_INICIO: null,
      HORARIO_FIN: null,
      HORAS_TRABAJADAS: '0:00',
      AVANCE: 0,
      DESCRIPCION: 'Fixture de test',
      PRIORIDAD: 2,
      ES_ACTUAL: 0,
      ORDEN_KANBAN: 1,
      HORAS_ESTIMADAS: 1,
      FECHA_HORA_CREA: '2026-10-22T10:00:00',
      DESARROLLADOR_CREA: 'BAUTISTAR',
      DESARROLLADOR_ACTUAL: 'BAUTISTAR',
      COLOR_PERFIL_JK_ACTUAL: '#3B82F6',
      DESARROLLADOR_MOD: 'BAUTISTAR',
      COD_DESARROLLADOR_ACTUAL: Number(COD_DESARROLLADOR_VALIDO),
      ES_DESCANSO: 0,
      COD_TIPO_ASIGNACION_JK3: null,
      NOMBRE_TIPO_ASIGNACION: null,
      COD_PROCESO_SISTEMA: null,
      PROCESO: null,
      COD_EMPRESA: null,
      RAZON_SOCIAL: null,
      COD_DESARROLLADOR_RESP: Number(COD_DESARROLLADOR_VALIDO),
      DESARROLLADOR_RESP: 'BAUTISTAR',
      CON_DEP_ACTIVAS: 0,
      CON_DEP: 0,
      MENSAJE_SIN_LEER: 0,
    };

    await page.route('**/*', async (route) => {
      const request = route.request();
      const postData = request.postData() || '';
      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [tareaFixture] }) });
        return;
      }
      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_GET_TAREAS_ASOCIADAS')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({
            codError: 0,
            tipo: 'storedProcedure',
            resultado: [{
              COD_ASIGNACION_JK3: 900303,
              NOMBRE: 'Otra tarea con foto',
              RESPONSABLE: 'Bautista Rodriguez',
              ESTADO_ASIGNACION: 'INICIADA',
              HORAS_ESTIMADAS: 1,
              COLOR_PERFIL_JK: '#3B82F6',
              COD_DESARROLLADOR: 999,
              FOTO_USUARIO: '/uploads/perfiles/170421-foto.jpg',
            }],
          }),
        });
        return;
      }
      if (request.method() === 'POST' && (postData.includes('_nombreMetodo_=PROC_GET_AGENDAS_TICKET_ADMIN') || postData.includes('_nombreMetodo_=GET_HORARIOS_ASIGNACION') || postData.includes('_nombreMetodo_=PROC_GET_MENSAJES_ASIGNACION'))) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [] }) });
        return;
      }
      await route.continue();
    });

    await abrirMisTareas(page);
    const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FOTO_OTRAS_TAREAS}::"]`);
    await expect(card).toBeVisible();
    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

    const fila = page.locator('#lista-pendientes > div').first();
    await expect(fila).toContainText('Otra tarea con foto');
    await expect(fila.locator('img')).toHaveAttribute('src', '/uploads/perfiles/170421-foto.jpg');
  });

  // Change: ba-mostrar-anio-agenda-planificacion (ver openspec/changes/
  // ba-mostrar-anio-agenda-planificacion). Cubre la capability misTareas/
  // mostrar-anio-fecha-agenda-no-actual: cargarInformacionAgenda() SHALL incluir el año en el
  // texto de fecha (FECHA_EVENTO/FECHA_HASTA) solo cuando ese año difiere del año actual.
  test.describe('año visible en fecha de agenda solo cuando difiere del actual (ba-mostrar-anio-agenda-planificacion)', () => {
    const anioActual = new Date().getFullYear();
    const anioDistinto = anioActual - 1;

    test('agenda del año actual: el texto de fecha no incluye el año', async ({ page }) => {
      await mockearPanelesDetalleTarea(page, {
        otrasTareas: [],
        agendas: [{
          ESTA_AGENDADO: 1,
          COD_EVENTO: 1,
          COD_AGENDA: 1,
          EVENTO: 'Reunión de seguimiento',
          FECHA_EVENTO: `${anioActual}-10-25T10:00:00`,
          FECHA_HASTA: `${anioActual}-10-26T11:00:00`,
          TODO_DIA: 0,
          USUARIO_AGENDA: 'Bautista Rodriguez',
          COD_ASIGNACION_JK3: COD_ASIGNACION_FIXTURE_PANELES,
          COLOR_PERFIL_JK: '#FF5722',
        }],
      });
      await abrirMisTareas(page);
      await abrirDetalleTareaFixture(page);

      await expect(page.locator('#panel-agenda-tarea #agenda-lista')).not.toContainText(String(anioActual));
    });

    test('agenda de un año distinto al actual: el texto de fecha incluye ese año', async ({ page }) => {
      await mockearPanelesDetalleTarea(page, {
        otrasTareas: [],
        agendas: [{
          ESTA_AGENDADO: 1,
          COD_EVENTO: 1,
          COD_AGENDA: 1,
          EVENTO: 'Reunión de seguimiento',
          FECHA_EVENTO: `${anioDistinto}-10-20T10:00:00`,
          FECHA_HASTA: `${anioDistinto}-10-21T11:00:00`,
          TODO_DIA: 0,
          USUARIO_AGENDA: 'Bautista Rodriguez',
          COD_ASIGNACION_JK3: COD_ASIGNACION_FIXTURE_PANELES,
          COLOR_PERFIL_JK: '#FF5722',
        }],
      });
      await abrirMisTareas(page);
      await abrirDetalleTareaFixture(page);

      await expect(page.locator('#panel-agenda-tarea #agenda-lista')).toContainText(String(anioDistinto));
    });
  });

  test('orden de paneles en la columna derecha: Agenda / planificación penúltimo, Acciones último', async ({ page }) => {
    await mockearPanelesDetalleTarea(page, { otrasTareas: [], agendas: [] });
    await abrirMisTareas(page);
    await abrirDetalleTareaFixture(page);

    const titulos = await page.locator('#CONTROL_FORM_17042383, #CONTROL_FORM_17042386, #panel-agenda-tarea, #CONTROL_FORM_17042385')
      .evaluateAll((cards) => cards.map((c) => c.id));
    expect(titulos).toEqual(['CONTROL_FORM_17042383', 'CONTROL_FORM_17042386', 'panel-agenda-tarea', 'CONTROL_FORM_17042385']);
  });
});

// Change: ba-reestructurar-cards-control-horarios-mistareas (spec: misTareas/visor-historial-
// horarios-card). Mockea GET_ASIGNACION_DESARROLLADORES (arma la tarjeta kanban) y
// GET_HORARIOS_ASIGNACION (panel "Control de horarios") con un fixture propio -- mismo patrón que
// mockearPanelesDetalleTarea, pero acá interesa controlar a mano ESTADO_ASIGNACION/
// HORAS_TRABAJADAS/NOTA de cada registro de historial (incluyendo POR INICIAR/ARCHIVADO, que no
// tienen entrada propia en ESTILOS_ESTADO), no depender de qué tenga la instancia real.
const COD_ASIGNACION_FIXTURE_HISTORIAL = 900401;

const REGISTROS_HISTORIAL_FIXTURE = [
  {
    HORARIO_INICIO: '2026-10-20 09:00:00',
    HORARIO_FIN: '2026-10-20 10:00:00',
    PORCENTAJE_INI: 0,
    PORCENTAJE_FIN: 20,
    TIPO_ASIGNACION: 'Desarrollo',
    ESTADO_ASIGNACION: 'INICIADA', // tiene badge propio (badge-azul, #B3D4FF) en ESTILOS_ESTADO
    ALIAS_USUARIO: 'Bautista Rodriguez',
    HORAS_TRABAJADAS: '1:00',
    NOTA: 'Arranca el desarrollo',
    NOTA_FIN: 'Queda a mitad de camino',
  },
  {
    HORARIO_INICIO: '2026-10-21 09:00:00',
    HORARIO_FIN: null,
    PORCENTAJE_INI: 20,
    PORCENTAJE_FIN: 20,
    TIPO_ASIGNACION: 'Desarrollo',
    ESTADO_ASIGNACION: 'POR INICIAR', // sin entrada propia -> borde gris forzado, no _default
    ALIAS_USUARIO: 'Bautista Rodriguez',
    HORAS_TRABAJADAS: '0:00',
    NOTA: null,
    NOTA_FIN: null,
  },
  {
    HORARIO_INICIO: '2026-10-22 09:00:00',
    HORARIO_FIN: '2026-10-22 12:00:00',
    PORCENTAJE_INI: 20,
    PORCENTAJE_FIN: 100,
    TIPO_ASIGNACION: 'Desarrollo',
    ESTADO_ASIGNACION: 'ARCHIVADO', // sin entrada propia -> borde gris forzado, no _default
    ALIAS_USUARIO: 'Bautista Rodriguez',
    HORAS_TRABAJADAS: '3:00',
    NOTA: null,
    NOTA_FIN: null,
  },
];

function mockearHistorialHorarios(page) {
  const tareaFixture = {
    COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
    COD_ASIGNACION_JK3: COD_ASIGNACION_FIXTURE_HISTORIAL,
    NOMBRE_ASIGNACION: 'Test PW historial de horarios',
    ESTADO_ASIGNACION: 'INICIADA',
    NRO_TICKET: null,
    FECHA_COMPROMISO: null,
    HORARIO_INICIO: null,
    HORARIO_FIN: null,
    HORAS_TRABAJADAS: '0:00',
    AVANCE: 0,
    DESCRIPCION: 'Fixture de test',
    PRIORIDAD: 2,
    ES_ACTUAL: 0,
    ORDEN_KANBAN: 1,
    HORAS_ESTIMADAS: 1,
    FECHA_HORA_CREA: '2026-10-22T10:00:00',
    DESARROLLADOR_CREA: 'BAUTISTAR',
    DESARROLLADOR_ACTUAL: 'BAUTISTAR',
    COLOR_PERFIL_JK_ACTUAL: '#3B82F6',
    DESARROLLADOR_MOD: 'BAUTISTAR',
    COD_DESARROLLADOR_ACTUAL: Number(COD_DESARROLLADOR_VALIDO),
    ES_DESCANSO: 0,
    COD_TIPO_ASIGNACION_JK3: null,
    NOMBRE_TIPO_ASIGNACION: null,
    COD_PROCESO_SISTEMA: null,
    PROCESO: null,
    COD_EMPRESA: null,
    RAZON_SOCIAL: null,
    COD_DESARROLLADOR_RESP: Number(COD_DESARROLLADOR_VALIDO),
    DESARROLLADOR_RESP: 'BAUTISTAR',
    CON_DEP_ACTIVAS: 0,
    CON_DEP: 0,
    MENSAJE_SIN_LEER: 0,
  };

  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [tareaFixture] }),
      });
      return;
    }

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_HORARIOS_ASIGNACION')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: REGISTROS_HISTORIAL_FIXTURE }),
      });
      return;
    }

    if (request.method() === 'POST' && (postData.includes('_nombreMetodo_=PROC_GET_TAREAS_ASOCIADAS') || postData.includes('_nombreMetodo_=PROC_GET_AGENDAS_TICKET_ADMIN'))) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [] }),
      });
      return;
    }

    await route.continue();
  });
}

async function abrirDetalleTareaConHistorial(page) {
  const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_HISTORIAL}::"]`);
  await expect(card).toBeVisible();
  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  await expect(page.locator('#contenedor-historial .card')).toHaveCount(REGISTROS_HISTORIAL_FIXTURE.length);
}

test.describe('panel "Control de horarios": cards individuales por registro', () => {
  test('cada registro de GET_HORARIOS_ASIGNACION se renderiza como card independiente con borde por estado', async ({ page }) => {
    await mockearHistorialHorarios(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaConHistorial(page);

    const cards = page.locator('#contenedor-historial .card');

    // INICIADA tiene entrada propia en ESTILOS_ESTADO (badge-azul) -> borde = fondo real de esa clase.
    await expect(cards.nth(0)).toHaveCSS('border-left-color', 'rgb(179, 212, 255)');
    // POR INICIAR y ARCHIVADO no tienen entrada propia (caerían en `_default`) -> gris forzado,
    // nunca el `_default` de ESTILOS_ESTADO.
    await expect(cards.nth(1)).toHaveCSS('border-left-color', 'rgb(136, 136, 136)');
    await expect(cards.nth(2)).toHaveCSS('border-left-color', 'rgb(136, 136, 136)');
  });

  test('el badge de horas usa badge-verde salvo cuando HORAS_TRABAJADAS es "0:00"', async ({ page }) => {
    await mockearHistorialHorarios(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaConHistorial(page);

    const cards = page.locator('#contenedor-historial .card');
    const badgeHoras = (i) => cards.nth(i).locator('span:has(.icon-clock)');

    await expect(badgeHoras(0)).toHaveClass(/badge-verde/);
    await expect(badgeHoras(0)).toContainText('1:00');

    await expect(badgeHoras(1)).not.toHaveClass(/badge-verde/);
    await expect(badgeHoras(1)).toContainText('0:00');

    await expect(badgeHoras(2)).toHaveClass(/badge-verde/);
    await expect(badgeHoras(2)).toContainText('3:00');
  });

  test('la fila de notas (íconos inicio/cierre) solo se renderiza cuando NOTA y/o NOTA_FIN tienen valor', async ({ page }) => {
    await mockearHistorialHorarios(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaConHistorial(page);

    const cards = page.locator('#contenedor-historial .card');

    // Card 0: NOTA y NOTA_FIN -> ambos íconos presentes.
    await expect(cards.nth(0).locator('.icon-play')).toHaveCount(1);
    await expect(cards.nth(0).locator('.icon-flag')).toHaveCount(1);
    await expect(cards.nth(0)).toContainText('Arranca el desarrollo');
    await expect(cards.nth(0)).toContainText('Queda a mitad de camino');

    // Cards 1 y 2: sin NOTA ni NOTA_FIN -> sin íconos de notas (ni vacíos ni con contenido suelto).
    await expect(cards.nth(1).locator('.icon-play')).toHaveCount(0);
    await expect(cards.nth(1).locator('.icon-flag')).toHaveCount(0);
    await expect(cards.nth(2).locator('.icon-play')).toHaveCount(0);
    await expect(cards.nth(2).locator('.icon-flag')).toHaveCount(0);
  });
});

// Change: ba-mejoras-ux-modal-detalle-tarea (ver openspec/changes/ba-mejoras-ux-modal-detalle-tarea).
// Cubre: unificación de comentario+chat sin panel "Comentario interno" separado, envío de un
// adjunto sin texto obligatorio, BSNotify al intentar enviar sin texto NI adjunto (sin depender
// del DOM de BSNotify -- ver nota en abrirDetalleYArchivar, se asume la misma convención de esta
// suite), el nuevo modal de adjuntos separado (patrón detalleTicket) con su contador sincronizado,
// y el título del modal con el ID destacado.
const COD_ASIGNACION_FIXTURE_CHAT = 900305;

function mockearComposerChatYAdjuntos(page, { mensajes = [], adjuntos = [] } = {}) {
  const tareaFixture = {
    COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
    COD_ASIGNACION_JK3: COD_ASIGNACION_FIXTURE_CHAT,
    NOMBRE_ASIGNACION: 'Test PW composer chat y adjuntos',
    ESTADO_ASIGNACION: 'INICIADA',
    NRO_TICKET: null,
    FECHA_COMPROMISO: null,
    HORARIO_INICIO: null,
    HORARIO_FIN: null,
    HORAS_TRABAJADAS: '0:00',
    AVANCE: 0,
    DESCRIPCION: 'Fixture de test',
    PRIORIDAD: 3,
    ES_ACTUAL: 0,
    ORDEN_KANBAN: 1,
    HORAS_ESTIMADAS: 1,
    FECHA_HORA_CREA: '2026-10-22T10:00:00',
    DESARROLLADOR_CREA: 'BAUTISTAR',
    DESARROLLADOR_ACTUAL: 'BAUTISTAR',
    COLOR_PERFIL_JK_ACTUAL: '#3B82F6',
    DESARROLLADOR_MOD: 'BAUTISTAR',
    COD_DESARROLLADOR_ACTUAL: Number(COD_DESARROLLADOR_VALIDO),
    ES_DESCANSO: 0,
    COD_TIPO_ASIGNACION_JK3: null,
    NOMBRE_TIPO_ASIGNACION: null,
    COD_PROCESO_SISTEMA: null,
    PROCESO: null,
    COD_EMPRESA: null,
    RAZON_SOCIAL: null,
    COD_DESARROLLADOR_RESP: Number(COD_DESARROLLADOR_VALIDO),
    DESARROLLADOR_RESP: 'BAUTISTAR',
    CON_DEP_ACTIVAS: 0,
    CON_DEP: 0,
    MENSAJE_SIN_LEER: 0,
  };

  let llamadasSetArchivo = 0;
  let llamadasInsertMensaje = 0;

  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [tareaFixture] }) });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_GET_MENSAJES_ASIGNACION')) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: mensajes }) });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ARCHIVO_ASIGNACION')) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: adjuntos }) });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=SET_ARCHIVO_ASIGNACION')) {
      llamadasSetArchivo++;
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ MENSAJE: '' }] }) });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_INSERT_MENSAJES_ASIGNACION')) {
      llamadasInsertMensaje++;
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ MENSAJE: '' }] }) });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_INSERT_MENSAJES_ASIG_LEIDO')) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [] }) });
      return;
    }
    if (request.method() === 'POST' && (postData.includes('_nombreMetodo_=PROC_GET_TAREAS_ASOCIADAS') || postData.includes('_nombreMetodo_=PROC_GET_AGENDAS_TICKET_ADMIN') || postData.includes('_nombreMetodo_=GET_HORARIOS_ASIGNACION'))) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [] }) });
      return;
    }
    if (request.url().includes('recibirarchivobase64')) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ URL: 'adjuntos/test-fixture.png' }) });
      return;
    }

    await route.continue();
  });

  return {
    getLlamadasSetArchivo: () => llamadasSetArchivo,
    getLlamadasInsertMensaje: () => llamadasInsertMensaje,
  };
}

async function abrirDetalleTareaComposer(page) {
  const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_CHAT}::"]`);
  await expect(card).toBeVisible();
  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
}

async function cantidadFilasGrillaAdjuntos(page) {
  return page.evaluate(() => {
    const d = window.FuncionesGrillas && window.FuncionesGrillas.data('CONTROL_FORM_17042422');
    return d && d.filas ? Object.keys(d.filas).length : 0;
  });
}

test.describe('modal de detalle de tarea: chat unificado, validación de envío y modal de adjuntos (ba-mejoras-ux-modal-detalle-tarea)', () => {
  test('el compositor de mensajes ya no vive en un panel "Comentario interno" separado', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await expect(page.locator('#textarea-comentario')).toBeVisible();
    await expect(page.getByText('Comentario interno', { exact: true })).toHaveCount(0);
  });

  test('enviar un adjunto sin escribir texto llama a SET_ARCHIVO_ASIGNACION y no bloquea el envío', async ({ page }) => {
    const spies = mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBeGreaterThan(0);

    await expect(page.locator('#textarea-comentario')).toHaveValue('');
    await page.locator('#BUTTON_ENVIAR').click();

    await expect.poll(() => spies.getLlamadasSetArchivo()).toBeGreaterThan(0);
    expect(spies.getLlamadasInsertMensaje()).toBe(0);
  });

  // ba-cerrar-modal-adjuntos-carga-exitosa (tarea JKmate #6943): el cierre ocurre al agregarse el
  // archivo a la grilla de staging (agregarArchivoDesdeAdjunto), NO al confirmarse SET_ARCHIVO_
  // ASIGNACION más tarde (eso recién pasa al clickear #BUTTON_ENVIAR) -- pedido explícito del
  // desarrollador tras revisar el comportamiento en vivo.
  test('ba-cerrar-modal-adjuntos-carga-exitosa: agregar un adjunto válido a la grilla cierra #modal-adjuntar-archivos-tarea automáticamente', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBeGreaterThan(0);

    await expect(modalAdjuntos).toBeHidden();
  });

  test('ba-cerrar-modal-adjuntos-carga-exitosa: archivo con extensión no permitida no se agrega a la grilla y mantiene #modal-adjuntar-archivos-tarea visible', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'adjunto-test.exe',
      mimeType: 'application/octet-stream',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    expect(await cantidadFilasGrillaAdjuntos(page)).toBe(0);
    await expect(modalAdjuntos).toBeVisible();
  });

  test('enviar vacío (sin texto y sin adjunto) no llama a ningún webservice de inserción', async ({ page }) => {
    const spies = mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ENVIAR').click();
    await page.waitForTimeout(300);

    expect(spies.getLlamadasInsertMensaje()).toBe(0);
    expect(spies.getLlamadasSetArchivo()).toBe(0);
  });

  // Change: ba-fix-contador-adjuntos-mistareas (tarea JKmate #6604). El contador deja de sumar
  // los adjuntos ya persistidos del ticket (GET_ARCHIVO_ASIGNACION) -- solo cuenta los staged en
  // la grilla de "nuevos a enviar" (CONTROL_FORM_17042422), todavía no enviados con BUTTON_ENVIAR.
  test('el contador de adjuntos en #BUTTON_ADJ_ARCHIVOS no cuenta los adjuntos ya persistidos del ticket (fix tarea #6604)', async ({ page }) => {
    mockearComposerChatYAdjuntos(page, {
      adjuntos: [{ COD_ARCHIVO_ASIGNACION_JK3: 1, NOMBRE: 'foto.png', RUTA: 'adjuntos/foto.png', EXTENCION: 'png' }],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    const badge = page.locator('#BUTTON_ADJ_ARCHIVOS #adjuntos-contador');
    await expect(badge).toBeHidden();
    await expect(badge).toHaveText('0');
  });

  test('agregar un adjunto nuevo en el modal sube el contador a 1, sin importar los adjuntos ya persistidos (fix tarea #6604)', async ({ page }) => {
    mockearComposerChatYAdjuntos(page, {
      adjuntos: [{ COD_ARCHIVO_ASIGNACION_JK3: 1, NOMBRE: 'foto.png', RUTA: 'adjuntos/foto.png', EXTENCION: 'png' }],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);

    const badge = page.locator('#BUTTON_ADJ_ARCHIVOS #adjuntos-contador');
    await expect(badge).toBeVisible();
    await expect(badge).toHaveText('1');
  });

  test('quitar el adjunto staged recién agregado vuelve el contador a 0 (fix tarea #6604)', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    const badge = page.locator('#BUTTON_ADJ_ARCHIVOS #adjuntos-contador');
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);
    await expect(badge).toHaveText('1');

    // "Borrar" en la grilla de staging (construirAccionesAdjunto -> borrarAdjuntoEnGrilla).
    await modalAdjuntos.locator('[onclick^="borrarAdjuntoEnGrilla"]').first().click();
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(0);

    await expect(badge).toBeHidden();
    await expect(badge).toHaveText('0');
  });

  // Change: ba-fix-boton-ver-adjuntos (tarea JKmate #6639). verAdjuntoEnGrilla no existía en este
  // formulario (el botón "Ver" llamaba a una función inexistente) -- se agregó usando el mismo
  // mecanismo Blob/URL.createObjectURL que detalleTicket/detalleTicketInterno (data: URI bloqueada
  // por Chromium en navegación top-frame). Se espía window.open en vez de dejarlo abrir una pestaña
  // real, verificando que la URL pasada es blob: y no data:.
  test('"Ver" en la grilla de staging abre una blob: URL con window.open (fix tarea #6639)', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.evaluate(() => {
      window.__openCalls = [];
      window.open = (url) => { window.__openCalls.push(url); return null; };
    });

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);

    await modalAdjuntos.locator('[onclick^="verAdjuntoEnGrilla"]').first().click();

    await expect.poll(() => page.evaluate(() => window.__openCalls.length)).toBe(1);
    const urlAbierta = await page.evaluate(() => window.__openCalls[0]);
    expect(urlAbierta.startsWith('blob:')).toBe(true);
    expect(urlAbierta.startsWith('data:')).toBe(false);
  });

  test('enviar los adjuntos staged con #BUTTON_ENVIAR deja el contador en 0 (fix tarea #6604)', async ({ page }) => {
    const spies = mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);

    // ba-modernizar-dropzone-adjuntos-mistareas: el dropzone (col-12, min-height) hace que el
    // diálogo de #modal-adjuntar-archivos-tarea sea más alto que el input chico + botón de antes --
    // sin cerrarlo primero, su subtree tapa el click real sobre #BUTTON_ENVIAR (fuera de ese modal,
    // mismo motivo ya documentado en el describe de ba-mistareas-modal-stacking-refresh).
    await modalAdjuntos.locator('.modal-dialog .modal-header .close').click();
    await expect(modalAdjuntos).toBeHidden();
    await page.locator('#BUTTON_ENVIAR').click();
    await expect.poll(() => spies.getLlamadasSetArchivo()).toBeGreaterThan(0);

    const badge = page.locator('#BUTTON_ADJ_ARCHIVOS #adjuntos-contador');
    await expect(badge).toBeHidden();
    await expect(badge).toHaveText('0');
  });

  test('el título del modal muestra el ID de la tarea en negrita', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    const titulo = page.locator('#modal-detalle-tarea .modal-title');
    await expect(titulo.locator('strong')).toHaveText(`#D-${COD_ASIGNACION_FIXTURE_CHAT}`);
  });
});

// Change: ba-modernizar-dropzone-adjuntos-mistareas (tarea JKmate #6915). #BTN_AGREGAR_AD se
// eliminó -- elegir/soltar un archivo en #INPUT_ADJ dispara agregarArchivoDesdeAdjunto solo con el
// evento 'change' (setInputFiles ya lo dispara nativamente, sin click adicional, ver tests de arriba
// que dejaron de clickear ese botón). Estos tests cubren lo que ese cambio de comportamiento agrega:
// validación de extensión sin botón intermedio y el panel de adjuntos reactivo al contenido real de
// la grilla (misTareas/modal-adjuntos-detalle-tarea).
function panelAdjuntosNuevos(page) {
  return page.locator('[data-nombre_control="PANEL - #CONTROL_FORM_17042421"]');
}

// #INPUT_ADJ no tiene (ni tuvo nunca) el atributo HTML `multiple` -- el picker nativo del SO solo
// permite elegir un archivo por vez. La selección de VARIOS archivos en una misma acción solo es
// alcanzable soltándolos juntos sobre el dropzone (spec: "...o los arrastra y suelta juntos"), que
// sí admite asignar varios archivos a `input.files` vía DataTransfer sin depender de ese atributo --
// mismo codepath que el handler 'drop' real de 170421183-FORM_SCRIPTS.js.
async function soltarArchivosEnDropzoneAdjuntos(page, archivos) {
  await page.evaluate((archivos) => {
    const dataTransfer = new DataTransfer();
    archivos.forEach(({ nombre, tipoMime, contenido }) => {
      dataTransfer.items.add(new File([contenido], nombre, { type: tipoMime }));
    });
    const input = document.getElementById('INPUT_ADJ');
    const wrapper = input.closest('.form-group');
    const evento = new Event('drop', { bubbles: true, cancelable: true });
    Object.defineProperty(evento, 'dataTransfer', { value: dataTransfer });
    wrapper.dispatchEvent(evento);
  }, archivos);
}

test.describe('dropzone de adjuntos sin botón manual (ba-modernizar-dropzone-adjuntos-mistareas)', () => {
  test('elegir un archivo con extensión no permitida muestra el error y no se agrega a la grilla', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'archivo.exe',
      mimeType: 'application/octet-stream',
      buffer: Buffer.from('contenido no permitido'),
    });

    const alerta = page.locator('#bsmsg-alert');
    await expect(alerta.locator('.bsmsg-mensaje')).toContainText('archivo.exe');
    await page.keyboard.press('Escape');
    await expect(alerta).toBeHidden();

    expect(await cantidadFilasGrillaAdjuntos(page)).toBe(0);
  });

  test('en una selección múltiple con un archivo inválido, los compatibles se cargan igual', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await soltarArchivosEnDropzoneAdjuntos(page, [
      { nombre: 'adjunto-valido.png', tipoMime: 'image/png', contenido: 'contenido de prueba' },
      { nombre: 'archivo.exe', tipoMime: 'application/octet-stream', contenido: 'contenido no permitido' },
    ]);

    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);
    const alerta = page.locator('#bsmsg-alert');
    await expect(alerta.locator('.bsmsg-mensaje')).toContainText('archivo.exe');
  });

  test('el panel de adjuntos nuevos arranca oculto y se muestra/oculta según el contenido de la grilla', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();
    await expect(panelAdjuntosNuevos(page)).toBeHidden();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);
    await expect(panelAdjuntosNuevos(page)).toBeVisible();

    await modalAdjuntos.locator('[onclick^="borrarAdjuntoEnGrilla"]').first().click();
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(0);
    await expect(panelAdjuntosNuevos(page)).toBeHidden();
  });
});

// Change: ba-pegar-imagen-comentario-mistareas (tarea JKmate #6621), modificado por
// ba-pegar-imagen-adjunto-sin-modal (tarea JKmate #6918). Pegar (Ctrl+V) una imagen desde el
// portapapeles en #textarea-comentario precarga la grilla de adjuntos (manejarPasteComentario ->
// agregarArchivoDesdeAdjunto) SIN abrir #modal-adjuntar-archivos-tarea -- interrumpía el flujo de
// comentario. Si ya hay un adjunto cargado con el mismo nombre, se pide confirmación vía BSConfirm
// (#bsmsg-confirm, global de site.js) antes de agregarlo. Reusa la misma infraestructura de mocks
// que el describe de "chat unificado" de arriba.
async function pegarArchivoEnTextareaComentario(page, { nombre, tipoMime } = {}) {
  await page.locator('#textarea-comentario').evaluate((textarea, { nombre, tipoMime }) => {
    const dataTransfer = new DataTransfer();
    const archivo = new File(['contenido-de-prueba'], nombre, { type: tipoMime });
    dataTransfer.items.add(archivo);
    const evento = new ClipboardEvent('paste', {
      bubbles: true,
      cancelable: true,
      clipboardData: dataTransfer,
    });
    textarea.dispatchEvent(evento);
  }, { nombre, tipoMime });
}

test.describe('pegar imagen del portapapeles en el comentario de una tarea (ba-pegar-imagen-adjunto-sin-modal)', () => {
  test('pegar una imagen agrega el adjunto a la grilla sin abrir el modal de adjuntos', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeHidden();

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });

    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);
    await expect(modalAdjuntos).toBeHidden();
  });

  test('pegar texto plano no agrega ningún adjunto ni abre el modal', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await pegarArchivoEnTextareaComentario(page, { nombre: 'notas.txt', tipoMime: 'text/plain' });

    await expect(modalAdjuntos).toBeHidden();
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(0);
  });

  test('pegar una imagen con un nombre ya cargado en la grilla muestra la confirmación de BSConfirm', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });

    const confirmacion = page.locator('#bsmsg-confirm');
    await expect(confirmacion).toBeVisible();
    await expect(confirmacion).toContainText('captura.png');
    // Todavía no se agregó la segunda fila -- recién al confirmar.
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);
  });

  test('confirmar la confirmación de nombre duplicado agrega una segunda fila', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });
    const confirmacion = page.locator('#bsmsg-confirm');
    await expect(confirmacion).toBeVisible();
    await confirmacion.getByRole('button', { name: 'Si' }).click();

    await expect(confirmacion).toBeHidden();
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(2);
  });

  test('cancelar la confirmación de nombre duplicado no agrega una segunda fila', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });
    const confirmacion = page.locator('#bsmsg-confirm');
    await expect(confirmacion).toBeVisible();
    await confirmacion.getByRole('button', { name: 'No' }).click();

    await expect(confirmacion).toBeHidden();
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);
  });

  // ba-animacion-pegado-adjunto-ctrlv (tarea JKmate #6924): pegar una imagen dispara
  // animarPegadoAdjunto (plantilla compartida "Portal de Tickets") -- un elemento temporal
  // .anim-pegado-adjunto que se agrega al DOM y se remueve solo al terminar, y el badge de
  // adjuntos (#BUTTON_ADJ_ARCHIVOS #adjuntos-contador) recién se actualiza en ese momento, no antes.
  test('pegar una imagen anima un rectángulo temporal y el badge se actualiza recién al finalizar', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    const animacion = page.locator('.anim-pegado-adjunto');
    const badge = page.locator('#BUTTON_ADJ_ARCHIVOS #adjuntos-contador');

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });

    await expect(animacion).toHaveCount(1);
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);
    await expect(badge).not.toHaveText('1');

    await expect(animacion).toHaveCount(0, { timeout: 3000 });
    await expect(badge).toHaveText('1');
  });
});

// Change: ba-mistareas-carousel-adjuntos (tarea JKmate #6610). Reemplaza el modal de un único
// adjunto (#modal-adjunto-tarea, eliminado) por el modal carrousel
// #modal-todos-adjuntos-carousel-tarea, igual al de abm/detalleTicket (abrirCarouselTodosAdjuntos).
// Reusa la misma infraestructura de mocks que el describe de arriba (mockearComposerChatYAdjuntos /
// abrirDetalleTareaComposer, GET_ARCHIVO_ASIGNACION mockeado), variando el array `adjuntos` para
// controlar de forma determinística cantidad y tipo, en vez de depender de los adjuntos reales que
// tenga alguna tarea del tablero al momento de correr el test.
test.describe('modal carrousel de adjuntos en detalle de tarea (ba-mistareas-carousel-adjuntos)', () => {
  test('tarea con un único adjunto: el carrousel abre sin flechas de navegación visibles', async ({ page }) => {
    mockearComposerChatYAdjuntos(page, {
      adjuntos: [{ COD_ARCHIVO_ASIGNACION_JK3: 1, NOMBRE: 'foto.png', RUTA: 'adjuntos/foto.png', EXTENCION: 'png' }],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#contenedor-adjuntos-ticket .card').first().click();

    const modalCarousel = page.locator('#modal-todos-adjuntos-carousel-tarea').first();
    await expect(modalCarousel).toBeVisible();
    await expect(page.locator('.carousel-control-prev')).toHaveClass(/d-none/);
    await expect(page.locator('.carousel-control-next')).toHaveClass(/d-none/);
  });

  test('tarea con dos o más adjuntos: el carrousel abre posicionado en el adjunto clickeado, con flechas visibles, y navega correctamente', async ({ page }) => {
    mockearComposerChatYAdjuntos(page, {
      adjuntos: [
        { COD_ARCHIVO_ASIGNACION_JK3: 1, NOMBRE: 'primero.png', RUTA: 'adjuntos/primero.png', EXTENCION: 'png' },
        { COD_ARCHIVO_ASIGNACION_JK3: 2, NOMBRE: 'segundo.png', RUTA: 'adjuntos/segundo.png', EXTENCION: 'png' },
        { COD_ARCHIVO_ASIGNACION_JK3: 3, NOMBRE: 'tercero.png', RUTA: 'adjuntos/tercero.png', EXTENCION: 'png' },
      ],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    // Clickear el segundo (no el primero) adjunto del listado.
    await page.locator('#contenedor-adjuntos-ticket .card').nth(1).click();

    const modalCarousel = page.locator('#modal-todos-adjuntos-carousel-tarea').first();
    await expect(modalCarousel).toBeVisible();
    await expect(page.locator('.carousel-control-prev')).not.toHaveClass(/d-none/);
    await expect(page.locator('.carousel-control-next')).not.toHaveClass(/d-none/);

    const inner = page.locator('#carousel-todos-adjuntos-tarea-inner');
    await expect(inner.locator('.carousel-item').nth(1)).toHaveClass(/active/);
    await expect(inner.locator('.carousel-item.active img')).toHaveAttribute('alt', 'segundo.png');

    await page.locator('.carousel-control-next').click();
    await page.waitForTimeout(700);
    await expect(inner.locator('.carousel-item.active img')).toHaveAttribute('alt', 'tercero.png');

    await page.locator('.carousel-control-prev').click();
    await page.waitForTimeout(700);
    await expect(inner.locator('.carousel-item.active img')).toHaveAttribute('alt', 'segundo.png');
  });

  test('un adjunto PDF entra al carrousel con vista previa y botones Abrir/Descargar, en vez de abrirse en pestaña nueva', async ({ page }) => {
    mockearComposerChatYAdjuntos(page, {
      adjuntos: [{ COD_ARCHIVO_ASIGNACION_JK3: 1, NOMBRE: 'documento.pdf', RUTA: 'adjuntos/documento.pdf', EXTENCION: 'pdf' }],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    const [popup] = await Promise.all([
      page.waitForEvent('popup', { timeout: 500 }).catch(() => null),
      page.locator('#contenedor-adjuntos-ticket .card').first().click(),
    ]);
    expect(popup).toBeNull();

    const modalCarousel = page.locator('#modal-todos-adjuntos-carousel-tarea').first();
    await expect(modalCarousel).toBeVisible();

    const item = page.locator('#carousel-todos-adjuntos-tarea-inner .carousel-item.active');
    await expect(item.locator('iframe.iframe-vista-previa')).toHaveCount(1);
    await expect(item.getByRole('button', { name: 'Vista previa' })).toBeVisible();
    await expect(item.getByRole('link', { name: 'Abrir' })).toBeVisible();
    await expect(item.getByRole('button', { name: 'Descargar' })).toBeVisible();
  });

  test('un adjunto DOCX entra al carrousel con botón Descargar únicamente, en vez de abrirse en pestaña nueva', async ({ page }) => {
    mockearComposerChatYAdjuntos(page, {
      adjuntos: [{ COD_ARCHIVO_ASIGNACION_JK3: 1, NOMBRE: 'contrato.docx', RUTA: 'adjuntos/contrato.docx', EXTENCION: 'docx' }],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    const [popup] = await Promise.all([
      page.waitForEvent('popup', { timeout: 500 }).catch(() => null),
      page.locator('#contenedor-adjuntos-ticket .card').first().click(),
    ]);
    expect(popup).toBeNull();

    const modalCarousel = page.locator('#modal-todos-adjuntos-carousel-tarea').first();
    await expect(modalCarousel).toBeVisible();

    const item = page.locator('#carousel-todos-adjuntos-tarea-inner .carousel-item.active');
    await expect(item.getByRole('link', { name: 'Descargar' })).toBeVisible();
    await expect(item.getByRole('button', { name: 'Vista previa' })).toHaveCount(0);
    await expect(item.locator('iframe')).toHaveCount(0);
  });
});

// Change: ba-soporte-adjuntos-txt (tarea JKmate #6807). Cubre misTareas/acciones-adjuntos-txt
// (carga habilitada, antes rechazada por extensión) y la capability modificada
// misTareas/carrousel-adjuntos-detalle-tarea (un .txt deja de caer en la rama genérica de "Abrir"
// y ahora muestra su contenido como texto plano en pantalla, fetch + .text() sobre
// WebapiJKMT.webservice + RUTA). Reusa mockearComposerChatYAdjuntos/abrirDetalleTareaComposer del
// describe de arriba.
test.describe('adjuntos .txt en detalle de tarea (ba-soporte-adjuntos-txt)', () => {
  test('adjuntar un archivo .txt en el modal de adjuntos de tarea se agrega a la grilla sin error de formato', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'notas.txt',
      mimeType: 'text/plain',
      buffer: Buffer.from('contenido de prueba .txt'),
    });

    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);
  });

  test('un adjunto .txt entra al carrousel con el contenido de texto en pantalla y botón Descargar, sin abrirse en pestaña nueva', async ({ page }) => {
    const RUTA_TXT = 'adjuntos/notas-tarea.txt';
    const CONTENIDO_TXT = 'Primera línea de la nota.\nSegunda línea con más detalle.';

    mockearComposerChatYAdjuntos(page, {
      adjuntos: [{ COD_ARCHIVO_ASIGNACION_JK3: 1, NOMBRE: 'notas-tarea.txt', RUTA: RUTA_TXT, EXTENCION: 'txt' }],
    });
    await page.route(`**/${RUTA_TXT}`, (route) => route.fulfill({
      status: 200,
      contentType: 'text/plain',
      body: CONTENIDO_TXT,
    }));
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    const [popup] = await Promise.all([
      page.waitForEvent('popup', { timeout: 500 }).catch(() => null),
      page.locator('#contenedor-adjuntos-ticket .card').first().click(),
    ]);
    expect(popup).toBeNull();

    const modalCarousel = page.locator('#modal-todos-adjuntos-carousel-tarea').first();
    await expect(modalCarousel).toBeVisible();

    const item = page.locator('#carousel-todos-adjuntos-tarea-inner .carousel-item.active');
    await expect(item.locator('pre')).toContainText('Segunda línea con más detalle.');
    await expect(item.getByRole('button', { name: 'Descargar' })).toBeVisible();
  });
});

// Change: ba-ampliar-formatos-adjuntos-permitidos (tarea JKmate #7089, spec: misTareas/formatos-
// adjuntos-permitidos). Unifica extensionesPermitidas con el resto del módulo de tickets, suma
// formatos de oficina (xlsx/xls/csv/pptx/ppt) y de imagen hoy bloqueados (gif/bmp/webp), y alinea
// las tres listas de "es imagen" (kanban + carrousel) para que bmp/webp se muestren como imagen en
// ambos lugares.
test.describe('formatos de adjunto ampliados (ba-ampliar-formatos-adjuntos-permitidos)', () => {
  test('adjuntar un archivo .xlsx en el modal de adjuntos de tarea se acepta', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'planilla.xlsx',
      mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      buffer: Buffer.from('contenido de prueba .xlsx'),
    });

    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);
  });

  test('adjuntar un archivo .bmp o .webp en el modal de adjuntos de tarea se acepta', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'captura.bmp',
      mimeType: 'image/bmp',
      buffer: Buffer.from('contenido de prueba .bmp'),
    });

    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(1);
  });

  test('adjuntar un archivo .mp4 en el modal de adjuntos de tarea se rechaza por formato incompatible', async ({ page }) => {
    mockearComposerChatYAdjuntos(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'video.mp4',
      mimeType: 'video/mp4',
      buffer: Buffer.from('contenido de prueba .mp4'),
    });

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    expect(await cantidadFilasGrillaAdjuntos(page)).toBe(0);
    await expect(modalAdjuntos).toBeVisible();
  });

  test('un adjunto .bmp o .webp entra al carrousel de "todos los adjuntos" como imagen', async ({ page }) => {
    mockearComposerChatYAdjuntos(page, {
      adjuntos: [{ COD_ARCHIVO_ASIGNACION_JK3: 1, NOMBRE: 'captura.webp', RUTA: 'adjuntos/captura.webp', EXTENCION: 'webp' }],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#contenedor-adjuntos-ticket .card').first().click();

    const modalCarousel = page.locator('#modal-todos-adjuntos-carousel-tarea').first();
    await expect(modalCarousel).toBeVisible();

    const item = page.locator('#carousel-todos-adjuntos-tarea-inner .carousel-item.active');
    await expect(item.locator('img')).toHaveCount(1);
  });

  test('un adjunto .pptx entra al carrousel con ícono + botón Descargar, sin intento de mostrarlo como imagen', async ({ page }) => {
    mockearComposerChatYAdjuntos(page, {
      adjuntos: [{ COD_ARCHIVO_ASIGNACION_JK3: 1, NOMBRE: 'presentacion.pptx', RUTA: 'adjuntos/presentacion.pptx', EXTENCION: 'pptx' }],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    await page.locator('#contenedor-adjuntos-ticket .card').first().click();

    const modalCarousel = page.locator('#modal-todos-adjuntos-carousel-tarea').first();
    await expect(modalCarousel).toBeVisible();

    const item = page.locator('#carousel-todos-adjuntos-tarea-inner .carousel-item.active');
    await expect(item.locator('img')).toHaveCount(0);
    await expect(item.getByRole('link', { name: 'Descargar' })).toBeVisible();
  });
});

// Change: ba-delay-loader-detalle-tarea-mistareas (misTareas/loaders-dots-modal-detalle). Cubre que
// el loader `.loader-carga-primary` de cada componente del modal de detalle solo se pinte si la
// carga del webservice correspondiente supera los 500ms -- las respuestas se interceptan con
// page.route y se retrasan artificialmente con un setTimeout antes del fulfill para simular
// latencia real. La tarea fixture tiene NRO_TICKET propio para que los 5 componentes (adjuntos,
// mensajes, horarios, agenda y "otras tareas del ticket") ejerciten su propio webservice.
const COD_ASIGNACION_FIXTURE_DELAY = 900601;
const METODOS_PANELES_DETALLE_DELAY = [
  'GET_ARCHIVO_ASIGNACION',
  'PROC_GET_MENSAJES_ASIGNACION',
  'GET_HORARIOS_ASIGNACION',
  'PROC_GET_AGENDAS_TICKET_ADMIN',
  'PROC_GET_TAREAS_ASOCIADAS',
];

function mockearPanelesDetalleTareaConDelay(page, { delayMs }) {
  const tareaFixture = {
    COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
    COD_ASIGNACION_JK3: COD_ASIGNACION_FIXTURE_DELAY,
    NOMBRE_ASIGNACION: 'Test PW delay loader detalle',
    ESTADO_ASIGNACION: 'INICIADA',
    NRO_TICKET: 123456,
    FECHA_COMPROMISO: null,
    HORARIO_INICIO: null,
    HORARIO_FIN: null,
    HORAS_TRABAJADAS: '0:00',
    AVANCE: 0,
    DESCRIPCION: 'Fixture de test',
    PRIORIDAD: 2,
    ES_ACTUAL: 0,
    ORDEN_KANBAN: 1,
    HORAS_ESTIMADAS: 1,
    FECHA_HORA_CREA: '2026-10-22T10:00:00',
    DESARROLLADOR_CREA: 'BAUTISTAR',
    DESARROLLADOR_ACTUAL: 'BAUTISTAR',
    COLOR_PERFIL_JK_ACTUAL: '#3B82F6',
    DESARROLLADOR_MOD: 'BAUTISTAR',
    COD_DESARROLLADOR_ACTUAL: Number(COD_DESARROLLADOR_VALIDO),
    ES_DESCANSO: 0,
    COD_TIPO_ASIGNACION_JK3: null,
    NOMBRE_TIPO_ASIGNACION: null,
    COD_PROCESO_SISTEMA: null,
    PROCESO: null,
    COD_EMPRESA: null,
    RAZON_SOCIAL: null,
    COD_DESARROLLADOR_RESP: Number(COD_DESARROLLADOR_VALIDO),
    DESARROLLADOR_RESP: 'BAUTISTAR',
    CON_DEP_ACTIVAS: 0,
    CON_DEP: 0,
    MENSAJE_SIN_LEER: 0,
  };

  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [tareaFixture] }) });
      return;
    }

    const metodoPanel = METODOS_PANELES_DETALLE_DELAY.find((m) => postData.includes(`_nombreMetodo_=${m}`));
    if (request.method() === 'POST' && metodoPanel) {
      if (delayMs > 0) await new Promise((resolve) => setTimeout(resolve, delayMs));
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [] }) });
      return;
    }

    await route.continue();
  });
}

async function abrirDetalleTareaDelay(page) {
  const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_DELAY}::"]`);
  await expect(card).toBeVisible();
  await card.click();
}

test.describe('modal de detalle de tarea: delay del loader antes de mostrarse (ba-delay-loader-detalle-tarea-mistareas)', () => {
  test('con latencia baja (<500ms), el loader nunca llega a pintarse en ningún componente del modal', async ({ page }) => {
    mockearPanelesDetalleTareaConDelay(page, { delayMs: 0 });
    await abrirMisTareas(page);
    await abrirDetalleTareaDelay(page);
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

    // Muestreamos durante toda la ventana de los 500ms: el loader no debe pintarse en ningún momento.
    for (let i = 0; i < 6; i++) {
      await expect(page.locator('.loader-carga-primary:visible')).toHaveCount(0);
      await page.waitForTimeout(100);
    }
  });

  test('con latencia alta (>500ms), el loader se muestra pasado el umbral y se oculta al resolver la respuesta', async ({ page }) => {
    mockearPanelesDetalleTareaConDelay(page, { delayMs: 800 });
    await abrirMisTareas(page);
    await abrirDetalleTareaDelay(page);
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

    // Antes del umbral, el loader todavía no se pintó.
    await page.waitForTimeout(300);
    await expect(page.locator('.loader-carga-primary:visible')).toHaveCount(0);

    // Pasado el umbral de 500ms (y antes de que resuelva la respuesta a los 800ms), al menos un
    // loader queda visible.
    await expect.poll(
      () => page.locator('.loader-carga-primary:visible').count(),
      { message: 'esperando que algún loader se pinte pasado el umbral de 500ms' }
    ).toBeGreaterThan(0);

    // Al resolver la respuesta (800ms), el contenido reemplaza el loader en los 5 componentes.
    await expect(page.locator('.loader-carga-primary:visible')).toHaveCount(0, { timeout: 2000 });
  });
});

// Change: ba-mejoras-ux-modal-detalle-tarea. Cubre el estado vacío combinado de Agenda y
// Planificación cuando una tarea no tiene ni horarios (GET_HORARIOS_ASIGNACION) ni agenda
// (PROC_GET_AGENDAS_TICKET_ADMIN) -- no reusa mockearPanelesDetalleTarea porque esa función no
// intercepta GET_HORARIOS_ASIGNACION, y apilar un segundo page.route('**/*', ...) encima de otro
// no encadena (route.continue() de un handler no le da lugar al handler registrado antes), así
// que el mock de ambos procedures va junto en un solo handler.
const COD_ASIGNACION_FIXTURE_SIN_INFO = 900306;

function mockearDetalleSinHorariosNiAgenda(page) {
  const tareaFixture = {
    COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
    COD_ASIGNACION_JK3: COD_ASIGNACION_FIXTURE_SIN_INFO,
    NOMBRE_ASIGNACION: 'Test PW sin horarios ni agenda',
    ESTADO_ASIGNACION: 'INICIADA',
    NRO_TICKET: null,
    FECHA_COMPROMISO: null,
    HORARIO_INICIO: null,
    HORARIO_FIN: null,
    HORAS_TRABAJADAS: '0:00',
    AVANCE: 0,
    DESCRIPCION: 'Fixture de test',
    PRIORIDAD: 2,
    ES_ACTUAL: 0,
    ORDEN_KANBAN: 1,
    HORAS_ESTIMADAS: 1,
    FECHA_HORA_CREA: '2026-10-22T10:00:00',
    DESARROLLADOR_CREA: 'BAUTISTAR',
    DESARROLLADOR_ACTUAL: 'BAUTISTAR',
    COLOR_PERFIL_JK_ACTUAL: '#3B82F6',
    DESARROLLADOR_MOD: 'BAUTISTAR',
    COD_DESARROLLADOR_ACTUAL: Number(COD_DESARROLLADOR_VALIDO),
    ES_DESCANSO: 0,
    COD_TIPO_ASIGNACION_JK3: null,
    NOMBRE_TIPO_ASIGNACION: null,
    COD_PROCESO_SISTEMA: null,
    PROCESO: null,
    COD_EMPRESA: null,
    RAZON_SOCIAL: null,
    COD_DESARROLLADOR_RESP: Number(COD_DESARROLLADOR_VALIDO),
    DESARROLLADOR_RESP: 'BAUTISTAR',
    CON_DEP_ACTIVAS: 0,
    CON_DEP: 0,
    MENSAJE_SIN_LEER: 0,
  };

  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [tareaFixture] }) });
      return;
    }
    if (request.method() === 'POST' && (postData.includes('_nombreMetodo_=PROC_GET_TAREAS_ASOCIADAS') || postData.includes('_nombreMetodo_=PROC_GET_AGENDAS_TICKET_ADMIN') || postData.includes('_nombreMetodo_=GET_HORARIOS_ASIGNACION'))) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [] }) });
      return;
    }

    await route.continue();
  });
}

test.describe('modal de detalle de tarea: estado vacío combinado de Agenda y Planificación (ba-mejoras-ux-modal-detalle-tarea)', () => {
  test('una tarea sin horarios ni agenda muestra el mensaje de lista vacía en ambos paneles', async ({ page }) => {
    mockearDetalleSinHorariosNiAgenda(page);
    await abrirMisTareas(page);

    const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_SIN_INFO}::"]`);
    await expect(card).toBeVisible();
    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

    await expect(page.locator('#agenda-lista')).toContainText('No hay agendas registradas.');
    await expect(page.locator('#contenedor-historial')).toContainText('No hay registros de horarios.');
  });
});

// Change: ba-ticket-link-mistareas-modal. Fila "Ticket" en el panel "Datos de la tarea" del modal
// de detalle -- visible solo con NRO_TICKET cargado, con link a detalleTicketInterno. Mismo patrón
// de mock (fixture de GET_ASIGNACION_DESARROLLADORES + route.continue() para el resto) que
// mockearDetalleSinHorariosNiAgenda.
const COD_ASIGNACION_FIXTURE_TICKET = 900701;
const COD_ASIGNACION_FIXTURE_SIN_TICKET = 900702;

function mockearDetalleTareaConTicket(page, { codAsignacion, nroTicket }) {
  const tareaFixture = {
    COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
    COD_ASIGNACION_JK3: codAsignacion,
    NOMBRE_ASIGNACION: 'Test PW fila ticket',
    ESTADO_ASIGNACION: 'INICIADA',
    NRO_TICKET: nroTicket,
    FECHA_COMPROMISO: null,
    HORARIO_INICIO: null,
    HORARIO_FIN: null,
    HORAS_TRABAJADAS: '0:00',
    AVANCE: 0,
    DESCRIPCION: 'Fixture de test',
    PRIORIDAD: 2,
    ES_ACTUAL: 0,
    ORDEN_KANBAN: 1,
    HORAS_ESTIMADAS: 1,
    FECHA_HORA_CREA: '2026-10-22T10:00:00',
    DESARROLLADOR_CREA: 'BAUTISTAR',
    DESARROLLADOR_ACTUAL: 'BAUTISTAR',
    COLOR_PERFIL_JK_ACTUAL: '#3B82F6',
    DESARROLLADOR_MOD: 'BAUTISTAR',
    COD_DESARROLLADOR_ACTUAL: Number(COD_DESARROLLADOR_VALIDO),
    ES_DESCANSO: 0,
    COD_TIPO_ASIGNACION_JK3: null,
    NOMBRE_TIPO_ASIGNACION: null,
    COD_PROCESO_SISTEMA: null,
    PROCESO: null,
    COD_EMPRESA: null,
    RAZON_SOCIAL: null,
    COD_DESARROLLADOR_RESP: Number(COD_DESARROLLADOR_VALIDO),
    DESARROLLADOR_RESP: 'BAUTISTAR',
    CON_DEP_ACTIVAS: 0,
    CON_DEP: 0,
    MENSAJE_SIN_LEER: 0,
  };

  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [tareaFixture] }) });
      return;
    }
    if (request.method() === 'POST' && (postData.includes('_nombreMetodo_=PROC_GET_TAREAS_ASOCIADAS') || postData.includes('_nombreMetodo_=PROC_GET_AGENDAS_TICKET_ADMIN') || postData.includes('_nombreMetodo_=GET_HORARIOS_ASIGNACION'))) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [] }) });
      return;
    }

    await route.continue();
  });
}

test.describe('modal de detalle de tarea: fila "Ticket" clickeable (ba-ticket-link-mistareas-modal)', () => {
  test('una tarea con NRO_TICKET cargado muestra la fila "Ticket" con el número', async ({ page }) => {
    mockearDetalleTareaConTicket(page, { codAsignacion: COD_ASIGNACION_FIXTURE_TICKET, nroTicket: 12345 });
    await abrirMisTareas(page);

    const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_TICKET}::"]`);
    await expect(card).toBeVisible();
    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

    await expect(page.locator('#fila-ticket')).toBeVisible();
    await expect(page.locator('#btn-ticket')).toHaveText('12345');
    await expect(page.locator('#btn-ticket')).toHaveClass(/btn-primary/);
  });

  test('una tarea sin NRO_TICKET muestra la fila "Ticket" con texto plano "-", sin botón', async ({ page }) => {
    mockearDetalleTareaConTicket(page, { codAsignacion: COD_ASIGNACION_FIXTURE_SIN_TICKET, nroTicket: null });
    await abrirMisTareas(page);

    const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_SIN_TICKET}::"]`);
    await expect(card).toBeVisible();
    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

    await expect(page.locator('#fila-ticket')).toBeVisible();
    await expect(page.locator('#btn-ticket')).toHaveText('-');
    await expect(page.locator('#btn-ticket')).not.toHaveClass(/btn-primary/);
    await expect(page.locator('#btn-ticket')).not.toHaveAttribute('href', /.+/);
  });

  test('el botón de la fila "Ticket" apunta a detalleTicketInterno con el número de ticket', async ({ page }) => {
    mockearDetalleTareaConTicket(page, { codAsignacion: COD_ASIGNACION_FIXTURE_TICKET, nroTicket: 12345 });
    await abrirMisTareas(page);

    const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_TICKET}::"]`);
    await expect(card).toBeVisible();
    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

    await expect(page.locator('#btn-ticket')).toHaveAttribute('href', '/abm/detalleTicketInterno?nroTicket=12345');
  });
});

// Change: ba-permitir-salto-linea-textarea (ver openspec/changes/ba-permitir-salto-linea-textarea).
// El veto genérico `$("form").keypress` de las plantillas compartidas (Portal de Tickets, Sistema de
// Tickets, CREAR AUTOGESTION, LOGIN CREAR AUTOGESTION) bloqueaba Enter en cualquier control dentro
// de un <form>, incluidos los TEXTAREA nativos de JK3 (COD_TIPO_CONTROL=5) como #descripcionAEA. Se
// usa page.keyboard (no .fill()) para ejercitar el keypress/keydown real del navegador, no solo
// setear el value por JS.
test.describe('descripcionAEA: Enter inserta salto de línea (ba-permitir-salto-linea-textarea)', () => {
  test('escribir con Enter entre líneas inserta un salto de línea y no envía/cierra el modal', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);

    await page.locator('#BTN_AGREGAR_TAREA').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();

    await page.locator('#descripcionAEA').click();
    await page.keyboard.type('Primera línea');
    await page.keyboard.press('Enter');
    await page.keyboard.type('Segunda línea');

    await expect(page.locator('#descripcionAEA')).toHaveValue('Primera línea\nSegunda línea');
    // El Enter no debe haber disparado el submit del ABM ni cerrado el modal.
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  });

  test('guardar una tarea con descripción multilínea conserva los saltos de línea al reabrirla', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const llamadasAlta = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');

    await page.locator('#BTN_AGREGAR_TAREA').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();

    const nombreTarea = `Test PW multilinea ${Date.now()}`;
    await completarCamposObligatoriosAlta(page, nombreTarea);

    await page.locator('#descripcionAEA').fill('');
    await page.locator('#descripcionAEA').click();
    await page.keyboard.type('Línea uno');
    await page.keyboard.press('Enter');
    await page.keyboard.type('Línea dos');

    await page.locator('#CONTROL_FORM_170422472').click();

    await expect.poll(() => llamadasAlta.length, {
      message: 'esperando la llamada a SET_ASIGNACION_JK3',
    }).toBeGreaterThan(0);
    expect(llamadasAlta[0].get('DESCRIPCION')).toBe('Línea uno\nLínea dos');
    await expect(page.locator('#modal-agregar-tarea')).toBeHidden();

    const card = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
    await expect(page.locator('#descripcionAEA')).toHaveValue('Línea uno\nLínea dos');
  });
});

// Change: ba-mensajes-markdown-mistareas (ver openspec/changes/ba-mensajes-markdown-mistareas).
// Cubre misTareas/salto-linea-mensaje-chat: item.MENSAJE ahora se renderiza con
// marked.parse(item.MENSAJE || '', { breaks: true }) (mismo criterio que detalleTicket.spec.js/
// detalleTicketInterno.spec.js), reemplazando el `<span style="white-space: pre-wrap;">` de texto
// plano que usaba el change archivado ba-saltos-linea-mensajes-markdown.
test('un comentario de tarea con `\\n` simple se ve en líneas separadas en el chat de comentarios', async ({ page }) => {
  await abrirMisTareasComoAdmin(page);
  const nombreTarea = `Test PW salto de linea comentario ${Date.now()}`;

  await page.locator('#BTN_AGREGAR_TAREA').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
  await completarCamposObligatoriosAlta(page, nombreTarea);
  await page.locator('#CONTROL_FORM_170422472').click();
  await expect(page.locator('#modal-agregar-tarea')).toBeHidden();

  const card = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();

  await page.locator('#textarea-comentario').click();
  await page.keyboard.type('Primera línea');
  await page.keyboard.press('Enter');
  await page.keyboard.type('Segunda línea');
  await page.locator('#BUTTON_ENVIAR').click();

  const bloqueMensaje = page.locator('#contenedor-mensajes .small.text-dark.fw-medium').last();
  await expect(bloqueMensaje.locator('br')).toHaveCount(1);
  await expect(bloqueMensaje).toContainText('Primera línea');
  await expect(bloqueMensaje).toContainText('Segunda línea');
});

test.describe('render de Markdown en el chat de comentarios (ba-mensajes-markdown-mistareas)', () => {
  test('un comentario con sintaxis Markdown (negrita, lista, encabezado) se renderiza como HTML', async ({ page }) => {
    const mensajes = [
      {
        FECHA_HORA_CREO: '2026-11-01T10:00:00',
        COD_CATEGORIA_MENSAJE: null,
        COD_USUARIO: Number(COD_DESARROLLADOR_VALIDO),
        MENSAJE: '**negrita**\n- item uno\n- item dos\n# encabezado',
        COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
        DESARROLLADOR: 'Usuario Dev',
        COLOR_PERFIL_JK: '#2196F3',
      },
    ];
    mockearComposerChatYAdjuntos(page, { mensajes });
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    const bloqueMensaje = page.locator('#contenedor-mensajes .small.text-dark.fw-medium').last();
    await expect(bloqueMensaje.locator('strong')).toHaveText('negrita');
    await expect(bloqueMensaje.locator('li')).toHaveCount(2);
    await expect(bloqueMensaje.locator('h1')).toHaveText('encabezado');
  });

  test('un comentario sin ningún markup especial se muestra igual que antes, sin romperse', async ({ page }) => {
    const mensajes = [
      {
        FECHA_HORA_CREO: '2026-11-01T10:00:00',
        COD_CATEGORIA_MENSAJE: null,
        COD_USUARIO: Number(COD_DESARROLLADOR_VALIDO),
        MENSAJE: 'Mensaje simple sin markup',
        COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
        DESARROLLADOR: 'Usuario Dev',
        COLOR_PERFIL_JK: '#2196F3',
      },
    ];
    mockearComposerChatYAdjuntos(page, { mensajes });
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    const bloqueMensaje = page.locator('#contenedor-mensajes .small.text-dark.fw-medium').last();
    await expect(bloqueMensaje).toHaveText('Mensaje simple sin markup');
    await expect(bloqueMensaje.locator('br')).toHaveCount(0);
  });
});

// Change: ba-unificar-avatar-perfil-procs. PROC_GET_MENSAJES_ASIGNACION agrega FOTO_USUARIO -- el
// avatar del mensaje de asignación prioriza la foto de perfil del autor sobre color+iniciales.
test.describe('mensajes de asignación: avatar con foto de perfil (ba-unificar-avatar-perfil-procs)', () => {
  test('mensaje con FOTO_USUARIO cargada muestra la imagen en vez del círculo de color + iniciales', async ({ page }) => {
    const mensajes = [
      {
        FECHA_HORA_CREO: '2026-11-01T10:00:00',
        COD_CATEGORIA_MENSAJE: null,
        COD_USUARIO: Number(COD_DESARROLLADOR_VALIDO),
        MENSAJE: 'Mensaje con foto de perfil',
        COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
        DESARROLLADOR: 'Usuario Dev',
        COLOR_PERFIL_JK: '#2196F3',
        FOTO_USUARIO: '/uploads/perfiles/170421-foto.jpg',
      },
    ];
    mockearComposerChatYAdjuntos(page, { mensajes });
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    const mensaje = page.locator('#contenedor-mensajes .d-flex.gap-3').last();
    await expect(mensaje.locator('img')).toHaveAttribute('src', '/uploads/perfiles/170421-foto.jpg');
  });

  test('mensaje sin FOTO_USUARIO muestra color + iniciales, igual que antes', async ({ page }) => {
    const mensajes = [
      {
        FECHA_HORA_CREO: '2026-11-01T10:00:00',
        COD_CATEGORIA_MENSAJE: null,
        COD_USUARIO: Number(COD_DESARROLLADOR_VALIDO),
        MENSAJE: 'Mensaje sin foto de perfil',
        COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
        DESARROLLADOR: 'Usuario Dev',
        COLOR_PERFIL_JK: '#2196F3',
        FOTO_USUARIO: null,
      },
    ];
    mockearComposerChatYAdjuntos(page, { mensajes });
    await abrirMisTareas(page);
    await abrirDetalleTareaComposer(page);

    const mensaje = page.locator('#contenedor-mensajes .d-flex.gap-3').last();
    await expect(mensaje.locator('img')).toHaveCount(0);
    await expect(mensaje.locator('.rounded-circle')).toContainText('UD');
  });
});

// Change: ba-fix-mensajes-duplicados-mistareas (ver openspec/changes/ba-fix-mensajes-duplicados-mistareas).
// Cubre misTareas/mensajes-sin-duplicados: el frontend renderiza un bloque por cada fila que
// devuelve PROC_GET_MENSAJES_ASIGNACION (sin dedup propio -- ver 170421183-FORM_SCRIPTS.js,
// recargarMensajes), así que el mock simula la respuesta ya corregida del SP (una fila por
// mensaje, aun cuando ambos mensajes comparten COD_DESARROLLADOR con dos COD_USUARIO distintos
// vinculados) y verifica que el modal no muestre dos burbujas con el mismo texto.
test('el hilo de mensajes no muestra duplicados cuando el desarrollador autor tiene más de un usuario vinculado', async ({ page }) => {
  const mensajes = [
    {
      FECHA_HORA_CREO: '2026-11-01T10:00:00',
      COD_CATEGORIA_MENSAJE: null,
      COD_USUARIO: 22,
      MENSAJE: 'Primer mensaje del hilo',
      COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
      DESARROLLADOR: 'Usuario Soporte',
      COLOR_PERFIL_JK: '#2196F3',
    },
    {
      FECHA_HORA_CREO: '2026-11-01T10:05:00',
      COD_CATEGORIA_MENSAJE: null,
      COD_USUARIO: Number(COD_DESARROLLADOR_VALIDO),
      MENSAJE: 'Segundo mensaje del hilo',
      COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
      DESARROLLADOR: 'Usuario Dev',
      COLOR_PERFIL_JK: '#2196F3',
    },
  ];
  mockearComposerChatYAdjuntos(page, { mensajes });
  await abrirMisTareas(page);
  await abrirDetalleTareaComposer(page);

  const burbujas = page.locator('#contenedor-mensajes .small.text-dark.fw-medium');
  await expect(burbujas).toHaveCount(2);
  await expect(burbujas.nth(0)).toHaveText('Primer mensaje del hilo');
  await expect(burbujas.nth(1)).toHaveText('Segundo mensaje del hilo');
});

// Change: ba-abm-mistareas-adjunto-imagen-kanban (tarea JKmate #6595, spec: misTareas/imagen-
// adjunta-kanban-card). GET_ASIGNACION_DESARROLLADORES agrega ADJUNTO_NOMBRE/ADJUNTO_EXTENCION/
// ADJUNTO_RUTA (primer adjunto de la tarea); construirTarea() las usa para decidir si renderiza un
// <img> entre el bloque ID/badges y el título. Se mockea solo GET_ASIGNACION_DESARROLLADORES (mismo
// patrón que mockearPanelEnCurso) con una fila fija por test, dejando pasar el resto de los
// webservices del onLoad sin mockear.
const COD_ASIGNACION_FIXTURE_ADJUNTO_IMG = 900501;
const COD_ASIGNACION_FIXTURE_ADJUNTO_NO_IMG = 900502;
const COD_ASIGNACION_FIXTURE_SIN_ADJUNTO = 900503;

function tareaFixtureConAdjunto(cod, { nombre, extencion, ruta } = {}) {
  return {
    COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
    COD_ASIGNACION_JK3: cod,
    NOMBRE_ASIGNACION: `Test PW adjunto imagen ${cod}`,
    ESTADO_ASIGNACION: 'POR INICIAR',
    NRO_TICKET: null,
    FECHA_COMPROMISO: null,
    HORARIO_INICIO: null,
    HORARIO_FIN: null,
    HORAS_TRABAJADAS: '0:00',
    AVANCE: 0,
    DESCRIPCION: 'Fixture de test',
    PRIORIDAD: 3,
    ES_ACTUAL: 0,
    ORDEN_KANBAN: 1,
    HORAS_ESTIMADAS: 1,
    FECHA_HORA_CREA: '2026-11-01T10:00:00',
    DESARROLLADOR_CREA: 'BAUTISTAR',
    DESARROLLADOR_ACTUAL: 'BAUTISTAR',
    COLOR_PERFIL_JK_ACTUAL: '#3B82F6',
    DESARROLLADOR_MOD: 'BAUTISTAR',
    COD_DESARROLLADOR_ACTUAL: Number(COD_DESARROLLADOR_VALIDO),
    ES_DESCANSO: 0,
    COD_TIPO_ASIGNACION_JK3: null,
    NOMBRE_TIPO_ASIGNACION: null,
    COD_PROCESO_SISTEMA: null,
    PROCESO: null,
    COD_EMPRESA: null,
    RAZON_SOCIAL: null,
    COD_DESARROLLADOR_RESP: Number(COD_DESARROLLADOR_VALIDO),
    DESARROLLADOR_RESP: 'BAUTISTAR',
    CON_DEP_ACTIVAS: 0,
    CON_DEP: 0,
    MENSAJE_SIN_LEER: 0,
    ADJUNTO_NOMBRE: nombre ?? null,
    ADJUNTO_EXTENCION: extencion ?? null,
    ADJUNTO_RUTA: ruta ?? null,
  };
}

function mockearTareasConAdjunto(page, tareas) {
  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: tareas }),
      });
      return;
    }

    await route.continue();
  });
}

test.describe('imagen del primer adjunto en kanban-card (ba-abm-mistareas-adjunto-imagen-kanban)', () => {
  test('una tarea cuyo primer adjunto es imagen la muestra entre el ID y el título', async ({ page }) => {
    const tarea = tareaFixtureConAdjunto(COD_ASIGNACION_FIXTURE_ADJUNTO_IMG, {
      nombre: 'captura.png',
      extencion: 'png',
      ruta: 'adjuntos/captura-test.png',
    });
    mockearTareasConAdjunto(page, [tarea]);
    await abrirMisTareas(page);

    const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_ADJUNTO_IMG}::"]`);
    await expect(card).toBeVisible();

    const img = card.locator('img');
    await expect(img).toHaveCount(1);
    await expect(img).toHaveAttribute('src', /adjuntos\/captura-test\.png$/);

    // La imagen va entre el bloque ID/badges (primer div del card-body) y el título (.nombre-tarea).
    const ordenRelativo = await card.evaluate((cardEl) => {
      const children = Array.from(cardEl.querySelector('.card-body').children);
      const idxImg = children.findIndex((el) => el.tagName === 'IMG');
      const idxTitulo = children.findIndex((el) => el.classList.contains('nombre-tarea'));
      return { idxImg, idxTitulo };
    });
    expect(ordenRelativo.idxImg).toBeGreaterThan(0);
    expect(ordenRelativo.idxImg).toBeLessThan(ordenRelativo.idxTitulo);
  });

  // ba-ampliar-formatos-adjuntos-permitidos: bmp/webp se unifican al mismo set "es imagen" que ya
  // usa el carrousel, dejando de verse como ícono genérico en el thumbnail de kanban.
  test('una tarea cuyo primer adjunto es .bmp también la muestra como imagen en el thumbnail', async ({ page }) => {
    const tarea = tareaFixtureConAdjunto(COD_ASIGNACION_FIXTURE_ADJUNTO_IMG, {
      nombre: 'captura.bmp',
      extencion: 'bmp',
      ruta: 'adjuntos/captura-test.bmp',
    });
    mockearTareasConAdjunto(page, [tarea]);
    await abrirMisTareas(page);

    const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_ADJUNTO_IMG}::"]`);
    await expect(card).toBeVisible();
    await expect(card.locator('img')).toHaveCount(1);
  });

  test('una tarea cuyo primer adjunto no es imagen, o sin adjuntos, no muestra imagen ni deja hueco', async ({ page }) => {
    const tareaNoImagen = tareaFixtureConAdjunto(COD_ASIGNACION_FIXTURE_ADJUNTO_NO_IMG, {
      nombre: 'planilla.pdf',
      extencion: 'pdf',
      ruta: 'adjuntos/planilla-test.pdf',
    });
    const tareaSinAdjunto = tareaFixtureConAdjunto(COD_ASIGNACION_FIXTURE_SIN_ADJUNTO);
    mockearTareasConAdjunto(page, [tareaNoImagen, tareaSinAdjunto]);
    await abrirMisTareas(page);

    const cardNoImagen = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_ADJUNTO_NO_IMG}::"]`);
    const cardSinAdjunto = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_SIN_ADJUNTO}::"]`);
    await expect(cardNoImagen).toBeVisible();
    await expect(cardSinAdjunto).toBeVisible();

    await expect(cardNoImagen.locator('img')).toHaveCount(0);
    await expect(cardSinAdjunto.locator('img')).toHaveCount(0);
  });

  test('el título, los badges y el footer mantienen su padding visual con y sin imagen de adjunto', async ({ page }) => {
    const tareaConImagen = tareaFixtureConAdjunto(COD_ASIGNACION_FIXTURE_ADJUNTO_IMG, {
      nombre: 'captura.png',
      extencion: 'png',
      ruta: 'adjuntos/captura-test.png',
    });
    const tareaSinAdjunto = tareaFixtureConAdjunto(COD_ASIGNACION_FIXTURE_SIN_ADJUNTO);
    mockearTareasConAdjunto(page, [tareaConImagen, tareaSinAdjunto]);
    await abrirMisTareas(page);

    for (const cod of [COD_ASIGNACION_FIXTURE_ADJUNTO_IMG, COD_ASIGNACION_FIXTURE_SIN_ADJUNTO]) {
      const card = page.locator(`.kanban-card[data-id^="${cod}::"]`);
      await expect(card).toBeVisible();
      await expect(card.locator('.card-body')).toHaveClass(/\bp-0\b/);

      const bloqueIdBadges = card.locator('.card-body > div').first();
      await expect(bloqueIdBadges).toHaveClass(/\bpx-2\b/);
      await expect(bloqueIdBadges).toHaveClass(/\bpt-2\b/);

      await expect(card.locator('.nombre-tarea')).toHaveClass(/\bpx-2\b/);

      const footer = card.locator('.card-body > div').last();
      await expect(footer).toHaveClass(/\bpx-2\b/);
      await expect(footer).toHaveClass(/\bpb-2\b/);
    }
  });
});

// Change: ba-mistareas-modal-stacking-refresh (spec: misTareas/actualizacion-automatica-listado).
// Decisión tomada en vivo con el desarrollador durante la implementación (ver spec.md actualizado):
// el tablero NO se recarga en cada guardado individual (adjunto/editar-desc/derivar) -- se marca un
// flag `huboCambiosDetalleTarea` (FORM_SCRIPTS.js) en cada guardado exitoso y se consulta recién al
// cerrar #modal-detalle-tarea, repintando el tablero solo si hubo al menos un cambio durante esa
// visita. #modal-agenda-tarea queda fuera (carga un iframe a otro formulario, sin forma de saber si
// ahí se guardó algo).
const COD_ASIGNACION_FIXTURE_REFRESCO = 900701;

function mockearDetalleParaRefrescoAlCerrar(page, { setArchivoOk = true, editarDescOk = true, derivarOk = true, adjuntosIniciales = [] } = {}) {
  // ba-recargar-adjuntos-mistareas (tarea JKmate #6723): estado mutable de adjuntos, para que
  // SET_ARCHIVO_ASIGNACION / PROC_DEL_ARCHIVO_ASIGNACION / GET_ARCHIVO_ASIGNACION y la portada que
  // expone GET_ASIGNACION_DESARROLLADORES (ADJUNTO_NOMBRE/EXTENCION/RUTA, ver construirTarea)
  // reflejen altas/bajas reales entre llamadas, igual que haría la base.
  let adjuntos = adjuntosIniciales.slice();

  function primerAdjunto() {
    if (adjuntos.length === 0) return null;
    return adjuntos.slice().sort((a, b) => a.COD_ARCHIVO_ASIGNACION_JK3 - b.COD_ARCHIVO_ASIGNACION_JK3)[0];
  }

  function tareaFixture() {
    const primero = primerAdjunto();
    return {
      COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
      COD_ASIGNACION_JK3: COD_ASIGNACION_FIXTURE_REFRESCO,
      NOMBRE_ASIGNACION: 'Test PW refresco al cerrar detalle',
      ESTADO_ASIGNACION: 'INICIADA',
      NRO_TICKET: null,
      FECHA_COMPROMISO: null,
      HORARIO_INICIO: null,
      HORARIO_FIN: null,
      HORAS_TRABAJADAS: '0:00',
      AVANCE: 0,
      DESCRIPCION: 'Fixture de test',
      PRIORIDAD: 3,
      ES_ACTUAL: 0,
      ORDEN_KANBAN: 1,
      HORAS_ESTIMADAS: 1,
      FECHA_HORA_CREA: '2026-11-01T10:00:00',
      DESARROLLADOR_CREA: 'BAUTISTAR',
      DESARROLLADOR_ACTUAL: 'BAUTISTAR',
      COLOR_PERFIL_JK_ACTUAL: '#3B82F6',
      DESARROLLADOR_MOD: 'BAUTISTAR',
      COD_DESARROLLADOR_ACTUAL: Number(COD_DESARROLLADOR_VALIDO),
      ES_DESCANSO: 0,
      COD_TIPO_ASIGNACION_JK3: null,
      NOMBRE_TIPO_ASIGNACION: null,
      COD_PROCESO_SISTEMA: null,
      PROCESO: null,
      COD_EMPRESA: null,
      RAZON_SOCIAL: null,
      COD_DESARROLLADOR_RESP: Number(COD_DESARROLLADOR_VALIDO),
      DESARROLLADOR_RESP: 'BAUTISTAR',
      CON_DEP_ACTIVAS: 0,
      CON_DEP: 0,
      MENSAJE_SIN_LEER: 0,
      ADJUNTO_NOMBRE: primero ? primero.NOMBRE : null,
      ADJUNTO_EXTENCION: primero ? primero.EXTENCION : null,
      ADJUNTO_RUTA: primero ? primero.RUTA : null,
    };
  }

  let llamadasGetAsignacion = 0;

  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')) {
      llamadasGetAsignacion++;
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [tareaFixture()] }) });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ACTUAL_HORARIOS_DES')) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [] }) });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ARCHIVO_ASIGNACION')) {
      const ordenados = adjuntos.slice().sort((a, b) => a.COD_ARCHIVO_ASIGNACION_JK3 - b.COD_ARCHIVO_ASIGNACION_JK3);
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: ordenados }) });
      return;
    }
    if (request.method() === 'POST' && (postData.includes('_nombreMetodo_=PROC_GET_MENSAJES_ASIGNACION') || postData.includes('_nombreMetodo_=PROC_GET_TAREAS_ASOCIADAS') || postData.includes('_nombreMetodo_=PROC_GET_AGENDAS_TICKET_ADMIN') || postData.includes('_nombreMetodo_=GET_HORARIOS_ASIGNACION'))) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [] }) });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=SET_ARCHIVO_ASIGNACION')) {
      if (!setArchivoOk) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ MENSAJE: 'Error simulado de test' }] }) });
        return;
      }
      const nuevoCod = adjuntos.reduce((max, a) => Math.max(max, a.COD_ARCHIVO_ASIGNACION_JK3), 0) + 1;
      adjuntos.push({ COD_ARCHIVO_ASIGNACION_JK3: nuevoCod, NOMBRE: 'adjunto-test.png', EXTENCION: 'png', RUTA: 'adjuntos/adjunto-test.png' });
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ MENSAJE: '' }] }) });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_DEL_ARCHIVO_ASIGNACION')) {
      const params = new URLSearchParams(postData);
      const codEliminar = Number(params.get('COD_ARCHIVO_ASIGNACION_JK3'));
      adjuntos = adjuntos.filter((a) => a.COD_ARCHIVO_ASIGNACION_JK3 !== codEliminar);
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ MENSAJE: '' }] }) });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=EDITAR_DESCRIPCION_ASIGNACION')) {
      if (!editarDescOk) {
        await route.fulfill({ status: 500, contentType: 'application/json', body: JSON.stringify({ codError: 1, mensaje: 'Error simulado de test' }) });
        return;
      }
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ MENSAJE: '' }] }) });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=SET_SOLICITUD_ASIGNACION_JK3')) {
      if (!derivarOk) {
        await route.fulfill({ status: 500, contentType: 'application/json', body: JSON.stringify({ codError: 1, mensaje: 'Error simulado de test' }) });
        return;
      }
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ MENSAJE: '' }] }) });
      return;
    }
    if (request.url().includes('recibirarchivobase64')) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ URL: 'adjuntos/test-fixture.png' }) });
      return;
    }

    await route.continue();
  });

  return { getLlamadasGetAsignacion: () => llamadasGetAsignacion };
}

async function abrirDetalleTareaRefresco(page) {
  const card = page.locator(`.kanban-card[data-id^="${COD_ASIGNACION_FIXTURE_REFRESCO}::"]`);
  await expect(card).toBeVisible();
  await card.click();
  await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
}

// #modal-derivar y #modal-agenda-tarea son descendientes reales de #modal-detalle-tarea en el DOM
// compilado (COD_PROCESO_SIST_CONTROL_PADRE=17042377 en form.json, confirmado real -- no solo
// metadata del builder) mientras no se les aplicó su propio `insertAfter` -- un selector descendiente
// genérico (`#modal-detalle-tarea .modal-header .close`) matchea también SUS botones de cierre
// anidados, no solo el de #modal-detalle-tarea. Encadenar `>` fuerza el propio header directo.
function cerrarModalDetalleTarea(page) {
  return page.locator('#modal-detalle-tarea > .modal-dialog > .modal-content > .modal-header > .close').click();
}

test.describe('refresco del tablero al cerrar el detalle, solo si hubo cambios (ba-mistareas-modal-stacking-refresh)', () => {
  test('agregar un adjunto y cerrar el detalle dispara recargarTareas()', async ({ page }) => {
    const spies = mockearDetalleParaRefrescoAlCerrar(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaRefresco(page);
    const llamadasAntes = spies.getLlamadasGetAsignacion();

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();
    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBeGreaterThan(0);
    // Cierra el modal de adjuntos antes de enviar: #BUTTON_ENVIAR vive en el composer de
    // #modal-detalle-tarea, no dentro de #modal-adjuntar-archivos-tarea -- con el modal todavía
    // abierto, su diálogo (centrado, position:fixed) puede tapar el click real sobre ese botón.
    await modalAdjuntos.locator('.modal-dialog .modal-header .close').click();
    await expect(modalAdjuntos).toBeHidden();
    await page.locator('#BUTTON_ENVIAR').click();
    // No se puede verificar acá vía `window.huboCambiosDetalleTarea` (bug preexistente, ajeno a
    // este change: esa variable es un `let` de scope local a FORM_SCRIPTS.js -- cargarArchivo()
    // la togglea correctamente ahí mismo, pero otros tres eventos de control le asignan sin
    // declararla, creando un global implícito en `window` que es una variable DISTINTA; recién por
    // eso leer `window.huboCambiosDetalleTarea` funciona para derivar/editar descripción pero nunca
    // para el flujo de adjuntos). Se espera en cambio la señal observable real: la grilla de
    // staging se vacía tras `cargarAdjuntos()`, que es lo que confirma que el guardado terminó.
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBe(0);

    await cerrarModalDetalleTarea(page);
    await expect.poll(() => spies.getLlamadasGetAsignacion()).toBeGreaterThan(llamadasAntes);
  });

  test('editar la descripción y cerrar el detalle dispara recargarTareas()', async ({ page }) => {
    const spies = mockearDetalleParaRefrescoAlCerrar(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaRefresco(page);
    const llamadasAntes = spies.getLlamadasGetAsignacion();

    await page.locator('button[onclick="abrirModalEdicion()"]').click();
    await expect(page.locator('#modal-editar-desc')).toBeVisible();
    await page.locator('#editar-descripcion').fill('Descripción editada por el test');
    await page.locator('#CONTROL_FORM_17042437').click();
    await expect.poll(() => page.evaluate(() => window.huboCambiosDetalleTarea)).toBe(true);

    // #modal-editar-desc sigue abierto (este evento no lo cierra) -- tapa el click sobre el botón
    // de cierre de #modal-detalle-tarea si no se cierra antes.
    await page.locator('#modal-editar-desc .modal-header .close').click();
    await expect(page.locator('#modal-editar-desc')).toBeHidden();

    await cerrarModalDetalleTarea(page);
    await expect.poll(() => spies.getLlamadasGetAsignacion()).toBeGreaterThan(llamadasAntes);
  });

  test('derivar la tarea y cerrar el detalle dispara recargarTareas()', async ({ page }) => {
    const spies = mockearDetalleParaRefrescoAlCerrar(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaRefresco(page);
    const llamadasAntes = spies.getLlamadasGetAsignacion();

    await page.locator('#CONTROL_FORM_17042393').click();
    const modalDerivar = page.locator('#modal-derivar');
    await expect(modalDerivar).toBeVisible();

    // PROC_GET_DESARROLLADORES/tipo de asignación no están mockeados acá (van contra el backend
    // real, igual que el test preexistente "abrir #modal-derivar carga opciones...") -- el page.route
    // con muchas ramas de este describe puede sumarle latencia al route.continue() de estas llamadas
    // reales, de ahí el timeout más generoso que el default de expect.poll (5s).
    const selectDesarrollador = modalDerivar.locator('#selDesDerivar');
    await expect.poll(() => selectDesarrollador.locator('option').count(), { timeout: 15000 }).toBeGreaterThan(1);
    const valorDesarrollador = await selectDesarrollador.locator('option').nth(1).getAttribute('value');
    await selectDesarrollador.selectOption(valorDesarrollador);

    const selectTipo = modalDerivar.locator('#selTipoDerivar');
    await expect.poll(() => selectTipo.locator('option').count(), { timeout: 15000 }).toBeGreaterThan(1);
    const valorTipo = await selectTipo.locator('option').nth(1).getAttribute('value');
    await selectTipo.selectOption(valorTipo);

    await page.locator('#txtNotaDerivar').fill('Nota de derivación del test');
    await page.locator('#CONTROL_FORM_170422497').click();
    await expect(modalDerivar).toBeHidden();
    await expect.poll(() => page.evaluate(() => window.huboCambiosDetalleTarea)).toBe(true);

    await cerrarModalDetalleTarea(page);
    await expect.poll(() => spies.getLlamadasGetAsignacion()).toBeGreaterThan(llamadasAntes);
  });

  test('cerrar el detalle sin ningún cambio no dispara recargarTareas()', async ({ page }) => {
    const spies = mockearDetalleParaRefrescoAlCerrar(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaRefresco(page);
    const llamadasAntes = spies.getLlamadasGetAsignacion();

    await cerrarModalDetalleTarea(page);
    // No hay ninguna señal de "ya terminó" a esperar (es, precisamente, la ausencia de una llamada)
    // -- se da un margen fijo para que una llamada indebida termine de viajar antes de comprobar.
    await page.waitForTimeout(1000);
    expect(spies.getLlamadasGetAsignacion()).toBe(llamadasAntes);
  });

  test('un guardado de adjunto fallido no cuenta como cambio: cerrar el detalle no dispara recargarTareas()', async ({ page }) => {
    const spies = mockearDetalleParaRefrescoAlCerrar(page, { setArchivoOk: false });
    await abrirMisTareas(page);
    await abrirDetalleTareaRefresco(page);
    const llamadasAntes = spies.getLlamadasGetAsignacion();

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();
    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBeGreaterThan(0);
    // Mismo motivo que en el test de éxito: cerrar el modal de adjuntos antes de enviar, para que
    // el click real sobre #BUTTON_ENVIAR (fuera de ese modal) no quede tapado.
    await modalAdjuntos.locator('.modal-dialog .modal-header .close').click();
    await expect(modalAdjuntos).toBeHidden();
    await page.locator('#BUTTON_ENVIAR').click();

    const alerta = page.locator('#bsmsg-alert');
    await expect(alerta.locator('.bsmsg-mensaje')).toContainText('Error simulado de test');
    await page.keyboard.press('Escape');
    await expect(alerta).toBeHidden();

    expect(await page.evaluate(() => window.huboCambiosDetalleTarea)).toBe(false);

    await cerrarModalDetalleTarea(page);
    await page.waitForTimeout(1000);
    expect(spies.getLlamadasGetAsignacion()).toBe(llamadasAntes);
  });

  test('un guardado de descripción fallido no cuenta como cambio: cerrar el detalle no dispara recargarTareas()', async ({ page }) => {
    const spies = mockearDetalleParaRefrescoAlCerrar(page, { editarDescOk: false });
    await abrirMisTareas(page);
    await abrirDetalleTareaRefresco(page);
    const llamadasAntes = spies.getLlamadasGetAsignacion();

    await page.locator('button[onclick="abrirModalEdicion()"]').click();
    await expect(page.locator('#modal-editar-desc')).toBeVisible();
    await page.locator('#editar-descripcion').fill('Descripción editada por el test');
    await page.locator('#CONTROL_FORM_17042437').click();

    // El callback de error de este evento llama BSAlert(error) (ver CONTROL_FORM_17042437_CLICK.js)
    // -- #bsmsg-alert queda arriba de todo y tapa el resto de la página hasta que se cierra.
    const alerta = page.locator('#bsmsg-alert');
    await expect(alerta).toBeVisible();
    await page.keyboard.press('Escape');
    await expect(alerta).toBeHidden();

    expect(await page.evaluate(() => window.huboCambiosDetalleTarea)).toBe(false);

    await page.locator('#modal-editar-desc .modal-header .close').click();
    await cerrarModalDetalleTarea(page);
    await page.waitForTimeout(1000);
    expect(spies.getLlamadasGetAsignacion()).toBe(llamadasAntes);
  });

  // Change: ba-recargar-adjuntos-mistareas (tarea JKmate #6723). Suma la eliminación del adjunto
  // portada (el primero del listado, menor COD_ARCHIVO_ASIGNACION_JK3) como disparador más de
  // recargarTareas() al cerrar el detalle, junto a los ya cubiertos arriba.
  test('eliminar el único adjunto (portada) y cerrar el detalle dispara recargarTareas()', async ({ page }) => {
    const spies = mockearDetalleParaRefrescoAlCerrar(page, {
      adjuntosIniciales: [{ COD_ARCHIVO_ASIGNACION_JK3: 1, NOMBRE: 'foto.png', EXTENCION: 'png', RUTA: 'adjuntos/foto.png' }],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaRefresco(page);
    const llamadasAntes = spies.getLlamadasGetAsignacion();

    await expect(page.locator('#contenedor-adjuntos-ticket .card')).toHaveCount(1);
    await page.locator('#contenedor-adjuntos-ticket .icon-trash').first().click();
    const modalElim = page.locator('#modal-elim-adjunto');
    await expect(modalElim).toBeVisible();
    await page.locator('#CONTROL_FORM_17042449').click();
    await expect(modalElim).toBeHidden();
    await expect(page.locator('#contenedor-adjuntos-ticket .card')).toHaveCount(0);
    await expect.poll(() => page.evaluate(() => window.huboCambiosDetalleTarea)).toBe(true);

    await cerrarModalDetalleTarea(page);
    await expect.poll(() => spies.getLlamadasGetAsignacion()).toBeGreaterThan(llamadasAntes);
  });

  test('eliminar un adjunto que no es portada y cerrar el detalle no dispara recargarTareas()', async ({ page }) => {
    const spies = mockearDetalleParaRefrescoAlCerrar(page, {
      adjuntosIniciales: [
        { COD_ARCHIVO_ASIGNACION_JK3: 1, NOMBRE: 'primero.png', EXTENCION: 'png', RUTA: 'adjuntos/primero.png' },
        { COD_ARCHIVO_ASIGNACION_JK3: 2, NOMBRE: 'segundo.png', EXTENCION: 'png', RUTA: 'adjuntos/segundo.png' },
      ],
    });
    await abrirMisTareas(page);
    await abrirDetalleTareaRefresco(page);
    const llamadasAntes = spies.getLlamadasGetAsignacion();

    await expect(page.locator('#contenedor-adjuntos-ticket .card')).toHaveCount(2);
    await page.locator('#contenedor-adjuntos-ticket .icon-trash').nth(1).click();
    const modalElim = page.locator('#modal-elim-adjunto');
    await expect(modalElim).toBeVisible();
    await page.locator('#CONTROL_FORM_17042449').click();
    await expect(modalElim).toBeHidden();
    await expect(page.locator('#contenedor-adjuntos-ticket .card')).toHaveCount(1);
    expect(await page.evaluate(() => window.huboCambiosDetalleTarea)).toBe(false);

    await cerrarModalDetalleTarea(page);
    await page.waitForTimeout(1000);
    expect(spies.getLlamadasGetAsignacion()).toBe(llamadasAntes);
  });
});

// Change: ba-fix-modal-archivados-mistareas (tarea JKmate #6655, specs: misTareas/busqueda-modal-
// archivados, misTareas/dimensionamiento-fijo-modales-tareas, misTareas/busqueda-orden-modal-
// tareas-columna). Cubre el fix del buscador de #modal-archivados (CONTROL_FORM_170422488, antes
// roto por el rebind global de moverBusqueda() -- ver comentario en recargarTareas/
// FORM_SCRIPTS.js), el tamaño fijo de ambos modales al buscar/reordenar, y el ocultamiento de la
// barra nativa de DataTables en #modal-tareas-columna.

test('escribir en "Buscar" filtra GRID_ARCHIVADOS y vaciarlo restaura todas las filas en el orden vigente', async ({ page }) => {
  const esperaInicial = esperaRespuestaGetAsignacionDesarrolladores(page);
  await abrirMisTareas(page);
  const filasIniciales = await filasWebservice(await esperaInicial);
  const archivadasIniciales = filasIniciales.filter((f) => (f.ESTADO_ASIGNACION || '').toUpperCase() === 'ARCHIVADO');
  test.skip(archivadasIniciales.length < 1, 'Se necesita al menos 1 tarea ARCHIVADO en la instancia real para este test.');

  await page.locator('#BTN_ARCHIVADOS').click();
  await expect(page.locator('#modal-archivados')).toBeVisible();

  const primeraFila = page.locator('#GRID_ARCHIVADOS table tbody tr').first();
  const codigoBuscado = (await primeraFila.locator('td:nth-child(2)').innerText()).trim().replace(/^#D-/, '');

  const buscador = page.locator('#CONTROL_FORM_170422488');
  await buscador.fill(codigoBuscado);

  await expect.poll(() => codigosEnGridArchivados(page), {
    message: 'esperando que el filtro deje solo las filas que matchean',
  }).toEqual([codigoBuscado]);

  // DataTables deja una única fila placeholder (.dataTables_empty, "No se encontraron
  // resultados") cuando el filtro no matchea nada -- no queda en 0 <tr>. codigosEnGridArchivados
  // ya la ignora (su regex #D-(\d+) no matchea el texto del placeholder).
  await buscador.fill('xyz-termino-sin-coincidencias-posibles-9999');
  await expect.poll(() => codigosEnGridArchivados(page), {
    message: 'esperando que un término sin coincidencias deje la grilla sin tareas',
  }).toEqual([]);

  await buscador.fill('');
  const ordenEsperado = archivadasIniciales.map((f) => String(f.COD_ASIGNACION_JK3));
  await expect.poll(() => codigosEnGridArchivados(page), {
    message: 'esperando que vaciar el buscador restaure todas las filas',
  }).not.toEqual([]);
  await verificarPrimeraPaginaEnOrden(page, ordenEsperado);
});

// El mensaje custom "sin resultados" (.mensaje-sin-resultados, mostrarMensajeVacio() en
// plantilla.js) no se actualiza solo al buscar en GRID_ARCHIVADOS porque esa búsqueda filtra vía la
// API nativa de DataTables (moverBusqueda()), sin volver a invocar código de este form -- a
// diferencia de GRID_TAREAS_COLUMNA, que sí la re-llama en cada tecla (100% JS propio). Hook local
// agregado en recargarTareas()/FORM_SCRIPTS.js: re-invoca mostrarMensajeVacio() con el conteo real
// en cada draw.dt posterior a la carga inicial.
test('el buscador de #modal-archivados muestra y oculta el mensaje "sin resultados" al filtrar', async ({ page }) => {
  const esperaInicial = esperaRespuestaGetAsignacionDesarrolladores(page);
  await abrirMisTareas(page);
  const filasIniciales = await filasWebservice(await esperaInicial);
  const archivadasIniciales = filasIniciales.filter((f) => (f.ESTADO_ASIGNACION || '').toUpperCase() === 'ARCHIVADO');
  test.skip(archivadasIniciales.length < 1, 'Se necesita al menos 1 tarea ARCHIVADO en la instancia real para este test.');

  await page.locator('#BTN_ARCHIVADOS').click();
  await expect(page.locator('#modal-archivados')).toBeVisible();

  const mensajeVacio = page.locator('#GRID_ARCHIVADOS .mensaje-sin-resultados');
  await expect(mensajeVacio).toHaveCount(0);

  const buscador = page.locator('#CONTROL_FORM_170422488');
  await buscador.fill('xyz-termino-sin-coincidencias-posibles-9999');
  await expect(mensajeVacio).toHaveCount(1);
  await expect(mensajeVacio).toContainText('No se encontraron tareas.');

  await buscador.fill('');
  await expect(mensajeVacio).toHaveCount(0);
});

// El alto de ambos modales viene de .modal-body (CSS_AJUSTES_MISTAREAS, form.json control
// 170772588): height:80vh fijo via flex, con la grilla ocupando todo el espacio restante
// (dataTables_scrollBody ya no tiene max-height propio). Se mide .modal-body, no .modal-dialog --
// .modal-dialog queda acotado por Bootstrap al viewport y no reflejaría una regresión si el fix
// de .modal-body se rompiera pero el modal igual entrara en pantalla.
test('el tamaño de #modal-archivados no cambia al buscar ni al reordenar', async ({ page }) => {
  await abrirMisTareas(page);
  await page.locator('#BTN_ARCHIVADOS').click();
  await expect(page.locator('#modal-archivados')).toBeVisible();

  const body = page.locator('#modal-archivados .modal-body');
  const tamanoInicial = await body.boundingBox();
  test.skip(!tamanoInicial, 'No se pudo medir #modal-archivados .modal-body.');

  await page.locator('#CONTROL_FORM_170422489').selectOption('2'); // "Mas antiguos"
  await page.waitForTimeout(300);
  const tamanoTrasOrden = await body.boundingBox();
  expect(tamanoTrasOrden.height).toBe(tamanoInicial.height);
  expect(tamanoTrasOrden.width).toBe(tamanoInicial.width);

  // DataTables agrega una fila placeholder (.dataTables_empty) cuando el filtro no matchea nada --
  // la plataforma la deja con display:none (tiene su propio "sin resultados" custom, ver
  // mostrarMensajeVacio/FORM_SCRIPTS.js), así que se espera que EXISTA en el DOM (toHaveCount),
  // no que esté visible.
  await page.locator('#CONTROL_FORM_170422488').fill('xyz-termino-sin-coincidencias-posibles-9999');
  await expect(page.locator('#GRID_ARCHIVADOS .dataTables_empty')).toHaveCount(1);
  const tamanoTrasBuscar = await body.boundingBox();
  expect(tamanoTrasBuscar.height).toBe(tamanoInicial.height);
  expect(tamanoTrasBuscar.width).toBe(tamanoInicial.width);

  await page.locator('#CONTROL_FORM_170422488').fill('');
});

test('el tamaño de #modal-tareas-columna no cambia al buscar ni al reordenar', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  const body = page.locator('#modal-tareas-columna .modal-body');
  const tamanoInicial = await body.boundingBox();
  test.skip(!tamanoInicial, 'No se pudo medir #modal-tareas-columna .modal-body.');

  await page.locator('#CONTROL_FORM_170772642').selectOption('2'); // "Mas antiguos"
  await page.waitForTimeout(300);
  const tamanoTrasOrden = await body.boundingBox();
  expect(tamanoTrasOrden.height).toBe(tamanoInicial.height);
  expect(tamanoTrasOrden.width).toBe(tamanoInicial.width);

  await page.locator('#modal-tareas-columna .barraBusquedaColumna').fill('xyz-termino-sin-coincidencias-posibles-9999');
  await expect(page.locator('#GRID_TAREAS_COLUMNA .dataTables_empty')).toHaveCount(1);
  const tamanoTrasBuscar = await body.boundingBox();
  expect(tamanoTrasBuscar.height).toBe(tamanoInicial.height);
  expect(tamanoTrasBuscar.width).toBe(tamanoInicial.width);
});

test('modal-tareas-columna no muestra el buscador nativo de DataTables, solo el input custom "Buscar"', async ({ page }) => {
  await abrirMisTareas(page);
  const columna = await columnaConAlgunaTarea(page);
  test.skip(!columna, 'Ninguna columna del tablero real tiene tareas ahora mismo.');
  const { estadoBD, cantidad } = columna;

  await page.locator(`.btn-ver-columna[data-status="${estadoBD}"]`).click();
  await expect(page.locator('#modal-tareas-columna')).toBeVisible();

  await expect(page.locator('#GRID_TAREAS_COLUMNA .dataTables_filter')).toBeHidden();
  await expect(page.locator('#modal-tareas-columna .barraBusquedaColumna')).toBeVisible();

  // La barra nativa oculta no debe impedir que el input custom siga filtrando igual que antes.
  const primeraFila = page.locator('#GRID_TAREAS_COLUMNA table tbody tr').first();
  const codigoBuscado = (await primeraFila.locator('td:nth-child(2)').innerText()).trim().replace(/^#D-/, '');
  await page.locator('#modal-tareas-columna .barraBusquedaColumna').fill(codigoBuscado);

  const filas = page.locator('#GRID_TAREAS_COLUMNA table tbody tr');
  await expect.poll(() => filas.count(), {
    message: 'esperando que el filtro deje solo las filas que matchean',
  }).toBe(1);

  await page.locator('#modal-tareas-columna .barraBusquedaColumna').fill('');
  await expect.poll(() => filas.count(), {
    message: 'esperando que vaciar el buscador restaure todas las filas',
  }).toBe(cantidad);
});

// Change: ba-recargar-adjuntos-mistareas (tarea JKmate #6723, spec: misTareas/recarga-adjuntos-
// modal-tras-subir). Reutiliza el mock/helpers de "refresco del tablero al cerrar el detalle"
// (mismo formulario, mismo modal) -- acá importa el panel #contenedor-adjuntos-ticket DENTRO del
// detalle, no el cierre del modal ni recargarTareas(). El fix en sí no cierra ninguna modal (no
// agrega ningún .hide()); el cierre de #modal-adjuntar-archivos-tarea antes de #BUTTON_ENVIAR de
// abajo es solo para que el click real no quede tapado por su diálogo, mismo motivo documentado en
// el describe de ba-mistareas-modal-stacking-refresh -- lo relevante para este requirement es que
// #modal-detalle-tarea sigue abierto y el panel se repinta sin que el código cierre nada.
test.describe('recarga del listado de adjuntos dentro del detalle tras subir (ba-recargar-adjuntos-mistareas)', () => {
  test('subir un adjunto refresca el listado dentro del detalle sin cerrar #modal-detalle-tarea', async ({ page }) => {
    mockearDetalleParaRefrescoAlCerrar(page);
    await abrirMisTareas(page);
    await abrirDetalleTareaRefresco(page);

    await expect(page.locator('#contenedor-adjuntos-ticket .card')).toHaveCount(0);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos-tarea');
    await expect(modalAdjuntos).toBeVisible();

    await modalAdjuntos.locator('#INPUT_ADJ').setInputFiles({
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect.poll(() => cantidadFilasGrillaAdjuntos(page)).toBeGreaterThan(0);
    await modalAdjuntos.locator('.modal-dialog .modal-header .close').click();
    await expect(modalAdjuntos).toBeHidden();
    await page.locator('#BUTTON_ENVIAR').click();

    await expect(page.locator('#contenedor-adjuntos-ticket .card')).toHaveCount(1);
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  });
});

// Change: ba-etiquetas-mistareas-catalogo-global (ver openspec/changes/
// ba-etiquetas-mistareas-catalogo-global). Cubre misTareas/etiquetas-personales-usuario: catálogo
// GLOBAL (ya no filtrado por COD_USUARIO), botón "Etiquetas" + modal de alta/listado/baja, SIN
// modal de confirmación (BSConfirm) y con bloqueo por uso (PROC_DEL_ETIQUETA_TAREAS valida tareas
// asociadas vía la tabla puente antes de borrar).
test.describe('catálogo global de etiquetas de tareas (ba-etiquetas-mistareas-catalogo-global)', () => {
  test('el botón "Etiquetas" abre el modal y dispara el listado del catálogo global', async ({ page }) => {
    await abrirMisTareas(page);
    const llamadasListado = capturarLlamadaWebservice(page, 'PROC_LIST_ETIQUETAS_TAREAS');

    await page.locator('#BTN_ETIQUETAS').click();

    await expect(page.locator('#modal-etiquetas')).toBeVisible();
    await expect.poll(() => llamadasListado.length, {
      message: 'esperando la llamada a PROC_LIST_ETIQUETAS_TAREAS al abrir el modal',
    }).toBeGreaterThan(0);
  });

  test('crear una etiqueta sin nombre dispara la validación y no persiste', async ({ page }) => {
    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();

    const llamadasAlta = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill('');
    await page.locator('#BTN_CREAR_ETIQUETA').click();

    // page.route sigue siendo real-network (no se mockea acá): se da un margen para que una
    // eventual llamada indebida termine de viajar antes de comprobar que no se disparó ninguna
    // (misma técnica que el describe de polling automático de arriba).
    await page.waitForTimeout(1000);
    expect(llamadasAlta.length).toBe(0);
  });

  // misTareas/etiquetas-personales-usuario (ba-etiquetas-color-hex-picker +
  // ba-colores-predeterminados-selector-etiquetas-mistareas): el selector ofrece "sin color", 8
  // círculos de color predeterminado (atajo de UI) y el ícono de paleta libre -- ambos caminos
  // llegan al mismo mecanismo de hex libre. Ver describe aparte más abajo para los casos del propio
  // picker libre (popover, cuadro sat/luz, barra de hue, validación) y los tests de los círculos
  // predeterminados a continuación. Acá solo se cubre el flujo de alta end-to-end con un hex ya
  // elegido desde la paleta libre.
  test('crear una etiqueta con nombre y color hex la agrega al listado con el estilo inline correcto', async ({ page }) => {
    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();

    const nombreEtiqueta = `Test PW etiqueta ${Date.now()}`;
    const hexFondo = '#2196f3';
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombreEtiqueta);
    await page.locator('#BTN_PALETA_ETIQUETA').click();
    await expect(page.locator('#popover-color-etiqueta')).toBeVisible();
    // El drag real sobre el canvas/la barra de hue no es determinístico pixel a pixel -- se fija
    // el estado del picker al hex exacto y se confirma con el mismo botón que usaría un usuario
    // real (dispara el mismo código de confirmarColorEtiqueta).
    const hexTextoEsperado = await page.evaluate((hex) => {
      const rgb = hexAEtiquetaRgb(hex);
      const hsl = rgbAEtiquetaHsl(rgb.r, rgb.g, rgb.b);
      hueColorEtiqueta = hsl.h;
      satColorEtiqueta = hsl.s;
      lumColorEtiqueta = hsl.l;
      return derivarColorTextoEtiqueta(hex);
    }, hexFondo);
    await page.locator('#btn-confirmar-color-etiqueta').click();
    await expect(page.locator('#INPUT_COLOR_ETIQUETA')).toHaveValue(hexFondo);

    const llamadasAlta = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#BTN_CREAR_ETIQUETA').click();

    await expect.poll(() => llamadasAlta.length, {
      message: 'esperando la llamada a PROC_INS_ETIQUETA_TAREAS',
    }).toBeGreaterThan(0);
    expect(llamadasAlta[0].get('P_COLOR')).toBe(hexFondo);

    const badge = page.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: nombreEtiqueta });
    await expect(badge).toBeVisible();
    await expect(badge).toHaveCSS('background-color', await page.evaluate((hex) => {
      const d = document.createElement('div');
      d.style.backgroundColor = hex;
      document.body.appendChild(d);
      const resuelto = getComputedStyle(d).backgroundColor;
      d.remove();
      return resuelto;
    }, hexFondo));
    await expect(badge).toHaveCSS('color', await page.evaluate((hex) => {
      const d = document.createElement('div');
      d.style.color = hex;
      document.body.appendChild(d);
      const resuelto = getComputedStyle(d).color;
      d.remove();
      return resuelto;
    }, hexTextoEsperado));
  });

  // misTareas/etiquetas-personales-usuario (ba-contraste-texto-etiquetas-mistareas): el desplazamiento
  // de L debe acercar el texto derivado a un extremo claro/oscuro incluso cuando el fondo ya está en
  // el extremo opuesto -- no alcanza con "algo de desplazamiento", se valida que la L resultante quede
  // lejos de la L del fondo por un margen grande, para los dos casos límite reportados en la tarea.
  test('derivarColorTextoEtiqueta aleja la luminosidad del texto del extremo del fondo para fondos muy oscuros/claros', async ({ page }) => {
    await abrirMisTareas(page);

    const obtenerHsl = async (hex) => page.evaluate((h) => {
      const rgb = hexAEtiquetaRgb(h);
      const rgbTexto = hexAEtiquetaRgb(derivarColorTextoEtiqueta(h));
      return { fondo: rgbAEtiquetaHsl(rgb.r, rgb.g, rgb.b), texto: rgbAEtiquetaHsl(rgbTexto.r, rgbTexto.g, rgbTexto.b) };
    }, hex);

    const { fondo: fondoNegro, texto: textoSobreNegro } = await obtenerHsl('#000000');
    expect(textoSobreNegro.l).toBeGreaterThan(fondoNegro.l + 50);

    const { fondo: fondoBlanco, texto: textoSobreBlanco } = await obtenerHsl('#ffffff');
    expect(textoSobreBlanco.l).toBeLessThan(fondoBlanco.l - 50);
  });

  // misTareas/etiquetas-personales-usuario (ba-colores-predeterminados-selector-etiquetas-mistareas):
  // los 8 círculos de color predeterminado como atajo sobre el mismo mecanismo de hex libre.
  test('el selector de color del modal "Etiquetas" muestra "sin color", 8 colores predeterminados y la paleta, en orden', async ({ page }) => {
    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();

    await expect(page.locator('#SELECTOR_COLOR_ETIQUETA .circulo-sin-color')).toBeVisible();
    await expect(page.locator('#SELECTOR_COLOR_ETIQUETA .circulo-sin-color')).toHaveClass(/seleccionado/);
    await expect(page.locator('#SELECTOR_COLOR_ETIQUETA .circulo-color-etiqueta:not(.circulo-sin-color)')).toHaveCount(8);
    await expect(page.locator('#BTN_PALETA_ETIQUETA')).toBeVisible();

    const orden = await page.locator('#SELECTOR_COLOR_ETIQUETA').evaluate((sel) => Array.from(sel.children).map((el) => {
      if (el.id === 'BTN_PALETA_ETIQUETA') return 'paleta';
      if (el.classList.contains('circulo-sin-color')) return 'sin-color';
      if (el.classList.contains('circulo-color-etiqueta')) return 'predeterminado';
      return el.tagName;
    }));
    expect(orden[0]).toBe('sin-color');
    expect(orden.slice(1, -1)).toEqual(Array(8).fill('predeterminado'));
    expect(orden[orden.length - 1]).toBe('paleta');
  });

  test('click en un círculo predeterminado lo selecciona y limpia "sin color" y la paleta', async ({ page }) => {
    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();

    const circulo = page.locator('#SELECTOR_COLOR_ETIQUETA .circulo-color-etiqueta[data-color="#B3D4FF"]');
    await circulo.click();

    await expect(circulo).toHaveClass(/seleccionado/);
    await expect(page.locator('#SELECTOR_COLOR_ETIQUETA .circulo-sin-color')).not.toHaveClass(/seleccionado/);
    await expect(page.locator('#BTN_PALETA_ETIQUETA')).not.toHaveClass(/seleccionado/);
    await expect(page.locator('#INPUT_COLOR_ETIQUETA')).toHaveValue('#B3D4FF');
  });

  test('elegir un color desde la paleta libre y luego un círculo predeterminado limpia la selección de la paleta', async ({ page }) => {
    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();

    await page.locator('#BTN_PALETA_ETIQUETA').click();
    await expect(page.locator('#popover-color-etiqueta')).toBeVisible();
    // Interactuar con el canvas antes de confirmar (igual que el resto de los tests del picker)
    // le da tiempo a que termine la transición del popover y se enganchen los handlers de
    // 'shown.bs.popover' -- confirmar apenas el popover es visible en el DOM es una carrera con esa
    // animación de Bootstrap.
    const canvas = page.locator('#canvas-color-etiqueta');
    const canvasBox = await canvas.boundingBox();
    await page.mouse.click(canvasBox.x + canvasBox.width * 0.5, canvasBox.y + canvasBox.height * 0.5);
    await page.locator('#btn-confirmar-color-etiqueta').click();
    await expect(page.locator('#BTN_PALETA_ETIQUETA')).toHaveClass(/seleccionado/);

    await page.locator('#SELECTOR_COLOR_ETIQUETA .circulo-color-etiqueta[data-color="#FFE28F"]').click();

    await expect(page.locator('#BTN_PALETA_ETIQUETA')).not.toHaveClass(/seleccionado/);
    const estiloPaleta = await page.locator('#BTN_PALETA_ETIQUETA').evaluate((el) => ({ bg: el.style.backgroundColor, color: el.style.color }));
    expect(estiloPaleta.bg).toBe('');
    expect(estiloPaleta.color).toBe('');
  });

  test('crear una etiqueta con un círculo de color predeterminado la agrega con ese hex', async ({ page }) => {
    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();

    const nombreEtiqueta = `Test PW etiqueta color predet ${Date.now()}`;
    const hexFondo = '#AAEEC9';
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombreEtiqueta);
    await page.locator(`#SELECTOR_COLOR_ETIQUETA .circulo-color-etiqueta[data-color="${hexFondo}"]`).click();
    await expect(page.locator('#INPUT_COLOR_ETIQUETA')).toHaveValue(hexFondo);

    const llamadasAlta = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#BTN_CREAR_ETIQUETA').click();

    await expect.poll(() => llamadasAlta.length, {
      message: 'esperando la llamada a PROC_INS_ETIQUETA_TAREAS',
    }).toBeGreaterThan(0);
    expect(llamadasAlta[0].get('P_COLOR')).toBe(hexFondo);

    const badge = page.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: nombreEtiqueta });
    await expect(badge).toBeVisible();
    await expect(badge).toHaveCSS('background-color', await page.evaluate((hex) => {
      const d = document.createElement('div');
      d.style.backgroundColor = hex;
      document.body.appendChild(d);
      const resuelto = getComputedStyle(d).backgroundColor;
      d.remove();
      return resuelto;
    }, hexFondo));
  });

  // misTareas/etiquetas-personales-usuario (ba-etiquetas-color-hex-picker): el picker en sí --
  // opciones visibles, apertura del popover, selección en el cuadro sat/luz y la barra de hue, y
  // validación de hex inválido.

  test('el ícono de paleta abre el popover con cuadro sat/luz + barra de hue, sin control de opacidad', async ({ page }) => {
    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();

    await page.locator('#BTN_PALETA_ETIQUETA').click();
    await expect(page.locator('#popover-color-etiqueta')).toBeVisible();
    await expect(page.locator('#canvas-color-etiqueta')).toBeVisible();
    await expect(page.locator('#hue-slider-etiqueta')).toBeVisible();
    await expect(page.locator('#popover-color-etiqueta input[type="range"][name*="opac" i], #popover-color-etiqueta input[type="range"][name*="alpha" i]')).toHaveCount(0);
  });

  test('elegir un color en el cuadro sat/luz y la barra de hue actualiza el preview del ícono de paleta', async ({ page }) => {
    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();

    await page.locator('#BTN_PALETA_ETIQUETA').click();
    await expect(page.locator('#popover-color-etiqueta')).toBeVisible();

    const hueBar = page.locator('#hue-slider-etiqueta');
    const hueBox = await hueBar.boundingBox();
    await page.mouse.click(hueBox.x + hueBox.width * 0.3, hueBox.y + hueBox.height / 2);

    const canvas = page.locator('#canvas-color-etiqueta');
    const canvasBox = await canvas.boundingBox();
    await page.mouse.click(canvasBox.x + canvasBox.width * 0.7, canvasBox.y + canvasBox.height * 0.3);

    const previewColorAntes = await page.locator('#preview-color-popover').evaluate((el) => getComputedStyle(el).backgroundColor);
    await page.locator('#btn-confirmar-color-etiqueta').click();

    const colorElegido = await page.locator('#INPUT_COLOR_ETIQUETA').inputValue();
    expect(colorElegido).toMatch(/^#([0-9a-f]{3}|[0-9a-f]{6})$/i);
    await expect(page.locator('#BTN_PALETA_ETIQUETA')).toHaveClass(/seleccionado/);
    const previewPaleta = await page.locator('#BTN_PALETA_ETIQUETA').evaluate((el) => getComputedStyle(el).backgroundColor);
    expect(previewPaleta).toBe(previewColorAntes);
  });

  test('guardar un hex inválido muestra el BSNotify de error y no invoca el webservice de alta', async ({ page }) => {
    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();

    const nombreEtiqueta = `Test PW hex invalido ${Date.now()}`;
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombreEtiqueta);
    // Fuerza un valor inválido directo en el input oculto (el picker en sí nunca produce un hex
    // inválido -- esto simula un estado corrupto/manipulado para ejercitar la validación).
    await page.locator('#INPUT_COLOR_ETIQUETA').evaluate((el) => { el.value = 'no-es-un-hex'; });

    const llamadasAlta = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#BTN_CREAR_ETIQUETA').click();

    await expect(page.locator('.toast, .bs-notify', { hasText: /hexadecimal/i })).toBeVisible();
    await page.waitForTimeout(1000);
    expect(llamadasAlta.length).toBe(0);
  });

  test('eliminar una etiqueta sin tareas asociadas la borra directo, sin modal de confirmación', async ({ page }) => {
    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();

    const nombreEtiqueta = `Test PW etiqueta borrar ${Date.now()}`;
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombreEtiqueta);
    const llamadasAlta = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#BTN_CREAR_ETIQUETA').click();
    await expect.poll(() => llamadasAlta.length, {
      message: 'esperando la llamada a PROC_INS_ETIQUETA_TAREAS',
    }).toBeGreaterThan(0);

    const badge = page.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: nombreEtiqueta });
    await expect(badge).toBeVisible();

    const llamadasBaja = capturarLlamadaWebservice(page, 'PROC_DEL_ETIQUETA_TAREAS');
    await badge.locator('.btn-eliminar-etiqueta').click();

    // Ya no hay BSConfirm -- el click invoca directo el webservice de baja.
    await expect(page.locator('#bsmsg-confirm')).toBeHidden();
    await expect.poll(() => llamadasBaja.length, {
      message: 'esperando la llamada a PROC_DEL_ETIQUETA_TAREAS',
    }).toBeGreaterThan(0);
    await expect(badge).toBeHidden();
  });

  test('intentar eliminar una etiqueta con tareas asociadas la bloquea con BSNotify y la deja visible', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreEtiqueta = `Test PW etiqueta bloqueada ${Date.now()}`;

    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombreEtiqueta);
    const llamadasAlta = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#BTN_CREAR_ETIQUETA').click();
    await expect.poll(() => llamadasAlta.length).toBeGreaterThan(0);
    await page.locator('#modal-etiquetas .close').first().click();
    await abrirMisTareasComoAdmin(page);

    const llamadasTarea = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');
    await page.locator('#BTN_AGREGAR_TAREA').click();
    const nombreTarea = `Test PW tarea con etiqueta bloqueada ${Date.now()}`;
    await completarCamposObligatoriosAlta(page, nombreTarea);
    await page.locator('[data-COD_PROCESO_SISTEMA_CONTROL="170772681"] .btnbuscar').click();
    await expect(page.locator('#modal-select-etiqueta')).toBeVisible();
    await page.locator('#grillaSelEtiqueta tbody tr', { hasText: nombreEtiqueta }).locator('td').first().click();
    await page.locator('#BTN_APLICAR_ETIQUETA_AEA').click();
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect.poll(() => llamadasTarea.length).toBeGreaterThan(0);

    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();
    const badge = page.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: nombreEtiqueta });
    await expect(badge).toBeVisible();

    const llamadasBaja = capturarLlamadaWebservice(page, 'PROC_DEL_ETIQUETA_TAREAS');
    await badge.locator('.btn-eliminar-etiqueta').click();
    await expect.poll(() => llamadasBaja.length, {
      message: 'esperando la llamada a PROC_DEL_ETIQUETA_TAREAS',
    }).toBeGreaterThan(0);

    await expect(page.locator('.toast, .bs-notify', { hasText: /no se puede eliminar/i })).toBeVisible();
    await expect(badge).toBeVisible();
  });

  // Catálogo GLOBAL: ya no hay aislamiento por usuario -- dos sesiones distintas ven exactamente
  // el mismo catálogo (reemplaza el viejo test de "aislamiento por usuario").
  test('dos usuarios distintos ven el mismo catálogo global de etiquetas', async ({ page, browser }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreEtiqueta = `Test PW catalogo global ${Date.now()}`;
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombreEtiqueta);
    const llamadasAlta = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#BTN_CREAR_ETIQUETA').click();
    await expect.poll(() => llamadasAlta.length).toBeGreaterThan(0);

    const paginaDefault = await browser.newPage();
    await abrirMisTareas(paginaDefault);
    await paginaDefault.locator('#BTN_ETIQUETAS').click();
    await expect(paginaDefault.locator('#modal-etiquetas')).toBeVisible();
    const badgeOtraSesion = paginaDefault.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: nombreEtiqueta });
    await expect(badgeOtraSesion).toBeVisible();
    await paginaDefault.close();
  });

  // ba-validar-etiqueta-duplicada-mistareas: PROC_INS_ETIQUETA_TAREAS rechaza el alta si ya existe
  // una etiqueta con ese nombre a nivel GLOBAL (sin filtrar por usuario) -- crearEtiquetaPersonal()
  // muestra ese rechazo con BSNotify (no BSAlert) y no duplica la etiqueta en el listado.
  test('crear una etiqueta con un nombre ya existente (propio) muestra BSNotify de error y no la duplica', async ({ page }) => {
    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();

    const nombreEtiqueta = `Test PW etiqueta duplicada ${Date.now()}`;
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombreEtiqueta);
    const llamadasAlta = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#BTN_CREAR_ETIQUETA').click();
    await expect.poll(() => llamadasAlta.length, {
      message: 'esperando la primera alta (debe tener éxito)',
    }).toBeGreaterThan(0);
    await expect(page.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: nombreEtiqueta })).toBeVisible();

    const llamadasAltaDuplicada = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombreEtiqueta);
    await page.locator('#BTN_CREAR_ETIQUETA').click();

    await expect.poll(() => llamadasAltaDuplicada.length, {
      message: 'esperando la llamada a PROC_INS_ETIQUETA_TAREAS del intento duplicado',
    }).toBeGreaterThan(0);
    await expect(page.locator('.toast, .bs-notify', { hasText: /ya existe/i })).toBeVisible();
    await expect(page.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: nombreEtiqueta })).toHaveCount(1);
  });

  // La validación de PROC_INS_ETIQUETA_TAREAS es global, no por usuario (misma razón por la que el
  // catálogo entero es global, ver test "dos usuarios distintos..." arriba) -- un nombre creado por
  // OTRO usuario también debe rechazarse.
  test('crear una etiqueta con un nombre ya usado por otro usuario distinto se rechaza igual (validación global)', async ({ page, browser }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreEtiqueta = `Test PW etiqueta duplicada otro usuario ${Date.now()}`;
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombreEtiqueta);
    const llamadasAltaAdmin = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#BTN_CREAR_ETIQUETA').click();
    await expect.poll(() => llamadasAltaAdmin.length, {
      message: 'esperando la alta del primer usuario (admin)',
    }).toBeGreaterThan(0);

    const paginaDefault = await browser.newPage();
    await abrirMisTareas(paginaDefault);
    await paginaDefault.locator('#BTN_ETIQUETAS').click();
    await expect(paginaDefault.locator('#modal-etiquetas')).toBeVisible();
    await paginaDefault.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombreEtiqueta);
    const llamadasAltaDefault = capturarLlamadaWebservice(paginaDefault, 'PROC_INS_ETIQUETA_TAREAS');
    await paginaDefault.locator('#BTN_CREAR_ETIQUETA').click();

    await expect.poll(() => llamadasAltaDefault.length, {
      message: 'esperando la llamada a PROC_INS_ETIQUETA_TAREAS del segundo usuario',
    }).toBeGreaterThan(0);
    await expect(paginaDefault.locator('.toast, .bs-notify', { hasText: /ya existe/i })).toBeVisible();
    await expect(paginaDefault.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: nombreEtiqueta })).toHaveCount(1);
    await paginaDefault.close();
  });

  // ba-validar-etiqueta-duplicada-mistareas: BTN_CREAR_ETIQUETA se deshabilita de inmediato al
  // click (antes de que responda el webservice) y se rehabilita tanto en éxito como en error, para
  // evitar un doble submit. Se demora artificialmente la respuesta de PROC_INS_ETIQUETA_TAREAS
  // (mismo mecanismo de delay por route.fulfill que METODOS_PANELES_DETALLE_DELAY más arriba) para
  // poder observar el estado "disabled" de forma determinística antes de que llegue la respuesta.
  test('"Crear etiqueta" se deshabilita al click y se rehabilita tanto en éxito como en error', async ({ page }) => {
    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();

    const btnCrear = page.locator('#BTN_CREAR_ETIQUETA');
    const DELAY_MS = 800;

    const demorarAltaEtiqueta = async () => page.route('**/*', async (route) => {
      const request = route.request();
      const postData = request.postData() || '';
      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_INS_ETIQUETA_TAREAS')) {
        await new Promise((resolve) => setTimeout(resolve, DELAY_MS));
      }
      await route.continue();
    });

    // Caso éxito
    await demorarAltaEtiqueta();
    const nombreEtiqueta = `Test PW boton deshabilitado ${Date.now()}`;
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombreEtiqueta);
    await btnCrear.click();
    await expect(btnCrear).toBeDisabled();
    await expect(btnCrear).toBeEnabled({ timeout: DELAY_MS + 5000 });
    await expect(page.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: nombreEtiqueta })).toBeVisible();

    // Caso error (mismo nombre ya existente -- PROC_INS_ETIQUETA_TAREAS devuelve RESULTADO = 0)
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombreEtiqueta);
    await btnCrear.click();
    await expect(btnCrear).toBeDisabled();
    await expect(btnCrear).toBeEnabled({ timeout: DELAY_MS + 5000 });
  });

  // ba-modal-etiquetas-scroll-buscador: con muchas etiquetas cargadas, el scroll debe quedar
  // contenido dentro de #CONTENEDOR_ETIQUETAS (max-height: 50vh) en vez de que #modal-etiquetas
  // crezca indefinidamente. Se mockea PROC_LIST_ETIQUETAS_TAREAS con un fixture grande (60
  // etiquetas) en vez de depender de cuántas etiquetas reales tiene cargadas la instancia -- mismo
  // criterio de mock de respuesta que mockearPanelEnCurso más arriba.
  test('con muchas etiquetas, el scroll queda contenido en #CONTENEDOR_ETIQUETAS y el modal no crece', async ({ page }) => {
    const etiquetasFixture = Array.from({ length: 60 }, (_, i) => ({
      COD_ETIQUETAS_PERSONALES: 900000 + i,
      NOMBRE: `Test PW etiqueta scroll ${i}`,
      COLOR: null,
    }));
    await page.route('**/*', async (route) => {
      const request = route.request();
      const postData = request.postData() || '';
      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_LIST_ETIQUETAS_TAREAS')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: etiquetasFixture }),
        });
        return;
      }
      await route.continue();
    });

    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();
    await expect(page.locator('#CONTENEDOR_ETIQUETAS span.badge')).toHaveCount(etiquetasFixture.length);

    const medidas = await page.evaluate(() => {
      const contenedor = document.querySelector('#CONTENEDOR_ETIQUETAS');
      const modalBody = document.querySelector('#modal-etiquetas .modal-body');
      return {
        overflowYContenedor: getComputedStyle(contenedor).overflowY,
        scrollHeightContenedor: contenedor.scrollHeight,
        clientHeightContenedor: contenedor.clientHeight,
        overflowModalBody: getComputedStyle(modalBody).overflow,
      };
    });
    expect(medidas.overflowModalBody).toBe('hidden');
    expect(medidas.overflowYContenedor).toBe('auto');
    expect(medidas.scrollHeightContenedor).toBeGreaterThan(medidas.clientHeightContenedor);
  });

  // ba-modal-etiquetas-scroll-buscador: tipear en el nuevo buscador (#INPUT_BUSCAR_ETIQUETA) oculta
  // en tiempo real, client-side, las etiquetas de #CONTENEDOR_ETIQUETAS cuyo nombre no coincide.
  test('tipear en el buscador del modal "Etiquetas" filtra el listado en tiempo real', async ({ page }) => {
    const etiquetasFixture = [
      { COD_ETIQUETAS_PERSONALES: 900101, NOMBRE: 'Urgente', COLOR: null },
      { COD_ETIQUETAS_PERSONALES: 900102, NOMBRE: 'Facturacion', COLOR: null },
      { COD_ETIQUETAS_PERSONALES: 900103, NOMBRE: 'Urgente VIP', COLOR: null },
    ];
    await page.route('**/*', async (route) => {
      const request = route.request();
      const postData = request.postData() || '';
      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_LIST_ETIQUETAS_TAREAS')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: etiquetasFixture }),
        });
        return;
      }
      await route.continue();
    });

    await abrirMisTareas(page);
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();
    await expect(page.locator('#CONTENEDOR_ETIQUETAS span.badge')).toHaveCount(etiquetasFixture.length);

    const badgeUrgente = page.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: 'Urgente' }).first();
    const badgeFacturacion = page.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: 'Facturacion' });
    const badgeUrgenteVip = page.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: 'Urgente VIP' });

    await page.locator('#INPUT_BUSCAR_ETIQUETA').fill('urgente');
    await page.locator('#INPUT_BUSCAR_ETIQUETA').dispatchEvent('keyup');

    await expect(badgeFacturacion).toBeHidden();
    await expect(badgeUrgenteVip).toBeVisible();
    await expect(badgeUrgente).toBeVisible();

    await page.locator('#INPUT_BUSCAR_ETIQUETA').fill('');
    await page.locator('#INPUT_BUSCAR_ETIQUETA').dispatchEvent('keyup');
    await expect(badgeFacturacion).toBeVisible();
  });

  // ba-modal-etiquetas-scroll-buscador: regresión real detectada en vivo -- #INPUT_BUSCAR_ETIQUETA
  // no puede compartir clase con .barraBusquedaKanban (tiene un $(document).on('input',
  // '.barraBusquedaKanban', ...) global en FORM_SCRIPTS.js que filtra el tablero completo sin
  // importar en qué input se tipeó) ni con .barraBusqueda (moverBusqueda() en plantilla.js la
  // rebindea por clase contra el último grid procesado). El ícono de lupa del input se logra con
  // CSS propio scopeado por #INPUT_BUSCAR_ETIQUETA (sin clase compartida), así que tipear ahí no
  // debe tocar ninguna tarjeta del kanban.
  test('tipear en el buscador del modal "Etiquetas" no filtra las tarjetas del tablero kanban', async ({ page }) => {
    const etiquetasFixture = [
      { COD_ETIQUETAS_PERSONALES: 900201, NOMBRE: 'Solo en modal etiquetas', COLOR: null },
    ];
    await page.route('**/*', async (route) => {
      const request = route.request();
      const postData = request.postData() || '';
      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_LIST_ETIQUETAS_TAREAS')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: etiquetasFixture }),
        });
        return;
      }
      await route.continue();
    });

    await abrirMisTareas(page);
    const cantidadTarjetasAntes = await page.locator('.kanban-card').count();
    expect(cantidadTarjetasAntes).toBeGreaterThan(0);

    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();
    await expect(page.locator('#CONTENEDOR_ETIQUETAS span.badge')).toHaveCount(etiquetasFixture.length);

    // Texto que no matchea ninguna tarjeta real del tablero -- si el filtro del kanban se
    // disparara por error, el tablero quedaría en "Sin resultados" (0 tarjetas).
    await page.locator('#INPUT_BUSCAR_ETIQUETA').fill('xyz-no-existe-en-ninguna-tarea-xyz');
    await page.locator('#INPUT_BUSCAR_ETIQUETA').dispatchEvent('keyup');

    await expect(page.locator('.kanban-card')).toHaveCount(cantidadTarjetasAntes);
  });
});

// Change: ba-etiquetas-mistareas-catalogo-global (relación 1-a-muchas). Cubre
// misTareas/asignacion-etiquetas-tarea y misTareas/etiquetas-en-listados-tarea: picker de
// SELECCIÓN MÚLTIPLE (input #txtEtiquetaAEA + modal #modal-select-etiqueta + grilla
// #grillaSelEtiqueta + botón #BTN_APLICAR_ETIQUETA_AEA) en el modal de agregar/editar tarea,
// persistencia vía PROC_INS_ASIGNACION_ETIQUETA/PROC_DEL_ASIGNACION_ETIQUETA (tabla puente
// ASIGNACION_ETIQUETAS_TAREA, ya no una columna en ASIGNACION_JK3), pintado en el kanban (primera
// etiqueta + indicador "+N" si hay más de una) y en el modal de detalle (todas las etiquetas).
test.describe('asignación de etiquetas (1 a muchas) a una tarea (ba-etiquetas-mistareas-catalogo-global)', () => {
  const SELECTOR_BTN_BUSCAR_ETIQUETA = '[data-COD_PROCESO_SISTEMA_CONTROL="170772681"] .btnbuscar';

  // Crea una etiqueta del catálogo global vía el ABM ya existente y cierra su modal --
  // grillaSelEtiqueta se recarga cada vez que se abre el picker (cargarGrillaSelEtiqueta), así que
  // no hace falta recargar la página completa como en versiones anteriores de este spec.
  // ba-etiquetas-color-hex-picker: "color" ahora es un hex de fondo (ej. "#2196f3"), no un nombre
  // de badge-* -- se elige a través del popover real (ver describe dedicado al picker), fijando el
  // estado del picker al hex exacto antes de confirmar.
  async function crearEtiquetaDePrueba(page, nombre, colorHex) {
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombre);
    if (colorHex) {
      await page.locator('#BTN_PALETA_ETIQUETA').click();
      await expect(page.locator('#popover-color-etiqueta')).toBeVisible();
      await page.evaluate((hex) => {
        const rgb = hexAEtiquetaRgb(hex);
        const hsl = rgbAEtiquetaHsl(rgb.r, rgb.g, rgb.b);
        hueColorEtiqueta = hsl.h;
        satColorEtiqueta = hsl.s;
        lumColorEtiqueta = hsl.l;
      }, colorHex);
      await page.locator('#btn-confirmar-color-etiqueta').click();
      await expect(page.locator('#INPUT_COLOR_ETIQUETA')).toHaveValue(colorHex);
    }
    const llamadasAlta = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#BTN_CREAR_ETIQUETA').click();
    await expect.poll(() => llamadasAlta.length, {
      message: 'esperando la llamada a PROC_INS_ETIQUETA_TAREAS',
    }).toBeGreaterThan(0);
    await page.locator('#modal-etiquetas .close').first().click();
    await expect(page.locator('#modal-etiquetas')).toBeHidden();
    // Margen defensivo antes de la siguiente acción -- crearEtiquetaDePrueba puede llamarse varias
    // veces seguidas en un mismo test (reabre #modal-etiquetas cada vez).
    await page.waitForTimeout(1500);
  }

  // Selección múltiple: tilda una o más filas (la celda SEL, no la fila entera -- mismo patrón que
  // el resto de los SELGRID de este spec) y confirma con "Aplicar" -- a diferencia del picker
  // single-select original, acá tildar una fila ya NO cierra el modal solo.
  async function elegirEtiquetasEnPicker(page, nombresEtiquetas) {
    await page.locator(SELECTOR_BTN_BUSCAR_ETIQUETA).click();
    await expect(page.locator('#modal-select-etiqueta')).toBeVisible();
    for (const nombre of nombresEtiquetas) {
      const fila = page.locator('#grillaSelEtiqueta tbody tr', { hasText: nombre });
      await expect(fila).toBeVisible();
      await fila.locator('td').first().click();
    }
    await page.locator('#BTN_APLICAR_ETIQUETA_AEA').click();
    await expect(page.locator('#modal-select-etiqueta')).toBeHidden();
  }

  test('el picker permite elegir una sola etiqueta del catálogo global', async ({ page }) => {
    await abrirMisTareas(page);
    const nombreEtiqueta = `Test PW picker una etiqueta ${Date.now()}`;
    await crearEtiquetaDePrueba(page, nombreEtiqueta, '#2196f3');

    await page.locator('#BTN_AGREGAR_TAREA').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();

    await elegirEtiquetasEnPicker(page, [nombreEtiqueta]);
    await expect(page.locator('#txtEtiquetaAEA')).toHaveValue(nombreEtiqueta);
  });

  test('el picker permite elegir varias etiquetas a la vez, sin reemplazar la selección previa', async ({ page }) => {
    await abrirMisTareas(page);
    const nombreA = `Test PW picker multi A ${Date.now()}`;
    const nombreB = `Test PW picker multi B ${Date.now()}`;
    await crearEtiquetaDePrueba(page, nombreA, '#2196f3');
    await crearEtiquetaDePrueba(page, nombreB, '#4caf50');

    await page.locator('#BTN_AGREGAR_TAREA').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();

    await elegirEtiquetasEnPicker(page, [nombreA, nombreB]);
    const valorInput = await page.locator('#txtEtiquetaAEA').inputValue();
    expect(valorInput).toContain(nombreA);
    expect(valorInput).toContain(nombreB);
  });

  test('guardar una tarea con 2 etiquetas persiste ambas asociaciones (PROC_INS_ASIGNACION_ETIQUETA x2)', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreA = `Test PW guardar multi A ${Date.now()}`;
    const nombreB = `Test PW guardar multi B ${Date.now()}`;
    await crearEtiquetaDePrueba(page, nombreA, '#4caf50');
    await crearEtiquetaDePrueba(page, nombreB, '#f44336');

    await page.locator('#BTN_AGREGAR_TAREA').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();

    const nombreTarea = `Test PW tarea con 2 etiquetas ${Date.now()}`;
    await completarCamposObligatoriosAlta(page, nombreTarea);
    await elegirEtiquetasEnPicker(page, [nombreA, nombreB]);

    // ba-etiquetas-mistareas-catalogo-global: el estado "#modal-agregar-tarea oculto" es la señal
    // de éxito más confiable acá -- capturar las llamadas de red vía page.route es frágil cuando se
    // registran varios handlers seguidos en el mismo test (confirmado: el alta igual persiste en
    // la base aunque el handler de captura no viera la llamada).
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeHidden({ timeout: 10000 });
    // Margen para que terminen las llamadas PROC_INS_ASIGNACION_ETIQUETA (encadenadas después del
    // alta) antes de verificar el resultado final.
    await page.waitForTimeout(5000);

    const card = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
    await expect(page.locator('#etiqueta-ticket span.badge', { hasText: nombreA })).toBeVisible();
    await expect(page.locator('#etiqueta-ticket span.badge', { hasText: nombreB })).toBeVisible();
  });

  test('editar una tarea y agregar una tercera etiqueta persiste la nueva sin tocar las existentes', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreA = `Test PW editar agregar A ${Date.now()}`;
    const nombreB = `Test PW editar agregar B ${Date.now()}`;
    const nombreC = `Test PW editar agregar C ${Date.now()}`;
    await crearEtiquetaDePrueba(page, nombreA, '#2196f3');
    await crearEtiquetaDePrueba(page, nombreB, '#4caf50');
    await crearEtiquetaDePrueba(page, nombreC, '#f44336');

    await page.locator('#BTN_AGREGAR_TAREA').click();
    const nombreTarea = `Test PW editar agregar tarea ${Date.now()}`;
    await completarCamposObligatoriosAlta(page, nombreTarea);
    await elegirEtiquetasEnPicker(page, [nombreA, nombreB]);
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeHidden({ timeout: 10000 });
    await page.waitForTimeout(5000);

    const card = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
    await expect(page.locator('#txtEtiquetaAEA')).toHaveValue(`${nombreA}, ${nombreB}`);

    await elegirEtiquetasEnPicker(page, [nombreC]);
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeHidden({ timeout: 10000 });
    await page.waitForTimeout(5000);

    const cardTrasEditar = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
    await cardTrasEditar.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
    await expect(page.locator('#etiqueta-ticket span.badge', { hasText: nombreA })).toBeVisible();
    await expect(page.locator('#etiqueta-ticket span.badge', { hasText: nombreB })).toBeVisible();
    await expect(page.locator('#etiqueta-ticket span.badge', { hasText: nombreC })).toBeVisible();
  });

  test('editar una tarea y dejar el picker vacío elimina todas las asociaciones previas', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreEtiqueta = `Test PW editar vacio ${Date.now()}`;
    await crearEtiquetaDePrueba(page, nombreEtiqueta, '#9c27b0');

    await page.locator('#BTN_AGREGAR_TAREA').click();
    const nombreTarea = `Test PW editar vacio tarea ${Date.now()}`;
    await completarCamposObligatoriosAlta(page, nombreTarea);
    await elegirEtiquetasEnPicker(page, [nombreEtiqueta]);
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeHidden({ timeout: 10000 });
    await page.waitForTimeout(5000);

    const card = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
    await card.click();
    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
    await expect(page.locator('#txtEtiquetaAEA')).toHaveValue(nombreEtiqueta);

    await page.locator('#txtEtiquetaAEA').parent().locator('.btnlimpiar').click();
    await expect(page.locator('#txtEtiquetaAEA')).toHaveValue('');

    await page.locator('#CONTROL_FORM_170422472').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeHidden({ timeout: 10000 });
    await page.waitForTimeout(5000);

    const cardTrasEditar = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
    await cardTrasEditar.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
    await expect(page.locator('#fila-etiqueta-ticket')).toBeHidden();
  });

  // ba-fix-seleccion-programada-grillas-datatables (JKmate #6781): reabrir el picker de etiquetas
  // de una tarea que YA tiene etiquetas asociadas ejercita el camino de selección programática
  // (cargarGrillaSelEtiqueta -> marcarFilasSeleccionadasGrilla -> FuncionesGrillas.seleccion)
  // inmediatamente después de recargar la grilla -- antes del fix, esto tiraba
  // "Cannot read properties of undefined (reading 'style')" en el plugin Select de DataTables y la
  // fila quedaba sin marcar (ver eventos/170421183-FORM_SCRIPTS.js, función
  // marcarFilasSeleccionadasGrilla).
  test('reabrir el picker de etiquetas de una tarea con etiquetas ya asociadas las muestra marcadas, sin error de consola', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreA = `Test PW reabrir picker A ${Date.now()}`;
    const nombreB = `Test PW reabrir picker B ${Date.now()}`;
    await crearEtiquetaDePrueba(page, nombreA, '#2196f3');
    await crearEtiquetaDePrueba(page, nombreB, '#4caf50');

    // Mismo patrón que 'editar una tarea y dejar el picker vacío...' (más arriba): esperar
    // directamente a que el modal se oculte con timeout extendido, en vez de pollear la longitud
    // del spy de webservice con el timeout default (muy ajustado a medida que crece el catálogo
    // de etiquetas con cada corrida de este describe).
    await page.locator('#BTN_AGREGAR_TAREA').click();
    const nombreTarea = `Test PW reabrir picker tarea ${Date.now()}`;
    await completarCamposObligatoriosAlta(page, nombreTarea);
    await elegirEtiquetasEnPicker(page, [nombreA, nombreB]);
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeHidden({ timeout: 10000 });
    await page.waitForTimeout(5000);

    const card = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();

    const erroresConsola = [];
    page.on('console', (msg) => { if (msg.type() === 'error') erroresConsola.push(msg.text()); });
    page.on('pageerror', (err) => erroresConsola.push(err.message));

    await page.locator(SELECTOR_BTN_BUSCAR_ETIQUETA).click();
    await expect(page.locator('#modal-select-etiqueta')).toBeVisible();

    const filaA = page.locator('#grillaSelEtiqueta tbody tr', { hasText: nombreA });
    const filaB = page.locator('#grillaSelEtiqueta tbody tr', { hasText: nombreB });
    await expect(filaA).toBeVisible();
    await expect(filaB).toBeVisible();
    // El plugin Select de DataTables agrega la clase "selected" a la fila (tr) marcada por código
    // -- mismo estado que deja una selección manual (click).
    await expect(filaA).toHaveClass(/selected/);
    await expect(filaB).toHaveClass(/selected/);

    expect(erroresConsola, `no debería haber errores de consola al reabrir el picker: ${erroresConsola.join(' | ')}`).toEqual([]);
  });

  // Kanban: primera etiqueta (la más antigua por FECHA_ALTA) + indicador "+N" si hay más de una.
  test('el kanban muestra la primera etiqueta y, con varias, el indicador "+N"', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreA = `Test PW kanban primera ${Date.now()}`;
    const nombreB = `Test PW kanban segunda ${Date.now()}`;
    const nombreC = `Test PW kanban tercera ${Date.now()}`;
    await crearEtiquetaDePrueba(page, nombreA, '#f44336');
    await crearEtiquetaDePrueba(page, nombreB, '#2196f3');
    await crearEtiquetaDePrueba(page, nombreC, '#4caf50');

    const llamadasAlta = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');
    const llamadasRecarga = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
    await page.locator('#BTN_AGREGAR_TAREA').click();
    const nombreTarea = `Test PW kanban tarea 3 etiquetas ${Date.now()}`;
    await completarCamposObligatoriosAlta(page, nombreTarea);
    await elegirEtiquetasEnPicker(page, [nombreA, nombreB, nombreC]);
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect.poll(() => llamadasAlta.length).toBeGreaterThan(0);
    await expect(page.locator('#modal-agregar-tarea')).toBeHidden();
    await expect.poll(() => llamadasRecarga.length, {
      message: 'esperando la recarga del tablero tras guardar la tarea con etiquetas',
    }).toBeGreaterThan(0);
    await page.waitForTimeout(5000);

    // ba-etiquetas-color-hex-picker: ya no hay clase text-<color> -- en la kanban-card (sin chip
    // de fondo detrás) el texto/ícono usan directo el hex de ETIQUETA_COLOR como color, no el
    // derivado por contraste (ese es solo para texto sobre SU PROPIO fondo del mismo color, ver
    // badges del modal/detalle/grillas).
    const colorTextoEsperado = '#f44336';
    const colorCssEsperado = await page.evaluate((hex) => {
      const d = document.createElement('div');
      d.style.color = hex;
      document.body.appendChild(d);
      const resuelto = getComputedStyle(d).color;
      d.remove();
      return resuelto;
    }, colorTextoEsperado);

    const card = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
    const icono = card.locator('.icon-tag');
    await expect(icono).toBeVisible();
    await expect(icono).toHaveCSS('color', colorCssEsperado);
    const texto = card.locator('span', { hasText: nombreA });
    await expect(texto).toBeVisible();
    await expect(texto).toHaveCSS('color', colorCssEsperado);
    await expect(card.getByText('+2', { exact: true })).toBeVisible();
  });

  // ba-etiquetas-color-hex-picker (tasks.md 4.2): mismo hex de fondo/color derivado en al menos dos
  // puntos de render "con chip" (listado del modal "Etiquetas" y detalle de tarea) para la MISMA
  // etiqueta -- no alcanza con que cada uno por separado "tenga algún color", tienen que coincidir
  // entre sí. La kanban-card queda fuera de esta comparación a propósito: no tiene chip de fondo
  // detrás del texto, así que pinta directo con el hex de fondo (sin derivar), no con el color de
  // texto derivado que usan los badges -- se verifica por separado más abajo.
  test('una etiqueta con color se ve consistente entre el listado del modal y el detalle de tarea', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreEtiqueta = `Test PW consistencia color ${Date.now()}`;
    const hexFondo = '#4caf50';
    await crearEtiquetaDePrueba(page, nombreEtiqueta, hexFondo);

    const colorTextoEsperado = await page.evaluate((hex) => derivarColorTextoEtiqueta(hex), hexFondo);
    const resolverColorCss = async (propiedad, hex) => page.evaluate(({ propiedad, hex }) => {
      const d = document.createElement('div');
      d.style[propiedad] = hex;
      document.body.appendChild(d);
      const resuelto = getComputedStyle(d)[propiedad];
      d.remove();
      return resuelto;
    }, { propiedad, hex });
    const fondoCssEsperado = await resolverColorCss('backgroundColor', hexFondo);
    const textoCssEsperado = await resolverColorCss('color', colorTextoEsperado);

    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();
    const badgeModal = page.locator('#CONTENEDOR_ETIQUETAS span.badge', { hasText: nombreEtiqueta });
    await expect(badgeModal).toBeVisible();
    await expect(badgeModal).toHaveCSS('background-color', fondoCssEsperado);
    await expect(badgeModal).toHaveCSS('color', textoCssEsperado);
    await page.locator('#modal-etiquetas .close').first().click();

    const llamadasAlta = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');
    const llamadasRecarga = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
    await page.locator('#BTN_AGREGAR_TAREA').click();
    const nombreTarea = `Test PW consistencia color tarea ${Date.now()}`;
    await completarCamposObligatoriosAlta(page, nombreTarea);
    await elegirEtiquetasEnPicker(page, [nombreEtiqueta]);
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect.poll(() => llamadasAlta.length).toBeGreaterThan(0);
    await expect.poll(() => llamadasRecarga.length, {
      message: 'esperando la recarga del tablero tras guardar la tarea con etiqueta',
    }).toBeGreaterThan(0);
    await page.waitForTimeout(5000);

    const card = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
    const badgeDetalle = page.locator('#etiqueta-ticket span.badge', { hasText: nombreEtiqueta });
    await expect(badgeDetalle).toBeVisible();
    await expect(badgeDetalle).toHaveCSS('background-color', fondoCssEsperado);
    await expect(badgeDetalle).toHaveCSS('color', textoCssEsperado);

    // Kanban (sin chip de fondo): el texto/ícono usan directo hexFondo, no el color derivado.
    const fondoComoTextoCssEsperado = await resolverColorCss('color', hexFondo);
    await page.locator('#modal-detalle-tarea .close').first().click();
    const textoKanban = card.locator('span', { hasText: nombreEtiqueta });
    await expect(textoKanban).toBeVisible();
    await expect(textoKanban).toHaveCSS('color', fondoComoTextoCssEsperado);
  });

  test('una tarea sin etiqueta asociada no muestra indicador en el kanban ni la fila "Etiqueta" en el detalle', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const llamadasAlta = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');
    const llamadasRecarga = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
    await page.locator('#BTN_AGREGAR_TAREA').click();
    const nombreTarea = `Test PW sin etiqueta ${Date.now()}`;
    await completarCamposObligatoriosAlta(page, nombreTarea);
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect.poll(() => llamadasAlta.length).toBeGreaterThan(0);
    await expect(page.locator('#modal-agregar-tarea')).toBeHidden();
    await expect.poll(() => llamadasRecarga.length, {
      message: 'esperando la recarga del tablero tras guardar la tarea sin etiqueta',
    }).toBeGreaterThan(0);
    await page.waitForTimeout(5000);

    const card = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
    await expect(card.locator('.icon-tag')).toHaveCount(0);

    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
    await expect(page.locator('#fila-etiqueta-ticket')).toBeHidden();
  });

  // Detalle: TODAS las etiquetas asociadas, cada una como su propio badge.
  test('el modal de detalle muestra un badge por cada etiqueta asociada a la tarea', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreA = `Test PW detalle A ${Date.now()}`;
    const nombreB = `Test PW detalle B ${Date.now()}`;
    await crearEtiquetaDePrueba(page, nombreA, '#9c27b0');
    await crearEtiquetaDePrueba(page, nombreB, '#f44336');

    const llamadasAlta = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');
    await page.locator('#BTN_AGREGAR_TAREA').click();
    const nombreTarea = `Test PW detalle tarea 2 etiquetas ${Date.now()}`;
    await completarCamposObligatoriosAlta(page, nombreTarea);
    await elegirEtiquetasEnPicker(page, [nombreA, nombreB]);
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect.poll(() => llamadasAlta.length).toBeGreaterThan(0);

    const card = await ubicarTarjetaPorNombreComoAdmin(page, nombreTarea);
    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
    await expect(page.locator('#fila-etiqueta-ticket')).toBeVisible();
    await expect(page.locator('#etiqueta-ticket span.badge', { hasText: nombreA })).toBeVisible();
    await expect(page.locator('#etiqueta-ticket span.badge', { hasText: nombreB })).toBeVisible();
  });

  // verDetalleTarea recalcula la zona de etiquetas por tarea en cada apertura -- abrir dos tareas
  // distintas, con etiquetas distintas, sin recargar el formulario.
  test('el detalle y la edición muestran las etiquetas de la tarea realmente abierta al alternar entre dos tareas', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreEtiquetaA = `Test PW alternar A ${Date.now()}`;
    const nombreEtiquetaB = `Test PW alternar B ${Date.now()}`;
    await crearEtiquetaDePrueba(page, nombreEtiquetaA, '#2196f3');
    await crearEtiquetaDePrueba(page, nombreEtiquetaB, '#4caf50');

    const llamadasAlta = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');

    await page.locator('#BTN_AGREGAR_TAREA').click();
    const nombreTareaA = `Test PW alternar tarea A ${Date.now()}`;
    await completarCamposObligatoriosAlta(page, nombreTareaA);
    await elegirEtiquetasEnPicker(page, [nombreEtiquetaA]);
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect.poll(() => llamadasAlta.length).toBeGreaterThan(0);

    await page.locator('#BTN_AGREGAR_TAREA').click();
    const nombreTareaB = `Test PW alternar tarea B ${Date.now()}`;
    await completarCamposObligatoriosAlta(page, nombreTareaB);
    await elegirEtiquetasEnPicker(page, [nombreEtiquetaB]);
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect.poll(() => llamadasAlta.length).toBeGreaterThan(1);

    const cardA = await ubicarTarjetaPorNombreComoAdmin(page, nombreTareaA);
    await cardA.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
    await expect(page.locator('#etiqueta-ticket span.badge', { hasText: nombreEtiquetaA })).toBeVisible();
    await expect(page.locator('#etiqueta-ticket span.badge', { hasText: nombreEtiquetaB })).toHaveCount(0);
    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#txtEtiquetaAEA')).toHaveValue(nombreEtiquetaA);
    await page.locator('#modal-agregar-tarea .close').first().click();
    await page.locator('#modal-detalle-tarea .close').first().click();

    const cardB = await ubicarTarjetaPorNombreComoAdmin(page, nombreTareaB);
    await cardB.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
    await expect(page.locator('#etiqueta-ticket span.badge', { hasText: nombreEtiquetaB })).toBeVisible();
    await expect(page.locator('#etiqueta-ticket span.badge', { hasText: nombreEtiquetaA })).toHaveCount(0);
    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#txtEtiquetaAEA')).toHaveValue(nombreEtiquetaB);
  });
});

// Change: ba-etiquetas-mistareas-catalogo-global (filtro). Cubre misTareas/filtro-etiquetas-listado:
// selector multi-etiqueta (INPUT_ETIQUETAS_FILTRO + modal-select-etiquetas-filtro +
// grillaSelEtiquetasFiltro, poblado desde PROC_LIST_ETIQUETAS_TAREAS -- catálogo global, ya no
// limitado a las etiquetas propias), aplicado vía IN_COD_ETIQUETAS en GET_ASIGNACION_DESARROLLADORES
// contra la tabla puente ASIGNACION_ETIQUETAS_TAREA (criterio OR entre etiquetas seleccionadas).
test.describe('filtro por etiquetas del panel de filtros (ba-etiquetas-mistareas-catalogo-global)', () => {
  const SELECTOR_BTN_BUSCAR_ETIQUETA = '[data-COD_PROCESO_SISTEMA_CONTROL="170772681"] .btnbuscar';
  const SELECTOR_BTN_BUSCAR_ETIQUETAS_FILTRO = '[data-COD_PROCESO_SISTEMA_CONTROL="170772686"] .btnbuscar';

  // ba-etiquetas-color-hex-picker: "color" ahora es un hex de fondo (ej. "#2196f3"), no un nombre
  // de badge-* -- se elige a través del popover real (ver describe dedicado al picker), fijando el
  // estado del picker al hex exacto antes de confirmar.
  async function crearEtiquetaDePrueba(page, nombre, colorHex) {
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombre);
    if (colorHex) {
      await page.locator('#BTN_PALETA_ETIQUETA').click();
      await expect(page.locator('#popover-color-etiqueta')).toBeVisible();
      await page.evaluate((hex) => {
        const rgb = hexAEtiquetaRgb(hex);
        const hsl = rgbAEtiquetaHsl(rgb.r, rgb.g, rgb.b);
        hueColorEtiqueta = hsl.h;
        satColorEtiqueta = hsl.s;
        lumColorEtiqueta = hsl.l;
      }, colorHex);
      await page.locator('#btn-confirmar-color-etiqueta').click();
      await expect(page.locator('#INPUT_COLOR_ETIQUETA')).toHaveValue(colorHex);
    }
    const llamadasAlta = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#BTN_CREAR_ETIQUETA').click();
    await expect.poll(() => llamadasAlta.length, {
      message: 'esperando la llamada a PROC_INS_ETIQUETA_TAREAS',
    }).toBeGreaterThan(0);
    await page.locator('#modal-etiquetas .close').first().click();
    await expect(page.locator('#modal-etiquetas')).toBeHidden();
    await page.waitForTimeout(1500);
  }

  async function elegirEtiquetaEnPicker(page, nombreEtiqueta) {
    await page.locator(SELECTOR_BTN_BUSCAR_ETIQUETA).click();
    await expect(page.locator('#modal-select-etiqueta')).toBeVisible();
    const fila = page.locator('#grillaSelEtiqueta tbody tr', { hasText: nombreEtiqueta });
    await expect(fila).toBeVisible();
    await fila.locator('td').first().click();
    await page.locator('#BTN_APLICAR_ETIQUETA_AEA').click();
    await expect(page.locator('#modal-select-etiqueta')).toBeHidden();
  }

  async function crearTareaConEtiqueta(page, nombreTarea, nombreEtiqueta) {
    const llamadasAlta = capturarLlamadaWebservice(page, 'SET_ASIGNACION_JK3');
    // ba-etiquetas-mistareas-catalogo-global: tras SET_ASIGNACION_JK3, el guardado encadena
    // PROC_INS_ASIGNACION_ETIQUETA y recién después recargarTareas() -- esperar la recarga (no
    // solo el alta) antes de que el caller busque la card en el kanban.
    const llamadasRecarga = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
    await page.locator('#BTN_AGREGAR_TAREA').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
    await completarCamposObligatoriosAlta(page, nombreTarea);
    await elegirEtiquetaEnPicker(page, nombreEtiqueta);
    await page.locator('#CONTROL_FORM_170422472').click();
    await expect.poll(() => llamadasAlta.length, {
      message: 'esperando la llamada a SET_ASIGNACION_JK3',
    }).toBeGreaterThan(0);
    await expect(page.locator('#modal-agregar-tarea')).toBeHidden();
    await expect.poll(() => llamadasRecarga.length, {
      message: 'esperando la recarga del tablero tras guardar la tarea con etiqueta',
    }).toBeGreaterThan(0);
    await page.waitForTimeout(5000);
  }

  // Picker multiselección del panel de filtros: abre modal-select-etiquetas-filtro, tilda una o
  // más filas de grillaSelEtiquetasFiltro y confirma con "Aplicar".
  async function elegirEtiquetasEnFiltro(page, nombresEtiquetas) {
    await page.locator(SELECTOR_BTN_BUSCAR_ETIQUETAS_FILTRO).click();
    await expect(page.locator('#modal-select-etiquetas-filtro')).toBeVisible();
    for (const nombre of nombresEtiquetas) {
      const fila = page.locator('#grillaSelEtiquetasFiltro tbody tr', { hasText: nombre });
      await expect(fila).toBeVisible();
      await fila.locator('td').first().click();
    }
    await page.locator('#BTN_APLICAR_ETIQUETAS_FILTRO').click();
    await expect(page.locator('#modal-select-etiquetas-filtro')).toBeHidden();
  }

  test('el selector de etiquetas del filtro lista el catálogo global, no solo las propias', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreEtiqueta = `Test PW filtro catalogo global ${Date.now()}`;
    await crearEtiquetaDePrueba(page, nombreEtiqueta, '#2196f3');

    await page.locator('#BTN_FILTROS').click();
    await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
    await page.locator(SELECTOR_BTN_BUSCAR_ETIQUETAS_FILTRO).click();
    await expect(page.locator('#modal-select-etiquetas-filtro')).toBeVisible();
    await expect(page.locator('#grillaSelEtiquetasFiltro tbody tr', { hasText: nombreEtiqueta })).toBeVisible();
  });

  test('filtrar el listado seleccionando una y luego varias etiquetas (criterio OR vía tabla puente)', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreEtiquetaA = `Test PW filtro A ${Date.now()}`;
    const nombreEtiquetaB = `Test PW filtro B ${Date.now()}`;
    await crearEtiquetaDePrueba(page, nombreEtiquetaA, '#2196f3');
    await crearEtiquetaDePrueba(page, nombreEtiquetaB, '#f44336');

    // Solo la tarea A tiene etiqueta asignada -- alcanza para probar el criterio OR: al filtrar
    // por A+B, A sigue apareciendo aunque ninguna tarea tenga B.
    const nombreTareaA = `Test PW filtro tarea A ${Date.now()}`;
    await crearTareaConEtiqueta(page, nombreTareaA, nombreEtiquetaA);

    await page.locator('#BTN_FILTROS').click();
    await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();

    // Una sola etiqueta: la tarea A aparece.
    const llamadasUna = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
    await elegirEtiquetasEnFiltro(page, [nombreEtiquetaA]);
    await page.locator('#BTN_BUSCAR_FILTROS').click();
    await expect.poll(() => llamadasUna.length, {
      message: 'esperando la llamada a GET_ASIGNACION_DESARROLLADORES tras filtrar por una etiqueta',
    }).toBeGreaterThan(0);
    expect(llamadasUna[llamadasUna.length - 1].get('IN_COD_ETIQUETAS')).toBeTruthy();
    await expect(page.locator('.kanban-card', { hasText: nombreTareaA })).toBeVisible();

    // Varias etiquetas (criterio OR): la tarea A sigue apareciendo y el CSV enviado trae ambos
    // códigos.
    await page.locator('#BTN_FILTROS').click();
    await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
    const llamadasVarias = capturarLlamadaWebservice(page, 'GET_ASIGNACION_DESARROLLADORES');
    await elegirEtiquetasEnFiltro(page, [nombreEtiquetaA, nombreEtiquetaB]);
    await page.locator('#BTN_BUSCAR_FILTROS').click();
    await expect.poll(() => llamadasVarias.length, {
      message: 'esperando la llamada a GET_ASIGNACION_DESARROLLADORES tras filtrar por varias etiquetas',
    }).toBeGreaterThan(0);
    const codEtiquetas = llamadasVarias[llamadasVarias.length - 1].get('IN_COD_ETIQUETAS');
    expect(codEtiquetas.split(',').length).toBe(2);
    await expect(page.locator('.kanban-card', { hasText: nombreTareaA })).toBeVisible();
  });
});

// Change: ba-precargar-grilla-etiquetas-mistareas (tarea JKmate #6803). La carga de
// PROC_LIST_ETIQUETAS_TAREAS para ambos pickers (modal de tarea y panel de filtros) se movió del
// click de la lupa (btnbuscar) a la apertura del modal/panel contenedor (#modal-agregar-tarea
// alta/edición y BTN_FILTROS respectivamente) -- evita el parpadeo de ver la carga anterior y luego
// la nueva. Estos tests verifican el timing: la grilla ya está poblada antes de tocar la lupa, y
// tocar la lupa ya NO dispara una llamada nueva.
test.describe('precarga de la grilla de selección de etiquetas (ba-precargar-grilla-etiquetas-mistareas)', () => {
  const SELECTOR_BTN_BUSCAR_ETIQUETA = '[data-COD_PROCESO_SISTEMA_CONTROL="170772681"] .btnbuscar';
  const SELECTOR_BTN_BUSCAR_ETIQUETAS_FILTRO = '[data-COD_PROCESO_SISTEMA_CONTROL="170772686"] .btnbuscar';

  async function crearEtiquetaDePrueba(page, nombre, colorHex) {
    await page.locator('#BTN_ETIQUETAS').click();
    await expect(page.locator('#modal-etiquetas')).toBeVisible();
    await page.locator('#INPUT_NOMBRE_ETIQUETA').fill(nombre);
    if (colorHex) {
      await page.locator('#BTN_PALETA_ETIQUETA').click();
      await expect(page.locator('#popover-color-etiqueta')).toBeVisible();
      await page.evaluate((hex) => {
        const rgb = hexAEtiquetaRgb(hex);
        const hsl = rgbAEtiquetaHsl(rgb.r, rgb.g, rgb.b);
        hueColorEtiqueta = hsl.h;
        satColorEtiqueta = hsl.s;
        lumColorEtiqueta = hsl.l;
      }, colorHex);
      await page.locator('#btn-confirmar-color-etiqueta').click();
      await expect(page.locator('#INPUT_COLOR_ETIQUETA')).toHaveValue(colorHex);
    }
    const llamadasAlta = capturarLlamadaWebservice(page, 'PROC_INS_ETIQUETA_TAREAS');
    await page.locator('#BTN_CREAR_ETIQUETA').click();
    await expect.poll(() => llamadasAlta.length, {
      message: 'esperando la llamada a PROC_INS_ETIQUETA_TAREAS',
    }).toBeGreaterThan(0);
    await page.locator('#modal-etiquetas .close').first().click();
    await expect(page.locator('#modal-etiquetas')).toBeHidden();
    await page.waitForTimeout(1500);
  }

  async function elegirEtiquetaEnPicker(page, nombreEtiqueta) {
    await page.locator(SELECTOR_BTN_BUSCAR_ETIQUETA).click();
    await expect(page.locator('#modal-select-etiqueta')).toBeVisible();
    const fila = page.locator('#grillaSelEtiqueta tbody tr', { hasText: nombreEtiqueta });
    await expect(fila).toBeVisible();
    await fila.locator('td').first().click();
    await page.locator('#BTN_APLICAR_ETIQUETA_AEA').click();
    await expect(page.locator('#modal-select-etiqueta')).toBeHidden();
  }

  // El tablero de misTareas pagina client-side con scroll infinito (ver `paginacion`/
  // IntersectionObserver en FORM_SCRIPTS.js) y el orden depende de un toggle de la UI -- buscar
  // por nombre en `.kanban-card` no es confiable para una tarea recién creada (puede no estar en
  // el primer lote renderizado). Se filtra en cambio por código de tarea exacto
  // (`#INPUT_COD_TAREA_FILTRO`, mismo campo que ya usa "editar tarea existente con fecha de
  // compromiso cargada" más arriba en este archivo), tomando el código real de la respuesta de
  // SET_ASIGNACION_JK3 en vez de confiar en la posición/orden de renderizado.
  async function ubicarTarjetaPorCodigoComoAdmin(page, codAsignacion) {
    await page.locator('#BTN_FILTROS').click();
    await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
    await page.evaluate((cod) => {
      JKSelectInstances['CONTROL_FORM_17042370'].selectItem(cod, 'Desarrollador de prueba');
    }, Number(COD_DESARROLLADOR_VALIDO));
    await page.locator('#INPUT_COD_TAREA_FILTRO').fill(String(codAsignacion));
    await page.locator('#BTN_BUSCAR_FILTROS').click();

    // data-id es la clave compuesta "<codigo>::<desarrollador>", no el código a secas (ver
    // comentario de "editar tarea existente con fecha de compromiso cargada").
    const card = page.locator(`.kanban-card[data-id^="${codAsignacion}::"]`);
    await expect(card).toBeVisible({ timeout: 15000 });
    return card;
  }

  test('abrir #modal-agregar-tarea en alta precarga la grilla de etiquetas; tocar la lupa no dispara una nueva carga', async ({ page }) => {
    await abrirMisTareas(page);
    const llamadas = capturarLlamadaWebservice(page, 'PROC_LIST_ETIQUETAS_TAREAS');

    await page.locator('#BTN_AGREGAR_TAREA').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
    await expect.poll(() => llamadas.length, {
      message: 'esperando la precarga de PROC_LIST_ETIQUETAS_TAREAS al abrir #modal-agregar-tarea',
    }).toBeGreaterThan(0);
    const llamadasTrasAbrirModal = llamadas.length;

    await page.locator(SELECTOR_BTN_BUSCAR_ETIQUETA).click();
    await expect(page.locator('#modal-select-etiqueta')).toBeVisible();
    // La grilla ya tiene que estar poblada ANTES de tocar la lupa -- no recién después.
    await expect(page.locator('#grillaSelEtiqueta tbody tr')).not.toHaveCount(0);

    // Margen defensivo para que una eventual recarga indebida termine de viajar antes de comprobar
    // que no se disparó ninguna llamada nueva (mismo criterio que el resto del spec con page.route).
    await page.waitForTimeout(1000);
    expect(llamadas.length).toBe(llamadasTrasAbrirModal);
  });

  test('editar una tarea con etiquetas ya asociadas precarga la grilla con esas filas marcadas; tocar la lupa no dispara una nueva carga', async ({ page }) => {
    // Flujo largo (alta de etiqueta + alta de tarea + filtrado del tablero real, ya con cientos de
    // tareas acumuladas de corridas anteriores) -- el timeout default de 30s de Playwright no
    // alcanza de punta a punta.
    test.setTimeout(60000);
    await abrirMisTareasComoAdmin(page);
    const nombreEtiqueta = `Test PW precarga edicion ${Date.now()}`;
    // El color no es relevante para lo que este test verifica (timing de la precarga) -- se omite
    // para no depender del picker de color (ver describe dedicado a él más arriba en este archivo).
    await crearEtiquetaDePrueba(page, nombreEtiqueta);

    await page.locator('#BTN_AGREGAR_TAREA').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
    const nombreTarea = `Test PW precarga edicion tarea ${Date.now()}`;
    const esperaRespuestaAlta = page.waitForResponse((res) => {
      const postData = res.request().postData();
      return !!postData && postData.includes('_nombreMetodo_=SET_ASIGNACION_JK3') && res.status() === 200;
    });
    await completarCamposObligatoriosAlta(page, nombreTarea);
    await elegirEtiquetaEnPicker(page, nombreEtiqueta);
    await page.locator('#CONTROL_FORM_170422472').click();
    const respuestaAlta = await esperaRespuestaAlta;
    const filasAlta = await filasWebservice(respuestaAlta);
    const codAsignacion = filasAlta[0] && filasAlta[0].COD_ASIGNACION_JK3;
    expect(codAsignacion, 'SET_ASIGNACION_JK3 debería devolver el código de la tarea recién creada').toBeTruthy();
    await expect(page.locator('#modal-agregar-tarea')).toBeHidden({ timeout: 10000 });
    await page.waitForTimeout(5000);

    const card = await ubicarTarjetaPorCodigoComoAdmin(page, codAsignacion);
    await card.click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
    // verDetalleTarea puebla etiquetasSeleccionadasAEA (la que después usa cargarGrillaSelEtiqueta
    // para marcar filas al entrar en edición) recién en el callback de PROC_LIST_ASIGNACION_
    // ETIQUETAS -- esperar a que el badge de la etiqueta aparezca en el detalle (mismo callback)
    // asegura que esa asignación ya ocurrió antes de pasar a editar.
    await expect(page.locator('#etiqueta-ticket span.badge', { hasText: nombreEtiqueta })).toBeVisible();

    const llamadas = capturarLlamadaWebservice(page, 'PROC_LIST_ETIQUETAS_TAREAS');
    await page.locator('#btn-editar-informacion').click();
    await expect(page.locator('#modal-agregar-tarea')).toBeVisible();
    await expect.poll(() => llamadas.length, {
      message: 'esperando la precarga de PROC_LIST_ETIQUETAS_TAREAS al abrir #modal-agregar-tarea en edición',
    }).toBeGreaterThan(0);
    const llamadasTrasAbrirModal = llamadas.length;
    await expect(page.locator('#txtEtiquetaAEA')).toHaveValue(nombreEtiqueta);

    await page.locator(SELECTOR_BTN_BUSCAR_ETIQUETA).click();
    await expect(page.locator('#modal-select-etiqueta')).toBeVisible();
    const filaPreseleccionada = page.locator('#grillaSelEtiqueta tbody tr', { hasText: nombreEtiqueta });
    await expect(filaPreseleccionada).toBeVisible();
    await expect(filaPreseleccionada).toHaveClass(/selected/);

    await page.waitForTimeout(1000);
    expect(llamadas.length).toBe(llamadasTrasAbrirModal);
  });

  test('abrir el panel de filtros precarga la grilla del picker de etiquetas; tocar su lupa no dispara una nueva carga', async ({ page }) => {
    await abrirMisTareas(page);
    const llamadas = capturarLlamadaWebservice(page, 'PROC_LIST_ETIQUETAS_TAREAS');

    await page.locator('#BTN_FILTROS').click();
    await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
    await expect.poll(() => llamadas.length, {
      message: 'esperando la precarga de PROC_LIST_ETIQUETAS_TAREAS al abrir el panel de filtros',
    }).toBeGreaterThan(0);
    const llamadasTrasAbrirPanel = llamadas.length;

    await page.locator(SELECTOR_BTN_BUSCAR_ETIQUETAS_FILTRO).click();
    await expect(page.locator('#modal-select-etiquetas-filtro')).toBeVisible();
    await expect(page.locator('#grillaSelEtiquetasFiltro tbody tr')).not.toHaveCount(0);

    await page.waitForTimeout(1000);
    expect(llamadas.length).toBe(llamadasTrasAbrirPanel);
  });

  test('reabrir el panel de filtros con etiquetas ya aplicadas las muestra preseleccionadas en la grilla precargada', async ({ page }) => {
    await abrirMisTareasComoAdmin(page);
    const nombreEtiqueta = `Test PW precarga filtro ${Date.now()}`;
    // Idem test anterior: el color no es relevante para lo que se verifica acá.
    await crearEtiquetaDePrueba(page, nombreEtiqueta);

    await page.locator('#BTN_FILTROS').click();
    await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
    await page.locator(SELECTOR_BTN_BUSCAR_ETIQUETAS_FILTRO).click();
    await expect(page.locator('#modal-select-etiquetas-filtro')).toBeVisible();
    const fila = page.locator('#grillaSelEtiquetasFiltro tbody tr', { hasText: nombreEtiqueta });
    await expect(fila).toBeVisible();
    await fila.locator('td').first().click();
    await page.locator('#BTN_APLICAR_ETIQUETAS_FILTRO').click();
    await expect(page.locator('#modal-select-etiquetas-filtro')).toBeHidden();

    // Cierra y reabre el panel de filtros -- la selección aplicada queda guardada en
    // $('#INPUT_ETIQUETAS_FILTRO').data('cod-etiquetas') (ver btnAplicarEtiquetasFiltro), así que
    // la próxima precarga (cargarGrillaSelEtiquetasFiltro) tiene que volver a marcarla.
    await page.locator('body').click({ position: { x: 5, y: 5 } });
    await expect(page.locator('#COLLAPSE_FILTROS')).toBeHidden();

    await page.locator('#BTN_FILTROS').click();
    await expect(page.locator('#COLLAPSE_FILTROS')).toBeVisible();
    await page.locator(SELECTOR_BTN_BUSCAR_ETIQUETAS_FILTRO).click();
    await expect(page.locator('#modal-select-etiquetas-filtro')).toBeVisible();
    const filaPreseleccionada = page.locator('#grillaSelEtiquetasFiltro tbody tr', { hasText: nombreEtiqueta });
    await expect(filaPreseleccionada).toBeVisible();
    await expect(filaPreseleccionada).toHaveClass(/selected/);
  });
});

// Change: ba-reordenar-botones-mistareas. Orden, textos y clases de los botones de la barra
// superior del tablero.
test('la barra superior muestra los botones en orden Filtros, Etiquetas, Archivados, Refrescar, Nueva Tarea, con los textos y clases esperados', async ({ page }) => {
  await abrirMisTareas(page);

  const idsEnOrden = await page
    .locator('#BTN_FILTROS, #BTN_ETIQUETAS, #BTN_ARCHIVADOS, #BTN_REFRESCAR_TAREAS, #BTN_AGREGAR_TAREA')
    .evaluateAll((botones) => botones.map((b) => b.id));
  expect(idsEnOrden).toEqual([
    'BTN_FILTROS',
    'BTN_ETIQUETAS',
    'BTN_ARCHIVADOS',
    'BTN_REFRESCAR_TAREAS',
    'BTN_AGREGAR_TAREA',
  ]);

  await expect(page.locator('#BTN_REFRESCAR_TAREAS')).not.toContainText('Refrescar');
  await expect(page.locator('#BTN_AGREGAR_TAREA')).toContainText('Nueva Tarea');

  await expect(page.locator('#BTN_FILTROS')).toHaveClass(/btn-secondary/);
  await expect(page.locator('#BTN_AGREGAR_TAREA')).not.toHaveClass(/btn-secondary/);

  // Espaciado: solo entre Archivados y Refrescar (ms-5), con el espaciado por defecto entre
  // Filtros/Etiquetas/Archivados (sin margen/gap adicional), y px-1 en los 5 botones.
  const wrapperFiltros = page.locator('[data-COD_PROCESO_SISTEMA_CONTROL="17042366"]');
  const wrapperEtiquetas = page.locator('[data-COD_PROCESO_SISTEMA_CONTROL="170772672"]');
  const wrapperArchivados = page.locator('[data-COD_PROCESO_SISTEMA_CONTROL="170422484"]');
  const wrapperRefrescar = page.locator('[data-COD_PROCESO_SISTEMA_CONTROL="170422516"]');
  const wrapperAgregarTarea = page.locator('[data-COD_PROCESO_SISTEMA_CONTROL="170422483"]');
  await expect(wrapperFiltros).not.toHaveClass(/\bme-\d\b/);
  await expect(wrapperEtiquetas).not.toHaveClass(/\bm[esx]-\d\b/);
  await expect(wrapperArchivados).not.toHaveClass(/\bm[esx]-\d\b/);
  await expect(wrapperRefrescar).toHaveClass(/\bms-5\b/);

  for (const wrapper of [wrapperFiltros, wrapperEtiquetas, wrapperArchivados, wrapperRefrescar, wrapperAgregarTarea]) {
    await expect(wrapper).toHaveClass(/\bpx-1\b/);
  }
});

// Change: ba-alerta-inactividad-edicion-horas-mistareas. Cubre misTareas/edicion-manual-horas-tarea
// (modal de edición manual del tiempo total de una tarea, con sus dos disparadores equivalentes) y
// el requirement de distinción visual agregado a misTareas/visor-historial-horarios-card. Mismo
// patrón de mock que mockearHistorialHorarios (GET_ASIGNACION_DESARROLLADORES + GET_HORARIOS_
// ASIGNACION con fixture propio), sumando EDITAR_HORARIO_MANUAL.
test.describe('edición manual de horas (misTareas/edicion-manual-horas-tarea)', () => {
  const COD_TAREA_EDICION_HORAS = 900601;

  function mockearEdicionHorasManual(page, { estadoTarea = 'INICIADA', registros } = {}) {
    const tareaFixture = {
      COD_DESARROLLADOR: Number(COD_DESARROLLADOR_VALIDO),
      COD_ASIGNACION_JK3: COD_TAREA_EDICION_HORAS,
      NOMBRE_ASIGNACION: 'Test PW edición manual de horas',
      ESTADO_ASIGNACION: estadoTarea,
      NRO_TICKET: null,
      FECHA_COMPROMISO: null,
      HORARIO_INICIO: estadoTarea === 'EN_CURSO' ? '2026-11-30 10:00:00' : null,
      HORARIO_FIN: null,
      HORAS_TRABAJADAS: '1:01',
      AVANCE: 100,
      DESCRIPCION: 'Fixture de test',
      PRIORIDAD: 2,
      ES_ACTUAL: 0,
      ORDEN_KANBAN: 1,
      HORAS_ESTIMADAS: 3,
      FECHA_HORA_CREA: '2026-10-22T10:00:00',
      DESARROLLADOR_CREA: 'BAUTISTAR',
      DESARROLLADOR_ACTUAL: 'BAUTISTAR',
      COLOR_PERFIL_JK_ACTUAL: '#3B82F6',
      DESARROLLADOR_MOD: 'BAUTISTAR',
      COD_DESARROLLADOR_ACTUAL: Number(COD_DESARROLLADOR_VALIDO),
      ES_DESCANSO: 0,
      COD_TIPO_ASIGNACION_JK3: null,
      NOMBRE_TIPO_ASIGNACION: 'Desarrollo',
      COD_PROCESO_SISTEMA: null,
      PROCESO: null,
      COD_EMPRESA: null,
      RAZON_SOCIAL: null,
      COD_DESARROLLADOR_RESP: Number(COD_DESARROLLADOR_VALIDO),
      DESARROLLADOR_RESP: 'BAUTISTAR',
      CON_DEP_ACTIVAS: 0,
      CON_DEP: 0,
      MENSAJE_SIN_LEER: 0,
    };

    const registrosHorario = registros || [
      {
        COD_HORARIOS_DESARROLLADORES: 950601,
        HORARIO_INICIO: '2026-11-30 10:00:00',
        HORARIO_FIN: '2026-11-30 11:01:00',
        PORCENTAJE_INI: 0,
        PORCENTAJE_FIN: 100,
        TIPO_ASIGNACION: 'Desarrollo',
        ESTADO_ASIGNACION: estadoTarea,
        ALIAS_USUARIO: 'Bautista Rodriguez',
        HORAS_TRABAJADAS: '1:01',
        NOTA: 'Iniciar tarea',
        NOTA_FIN: null,
        ES_EDITADO_MANUAL: 0,
        MOTIVO_EDICION_MANUAL: null,
        DURACION_ANTERIOR_MIN: null,
      },
    ];

    let llamadasEditar = 0;
    let ultimoPayloadEditar = null;
    // ba-fix-sobrescritura-horas-control-horarios: contador de PK sintético para los registros que
    // EDITAR_HORARIO_MANUAL va "insertando" en este mock -- arranca bien por encima de cualquier
    // COD_HORARIOS_DESARROLLADORES fijo usado en los fixtures de este describe (950601/950602) para
    // no colisionar.
    let proximoCodInsertado = 961000;

    function horasTrabajadasDesde(horarioInicio, horarioFin) {
      const totalMin = Math.round((new Date(horarioFin.replace(' ', 'T')) - new Date(horarioInicio.replace(' ', 'T'))) / 60000);
      return `${Math.floor(totalMin / 60)}:${String(totalMin % 60).padStart(2, '0')}`;
    }

    // Ordenado DESC por COD_HORARIOS_DESARROLLADORES, igual que el GET_HORARIOS_ASIGNACION real tras
    // ba-fix-sobrescritura-horas-control-horarios (antes ordenaba por HORARIO_INICIO, que una edición
    // manual puede dejar backdated respecto de registros reales posteriores).
    function registrosOrdenados() {
      return [...registrosHorario].sort((a, b) => b.COD_HORARIOS_DESARROLLADORES - a.COD_HORARIOS_DESARROLLADORES);
    }

    page.route('**/*', async (route) => {
      const request = route.request();
      const postData = request.postData() || '';

      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_ASIGNACION_DESARROLLADORES')) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [tareaFixture] }) });
        return;
      }
      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=GET_HORARIOS_ASIGNACION')) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: registrosOrdenados() }) });
        return;
      }
      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=EDITAR_HORARIO_MANUAL')) {
        llamadasEditar++;
        const payload = Object.fromEntries(new URLSearchParams(postData));
        ultimoPayloadEditar = payload;

        // Simula el INSERT real: el registro más reciente ANTES de este guardado (por COD, no por
        // HORARIO_INICIO) aporta la "duración anterior" -- mismo criterio que EDITAR_HORARIO_MANUAL
        // real (ver design.md - Decisions).
        const masRecienteAntes = registrosOrdenados()[0];
        const duracionAnteriorMin = masRecienteAntes
          ? Math.round((new Date(masRecienteAntes.HORARIO_FIN.replace(' ', 'T')) - new Date(masRecienteAntes.HORARIO_INICIO.replace(' ', 'T'))) / 60000)
          : 0;

        registrosHorario.push({
          COD_HORARIOS_DESARROLLADORES: proximoCodInsertado++,
          HORARIO_INICIO: payload.HORARIO_INICIO,
          HORARIO_FIN: payload.HORARIO_FIN,
          PORCENTAJE_INI: 0,
          PORCENTAJE_FIN: 100,
          TIPO_ASIGNACION: 'Desarrollo',
          ESTADO_ASIGNACION: estadoTarea,
          ALIAS_USUARIO: 'Bautista Rodriguez',
          HORAS_TRABAJADAS: horasTrabajadasDesde(payload.HORARIO_INICIO, payload.HORARIO_FIN),
          NOTA: payload.NOTA || null,
          NOTA_FIN: null,
          ES_EDITADO_MANUAL: 1,
          MOTIVO_EDICION_MANUAL: payload.MOTIVO_EDICION_MANUAL,
          DURACION_ANTERIOR_MIN: duracionAnteriorMin,
        });

        await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ RESULTADO: 1, MENSAJE_ERROR: null }] }) });
        return;
      }
      if (request.method() === 'POST' && (postData.includes('_nombreMetodo_=PROC_GET_TAREAS_ASOCIADAS') || postData.includes('_nombreMetodo_=PROC_GET_AGENDAS_TICKET_ADMIN') || postData.includes('_nombreMetodo_=PROC_GET_MENSAJES_ASIGNACION') || postData.includes('_nombreMetodo_=GET_ARCHIVO_ASIGNACION'))) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [] }) });
        return;
      }

      await route.continue();
    });

    return {
      getLlamadasEditar: () => llamadasEditar,
      getUltimoPayloadEditar: () => ultimoPayloadEditar,
      getRegistrosHorario: () => registrosHorario,
    };
  }

  function tarjetaEdicionHoras(page) {
    return page.locator(`.kanban-card[data-id^="${COD_TAREA_EDICION_HORAS}::"]`);
  }

  async function abrirDetalleEdicionHoras(page) {
    await tarjetaEdicionHoras(page).click();
    await expect(page.locator('#modal-detalle-tarea')).toBeVisible();
  }

  test('el ícono de lápiz en hover y el botón del panel no aparecen si la tarea está EN_CURSO', async ({ page }) => {
    mockearEdicionHorasManual(page, { estadoTarea: 'EN_CURSO' });
    await abrirMisTareas(page);

    await expect(tarjetaEdicionHoras(page).locator('.bloque-tiempo-editable')).toHaveCount(0);

    await abrirDetalleEdicionHoras(page);
    await expect(page.locator('#btn-editar-horas-manual')).toBeHidden();
  });

  test('ambos disparadores están disponibles para una tarea que no está EN_CURSO con registros de horario', async ({ page }) => {
    mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA' });
    await abrirMisTareas(page);

    await expect(tarjetaEdicionHoras(page).locator('.bloque-tiempo-editable')).toHaveCount(1);

    await abrirDetalleEdicionHoras(page);
    await expect(page.locator('#btn-editar-horas-manual')).toBeVisible();
  });

  test('click en el ícono de lápiz del kanban abre el modal precargado con el total actual', async ({ page }) => {
    mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA' });
    await abrirMisTareas(page);

    await tarjetaEdicionHoras(page).locator('.bloque-tiempo-editable').click();

    const modal = page.locator('#modal-editar-horas-manual');
    await expect(modal).toBeVisible();
    await expect(modal.locator('#inputHorasEditarManual')).toHaveValue('1');
    await expect(modal.locator('#inputMinutosEditarManual')).toHaveValue('1');
  });

  test('botón del panel "Control de horarios" abre el mismo modal', async ({ page }) => {
    mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA' });
    await abrirMisTareas(page);
    await abrirDetalleEdicionHoras(page);

    await page.locator('#btn-editar-horas-manual').click();
    await expect(page.locator('#modal-editar-horas-manual')).toBeVisible();
  });

  test('guardar sin motivo bloquea el envío y no invoca el webservice', async ({ page }) => {
    const mocks = mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA' });
    await abrirMisTareas(page);
    await tarjetaEdicionHoras(page).locator('.bloque-tiempo-editable').click();

    const modal = page.locator('#modal-editar-horas-manual');
    await expect(modal).toBeVisible();
    await modal.locator('#txtMotivoEdicionManual').fill('');
    await page.locator('#btn-guardar-horas-manual').click();

    await expect(page.locator('.toast, .bs-notify', { hasText: /motivo/i })).toBeVisible();
    expect(mocks.getLlamadasEditar()).toBe(0);
    await expect(modal).toBeVisible();
  });

  test('guardar con motivo invoca EDITAR_HORARIO_MANUAL con el registro más reciente y refresca el historial', async ({ page }) => {
    const mocks = mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA' });
    await abrirMisTareas(page);
    await abrirDetalleEdicionHoras(page);

    await page.locator('#btn-editar-horas-manual').click();
    const modal = page.locator('#modal-editar-horas-manual');
    await expect(modal).toBeVisible();

    await modal.locator('#inputHorasEditarManual').fill('2');
    await modal.locator('#inputMinutosEditarManual').fill('30');
    await modal.locator('#txtMotivoEdicionManual').fill('Se olvidó de pausar el fin de semana');
    await page.locator('#btn-guardar-horas-manual').click();

    await expect(modal).toBeHidden();
    await expect.poll(() => mocks.getLlamadasEditar()).toBe(1);
    const payload = mocks.getUltimoPayloadEditar();
    expect(payload.COD_HORARIOS_DESARROLLADORES).toBe('950601');
    expect(payload.MOTIVO_EDICION_MANUAL).toBe('Se olvidó de pausar el fin de semana');
  });

  // Change: ba-select-motivos-editar-horas-mistareas (spec: misTareas/edicion-manual-horas-tarea).
  // Select `selectMotivoEdicionManual` a la izquierda de `txtMotivoEdicionManual`, con "Ninguno"
  // (vacía el textarea) y 4 motivos predefinidos que lo autocompletan sin bloquearlo. Reutiliza el
  // mismo fixture/mock que el resto de este describe.
  const MOTIVO_OLVIDO_PAUSA_PREDEFINIDO = 'Me olvide de pausar la tarea y quedo en curso de un dia para el otro, acumulando mas horas de las esperadas.';

  // El DATASET del select es un SELECT estático sobre Firebird: las claves vuelven como CHAR de
  // ancho fijo (padded con espacios a la longitud de la clave más larga, 'OLVIDO_PONER_EN_CURSO'),
  // no VARCHAR -- selectOption por value necesita ese mismo padding exacto para matchear.
  function valorSelectMotivo(clave) {
    return clave.padEnd('OLVIDO_PONER_EN_CURSO'.length);
  }

  test('elegir la opción de "olvido de pausa" en el select de motivos autocompleta el textarea', async ({ page }) => {
    mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA' });
    await abrirMisTareas(page);
    await tarjetaEdicionHoras(page).locator('.bloque-tiempo-editable').click();

    const modal = page.locator('#modal-editar-horas-manual');
    await expect(modal).toBeVisible();

    await modal.locator('#selectMotivoEdicionManual').selectOption(valorSelectMotivo('OLVIDO_PAUSA'));

    await expect(modal.locator('#txtMotivoEdicionManual')).toHaveValue(MOTIVO_OLVIDO_PAUSA_PREDEFINIDO);
  });

  test('el textarea sigue siendo editable después del autocompletado: la edición manual posterior se conserva', async ({ page }) => {
    mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA' });
    await abrirMisTareas(page);
    await tarjetaEdicionHoras(page).locator('.bloque-tiempo-editable').click();

    const modal = page.locator('#modal-editar-horas-manual');
    await expect(modal).toBeVisible();

    await modal.locator('#selectMotivoEdicionManual').selectOption(valorSelectMotivo('OLVIDO_PAUSA'));
    await expect(modal.locator('#txtMotivoEdicionManual')).toHaveValue(MOTIVO_OLVIDO_PAUSA_PREDEFINIDO);

    await expect(modal.locator('#txtMotivoEdicionManual')).toBeEditable();
    await modal.locator('#txtMotivoEdicionManual').fill('Motivo editado a mano después de autocompletar');

    await expect(modal.locator('#txtMotivoEdicionManual')).toHaveValue('Motivo editado a mano después de autocompletar');
  });

  test('elegir "Ninguno" con texto ya escrito a mano vacía el textarea', async ({ page }) => {
    mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA' });
    await abrirMisTareas(page);
    await tarjetaEdicionHoras(page).locator('.bloque-tiempo-editable').click();

    const modal = page.locator('#modal-editar-horas-manual');
    await expect(modal).toBeVisible();

    const textoManual = 'Motivo tipeado a mano, sin usar el select';
    await modal.locator('#txtMotivoEdicionManual').fill(textoManual);

    // "Ninguno" es la primera opción del select (ver crear_control, CAMPO_CLAVE_DATASET 'id' con
    // valor fijo-ancho 'NINGUNO' pad-Z con espacios por el CHAR de Firebird) -- se selecciona por
    // índice para no depender de ese padding exacto.
    await modal.locator('#selectMotivoEdicionManual').selectOption({ index: 0 });

    await expect(modal.locator('#txtMotivoEdicionManual')).toHaveValue('');
  });

  test('guardar con un motivo originado por el select invoca EDITAR_HORARIO_MANUAL igual que con motivo tipeado a mano', async ({ page }) => {
    const mocks = mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA' });
    await abrirMisTareas(page);
    await tarjetaEdicionHoras(page).locator('.bloque-tiempo-editable').click();

    const modal = page.locator('#modal-editar-horas-manual');
    await expect(modal).toBeVisible();

    await modal.locator('#selectMotivoEdicionManual').selectOption(valorSelectMotivo('OLVIDO_PAUSA'));
    await page.locator('#btn-guardar-horas-manual').click();

    await expect(modal).toBeHidden();
    await expect.poll(() => mocks.getLlamadasEditar()).toBe(1);
    const payload = mocks.getUltimoPayloadEditar();
    expect(payload.MOTIVO_EDICION_MANUAL).toBe(MOTIVO_OLVIDO_PAUSA_PREDEFINIDO);
  });

  test('un registro con ES_EDITADO_MANUAL=1 se distingue en el historial con "Editado por: <motivo>" (misTareas/visor-historial-horarios-card)', async ({ page }) => {
    mockearEdicionHorasManual(page, {
      estadoTarea: 'INICIADA',
      registros: [
        {
          COD_HORARIOS_DESARROLLADORES: 950602,
          HORARIO_INICIO: '2026-11-30 10:00:00',
          HORARIO_FIN: '2026-11-30 11:01:00',
          PORCENTAJE_INI: 0,
          PORCENTAJE_FIN: 100,
          TIPO_ASIGNACION: 'Desarrollo',
          ESTADO_ASIGNACION: 'INICIADA',
          ALIAS_USUARIO: 'Bautista Rodriguez',
          HORAS_TRABAJADAS: '1:01',
          NOTA: null,
          NOTA_FIN: null,
          ES_EDITADO_MANUAL: 1,
          MOTIVO_EDICION_MANUAL: 'Se olvidó de pausar',
          DURACION_ANTERIOR_MIN: 287,
        },
      ],
    });
    await abrirMisTareas(page);
    await abrirDetalleEdicionHoras(page);

    const card = page.locator('#contenedor-historial .card').first();
    await expect(card).toContainText('Editado por: Se olvidó de pausar');
    await expect(card).toHaveCSS('border-left-color', 'rgb(136, 136, 136)');
  });

  // Change: ba-fix-sobrescritura-horas-control-horarios. EDITAR_HORARIO_MANUAL pasó de UPDATE a
  // INSERT: estos casos cubren que cada guardado agrega un card nuevo sin pisar los anteriores, que
  // el modal no se ancla sobre datos cacheados (reusa mockearEdicionHorasManual, que ahora simula el
  // INSERT real empujando un registro nuevo a registrosHorario en cada EDITAR_HORARIO_MANUAL y
  // devuelve GET_HORARIOS_ASIGNACION ordenado por COD_HORARIOS_DESARROLLADORES DESC), y que bajar el
  // total por debajo de lo ya acumulado ya no se bloquea.
  async function editarHorasManual(page, { horas, minutos, motivo }) {
    await page.locator('#btn-editar-horas-manual').click();
    const modal = page.locator('#modal-editar-horas-manual');
    await expect(modal).toBeVisible();
    await modal.locator('#inputHorasEditarManual').fill(String(horas));
    await modal.locator('#inputMinutosEditarManual').fill(String(minutos));
    await modal.locator('#txtMotivoEdicionManual').fill(motivo);
    await page.locator('#btn-guardar-horas-manual').click();
    await expect(modal).toBeHidden();
  }

  test('editar las horas dos veces seguidas inserta dos registros nuevos y el historial muestra ambos cards de edición', async ({ page }) => {
    const mocks = mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA' });
    await abrirMisTareas(page);
    await abrirDetalleEdicionHoras(page);

    await editarHorasManual(page, { horas: 2, minutos: 30, motivo: 'Primera corrección' });
    await expect.poll(() => mocks.getLlamadasEditar()).toBe(1);

    await editarHorasManual(page, { horas: 2, minutos: 45, motivo: 'Segunda corrección' });
    await expect.poll(() => mocks.getLlamadasEditar()).toBe(2);

    expect(mocks.getRegistrosHorario()).toHaveLength(3);
    await expect(page.locator('#contenedor-historial .card', { hasText: 'Editado por:' })).toHaveCount(2);
  });

  test('editar las horas de una tarea con una fichada automática previa deja ese registro original intacto en el historial', async ({ page }) => {
    const mocks = mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA' });
    await abrirMisTareas(page);
    await abrirDetalleEdicionHoras(page);

    await editarHorasManual(page, { horas: 3, minutos: 0, motivo: 'Me olvidé de pausar' });
    await expect.poll(() => mocks.getLlamadasEditar()).toBe(1);

    expect(mocks.getRegistrosHorario()).toHaveLength(2);
    await expect(page.locator('#contenedor-historial .card', { hasText: 'Editado por:' })).toHaveCount(1);
    // El registro original de la fichada automática (ES_EDITADO_MANUAL=0, sin "Editado por:") sigue
    // presente -- no se reemplazó ni se eliminó.
    await expect(page.locator('#contenedor-historial .card')).toHaveCount(2);
  });

  test('editar las horas después de que otra acción generó un registro nuevo toma ese registro como base, no uno cacheado', async ({ page }) => {
    const mocks = mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA' });
    await abrirMisTareas(page);
    await abrirDetalleEdicionHoras(page);

    // Simula que, mientras el detalle está abierto, otra acción (pausar/reanudar vía
    // SET_TAREA_HORARIOS_DESA, fuera del alcance de este mock) agregó un fichaje nuevo a la tarea
    // sin pasar por visorHistorial() -- exactamente el escenario que dejaba el modal con caché
    // stale antes de este change (ver design.md - Decisions).
    mocks.getRegistrosHorario().push({
      COD_HORARIOS_DESARROLLADORES: 950700,
      HORARIO_INICIO: '2026-11-30 11:01:00',
      HORARIO_FIN: '2026-11-30 11:31:00',
      PORCENTAJE_INI: 0,
      PORCENTAJE_FIN: 100,
      TIPO_ASIGNACION: 'Desarrollo',
      ESTADO_ASIGNACION: 'INICIADA',
      ALIAS_USUARIO: 'Bautista Rodriguez',
      HORAS_TRABAJADAS: '0:30',
      NOTA: 'Reanudar tarea',
      NOTA_FIN: null,
      ES_EDITADO_MANUAL: 0,
      MOTIVO_EDICION_MANUAL: null,
      DURACION_ANTERIOR_MIN: null,
    });

    await editarHorasManual(page, { horas: 2, minutos: 0, motivo: 'Ajuste tras reanudar' });
    await expect.poll(() => mocks.getLlamadasEditar()).toBe(1);

    // DURACION_ANTERIOR_MIN debe reflejar el registro recién agregado (30 min), no el original
    // (61 min) -- confirma que no se usó un dato cacheado de antes de la reanudación.
    expect(mocks.getUltimoPayloadEditar().COD_HORARIOS_DESARROLLADORES).toBe('950700');
    const nuevoRegistro = mocks.getRegistrosHorario().at(-1);
    expect(nuevoRegistro.DURACION_ANTERIOR_MIN).toBe(30);

    // El card nuevo (más alto COD_HORARIOS_DESARROLLADORES) debe aparecer primero en el historial.
    await expect(page.locator('#contenedor-historial .card').first()).toContainText('Ajuste tras reanudar');
  });

  test('bajar el total por debajo de lo ya acumulado no se bloquea y el historial muestra la resta formateada de forma legible', async ({ page }) => {
    const registroBase = {
      COD_HORARIOS_DESARROLLADORES: 950601,
      HORARIO_INICIO: '2026-11-30 10:00:00',
      HORARIO_FIN: '2026-11-30 15:00:00',
      PORCENTAJE_INI: 0,
      PORCENTAJE_FIN: 100,
      TIPO_ASIGNACION: 'Desarrollo',
      ESTADO_ASIGNACION: 'INICIADA',
      ALIAS_USUARIO: 'Bautista Rodriguez',
      HORAS_TRABAJADAS: '5:00',
      NOTA: 'Iniciar tarea',
      NOTA_FIN: null,
      ES_EDITADO_MANUAL: 0,
      MOTIVO_EDICION_MANUAL: null,
      DURACION_ANTERIOR_MIN: null,
    };
    const mocks = mockearEdicionHorasManual(page, { estadoTarea: 'INICIADA', registros: [registroBase] });
    await abrirMisTareas(page);
    await abrirDetalleEdicionHoras(page);

    // Total existente: 5:00. Bajar a 2:00 -- antes de este change, esto se bloqueaba con un warning
    // y nunca invocaba el webservice.
    await editarHorasManual(page, { horas: 2, minutos: 0, motivo: 'Me olvidé de pausar la tarea' });

    await expect.poll(() => mocks.getLlamadasEditar()).toBe(1);
    const nuevoRegistro = mocks.getRegistrosHorario().at(-1);
    expect(nuevoRegistro.HORAS_TRABAJADAS.startsWith('-')).toBe(true);

    const card = page.locator('#contenedor-historial .card').first();
    await expect(card).toContainText('Editado por: Me olvidé de pausar la tarea');
    // El badge de duración del card negativo debe verse legible (ej. "-3:00"), no roto.
    await expect(card.locator('.badge, [class*="badge"]').first()).toContainText(/-\d+:\d{2}/);
  });
});

