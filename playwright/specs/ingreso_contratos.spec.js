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
