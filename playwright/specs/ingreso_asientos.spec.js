const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '1002011628-ingreso_asientos';
const COD_PROCESO_GRILLA = '100202295';

// Datos reales de DESARROLLO, elegidos por ser únicos (1 sola coincidencia) para que el
// browser modal auto-seleccione y cierre solo, sin depender de un checkbox intermedio:
// - Cuenta "Caja Guaranies" (COD_CUENTA 1073741866)
// - Proveedor "JUAN CARLOS ROIKO SOLIS" (COD_PROVEEDOR 1073741825)
// - Empleado "ALCARAZ RIVEROS CLAUDIA CAROLINA" (COD_EMPLEADO 1073741826)
const CLIENTE_COD = 14;
// CLIENTES tiene ~300k filas y el browser genérico de este formulario NO re-consulta la
// BD con el texto/código buscado: filtra en memoria sobre un primer lote (sin filtro,
// "FIRST 150" sin ORDER BY) que ya trajo del server -- confirmado con la instancia real
// que ese lote no es estable entre cargas (un mismo COD_CLIENTE a veces aparece, a veces
// no), lo que hace flaky cualquier búsqueda por UI para esta columna en particular. Por
// eso, a diferencia de CUENTA/PROVEEDOR/EMPLEADO (sí buscados por UI real, tablas chicas
// con filtrado server-side genuino), CLIENTE se completa llamando directo a la misma
// asignación que hace el evento CLICKBUSCAR real
// (eventos/1002011628-100202295-11-CONTROL_GRID_100202295_11_CLICKBUSCAR.js) en vez de
// abrir su modal -- ver seleccionarClienteDirecto más abajo.
const CLIENTE_DESC = 'CUCURUCHO';

// Los SP que ONPINTARCELDA NO debe volver a invocar durante el repintado de filas ya
// resueltas (ver eventos/1002011628-FORM_SCRIPTS.js: getDescripcionCodCuenta/Proveedor/
// Empleado/Cliente).
const SPS_DESCRIPCION = [
  'getCuentasXCodigo',
  'PROC_GET_PROVEEDORES_X_COD',
  'PROC_GET_EMPLEADO_X_CODIGO',
  'PROC_GET_CLIENTES_X_CODIGO',
];

// Cuando se agrega una fila con agregarFilaDirecta (sin pasar por guardarFilaGrilla, ver
// más abajo) las filas anteriores quedan con sus inputs en modo edición en vez de
// finalizarse a solo-lectura, así que el ID del control (reutilizado por diseño para "la
// fila en edición") termina duplicado, uno por cada fila todavía editable. .last() apunta
// siempre a la fila agregada más recientemente, que es la que corresponde completar.
function wrapperDe(page, controlId) {
  return page.locator(`div:has(> input#${controlId})`).last();
}

// Abre el browser modal genérico (#modal-brw-frm) de una columna de
// GRILLA_DET_ASIENTOS, busca por el campo/valor dados y selecciona el resultado. Con un
// único resultado el modal se auto-selecciona y cierra solo (confirmado contra la
// instancia real); si trae más de uno, tilda el primero y clickea "Seleccionar registro".
async function seleccionarBrowserGrilla(page, controlId, campoLabel, valor, condicionLabel) {
  await wrapperDe(page, controlId).locator('.btnbuscar').click();

  const modal = page.locator('#modal-brw-frm');
  await modal.waitFor({ state: 'visible', timeout: 10000 });

  await modal.locator('#campo-busqueda-frm').selectOption({ label: campoLabel });
  if (condicionLabel) {
    await modal.locator('#condicion-busqueda-frm').selectOption({ label: condicionLabel });
  }
  await modal.locator('#valor-busqueda-frm').fill(valor);
  await modal.getByRole('button', { name: 'Buscar', exact: true }).click();

  // El buscador tarda un instante en resolver contra la BD real -- esperar a que el
  // spinner de resultados desaparezca antes de decidir si el modal se auto-cerró o no.
  await page.waitForTimeout(400);
  await modal.locator('.fa-spinner').first().waitFor({ state: 'detached', timeout: 15000 }).catch(() => {});
  await page.waitForTimeout(300);

  if (await modal.isVisible()) {
    const filas = modal.locator('table#tabla-brw-abm tbody tr');
    await filas.first().locator('input[type=checkbox]').check();
    await modal.getByRole('button', { name: 'Seleccionar registro' }).click();
  }
  await modal.waitFor({ state: 'hidden', timeout: 10000 });
}

// Ver comentario de CLIENTE_COD: replica exactamente lo que hace el CLICKBUSCAR real de
// la columna CLIENTE al elegir un resultado del browser (fija COD_CLIENTE/CLIENTE en el
// modelo de datos de la fila EN EDICIÓN -- la última de filas -- y el valor visible del
// input), sin pasar por el modal de búsqueda.
async function seleccionarClienteDirecto(page, controlId, codCliente, descripcion) {
  await page.evaluate(({ controlId, codCliente, descripcion }) => {
    const filas = FuncionesGrillas.data('GRILLA_DET_ASIENTOS').filas;
    const idx = filas.length - 1;
    FuncionesGrillas.data('GRILLA_DET_ASIENTOS').fila[idx].COD_CLIENTE = codCliente;
    FuncionesGrillas.data('GRILLA_DET_ASIENTOS').fila[idx].CLIENTE = descripcion;
    // Ver comentario de wrapperDe: con varias filas editables a la vez el ID del input
    // queda duplicado -- el último en el DOM es siempre el de la fila recién agregada.
    const inputs = document.querySelectorAll(`#${controlId}`);
    inputs[inputs.length - 1].value = descripcion;
  }, { controlId, codCliente, descripcion });
}

// El botón "Agregar" de GRILLA_DET_ASIENTOS vive en dos contenedores que la propia app
// alterna (#fila-navegando-<cod>/#fila-editando-<cod>) según haya o no una fila en edición
// sin guardar -- alternancia que en esta instancia no siempre expone un estado visible
// estable bajo automatización headless (comportamiento previo del formulario, ajeno a este
// change). Se dispara el click nativo por DOM en vez de por Playwright para no depender de
// esa visibilidad: el propio evento ANTESAGREGARFILAFORM ya se encarga de guardar la fila
// en edición (si la hay) antes de agregar la siguiente.
async function agregarFilaGrilla(page) {
  const huboBoton = await page.evaluate((cod) => {
    const btnEditando = document.querySelector(`#fila-editando-${cod} button.btn-info`);
    const btnNavegando = document.querySelector(`#fila-navegando-${cod} button.btn-info`);
    const boton = (btnEditando && !btnEditando.disabled) ? btnEditando : btnNavegando;
    if (boton && !boton.disabled) {
      boton.click();
      return true;
    }
    return false;
  }, COD_PROCESO_GRILLA);
  expect(huboBoton, 'debería existir el botón Agregar habilitado').toBe(true);
  await page.waitForTimeout(500);
}

// Agrega una fila nueva llamando directo a FuncionesGrillas.agregarFilaInline -- la misma
// llamada que hace eventos/1002011628-100202295-GRILLA_DET_ASIENTOS_ANTESAGREGARFILAFORM.js
// al presionar "Agregar" -- en vez de pasar por el botón. A diferencia de
// agregarFilaGrilla() de arriba, esto evita depender de FuncionesGrillas.guardarFilaGrilla (el
// guardado previo de la fila en edición): en esta instancia, bajo automatización headless,
// guardarFilaGrilla tira una excepción interna de DataTables ("Failed to execute removeChild...
// Perhaps it was moved in a blur event handler") que aborta sin aviso el resto del handler
// ANTESAGREGARFILAFORM -- incluida la parte que agrega la fila siguiente. Es un comportamiento
// previo del formulario/DataTables ajeno a este change (no toca ninguno de esos archivos).
// Dispara igual el mismo repintado de ONPINTARCELDA sobre las filas ya cargadas, que es lo que
// este test verifica.
async function agregarFilaDirecta(page) {
  // Un pequeño colchón antes de agregar: el último fill()/cambio en un input de la fila
  // previa dispara su propio redraw de DataTables (blur), y disparar agregarFilaInline
  // mientras ese redraw todavía está en curso puede hacer que DataTables intente remover
  // un nodo que ya no es hijo del DOM (visto de forma intermitente en esta instancia).
  await page.waitForTimeout(500);
  const intentar = () => page.evaluate(() => {
    const item = FuncionesGrillas.data('GRILLA_DET_ASIENTOS').filas.length + 1;
    FuncionesGrillas.agregarFilaInline('GRILLA_DET_ASIENTOS', { ITEM: item, DEBE: 0, HABER: 0, LEYENDA: '' }, false, true);
  });
  try {
    await intentar();
  } catch (e) {
    // Reintento único: mismo colchón de espera, para el caso en que el redraw anterior
    // todavía no hubiera terminado de asentarse.
    await page.waitForTimeout(800);
    await intentar();
  }
  await page.waitForTimeout(300);
}

function dataGrilla(page) {
  return page.evaluate(() => FuncionesGrillas.data('GRILLA_DET_ASIENTOS').filas);
}

test.describe('ingreso_asientos', () => {

  test('agregar filas sucesivas a GRILLA_DET_ASIENTOS no dispara getDescripcionCod* al repintar filas ya cargadas', async ({ page }) => {
    // 3 altas de fila x 4 browsers reales cada una (con ida y vuelta real a la BD) supera
    // holgadamente el timeout default de 30s de Playwright.
    test.setTimeout(150_000);

    const llamadasDescripcion = [];
    page.on('requestfinished', async (req) => {
      if (req.method() !== 'POST') return;
      const body = req.postData() || '';
      const sp = SPS_DESCRIPCION.find((nombre) => body.includes(nombre));
      if (sp) llamadasDescripcion.push(sp);
    });

    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
    await page.locator('#boton-barra-nuevo').click();
    await page.waitForTimeout(1000);

    async function completarFilaActual() {
      await seleccionarBrowserGrilla(page, `CONTROL_GRID_${COD_PROCESO_GRILLA}_2`, 'Descripción', 'Guaranies');
      await seleccionarBrowserGrilla(page, `CONTROL_GRID_${COD_PROCESO_GRILLA}_9`, 'Proveedor', 'ROIKO SOLIS');
      await seleccionarBrowserGrilla(page, `CONTROL_GRID_${COD_PROCESO_GRILLA}_10`, 'APELLIDO_NOMBRE', 'ALCARAZ RIVEROS');
      await seleccionarClienteDirecto(page, `CONTROL_GRID_${COD_PROCESO_GRILLA}_11`, CLIENTE_COD, CLIENTE_DESC);
      await page.locator(`#CONTROL_GRID_${COD_PROCESO_GRILLA}_4`).last().fill('100');
    }

    // Fila 1: no hay nada previo que repintar, solo deja la grilla en el estado de partida.
    await agregarFilaDirecta(page);
    await completarFilaActual();

    // Fila 2: agregarFilaInline dispara el repintado de TODAS las filas ya cargadas
    // (incluida la fila 1, con CUENTA/PROVEEDOR/EMPLEADO/CLIENTE ya resueltos) -- este es
    // el escenario exacto del bug original.
    llamadasDescripcion.length = 0;
    await agregarFilaDirecta(page);
    expect(llamadasDescripcion, 'no debería llamar a getDescripcionCod* al repintar la fila 1').toEqual([]);

    // Y la fila 1 sigue mostrando su descripción ya resuelta pese al repintado. Se
    // verifica en este punto (todavía sin la fila 3) porque agregarFilaDirecta evita a
    // propósito FuncionesGrillas.guardarFilaGrilla (ver su comentario) para no depender del
    // botón "Agregar" -- eso dejar más de una fila simultáneamente en modo edición, con
    // IDs de control duplicados, cosa que nunca pasa en el uso real (ahí cada fila se
    // guarda/finaliza antes de habilitar la siguiente) y que puede confundir la
    // resincronización interna del grid al reconstruir filas ya finalizadas.
    let filas = await dataGrilla(page);
    expect(filas[0].CUENTA).toBe('Caja Guaranies');
    expect(filas[0].PROVEEDOR).toBe('JUAN CARLOS ROIKO SOLIS');
    expect(filas[0].EMPLEADO).toBe('ALCARAZ RIVEROS CLAUDIA CAROLINA');
    expect(filas[0].CLIENTE).toBe(CLIENTE_DESC);

    await completarFilaActual();

    // Fila 3: repinta 2 filas ya cargadas -- confirma que el comportamiento se mantiene
    // estable, no es casualidad de una sola repintada.
    llamadasDescripcion.length = 0;
    await agregarFilaDirecta(page);
    expect(llamadasDescripcion, 'no debería llamar a getDescripcionCod* al repintar las filas 1 y 2').toEqual([]);
  });

  test('completarGrillaDetAsientos (carga de un asiento existente) sigue resolviendo CUENTA/PROVEEDOR/EMPLEADO/CLIENTE sin cambios', async ({ page }) => {
    await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
    await page.locator('#boton-barra-nuevo').click();
    await page.waitForTimeout(1000);

    // Crea una fila real por el mecanismo propio del grid (agregarFilaGrilla) en vez de
    // asignar FuncionesGrillas.data(...).filas desde cero: con la grilla todavía vacía esa
    // asignación no queda reflejada en el store interno del grid (falla con "Cannot set
    // properties of undefined" al leerla de vuelta), porque .filas es un getter atado al
    // estado ya inicializado por la propia UI, no un array libre.
    await agregarFilaGrilla(page);

    // Con la fila ya existente, simula que viene de un asiento guardado: solo los códigos
    // (como los devolvería la BD), sin las descripciones todavía resueltas -- exactamente
    // el estado que completarGrillaDetAsientos debe completar al abrir un asiento.
    const filaCargada = await page.evaluate(({ codCuenta, codProveedor, codEmpleado, codCliente }) => {
      const data = FuncionesGrillas.data('GRILLA_DET_ASIENTOS').filas;
      data[0].COD_CUENTA = codCuenta;
      data[0].COD_PROVEEDOR = codProveedor;
      data[0].COD_EMPLEADO = codEmpleado;
      data[0].COD_CLIENTE = codCliente;
      // completarGrillaDetAsientos espera DEBE/HABER como string con coma decimal (el
      // formato real que llega desde los <input> de la grilla) -- un valor recién agregado
      // vía agregarFilaGrilla queda como número (0), que rompe su .replace(',', '.').
      data[0].DEBE = '100,000';
      data[0].HABER = '0,000';
      delete data[0].CUENTA;
      delete data[0].PROVEEDOR;
      delete data[0].EMPLEADO;
      delete data[0].CLIENTE;
      FuncionesGrillas.data('GRILLA_DET_ASIENTOS').filas = data;

      completarGrillaDetAsientos();
      return FuncionesGrillas.data('GRILLA_DET_ASIENTOS').filas[0];
    }, {
      codCuenta: 1073741866,
      codProveedor: 1073741825,
      codEmpleado: 1073741826,
      codCliente: 14,
    });

    expect(filaCargada.CUENTA).toBe('Caja Guaranies');
    // A diferencia del browser de búsqueda (BrowserProveedores, que expone RAZON_SOCIAL
    // "pelado"), el webservice getDescripcionCodProveedor (PROC_GET_PROVEEDORES_X_COD) usado
    // acá devuelve RAZON_SOCIAL con formato "<nombre> | <especialidad> | COD: <código>".
    expect(filaCargada.PROVEEDOR).toBe('JUAN CARLOS ROIKO SOLIS | PROV NACIONALES | COD: 1073741825');
    expect(filaCargada.EMPLEADO).toBe('ALCARAZ RIVEROS CLAUDIA CAROLINA');
    expect(filaCargada.CLIENTE).toBe(CLIENTE_DESC);
  });

});

// ---------------------------------------------------------------------------
// change ap-ingreso-asientos-proximo-codigo-por-ejercicio (2026-09-22)
//
// Los dos tests de arriba corren contra DESARROLLO (sus fixtures -- "Caja
// Guaranies", ROIKO SOLIS, CUCURUCHO -- son datos de esa instancia). Los de
// abajo verifican la numeracion del asiento, que se apoya en datos contables
// reales de HONDURAS, asi que declaran su propia instancia. Necesitan
// playwright/local/HONDURAS.json (ver docs/testing/playwright-config.md).
// ---------------------------------------------------------------------------
const INSTANCIA_NUMERACION = 'HONDURAS';

// Valores verificados contra la base HONDURAS el 2026-09-22. Se usan como
// SELECCION (que ejercicio/empresa elegir), no como valor esperado: el
// correlativo se mueve con cada alta, asi que los asserts comparan siempre
// contra el PROXIMO que devolvio el propio webservice, no contra un numero fijo.
const EJERCICIO_CON_ASIENTOS = { valor: '30', texto: 'Ejercicio 2026' };      // MAX(CODIGO) 519243
const EJERCICIO_ALTERNATIVO = { valor: '27', texto: 'Ejercicio 2025' };       // MAX(CODIGO) 329716
const EMPRESA_CON_ASIENTOS = { valor: '5', texto: 'INMOBILIARIA DE CORTES, S.A. DE C.V.' };
const EMPRESA_SIN_ASIENTOS = { valor: '6', texto: 'INCOSA - SANJO' };         // sin asientos en el ejercicio 30

// El bug que corrige este change sugeria 13 -- el MAX(CODIGO) de
// ASIENTOS_MODELOS, la tabla equivocada. Cualquier correlativo real de estos
// ejercicios esta MUY por encima, asi que este piso distingue un caso del otro
// sin atarse a un numero exacto.
const CODIGO_DE_DOS_DIGITOS = 99;

// Registra cada respuesta de getProximoCodigoAsiento junto con el cuerpo del
// POST que la origino, para poder afirmar dos cosas distintas: que el control
// muestra exactamente lo que devolvio el webservice, y que la llamada viajo con
// el par ejercicio/empresa (antes de este change iba sin parametros).
function escucharProximoCodigo(page) {
  const llamadas = [];
  page.on('response', async (res) => {
    const req = res.request();
    if (req.method() !== 'POST') return;
    const body = req.postData() || '';
    if (!body.includes('getProximoCodigoAsiento')) return;
    let texto = '';
    try {
      texto = await res.text();
    } catch (e) {
      return;
    }
    const m = texto.match(/"PROXIMO"\s*:\s*"?(\d+)"?/i);
    llamadas.push({ body, proximo: m ? m[1] : null });
  });
  return llamadas;
}

async function abrirEnAlta(page) {
  await abrirFormulario({ page, instancia: INSTANCIA_NUMERACION, formulario: FORMULARIO });
  await page.locator('#boton-barra-nuevo').click();
  await page.waitForTimeout(1000);
}

// Ejercicio (100202290) y Empresa (100202289) son SELECTDATASET, o sea
// SelectAJAX/cJKSelect -- no <select> nativos. Dos consecuencias para el test:
// el recalculo cuelga de su evento onSelectItem (el catalogo de eventos NO
// admite 'change' para ese tipo de control), y selectOption() de Playwright no
// lo dispara. Se selecciona por la misma API que usa la app, SelectJKMT()
// .selectItem(valor, texto) -- ver skills/api/api-selectores.md del formulario.
async function elegirEnCombo(page, id, opcion) {
  await page.evaluate(({ id, opcion }) => {
    $('#' + id).SelectJKMT().selectItem(opcion.valor, opcion.texto);
  }, { id, opcion });
  await page.waitForTimeout(300);
}

// El recalculo pasa por un webservice real, asi que el valor no esta en el
// control en el mismo tick de la seleccion.
async function esperarCodigo(page, valorPrevio) {
  await expect
    .poll(() => page.locator('#codigo_asiento').inputValue(), { timeout: 15000 })
    .not.toBe(valorPrevio);
  return page.locator('#codigo_asiento').inputValue();
}

test.describe('ingreso_asientos - numeracion del asiento por ejercicio', () => {

  test('el codigo sugerido corresponde al ejercicio y la empresa elegidos', async ({ page }) => {
    const llamadas = escucharProximoCodigo(page);
    await abrirEnAlta(page);

    await elegirEnCombo(page, 'ejercicio', EJERCICIO_CON_ASIENTOS);
    await elegirEnCombo(page, 'empresa', EMPRESA_CON_ASIENTOS);

    const codigo = await esperarCodigo(page, '');

    expect(llamadas.length, 'deberia haberse invocado getProximoCodigoAsiento').toBeGreaterThan(0);
    const ultima = llamadas[llamadas.length - 1];

    // La llamada viaja con el par elegido: es lo que permite que el correlativo
    // sea el del ejercicio y no el de una tabla global.
    expect(ultima.body).toContain('P_COD_DATO_EJERCICIO');
    expect(ultima.body).toContain('P_COD_EMPRESA');

    // El control muestra exactamente lo que devolvio el webservice...
    expect(codigo).toBe(ultima.proximo);
    // ...y es un correlativo contable real, no el 13 de ASIENTOS_MODELOS.
    expect(Number(codigo)).toBeGreaterThan(CODIGO_DE_DOS_DIGITOS);
  });

  test('el codigo se recalcula al cambiar de ejercicio', async ({ page }) => {
    const llamadas = escucharProximoCodigo(page);
    await abrirEnAlta(page);

    await elegirEnCombo(page, 'ejercicio', EJERCICIO_CON_ASIENTOS);
    await elegirEnCombo(page, 'empresa', EMPRESA_CON_ASIENTOS);
    const codigoInicial = await esperarCodigo(page, '');

    await elegirEnCombo(page, 'ejercicio', EJERCICIO_ALTERNATIVO);
    const codigoRecalculado = await esperarCodigo(page, codigoInicial);

    expect(codigoRecalculado).not.toBe(codigoInicial);
    expect(codigoRecalculado).toBe(llamadas[llamadas.length - 1].proximo);
    // Los dos ejercicios llevan numeraciones independientes, ambas reales.
    expect(Number(codigoRecalculado)).toBeGreaterThan(CODIGO_DE_DOS_DIGITOS);
  });

  test('el codigo se recalcula al cambiar de empresa', async ({ page }) => {
    const llamadas = escucharProximoCodigo(page);
    await abrirEnAlta(page);

    await elegirEnCombo(page, 'ejercicio', EJERCICIO_CON_ASIENTOS);
    await elegirEnCombo(page, 'empresa', EMPRESA_CON_ASIENTOS);
    const codigoInicial = await esperarCodigo(page, '');

    // EMPRESA_SIN_ASIENTOS no tiene ningun asiento en este ejercicio, asi que
    // el correlativo arranca de cero: PROXIMO = 1 (caso COALESCE del procedure).
    await elegirEnCombo(page, 'empresa', EMPRESA_SIN_ASIENTOS);
    const codigoRecalculado = await esperarCodigo(page, codigoInicial);

    expect(codigoRecalculado).not.toBe(codigoInicial);
    expect(codigoRecalculado).toBe(llamadas[llamadas.length - 1].proximo);
    expect(codigoRecalculado).toBe('1');
  });

  test('en un alta recien abierta el codigo queda vacio y no se invoca el webservice', async ({ page }) => {
    const llamadas = escucharProximoCodigo(page);
    await abrirEnAlta(page);

    await expect(page.locator('#ejercicio')).toHaveValue('');
    await expect(page.locator('#empresa')).toHaveValue('');
    await expect(page.locator('#codigo_asiento')).toHaveValue('');
    expect(llamadas, 'sin ejercicio ni empresa no hay contexto que consultar').toEqual([]);
  });

  test('Nro registro esta vacio y no es editable al abrir en alta', async ({ page }) => {
    const llamadas = [];
    page.on('request', (req) => {
      if (req.method() === 'POST' && (req.postData() || '').includes('getMaxCodAsiento')) {
        llamadas.push('getMaxCodAsiento');
      }
    });

    await abrirEnAlta(page);

    const asiento = page.locator('#asiento');
    await expect(asiento).toHaveValue('');
    await expect(asiento).toHaveAttribute('readonly', '');
    // COD_ASIENTO lo asigna el trigger CRE_ASIENTOS recien al insertar, asi que
    // el MAX(COD_ASIENTO) vigente (lo que devolvia getMaxCodAsiento) identifica
    // a OTRO asiento y ya no se consulta.
    expect(llamadas).toEqual([]);
  });

});
