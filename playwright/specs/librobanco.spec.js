const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '1008010179-LibroBanco';
const GRILLA = 'GRID_LIBRO_BANCO';

// Los dos inputs de fecha son .datepicker de texto (no <input type="date">) y el
// formulario los parsea con moment(..., 'DD/MM/YYYY') en validarbusqueda()/ObtenerDatos().
const FECHA_DESDE_AMPLIA = '01/01/2000';
const FECHA_HASTA_AMPLIA = '31/12/2030';

// IDs reales de los botones del formulario (form.html: CONTROL_FORM_<COD_PROCESO_SISTEMA_CONTROL>).
const BTN_ACTUALIZAR = '#CONTROL_FORM_10080810';
const BTN_VER_MOV_FONDO = '#CONTROL_FORM_10080823';
const BTN_VER_CHEQUE = '#CONTROL_FORM_10080865';
const BTN_ASIENTO_CONTABLE = '#CONTROL_FORM_10080862';

function alerta(page) {
  return page.locator('#bsmsg-alert');
}

function mensajeAlerta(page) {
  return page.locator('#bsmsg-alert .bsmsg-mensaje');
}

function filasGrilla(page) {
  return page.locator('#' + GRILLA + ' tbody tr');
}

async function cerrarAlerta(page) {
  // BSAlert es modal: hay que cerrarlo antes de disparar la siguiente accion,
  // si no el overlay se come el click siguiente.
  const boton = alerta(page).locator('button').first();
  if (await boton.isVisible()) {
    await boton.click();
    await alerta(page).waitFor({ state: 'hidden', timeout: 5000 });
  }
}

// ddlcod_empresa (10080897) es un SELECT comun (COD_TIPO_CONTROL 15): sus <option>
// vienen renderizados en el HTML y se elige con selectOption. El change dispara
// DDLCOD_EMPRESA_CHANGE -> CargarCuentasBanco(), que es quien setea los filtros
// del combo AJAX de cuentas.
async function empresasDisponibles(page) {
  return page.$$eval('#ddlcod_empresa option', (opts) =>
    opts.map((o) => o.value).filter((v) => v && v !== 'null')
  );
}

async function elegirEmpresa(page, codEmpresa) {
  await page.locator('#ddlcod_empresa').selectOption(codEmpresa);
  await page.waitForLoadState('networkidle');
}

// ddlcodcuentabanco (10080812) es un SELECT AJAX (jkselect.js): el <select> queda
// oculto y aparece un <input id="{id}_JKSEARCH"> que busca por AJAX. Su keyup solo
// dispara la busqueda con mas de 2 caracteres tipeados, asi que para enumerar las
// opciones sin depender de un texto de negocio hardcodeado se invoca search() del
// propio widget con el input vacio.
async function opcionesCuentaBanco(page) {
  await page.locator('#ddlcodcuentabanco_JKSEARCH').fill('');
  await page.evaluate(() => window.JKSelectInstances['ddlcodcuentabanco'].search());
  await page.waitForLoadState('networkidle');
  return page.locator('#ddlcodcuentabanco_JKMENU li a').allTextContents();
}

async function elegirPrimeraCuentaBanco(page) {
  await page.locator('#ddlcodcuentabanco_JKSEARCH').fill('');
  await page.evaluate(() => window.JKSelectInstances['ddlcodcuentabanco'].search());
  const opcion = page.locator('#ddlcodcuentabanco_JKMENU li a').first();
  await opcion.waitFor({ state: 'visible', timeout: 10000 });
  const texto = (await opcion.textContent()).trim();
  await opcion.click();
  return texto;
}

async function completarFechas(page, desde, hasta) {
  await page.locator('#txtfechadesde').fill(desde);
  await page.locator('#txtfechahasta').fill(hasta);
}

async function filasCrudas(page) {
  return page.evaluate(
    (grilla) => FuncionesGrillas.data(grilla).filas.filter((f) => f),
    GRILLA
  );
}

// Deja el formulario con una consulta ejecutada y filas en la grilla. Devuelve las
// filas crudas (el `_data_` de cada fila del DataTable) para poder elegir el caso
// de prueba a partir de los datos reales de la instancia en vez de hardcodearlo.
async function consultarConDatos(page) {
  const empresas = await empresasDisponibles(page);
  test.skip(empresas.length === 0, 'La instancia no tiene empresas para elegir.');

  for (const codEmpresa of empresas) {
    await elegirEmpresa(page, codEmpresa);
    const cuentas = await opcionesCuentaBanco(page);
    if (cuentas.length === 0) continue;

    await elegirPrimeraCuentaBanco(page);
    await completarFechas(page, FECHA_DESDE_AMPLIA, FECHA_HASTA_AMPLIA);
    await page.locator(BTN_ACTUALIZAR).click();
    await page.waitForLoadState('networkidle');

    const filas = await filasCrudas(page);
    if (filas.length > 0) return filas;
  }

  test.skip(true, 'Ninguna empresa/cuenta de la instancia devolvio movimientos en el rango consultado.');
  return [];
}

// Selecciona la fila N clickeando su celda de seleccion, que es lo que dispara el
// usuario real: cFuncionesGrillas inicializa DataTables Select con
// { className: 'select-checkbox', selector: 'td:first-child' }.
async function seleccionarFila(page, indice) {
  const fila = filasGrilla(page).nth(indice);
  await fila.locator('td').first().click();
  await expect(fila).toHaveClass(/selected/);
}

async function abrirLibroBanco(page) {
  await abrirFormulario({ page, instancia: 'HONDURAS', formulario: FORMULARIO });
}

test.describe('LibroBanco - combo de cuentas, impresiones y formato de importes', () => {

  test('el combo de cuentas se resuelve por la empresa elegida y se renueva al cambiarla', async ({ page }) => {
    await abrirLibroBanco(page);

    const empresas = await empresasDisponibles(page);
    test.skip(empresas.length === 0, 'La instancia no tiene empresas para elegir.');

    await elegirEmpresa(page, empresas[0]);

    // CargarCuentasBanco() deja el filtro del combo AJAX apuntando a la empresa elegida.
    await expect
      .poll(() => page.evaluate(() => window.JKSelectInstances['ddlcodcuentabanco'].filtros.COD_EMPRESA))
      .toBe(empresas[0]);

    const cuentasPrimeraEmpresa = await opcionesCuentaBanco(page);
    expect(cuentasPrimeraEmpresa.length).toBeGreaterThan(0);

    test.skip(empresas.length < 2, 'La instancia tiene una sola empresa: no se puede probar el cambio.');

    await elegirEmpresa(page, empresas[1]);
    await expect
      .poll(() => page.evaluate(() => window.JKSelectInstances['ddlcodcuentabanco'].filtros.COD_EMPRESA))
      .toBe(empresas[1]);

    // El contenido se vuelve a resolver contra la nueva empresa: las cuentas de la
    // anterior dejan de estar disponibles (COD_EMPRESA es un campo de la propia
    // cuenta de fondo, una cuenta no pertenece a dos empresas).
    const cuentasSegundaEmpresa = await opcionesCuentaBanco(page);
    for (const cuenta of cuentasSegundaEmpresa) {
      expect(cuentasPrimeraEmpresa).not.toContain(cuenta);
    }
  });

  test('consultar sin cuenta elegida avisa y no consulta; el rango de fechas invertido tambien', async ({ page }) => {
    await abrirLibroBanco(page);

    await completarFechas(page, FECHA_DESDE_AMPLIA, FECHA_HASTA_AMPLIA);
    await page.locator(BTN_ACTUALIZAR).click();

    await expect(alerta(page)).toBeVisible();
    await expect(mensajeAlerta(page)).toContainText('Debe seleccionar una cuenta de banco.');
    await expect(filasGrilla(page).locator('td').filter({ hasText: /\S/ })).toHaveCount(0);
    await cerrarAlerta(page);

    const empresas = await empresasDisponibles(page);
    test.skip(empresas.length === 0, 'La instancia no tiene empresas para elegir.');
    await elegirEmpresa(page, empresas[0]);
    const cuentas = await opcionesCuentaBanco(page);
    test.skip(cuentas.length === 0, 'La primera empresa no tiene cuentas bancarias del usuario.');
    await elegirPrimeraCuentaBanco(page);

    await completarFechas(page, '31/12/2030', '01/01/2000');
    await page.locator(BTN_ACTUALIZAR).click();

    await expect(alerta(page)).toBeVisible();
    await expect(mensajeAlerta(page)).toContainText('La fecha desde no puede superar a la fecha hasta.');
  });

  test('las tres acciones sobre un registro avisan igual cuando no hay fila seleccionada', async ({ page }) => {
    await abrirLibroBanco(page);

    for (const boton of [BTN_VER_MOV_FONDO, BTN_VER_CHEQUE, BTN_ASIENTO_CONTABLE]) {
      await page.locator(boton).click();

      await expect(alerta(page)).toBeVisible();
      await expect(mensajeAlerta(page)).toContainText('Debe seleccionar un registro en la grilla.');
      await cerrarAlerta(page);
    }

    await expect(page.locator('#modal_Asiento_Contable')).not.toBeVisible();
  });

  test('Ver Mov. Fondo resuelve el COD_MOVIMIENTO_FONDO de la fila seleccionada y consulta PROC_GET_FORMATO_COMPROBANTE', async ({ page }) => {
    await abrirLibroBanco(page);

    const filas = await consultarConDatos(page);
    const indice = filas.findIndex((f) => f.COD_MOVIMIENTO_FONDO);
    test.skip(indice < 0, 'Ninguna fila consultada tiene COD_MOVIMIENTO_FONDO.');

    await seleccionarFila(page, indice);

    // WebserviceJKMT.Ejecutar postea a webservice/wsmetodo con el nombre del metodo
    // y los parametros en el body (application/x-www-form-urlencoded).
    const pedido = page.waitForRequest(
      (req) =>
        req.method() === 'POST' &&
        req.url().includes('webservice/wsmetodo') &&
        (req.postData() || '').includes('PROC_GET_FORMATO_COMPROBANTE'),
      { timeout: 15000 }
    );

    await page.locator(BTN_VER_MOV_FONDO).click();

    const body = (await pedido).postData() || '';
    expect(body).toContain('COD_MOVIMIENTO_FONDO=' + filas[indice].COD_MOVIMIENTO_FONDO);

    // La regresion que cubre este caso: antes la fila se resolvia como undefined y
    // la accion moria con el aviso de "seleccionar un registro" aunque hubiera una.
    if (await alerta(page).isVisible()) {
      await expect(mensajeAlerta(page)).not.toContainText('Debe seleccionar un registro en la grilla.');
    }
  });

  test('una fila sin cheque y una sin asiento contable avisan cada una con su mensaje especifico', async ({ page }) => {
    await abrirLibroBanco(page);

    const filas = await consultarConDatos(page);

    const sinCheque = filas.findIndex((f) => !f.COD_CHEQUE);
    if (sinCheque >= 0) {
      await seleccionarFila(page, sinCheque);
      await page.locator(BTN_VER_CHEQUE).click();

      await expect(alerta(page)).toBeVisible();
      await expect(mensajeAlerta(page)).toContainText(/La fila seleccionada no cuenta con un C.d\. Cheque\./);
      await cerrarAlerta(page);
    }

    const sinAsiento = filas.findIndex((f) => !f.COD_ASIENTO_CONTABLE);
    if (sinAsiento >= 0) {
      await seleccionarFila(page, sinAsiento);
      await page.locator(BTN_ASIENTO_CONTABLE).click();

      await expect(alerta(page)).toBeVisible();
      await expect(mensajeAlerta(page)).toContainText('La fila seleccionada no cuenta con un asiento contable.');
      await expect(page.locator('#modal_Asiento_Contable')).not.toBeVisible();
    }

    test.skip(
      sinCheque < 0 && sinAsiento < 0,
      'Todas las filas consultadas tienen cheque y asiento contable: no hay caso negativo para probar.'
    );
  });

  test('los importes de la grilla y el saldo inicial se muestran con decimales, no truncados', async ({ page }) => {
    await abrirLibroBanco(page);

    const filas = await consultarConDatos(page);

    // El formato lo aplica la plataforma por la clase jk_Numero del <th>, no el JS
    // del formulario: alcanza con que la celda conserve la parte decimal del valor.
    let algunaVerificada = false;

    for (const campo of ['DEBE', 'HABER', 'SALDO']) {
      const indice = filas.findIndex((f) => {
        const valor = Number(f[campo]);
        return Number.isFinite(valor) && valor % 1 !== 0;
      });
      if (indice < 0) continue;

      const textoFila = await filasGrilla(page).nth(indice).innerText();
      expect(textoFila, 'la fila ' + indice + ' deberia mostrar los decimales de ' + campo)
        .toMatch(/[.,]\d{1,2}(\D|$)/);
      algunaVerificada = true;
    }

    test.skip(!algunaVerificada, 'Ningun movimiento consultado tiene importes con decimales.');

    const saldoCrudo = Number(filas[0].SALDOINICIAL);
    if (Number.isFinite(saldoCrudo) && saldoCrudo % 1 !== 0) {
      await expect(page.locator('#txtsaldoinicial')).toHaveValue(/[.,]\d{1,2}$/);
    }

    // jk_Moneda se aplica sobre el control suelto, no sobre celdas de grilla.
    await expect(page.locator('#txtsaldoinicial')).toHaveClass(/jk_Moneda/);
    await expect(page.locator('#txtsaldoinicial')).toBeDisabled();
  });

  test('el checkbox huerfano "Movimiento" ya no existe y "Comprobante" sigue estando', async ({ page }) => {
    await abrirLibroBanco(page);

    await expect(page.locator('#chkmovimiento')).toHaveCount(0);
    await expect(page.locator('#chkcomprobante')).toBeVisible();
  });
});

// ---------------------------------------------------------------------------
// change: ap-libro-banco-performance-consulta
// ---------------------------------------------------------------------------

// Presupuesto de punta a punta para una consulta acotada. El objetivo del change
// es que PROC_GET_LIBROBANCOS responda por debajo de 1 s; esto ademas atraviesa
// el webservice, la red y el navegador, asi que se le deja margen. Lo que importa
// es que sea holgadamente menor que los ~26 s que tardaba antes del change, y que
// el timeout falle en vez de tolerarlos.
const PRESUPUESTO_CONSULTA_MS = 5000;

function esPedidoLibroBancos(req) {
  return (
    req.method() === 'POST' &&
    req.url().includes('webservice/wsmetodo') &&
    (req.postData() || '').includes('PROC_GET_LIBROBANCOS')
  );
}

// Los importes llegan al campo ya formateados por la clase jk_Moneda de la
// plataforma, con separador de miles. Se normaliza para poder compararlos contra
// el valor crudo del webservice: si hay dos separadores distintos, el ultimo es el
// decimal; si hay uno solo, es decimal cuando deja 1 o 2 digitos detras.
function numeroDesdeCampo(texto) {
  const limpio = String(texto).replace(/[^\d.,-]/g, '');
  if (!limpio) return NaN;

  const ultimoPunto = limpio.lastIndexOf('.');
  const ultimaComa = limpio.lastIndexOf(',');
  const corte = Math.max(ultimoPunto, ultimaComa);

  let separadorDecimal = '';
  if (ultimoPunto >= 0 && ultimaComa >= 0) {
    separadorDecimal = corte === ultimoPunto ? '.' : ',';
  } else if (corte >= 0 && limpio.length - corte - 1 <= 2) {
    separadorDecimal = limpio[corte];
  }

  if (!separadorDecimal) return Number(limpio.replace(/[.,]/g, ''));

  const entera = limpio.slice(0, corte).replace(/[.,]/g, '');
  const decimal = limpio.slice(corte + 1);
  return Number(entera + '.' + decimal);
}

// Consulta acotada a un rango real de la instancia: primero se consulta ancho para
// descubrir que fechas tienen movimientos, y despues se vuelve a consultar solo
// sobre esas. Asi el caso no depende de fechas hardcodeadas que en otra instancia
// no devolverian nada, que es justamente lo que este test necesita medir.
async function consultarRangoAcotado(page) {
  const filas = await consultarConDatos(page);

  const fechas = [...new Set(filas.map((f) => f.FECHA).filter(Boolean))].sort((a, b) => {
    const aIso = a.split('/').reverse().join('');
    const bIso = b.split('/').reverse().join('');
    return aIso < bIso ? -1 : aIso > bIso ? 1 : 0;
  });
  test.skip(fechas.length === 0, 'Las filas consultadas no traen FECHA.');

  const hasta = fechas[fechas.length - 1];
  const desde = fechas[Math.max(0, fechas.length - 30)];

  await completarFechas(page, desde, hasta);

  const respuesta = page.waitForResponse((res) => esPedidoLibroBancos(res.request()), {
    timeout: PRESUPUESTO_CONSULTA_MS,
  });

  const arranque = Date.now();
  await page.locator(BTN_ACTUALIZAR).click();
  const res = await respuesta;
  const demoraMs = Date.now() - arranque;

  return { res, demoraMs, desde, hasta };
}

test.describe('LibroBanco - rendimiento de la consulta y saldo inicial', () => {

  test('una consulta acotada llena la grilla dentro del presupuesto de tiempo', async ({ page }) => {
    await abrirLibroBanco(page);

    const { res, demoraMs, desde, hasta } = await consultarRangoAcotado(page);

    expect(res.ok(), 'el webservice PROC_GET_LIBROBANCOS respondio con error').toBeTruthy();

    // La regresion que cubre este caso: antes del change la consulta tardaba ~26 s
    // sin importar el rango, porque PROC_LIBRO_BANCOS se ejecutaba entero dos veces
    // y el filtro de fechas se aplicaba recien afuera.
    expect(
      demoraMs,
      `la consulta de ${desde} a ${hasta} tardo ${demoraMs} ms`
    ).toBeLessThan(PRESUPUESTO_CONSULTA_MS);

    await page.waitForLoadState('networkidle');
    const filas = await filasCrudas(page);
    expect(filas.length, 'la grilla quedo vacia despues de consultar el rango acotado').toBeGreaterThan(0);
  });

  test('txtsaldoinicial queda con el SALDOINICIAL del webservice y no en 0', async ({ page }) => {
    await abrirLibroBanco(page);

    const { res } = await consultarRangoAcotado(page);
    await page.waitForLoadState('networkidle');

    const cuerpo = await res.json();
    const dataset = Array.isArray(cuerpo) ? cuerpo : cuerpo.data || cuerpo.Data || cuerpo.datos;
    test.skip(!Array.isArray(dataset) || dataset.length === 0, 'El webservice no devolvio filas.');

    const saldoInicial = Number(dataset[0].SALDOINICIAL);
    test.skip(
      !Number.isFinite(saldoInicial),
      'El webservice devolvio SALDOINICIAL nulo: no hay movimientos anteriores al rango.'
    );

    const enPantalla = numeroDesdeCampo(await page.locator('#txtsaldoinicial').inputValue());

    // ActualizarDatos() arranca poniendo el campo en '0' y recien despues lo pisa con
    // dsLibroBanco[0].SALDOINICIAL. Si quedo en 0 teniendo el webservice otro valor,
    // es que no llego a pisarlo.
    expect(Math.abs(enPantalla - saldoInicial), 'txtsaldoinicial no coincide con SALDOINICIAL').toBeLessThan(0.01);
    if (saldoInicial !== 0) {
      expect(enPantalla, 'txtsaldoinicial quedo en 0 con un saldo inicial distinto de 0').not.toBe(0);
    }
  });
});
