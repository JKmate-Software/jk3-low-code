const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '100841368-ingreso_contratos';

// Tarea 6119 — carga de productos al pre-contrato (capability ingreso_contratos/carga-productos-contrato).
// Todos los webservices de la cadena de "Agregar producto" / "Agregar artículo" se mockean con
// page.route: los tests validan el comportamiento del JS (validación de cantidad y bloqueo por
// doble click) sin insertar filas reales en PRE_CONTRATOS_ARTICULOS.

const COD_CONTRATO_FICTICIO = '999999999';
const DEMORA_INSERT_MS = 1500;

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

function respuestaWsConFilas(filas) {
  return { resultado: { Table: filas }, codError: 0, error: '', tipo: 'dataset' };
}

function filaArticulo(codContratoDet) {
  return {
    COD_CONTRATO_DET: codContratoDet, COD_ARTICULO: 'ART-TEST', ES_ARTICULO_INDEPENDIENTE: 0,
    CANTIDAD_CONTRATOS: 1, PRODUCTO: 'Producto test', CANTIDAD: 1, PRECIO_DETALLE: 100,
    DESCRIPCION: 'Producto test', DESCUENTO: 0, TOTAL: 100,
  };
}

const FILA_TOTALES = {
  VENCIMIENTO_MANTENIMIENTO: null, FECHA_PRIMER_CUOTA: null, PRECIO_DETALLE: 100, CANT_CUOTAS: 1,
  IMPORTE_MANTENIMIENTO: 0, DESCUENTO: 0, IMPORTE_CUOTA: 100, ANTICIPO: 0, ARANCEL_SEPULTACION: 0,
  ADICIONAL: 0, NETO: 100, SALDO_FINANCIAR: 100,
};

// Mockea la cadena insert -> grilla -> totales y cuenta cuántas veces se invocó el insert.
async function mockearCadenaProductos(page, { mensajeErrorInsert = null } = {}) {
  const llamadas = { PROC_INS_CONTRATOS_ARTICULOS_IV: 0, PROC_INS_ARTICULOS_ADICIONAL_IV: 0 };
  let filasGrilla = [];

  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    const responder = (filas) => route.fulfill({
      status: 200, contentType: 'application/json', body: JSON.stringify(respuestaWsConFilas(filas)),
    });

    if (bodyIncluyeMetodo(postData, 'PROC_INS_CONTRATOS_ARTICULOS_IV')) {
      llamadas.PROC_INS_CONTRATOS_ARTICULOS_IV += 1;
      await new Promise(r => setTimeout(r, DEMORA_INSERT_MS));
      if (!mensajeErrorInsert) filasGrilla = [...filasGrilla, filaArticulo(filasGrilla.length + 1)];
      await responder([{ RESULTADO: mensajeErrorInsert ? 0 : 1, MENSAJE_ERROR: mensajeErrorInsert }]);
      return;
    }
    if (bodyIncluyeMetodo(postData, 'PROC_INS_ARTICULOS_ADICIONAL_IV')) {
      llamadas.PROC_INS_ARTICULOS_ADICIONAL_IV += 1;
      await responder([{ RESULTADO: 1, MENSAJE_ERROR: null }]);
      return;
    }
    if (bodyIncluyeMetodo(postData, 'PROC_GET_CONTRATOS_ARTICULOS_IV')) {
      await responder(filasGrilla);
      return;
    }
    if (bodyIncluyeMetodo(postData, 'PROC_GET_TOTALES_IV')) {
      await responder([FILA_TOTALES]);
      return;
    }
    await route.continue();
  });

  return llamadas;
}

// Simula un pre-contrato ya cargado (lo que hacen BTN_NUEVO_CONTRATO / BTN_BUSCAR_CONTRATO):
// COD_CONTRATO con valor y los botones .deshab habilitados.
async function simularPrecontratoCargado(page) {
  await page.evaluate((cod) => {
    $('#COD_CONTRATO').val(cod);
    $('.deshab').prop('disabled', false);
  }, COD_CONTRATO_FICTICIO);
}

async function mostrarBoton(page, id) {
  // La sección Artículos puede estar en un paso/tab no visible al abrir; se fuerza su visibilidad
  // para poder hacer clicks reales de mouse (un click real sobre un botón disabled no dispara nada).
  await page.evaluate((idBoton) => {
    $('#' + idBoton).parents().show();
  }, id);
  await page.locator('#' + id).scrollIntoViewIfNeeded();
}

async function setearCantidad(page, valor) {
  await page.evaluate((v) => { $('#CANTIDAD_CONTRATOS').val(v); }, valor);
}

const alertaMensaje = (page) => page.locator('#bsmsg-alert .bsmsg-mensaje');

test.beforeEach(async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
});

test.describe('Agregar producto (BTN_ASIGNAR)', () => {
  for (const valor of ['', '0', '-2', '1.5']) {
    test(`cantidad "${valor}" muestra aviso y no invoca PROC_INS_CONTRATOS_ARTICULOS_IV`, async ({ page }) => {
      const llamadas = await mockearCadenaProductos(page);
      await simularPrecontratoCargado(page);
      await setearCantidad(page, valor);
      await mostrarBoton(page, 'BTN_ASIGNAR');

      await page.locator('#BTN_ASIGNAR').click();

      await expect(alertaMensaje(page)).toContainText('cantidad numérica entera mayor a 0');
      expect(llamadas.PROC_INS_CONTRATOS_ARTICULOS_IV).toBe(0);
      await expect(page.locator('#BTN_ASIGNAR')).toBeEnabled();
    });
  }

  test('clicks repetidos rápidos insertan una sola vez y el botón se rehabilita al terminar', async ({ page }) => {
    const llamadas = await mockearCadenaProductos(page);
    await simularPrecontratoCargado(page);
    await setearCantidad(page, '1');
    await mostrarBoton(page, 'BTN_ASIGNAR');

    const boton = page.locator('#BTN_ASIGNAR');
    await boton.click();
    await expect(boton).toBeDisabled();
    // Clicks reales de mouse mientras la cadena está en curso (force: no espera a que esté enabled)
    await boton.click({ force: true, noWaitAfter: true });
    await boton.click({ force: true, noWaitAfter: true });

    await expect(boton).toBeEnabled({ timeout: DEMORA_INSERT_MS + 10000 });
    expect(llamadas.PROC_INS_CONTRATOS_ARTICULOS_IV).toBe(1);
  });

  test('si el SP devuelve MENSAJE_ERROR se muestra y el botón vuelve a quedar habilitado', async ({ page }) => {
    await mockearCadenaProductos(page, { mensajeErrorInsert: 'Falta ingresar un plan de venta' });
    await simularPrecontratoCargado(page);
    await setearCantidad(page, '1');
    await mostrarBoton(page, 'BTN_ASIGNAR');

    await page.locator('#BTN_ASIGNAR').click();

    await expect(alertaMensaje(page)).toContainText('Falta ingresar un plan de venta', { timeout: DEMORA_INSERT_MS + 10000 });
    await expect(page.locator('#BTN_ASIGNAR')).toBeEnabled();
  });
});

test.describe('Agregar artículo (ARTICULOS_ADICIONALES)', () => {
  test('sin lista de precios seleccionada muestra aviso y no invoca PROC_INS_ARTICULOS_ADICIONAL_IV', async ({ page }) => {
    const llamadas = await mockearCadenaProductos(page);
    await simularPrecontratoCargado(page);
    await setearCantidad(page, '1');
    await page.evaluate(() => { $('#ARTICULOS_ADICIONALES').prop('disabled', false); });
    await mostrarBoton(page, 'ARTICULOS_ADICIONALES');

    await page.locator('#ARTICULOS_ADICIONALES').click();

    await expect(alertaMensaje(page)).toContainText('Debe seleccionar una lista de precios');
    expect(llamadas.PROC_INS_ARTICULOS_ADICIONAL_IV).toBe(0);
  });

  test('con cantidad inválida muestra aviso y no invoca PROC_INS_ARTICULOS_ADICIONAL_IV', async ({ page }) => {
    const llamadas = await mockearCadenaProductos(page);
    await simularPrecontratoCargado(page);
    await setearCantidad(page, '0');
    await page.evaluate(() => { $('#ARTICULOS_ADICIONALES').prop('disabled', false); });
    await mostrarBoton(page, 'ARTICULOS_ADICIONALES');

    await page.locator('#ARTICULOS_ADICIONALES').click();

    await expect(alertaMensaje(page)).toContainText('cantidad numérica entera mayor a 0');
    expect(llamadas.PROC_INS_ARTICULOS_ADICIONAL_IV).toBe(0);
  });
});

test.describe('Guardar contrato validado (BTN_GUARDAR_CONTRATO_VAL) — medio de cobro obligatorio', () => {
  // PROC_GUARDAR_CONTRATO_IV mockeado: devuelve RESULTADO 0 con un mensaje propio para que
  // guardarContrato() no dispare location.reload y no se grabe nada en BD.
  const MENSAJE_MOCK_GUARDADO = 'MOCK: guardado interceptado';

  async function mockearGuardado(page) {
    const llamadas = [];
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData() || '';
      if (bodyIncluyeMetodo(postData, 'PROC_GUARDAR_CONTRATO_IV')) {
        llamadas.push(decodeURIComponent(postData));
        await route.fulfill({
          status: 200, contentType: 'application/json',
          body: JSON.stringify(respuestaWsConFilas([{ RESULTADO: 0, MENSAJE_ERROR: MENSAJE_MOCK_GUARDADO }])),
        });
        return;
      }
      await route.continue();
    });
    return llamadas;
  }

  async function prepararGuardado(page, { codMedioCobro = '' } = {}) {
    await simularPrecontratoCargado(page);
    await page.evaluate((cod) => {
      $('#COD_MEDIO_COBRO').val(cod);
      $('#FRAME_MODCOBRO_MODALIDAD').val('');
      $('#OBSERVACIONES').val('Observación de prueba 6119');
      $('#FECHA_CONTRATO').val(moment().format('DD/MM/YYYY'));
    }, codMedioCobro);
  }

  const valorGuardadoValidado = (postData) => {
    const m = postData.match(/GUARDAR_CONTRATO_VALIDADO"?\s*[=:]\s*"?(\d)/);
    return m ? m[1] : null;
  };

  test('sin medio de cobro ni modalidad: avisa, no guarda y conserva los datos del ABM', async ({ page }) => {
    const llamadas = await mockearGuardado(page);
    await prepararGuardado(page);
    await mostrarBoton(page, 'BTN_GUARDAR_CONTRATO_VAL');
    const urlAntes = page.url();

    await page.locator('#BTN_GUARDAR_CONTRATO_VAL').click();

    await expect(alertaMensaje(page)).toContainText('Debe registrar el medio de cobro');
    expect(llamadas).toHaveLength(0);
    expect(page.url()).toBe(urlAntes);
    await expect(page.locator('#COD_CONTRATO')).toHaveValue(COD_CONTRATO_FICTICIO);
    await expect(page.locator('#OBSERVACIONES')).toHaveValue('Observación de prueba 6119');
  });

  test('con COD_MEDIO_COBRO ya registrado: invoca PROC_GUARDAR_CONTRATO_IV con GUARDAR_CONTRATO_VALIDADO=1', async ({ page }) => {
    const llamadas = await mockearGuardado(page);
    await prepararGuardado(page, { codMedioCobro: '123' });
    await mostrarBoton(page, 'BTN_GUARDAR_CONTRATO_VAL');

    await page.locator('#BTN_GUARDAR_CONTRATO_VAL').click();

    await expect(alertaMensaje(page)).toContainText(MENSAJE_MOCK_GUARDADO);
    expect(llamadas).toHaveLength(1);
    expect(valorGuardadoValidado(llamadas[0]), llamadas[0]).toBe('1');
  });

  test('guardar pre ingresado sin medio de cobro sigue guardando (GUARDAR_CONTRATO_VALIDADO=0)', async ({ page }) => {
    const llamadas = await mockearGuardado(page);
    await prepararGuardado(page);
    await mostrarBoton(page, 'BTN_GUARDAR_CONTRATO_PRE');

    await page.locator('#BTN_GUARDAR_CONTRATO_PRE').click();

    await expect(alertaMensaje(page)).toContainText(MENSAJE_MOCK_GUARDADO);
    expect(llamadas).toHaveLength(1);
    expect(valorGuardadoValidado(llamadas[0]), llamadas[0]).toBe('0');
  });
});


test.describe('Limpieza de ocultos entre contratos (capability ingreso_contratos/limpieza-estado-contrato)', () => {
  // Valores "viejos" distintivos: si alguno aparece en el postData de un webservice, el oculto no se limpió.
  const OCULTOS_VIEJOS = {
    COD_PARCELA: '9870001', COD_SERVICIO_SEPELIO: '9870002', COD_PROPUESTA: '9870003',
    COD_CONTRATO_RELAC: '9870004', COD_MEDIO_COBRO: '9870005', COD_MONEDA: '9870006',
    COD_TALONARIO_SOL: '9870007', LATITUD_MAPA: '-98.70008', LONGITUD_MAPA: '-98.70009',
  };
  const MENSAJE_MOCK_GUARDADO = 'MOCK: guardado interceptado';

  // Mockea nuevo contrato, insert de productos y guardado; registra el postData de cada llamada por método.
  async function mockearWebservices(page) {
    const llamadas = {};
    const metodos = {
      PROC_PRECONTRATO_NUEVO_IV: [{ COD_CONTRATO: COD_CONTRATO_FICTICIO, MENSAJE_ERROR: null }],
      PROC_INS_CONTRATOS_ARTICULOS_IV: [{ RESULTADO: 0, MENSAJE_ERROR: MENSAJE_MOCK_GUARDADO }],
      PROC_GUARDAR_CONTRATO_IV: [{ RESULTADO: 0, MENSAJE_ERROR: MENSAJE_MOCK_GUARDADO }],
    };
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData() || '';
      const metodo = Object.keys(metodos).find(m => bodyIncluyeMetodo(postData, m));
      if (!metodo) return route.continue();
      (llamadas[metodo] = llamadas[metodo] || []).push(decodeURIComponent(postData));
      await route.fulfill({
        status: 200, contentType: 'application/json', body: JSON.stringify(respuestaWsConFilas(metodos[metodo])),
      });
    });
    return llamadas;
  }

  async function cargarOcultosViejos(page) {
    await page.evaluate((valores) => {
      Object.entries(valores).forEach(([id, v]) => $('#' + id).val(v));
      $('#NUM_SEPULTURA').val('SEP-VIEJA');
    }, OCULTOS_VIEJOS);
  }

  const expectSinValoresViejos = (postData, ids) => {
    ids.forEach(id => expect(postData, `${id} no se limpió`).not.toContain(OCULTOS_VIEJOS[id]));
  };

  async function clickNuevoContrato(page) {
    await page.evaluate(() => { $('#BTN_NUEVO_CONTRATO').prop('disabled', false); });
    await mostrarBoton(page, 'BTN_NUEVO_CONTRATO');
    await page.locator('#BTN_NUEVO_CONTRATO').click();
    await expect(page.locator('#COD_CONTRATO')).toHaveValue(COD_CONTRATO_FICTICIO);
  }

  const clickBotonBuscador = (page, idInput, clase) => page.evaluate(
    ([id, c]) => { $('#' + id).closest('.inputsearch').find('.' + c).trigger('click'); }, [idInput, clase]);

  test('BTN_NUEVO_CONTRATO vacía ocultos: PROC_GUARDAR_CONTRATO_IV no recibe datos del contrato anterior', async ({ page }) => {
    const llamadas = await mockearWebservices(page);
    await cargarOcultosViejos(page);

    await clickNuevoContrato(page);
    await page.evaluate(() => { $('#FECHA_CONTRATO').val(moment().format('DD/MM/YYYY')); });
    await mostrarBoton(page, 'BTN_GUARDAR_CONTRATO_PRE');
    await page.locator('#BTN_GUARDAR_CONTRATO_PRE').click();

    await expect(alertaMensaje(page)).toContainText(MENSAJE_MOCK_GUARDADO);
    expect(llamadas.PROC_GUARDAR_CONTRATO_IV).toHaveLength(1);
    expectSinValoresViejos(llamadas.PROC_GUARDAR_CONTRATO_IV[0],
      ['COD_PROPUESTA', 'COD_CONTRATO_RELAC', 'COD_MEDIO_COBRO', 'COD_MONEDA', 'COD_TALONARIO_SOL',
        'LATITUD_MAPA', 'LONGITUD_MAPA']);
    await expect(page.locator('#NUM_SEPULTURA')).toHaveValue('');
  });

  test('BTN_NUEVO_CONTRATO + guardar validado exige medio de cobro aunque el contrato anterior lo tuviera', async ({ page }) => {
    const llamadas = await mockearWebservices(page);
    await cargarOcultosViejos(page);

    await clickNuevoContrato(page);
    await page.evaluate(() => { $('#FRAME_MODCOBRO_MODALIDAD').val(''); });
    await mostrarBoton(page, 'BTN_GUARDAR_CONTRATO_VAL');
    await page.locator('#BTN_GUARDAR_CONTRATO_VAL').click();

    await expect(alertaMensaje(page)).toContainText('Debe registrar el medio de cobro');
    expect(llamadas.PROC_GUARDAR_CONTRATO_IV).toBeUndefined();
  });

  test('BTN_NUEVO_CONTRATO vacía COD_PARCELA: PROC_INS_CONTRATOS_ARTICULOS_IV no recibe la parcela anterior', async ({ page }) => {
    const llamadas = await mockearWebservices(page);
    await cargarOcultosViejos(page);

    await clickNuevoContrato(page);
    await setearCantidad(page, '1');
    await mostrarBoton(page, 'BTN_ASIGNAR');
    await page.locator('#BTN_ASIGNAR').click();

    await expect(alertaMensaje(page)).toContainText(MENSAJE_MOCK_GUARDADO);
    expect(llamadas.PROC_INS_CONTRATOS_ARTICULOS_IV).toHaveLength(1);
    expectSinValoresViejos(llamadas.PROC_INS_CONTRATOS_ARTICULOS_IV[0], ['COD_PARCELA']);
  });

  test('limpiar NUMERO_ORDEN vacía COD_PARCELA y COD_SERVICIO_SEPELIO', async ({ page }) => {
    await cargarOcultosViejos(page);

    await clickBotonBuscador(page, 'NUMERO_ORDEN', 'btnlimpiar');

    for (const id of ['COD_PARCELA', 'COD_SERVICIO_SEPELIO', 'NUM_SEPULTURA']) {
      await expect(page.locator('#' + id)).toHaveValue('');
    }
  });

  test('buscar NUMERO_ORDEN vacía la sepultura antes de abrir el browser', async ({ page }) => {
    await cargarOcultosViejos(page);

    await clickBotonBuscador(page, 'NUMERO_ORDEN', 'btnbuscar');

    for (const id of ['COD_PARCELA', 'COD_SERVICIO_SEPELIO', 'NUM_SEPULTURA']) {
      await expect(page.locator('#' + id)).toHaveValue('');
    }
  });

  test('limpiar BUSCAR_CONTRATO_ADIC vacía COD_CONTRATO_RELAC', async ({ page }) => {
    await cargarOcultosViejos(page);

    await clickBotonBuscador(page, 'BUSCAR_CONTRATO_ADIC', 'btnlimpiar');

    await expect(page.locator('#COD_CONTRATO_RELAC')).toHaveValue('');
  });
});

test.describe('Cambio de producto (PRODUCTO_7) descarta la sepultura (capability ingreso_contratos/limpieza-estado-contrato)', () => {
  async function asignarSepulturaSimulada(page) {
    await page.evaluate(() => {
      $('#COD_PARCELA').val('9870001');
      $('#NUM_SEPULTURA').val('H-1-1');
      $('#CAPACIDAD_SEPULTURA').val('2');
    });
  }

  const seleccionar = (page, id, cod, desc) => page.evaluate(
    ([i, c, d]) => { JKSelectInstances[i].selectItem(c, d); }, [id, cod, desc]);

  const sepultura = (page) => page.evaluate(() => ({
    parcela: $('#COD_PARCELA').val(), numero: $('#NUM_SEPULTURA').val(), capacidad: $('#CAPACIDAD_SEPULTURA').val(),
  }));

  const VACIA = { parcela: '', numero: '', capacidad: '' };
  const ASIGNADA = { parcela: '9870001', numero: 'H-1-1', capacidad: '2' };

  test('cambiar a otro producto vacía la sepultura', async ({ page }) => {
    await seleccionar(page, 'PRODUCTO_7', 72, 'Producto A');
    await asignarSepulturaSimulada(page);

    await seleccionar(page, 'PRODUCTO_7', 73, 'Producto B');

    await expect.poll(() => sepultura(page)).toEqual(VACIA);
  });

  test('reseleccionar el mismo producto conserva la sepultura', async ({ page }) => {
    await seleccionar(page, 'PRODUCTO_7', 72, 'Producto A');
    await asignarSepulturaSimulada(page);

    await seleccionar(page, 'PRODUCTO_7', 72, 'Producto A');

    await page.waitForTimeout(1000);
    expect(await sepultura(page)).toEqual(ASIGNADA);
  });

  test('producto vacío (limpieza directa o en cascada) vacía la sepultura', async ({ page }) => {
    await seleccionar(page, 'PRODUCTO_7', 72, 'Producto A');
    await asignarSepulturaSimulada(page);

    await page.evaluate(() => { JKSelectInstances['PRODUCTO_7'].clean(); });

    await expect.poll(() => sepultura(page)).toEqual(VACIA);
    await expect(page.locator('#DIV_ASIGNAR_SEPULTURA')).toBeHidden();
  });

  test('orden de carga de BTN_BUSCAR_CONTRATO: la parcela cargada después de la cascada se conserva', async ({ page }) => {
    // Mismo orden que BTN_BUSCAR_CONTRATO: selectItem de la cascada hasta PRODUCTO_7 y recién después
    // $("#COD_PARCELA").val(...). Si la limpieza en cascada fuera asíncrona, borraría la parcela.
    await page.evaluate(() => {
      JKSelectInstances['PARQUE_3'].selectItem(1, 'Parque test');
      JKSelectInstances['SECTOR_6'].selectItem(26, 'SECTOR H');
      JKSelectInstances['PRODUCTO_7'].selectItem(72, 'Producto A');
    });
    await asignarSepulturaSimulada(page);

    await page.waitForTimeout(3000);
    expect(await sepultura(page)).toEqual(ASIGNADA);
  });
});

test.describe('Anticipo mínimo (capability ingreso_contratos/anticipo-minimo-contrato)', () => {
  // Change dm-ingreso-contratos-anticipo-minimo. PROC_CALC_FINANCIAMIENTO_IV (y la precarga de
  // PROC_GET_CONDICIONES_VENTAS_IV) se mockean con page.route: cada llamada consume la siguiente
  // respuesta de la lista (la última se repite) y se registran sus parámetros.
  const COD_CONDICION = '1073741825';
  const MSJ_MINIMO = 'El anticipo no puede ser menor a 5000.00';
  const VALORES_PREVIOS = { SALDO_A_FINANCIAR: '777', VALOR_DE_CUOTA: '55', PRECIO_DE_LISTA: '888' };

  const filaCalculo = (extra = {}) => ({
    RESULTADO: 1, MENSAJE_ERROR: null, MONTO_MIN_ANTICIPO: 5000, PRECIO_LISTA: 100000, PRECIO_PAQUETE: 0,
    IMPORTE_CUOTA: 7500, CANT_CUOTAS: 12, SALDO_FINANCIAR: 90000, MONEDA: 'Pesos', COD_MONEDA: 1,
    PRECIO_TOTAL_FINANCIADO: 95000, FECHA_PRIMER_CUOTA: null, ...extra,
  });
  const rechazo = (extra = {}) => filaCalculo({
    RESULTADO: 0, MENSAJE_ERROR: MSJ_MINIMO, IMPORTE_CUOTA: 0, SALDO_FINANCIAR: 0, PRECIO_LISTA: 0, ...extra,
  });

  async function mockearCalculo(page, respuestas, { condiciones = null } = {}) {
    const llamadas = [];
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData() || '';
      const responder = (filas) => route.fulfill({
        status: 200, contentType: 'application/json', body: JSON.stringify(respuestaWsConFilas(filas)),
      });
      if (bodyIncluyeMetodo(postData, 'PROC_CALC_FINANCIAMIENTO_IV')) {
        llamadas.push(new URLSearchParams(postData));
        await responder([respuestas[Math.min(llamadas.length, respuestas.length) - 1]]);
        return;
      }
      if (condiciones && bodyIncluyeMetodo(postData, 'PROC_GET_CONDICIONES_VENTAS_IV')) {
        await responder([condiciones]);
        return;
      }
      await route.continue();
    });
    return llamadas;
  }

  // Forma de pago elegida (sin disparar su evento), controles habilitados y valores previos conocidos
  // en los controles del financiamiento.
  async function prepararFinanciamiento(page) {
    await page.evaluate(([cod, previos]) => {
      $('#FORMA_DE_PAGO').append(new Option('Condición test', cod)).val(cod);
      $('#FECHA_CONTRATO').val(moment().format('DD/MM/YYYY'));
      $('#CANTIDAD_CONTRATOS').val('1');
      $('.deshab').prop('disabled', false);
      $('#NRO_DE_PAGOS').prop('disabled', false);
      Object.entries(previos).forEach(([id, v]) => $('#' + id).val(v));
      $('#ENGANCHE_PESOS').parents().show();
    }, [COD_CONDICION, VALORES_PREVIOS]);
  }

  async function tipearYSalir(page, id, texto) {
    const campo = page.locator('#' + id);
    await campo.scrollIntoViewIfNeeded();
    await campo.click();
    await page.evaluate((i) => { $('#' + i).val(''); }, id);
    await page.keyboard.type(texto);
    await campo.blur();
  }

  const valor = (page, id) => page.evaluate((i) => $('#' + i).val(), id);

  async function expectValoresPrevios(page) {
    for (const [id, v] of Object.entries(VALORES_PREVIOS)) {
      expect(await valor(page, id), `${id} no debía modificarse`).toBe(v);
    }
  }

  test('anticipo menor al mínimo: avisa, vuelve al mínimo y recalcula una vez con ese valor', async ({ page }) => {
    const llamadas = await mockearCalculo(page, [rechazo(), filaCalculo({ SALDO_FINANCIAR: 95000 })]);
    await prepararFinanciamiento(page);

    await tipearYSalir(page, 'ENGANCHE_PESOS', '1000');

    await expect(alertaMensaje(page)).toContainText(MSJ_MINIMO);
    await expect.poll(() => llamadas.length).toBe(2);
    expect(llamadas[0].get('ANTICIPO')).toBe('1000');
    expect(llamadas[1].get('ANTICIPO')).toBe('5000');
    await expect.poll(() => valor(page, 'SALDO_A_FINANCIAR')).toBe('95000');
    expect(await valor(page, 'ENGANCHE_PESOS')).toBe('5000');
  });

  test('si el recálculo con el mínimo también se rechaza no hay loop y no se pisan los controles', async ({ page }) => {
    const llamadas = await mockearCalculo(page, [rechazo()]);
    await prepararFinanciamiento(page);

    await tipearYSalir(page, 'ENGANCHE_PESOS', '1000');

    await expect.poll(() => llamadas.length).toBe(2);
    await page.waitForTimeout(1500);
    expect(llamadas).toHaveLength(2);
    await expectValoresPrevios(page);
  });

  test('rechazo sin MONTO_MIN_ANTICIPO: avisa, no recalcula y conserva el anticipo cargado', async ({ page }) => {
    const llamadas = await mockearCalculo(page, [rechazo({
      MONTO_MIN_ANTICIPO: null, MENSAJE_ERROR: 'Falta ingresar el paquete',
    })]);
    await prepararFinanciamiento(page);

    await tipearYSalir(page, 'ENGANCHE_PESOS', '1000');

    await expect(alertaMensaje(page)).toContainText('Falta ingresar el paquete');
    await page.waitForTimeout(1500);
    expect(llamadas).toHaveLength(1);
    expect(await valor(page, 'ENGANCHE_PESOS')).toBe('1000');
    await expectValoresPrevios(page);
  });

  test('acepta un anticipo con decimales (jk_Moneda: coma decimal)', async ({ page }) => {
    const llamadas = await mockearCalculo(page, [filaCalculo()]);
    await prepararFinanciamiento(page);

    await tipearYSalir(page, 'ENGANCHE_PESOS', '1500,50');

    await expect.poll(() => llamadas.length).toBe(1);
    expect(llamadas[0].get('ANTICIPO')).toBe('1500.50');
    await expect.poll(() => valor(page, 'SALDO_A_FINANCIAR')).toBe('90000');
  });

  test('NRO_DE_PAGOS rechazado: avisa y no modifica los controles del financiamiento', async ({ page }) => {
    const mensaje = 'La cantidad de cuotas no está permitida por la condición de venta';
    const llamadas = await mockearCalculo(page, [rechazo({ MENSAJE_ERROR: mensaje })]);
    await prepararFinanciamiento(page);

    await tipearYSalir(page, 'NRO_DE_PAGOS', '99');

    await expect(alertaMensaje(page)).toContainText(mensaje);
    await page.waitForTimeout(1500);
    expect(llamadas).toHaveLength(1);
    await expectValoresPrevios(page);
  });

  test('FORMA_DE_PAGO: precarga el mínimo y, si el cálculo lo rechaza, vuelve al mínimo devuelto y recalcula', async ({ page }) => {
    const mensaje = 'El anticipo es menor al configurado en la condición de venta';
    const llamadas = await mockearCalculo(page,
      [rechazo({ MENSAJE_ERROR: mensaje, MONTO_MIN_ANTICIPO: 6000 }), filaCalculo({ SALDO_FINANCIAR: 94000 })],
      { condiciones: { CANT_CUOTAS_POR_PARAMETRO: 0, CANT_CUOTA_MAX: 12, MONTO_MIN_ANTICIPO: 5000 } });
    await prepararFinanciamiento(page);
    await page.evaluate(() => {
      // El evento solo valida que haya tipo de contrato; se setea el valor sin disparar su cascada.
      $('#TIPO_DE_CONTRATO_5').val('2');
    });

    await page.evaluate((cod) => { JKSelectInstances['FORMA_DE_PAGO'].selectItem(cod, 'Condición test'); }, COD_CONDICION);

    await expect(alertaMensaje(page)).toContainText(mensaje);
    await expect.poll(() => llamadas.length).toBe(2);
    expect(llamadas[0].get('ANTICIPO')).toBe('5000');
    expect(llamadas[0].get('COD_CONDICION_VENTA')).toBe(COD_CONDICION);
    expect(llamadas[1].get('ANTICIPO')).toBe('6000');
    expect(llamadas[1].get('CANT_CUOTAS_ING')).toBe('12');
    await expect.poll(() => valor(page, 'SALDO_A_FINANCIAR')).toBe('94000');
    expect(await valor(page, 'ENGANCHE_PESOS')).toBe('6000');
  });
});
