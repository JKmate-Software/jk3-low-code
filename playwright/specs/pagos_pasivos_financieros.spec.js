const fs = require('fs');
const path = require('path');
const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: amo-pagos-pasivos-tercero-centro-costo (Tarea JKmate #6181)
// Reglas de tercero / centro de costo en el DEBE (btnAgregar -> PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE)
// y en el HABER (BTN_PAGAR -> PROC_UPD_SEMI_PAGOS_PASI_JK3), y comportamiento de los controles
// nuevos del haber en el bloque de pago (CONTROL_FORM_111749714).
//
// Datos de DESARROLLO (usuario jakemate, COD_USUARIO/COD_USUARIO_CAJA 370, empresa 23), relevados
// con query_database el 2026-09-28:
const TIPO_COMPROBANTE = { cod: 1073742161, desc: 'ORDEN DE PAGO CC' };
const TALONARIO = { cod: 463, desc: 'ORDEN DE PAGO CC' }; // letra P, punto de venta 1
const CUENTAS = {
  // ES_FONDOS = 1, ASIGNA_CENTRO_COSTO = 1, sin terceros, con caja abierta del usuario 370
  fondosConCentroCosto: { cod: 1093, desc: 'CUENTA 1093' },
  // ASIGNA_CENTRO_COSTO = 0, sin terceros
  sinCentroCosto: { cod: 1073742136, desc: 'CUENTA 1073742136' },
  // ASIGNA_CENTRO_COSTO = 1, solo ASIGNA_CUENTA_PROVEEDOR = 1
  soloProveedor: { cod: 1073742835, desc: 'CUENTA 1073742835' },
  // ASIGNA_CENTRO_COSTO = 1, cliente/proveedor/empleado habilitados
  todosLosTerceros: { cod: 1073742796, desc: 'CUENTA 1073742796' },
  // Con cuenta contable, ASIGNA_CENTRO_COSTO = 0 y los tres ASIGNA_CUENTA_* = 0: ninguna regla aplica.
  // Reemplaza a 1073742119 (sin cuenta contable), que con la regla 0 de la Tarea #6256 pasa a rechazarse.
  sinExigencias: { cod: 1073742490, desc: 'OTROS INTERESES PAGADOS' },
  // Tarea JKmate #6256 (relevadas con query_database el 2026-10-08):
  // COD_CUENTA_CONTABLE nula -> regla 0
  sinCuentaContable: { cod: 1073742911, desc: 'PRUEBA' },
  // ES_FONDOS = 0, ASIGNA_CENTRO_COSTO = 1, los tres ASIGNA_CUENTA_* nulos (se toman como 0)
  flagsNulos: { cod: 1095, desc: 'PROVEEDORES' },
  // ES_FONDOS = 1 sin caja abierta del usuario 370, ASIGNA_CENTRO_COSTO = 0, ASIGNA_CUENTA_* = 0
  fondosSinCaja: { cod: 1073742930, desc: 'CUENTA FONDO PRUEBA JKM' },
};
const SUCURSAL = { cod: 14, desc: 'SUCURSAL 14' };
const CENTRO_COSTO = { cod: 3, desc: 'SERVICIOS' }; // COD_SUCURSAL 14, asignado a 1093 y 1073742835
const PROVEEDOR = { cod: 1073741825, desc: 'JUAN CARLOS ROIKO SOLIS' };
const CLIENTE = { cod: 14, desc: 'CUCURUCHO' };

const FORMULARIO = '111741393-pagos_pasivos_financieros';

async function abrir(page) {
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
  await expect(page.locator('#BTN_PAGAR')).toBeAttached();
  // FILTRO (clave de los semis) lo asigna BTN_CARGA_CLICK -> PROC_LLENAR_SEMI_PAGOS_PAS_JK3, que es el
  // primer paso del operador. Se acota a hoy para no cargar todos los pasivos.
  await page.evaluate(() => {
    const hoy = moment().format('DD/MM/YYYY');
    $('#FECHA_DESDE').val(hoy);
    $('#FECHA_HASTA').val(hoy);
  });
  await page.locator('#BTN_CARGA').click();
  await page.waitForFunction(() => !!$('#FILTRO').val() && !!JKSelectInstances['selCuenta'], null, { timeout: 20000 });
  await page.waitForLoadState('networkidle');
}

// Selecciona un item de un combo AJAX con la misma API que usa el widget (dispara su ONSELECTITEM).
async function seleccionar(page, idControl, item) {
  await page.evaluate(({ idControl, cod, desc }) => {
    JKSelectInstances[idControl].selectItem(cod, desc);
  }, { idControl, cod: item.cod, desc: item.desc });
  await page.waitForLoadState('networkidle');
}

// BSAlert (site.js) abre #bsmsg-alert; devuelve su texto y lo cierra.
async function leerAlerta(page) {
  const modal = page.locator('#bsmsg-alert.show');
  await modal.waitFor({ state: 'visible', timeout: 15000 });
  const texto = (await modal.locator('.modal-body').innerText()).trim();
  await modal.getByRole('button').first().click();
  await modal.waitFor({ state: 'hidden' });
  return texto;
}

async function hayAlerta(page) {
  return page.locator('#bsmsg-alert.show')
    .waitFor({ state: 'visible', timeout: 3000 })
    .then(() => true)
    .catch(() => false);
}

// ---------- DEBE ----------

async function cargarDebe(page, { cuenta, centroCosto, cliente, proveedor, importe = '1' }) {
  await seleccionar(page, 'selCuentasFondos', cuenta);
  if (centroCosto) {
    await seleccionar(page, 'selSucursal', SUCURSAL);
    await seleccionar(page, 'selCentroCosto', centroCosto);
  }
  await page.evaluate(({ cliente, proveedor }) => {
    if (cliente) { $('#COD_CLIENTE_HIDDEN').val(cliente.cod); $('#CLIENTE_ENT').val(cliente.desc); }
    if (proveedor) { $('#COD_PROVEEDOR_HIDDEN').val(proveedor.cod); $('#COD_PROVEEDOR_ENT').val(proveedor.desc); }
  }, { cliente, proveedor });
  // PANEL_CUENTAS_DEBE arranca colapsado (FORM_ONLOAD): se opera por DOM, igual que el click real.
  await page.evaluate((importe) => {
    $('#IMPORTE').val(importe);
    $('#btnAgregar').trigger('click');
  }, importe);
}

const casosRechazo = [
  {
    nombre: 'requiere centro de costo',
    datos: { cuenta: CUENTAS.fondosConCentroCosto },
    mensaje: 'La cuenta requiere centro de costo',
  },
  {
    nombre: 'no permite centro de costo',
    datos: { cuenta: CUENTAS.sinCentroCosto, centroCosto: CENTRO_COSTO },
    mensaje: 'La cuenta no permite asignar centro de costo',
  },
  {
    nombre: 'solo un tercero',
    datos: { cuenta: CUENTAS.todosLosTerceros, centroCosto: CENTRO_COSTO, cliente: CLIENTE, proveedor: PROVEEDOR },
    mensaje: 'Solo puede asignar un tercero',
  },
  {
    nombre: 'tercero no habilitado',
    datos: { cuenta: CUENTAS.soloProveedor, centroCosto: CENTRO_COSTO, cliente: CLIENTE },
    mensaje: 'La cuenta no permite asignar cliente',
  },
  {
    nombre: 'requiere tercero',
    datos: { cuenta: CUENTAS.soloProveedor, centroCosto: CENTRO_COSTO },
    mensaje: 'La cuenta requiere tercero',
  },
];

test.describe('DEBE - btnAgregar', () => {
  for (const caso of casosRechazo) {
    test(`rechaza: ${caso.nombre}`, async ({ page }) => {
      await abrir(page);
      await seleccionar(page, 'selTipoComprobante', TIPO_COMPROBANTE);
      await cargarDebe(page, caso.datos);
      expect(await leerAlerta(page)).toBe(caso.mensaje);
      await expect(page.locator('#GRILLA_CUENTAS_DEBE tbody tr', { hasText: String(caso.datos.cuenta.cod) }))
        .toHaveCount(0);
    });
  }

  test('permite: cuenta sin exigencias y sin datos (sin regresion)', async ({ page }) => {
    await abrir(page);
    await seleccionar(page, 'selTipoComprobante', TIPO_COMPROBANTE);
    await cargarDebe(page, { cuenta: CUENTAS.sinExigencias });
    expect(await hayAlerta(page)).toBe(false);
    await expect(page.locator('#stCantDebe')).toHaveValue('1');
  });
});

// ---------- HABER ----------

async function prepararHaber(page, { cuenta, sucursal, centroCosto, cliente, proveedor }) {
  await seleccionar(page, 'selCuenta', cuenta);
  if (sucursal) await seleccionar(page, 'selSucursalHaber', sucursal);
  if (centroCosto) await seleccionar(page, 'selCentroCostoHaber', centroCosto);
  await page.evaluate(({ cliente, proveedor }) => {
    if (cliente) { $('#COD_CLIENTE_HABER_HIDDEN').val(cliente.cod); $('#CLIENTE_HABER_ENT').val(cliente.desc); }
    if (proveedor) {
      $('#COD_PROVEEDOR_HABER_HIDDEN').val(proveedor.cod);
      $('#COD_PROVEEDOR_HABER_ENT').val(proveedor.desc);
    }
  }, { cliente, proveedor });
}

async function prepararEncabezado(page) {
  await seleccionar(page, 'selTipoComprobante', TIPO_COMPROBANTE);
  await page.evaluate(() => $('#dteFecha').val(moment().format('DD/MM/YYYY')));
}

test.describe('HABER - BTN_PAGAR', () => {
  for (const caso of casosRechazo) {
    test(`rechaza: ${caso.nombre}`, async ({ page }) => {
      await abrir(page);
      await prepararEncabezado(page);
      await prepararHaber(page, {
        ...caso.datos,
        sucursal: caso.datos.centroCosto ? SUCURSAL : undefined,
      });

      // Captura la respuesta del SP para confirmar que no se genero movimiento.
      await page.evaluate(() => {
        window.__respuestasPago = [];
        const original = WebserviceJKMT.Ejecutar;
        WebserviceJKMT.Ejecutar = function (nombre, params, ok, err, async) {
          if (nombre !== 'PROC_UPD_SEMI_PAGOS_PASI_JK3') return original.apply(this, arguments);
          return original.call(this, nombre, params, function (r) {
            window.__respuestasPago.push(r);
            ok(r);
          }, err, async);
        };
      });

      await page.locator('#BTN_PAGAR').click();
      expect(await leerAlerta(page)).toBe(caso.mensaje);
      const respuestas = await page.evaluate(() => window.__respuestasPago);
      expect(String(respuestas[0][0].RESULTADO)).toBe('0');
      expect(respuestas[0][0].COD_MOVIMIENTO_FONDO ?? null).toBeNull();
    });
  }

  // Genera un MOVIMIENTOS_FONDOS real en DESARROLLO. El COD_MOVIMIENTO_FONDO queda en
  // test-results/pagos_pasivos_financieros-movimiento.json para verificar con query_database
  // el renglon HABER de DET_MOVIMIENTOS_FONDOS y su IMPUTACIONES_DET_FONDOS (task 6.2).
  test('paga con proveedor y centro de costo en el haber', async ({ page }) => {
    // BTN_PAGAR_CLICK informa errores de red con alert() nativo: se registran para que el fallo sea legible.
    const dialogos = [];
    page.on('dialog', async (d) => { dialogos.push(d.message()); await d.dismiss(); });
    await abrir(page);
    await prepararEncabezado(page);
    // Con talonario: el camino sin talonario de PROC_UPD_SEMI_PAGOS_PASI_JK3 viola CK_MOVIMIENTOS_FONDOS
    // (asigna NRO_COMPROBANTE en vez de NRO_COMPROBANTE_FONDO), bug previo ajeno a este change.
    await seleccionar(page, 'selTalonario', TALONARIO);
    await cargarDebe(page, { cuenta: CUENTAS.sinExigencias, importe: '1' });
    expect(await hayAlerta(page)).toBe(false);

    await prepararHaber(page, {
      cuenta: CUENTAS.soloProveedor,
      sucursal: SUCURSAL,
      centroCosto: CENTRO_COSTO,
      proveedor: PROVEEDOR,
    });

    await page.evaluate(() => {
      window.__respuestasPago = [];
      window.__paramsPago = null;
      const original = WebserviceJKMT.Ejecutar;
      WebserviceJKMT.Ejecutar = function (nombre, params, ok, err, async) {
        if (nombre !== 'PROC_UPD_SEMI_PAGOS_PASI_JK3') return original.apply(this, arguments);
        window.__paramsPago = params;
        return original.call(this, nombre, params, function (r) {
          window.__respuestasPago.push(r);
          ok(r);
        }, err, async);
      };
      // El reporte del comprobante no forma parte de este caso.
      ReporteJKMT.stimulsoft = function () { window.__reporteAbierto = true; };
    });

    await page.locator('#BTN_PAGAR').click();
    await expect.poll(() => page.evaluate(() => window.__respuestasPago.length), {
      timeout: 20000,
      message: `sin respuesta de PROC_UPD_SEMI_PAGOS_PASI_JK3; dialogos: ${JSON.stringify(dialogos)}`,
    }).toBe(1);

    const params = await page.evaluate(() => window.__paramsPago);
    expect(String(params.COD_CENTRO_COSTO_HABER)).toBe(String(CENTRO_COSTO.cod));
    expect(String(params.COD_SUCURSAL_HABER)).toBe(String(SUCURSAL.cod));
    expect(String(params.COD_PROVEEDOR_HABER)).toBe(String(PROVEEDOR.cod));
    expect(params.COD_CLIENTE_HABER).toBeUndefined();
    expect(params.COD_EMPLEADO_HABER).toBeUndefined();

    const [respuesta] = await page.evaluate(() => window.__respuestasPago[0]);
    expect(String(respuesta.RESULTADO)).toBe('1');
    expect(respuesta.COD_MOVIMIENTO_FONDO).toBeTruthy();

    // Tras un pago exitoso se limpia el haber.
    await expect(page.locator('#COD_PROVEEDOR_HABER_HIDDEN')).toHaveValue('');

    const salida = path.join(__dirname, '..', 'test-results', 'pagos_pasivos_financieros-movimiento.json');
    fs.mkdirSync(path.dirname(salida), { recursive: true });
    fs.writeFileSync(salida, JSON.stringify({ COD_MOVIMIENTO_FONDO: respuesta.COD_MOVIMIENTO_FONDO }));
  });
});

// ---------- UI del haber ----------

function grupoDe(page, id) {
  return page.locator(`#${id}`).locator('xpath=ancestor::div[contains(@class,"form-group")][1]');
}

test.describe('UI del haber', () => {
  test('muestra u oculta terceros segun la cuenta y limpia al cambiarla', async ({ page }) => {
    await abrir(page);
    await seleccionar(page, 'selTipoComprobante', TIPO_COMPROBANTE);

    await seleccionar(page, 'selCuenta', CUENTAS.soloProveedor);
    await expect(grupoDe(page, 'COD_PROVEEDOR_HABER_ENT')).toBeVisible();
    await expect(grupoDe(page, 'CLIENTE_HABER_ENT')).toBeHidden();
    await expect(grupoDe(page, 'COD_EMPLEADO_HABER_ENT')).toBeHidden();

    await page.evaluate((p) => {
      $('#COD_PROVEEDOR_HABER_HIDDEN').val(p.cod);
      $('#COD_PROVEEDOR_HABER_ENT').val(p.desc);
    }, PROVEEDOR);

    await seleccionar(page, 'selCuenta', CUENTAS.todosLosTerceros);
    await expect(page.locator('#COD_PROVEEDOR_HABER_HIDDEN')).toHaveValue('');
    await expect(page.locator('#COD_PROVEEDOR_HABER_ENT')).toHaveValue('');
    await expect(grupoDe(page, 'CLIENTE_HABER_ENT')).toBeVisible();
    await expect(grupoDe(page, 'COD_PROVEEDOR_HABER_ENT')).toBeVisible();
    await expect(grupoDe(page, 'COD_EMPLEADO_HABER_ENT')).toBeVisible();
  });

  test('limpiar selCuenta limpia el haber y vuelve a mostrar los terceros', async ({ page }) => {
    await abrir(page);
    await seleccionar(page, 'selTipoComprobante', TIPO_COMPROBANTE);
    await seleccionar(page, 'selCuenta', CUENTAS.soloProveedor);
    await page.evaluate((p) => $('#COD_PROVEEDOR_HABER_HIDDEN').val(p.cod), PROVEEDOR);

    await page.evaluate(() => JKSelectInstances['selCuenta'].clean());
    await page.waitForLoadState('networkidle');

    await expect(page.locator('#COD_PROVEEDOR_HABER_HIDDEN')).toHaveValue('');
    await expect(grupoDe(page, 'CLIENTE_HABER_ENT')).toBeVisible();
    await expect(grupoDe(page, 'COD_EMPLEADO_HABER_ENT')).toBeVisible();
  });

  test('la sucursal del haber filtra el centro de costo del haber', async ({ page }) => {
    await abrir(page);
    await seleccionar(page, 'selTipoComprobante', TIPO_COMPROBANTE);
    await seleccionar(page, 'selCuenta', CUENTAS.soloProveedor);
    await seleccionar(page, 'selSucursalHaber', SUCURSAL);

    const filtros = await page.evaluate(() => JKSelectInstances['selCentroCostoHaber'].filtros);
    expect(String(filtros.COD_CUENTA_FONDO)).toBe(String(CUENTAS.soloProveedor.cod));
    expect(String(filtros.COD_SUCURSAL)).toBe(String(SUCURSAL.cod));
  });

  test('limpiar selTipoComprobante limpia tambien el haber', async ({ page }) => {
    await abrir(page);
    await seleccionar(page, 'selTipoComprobante', TIPO_COMPROBANTE);
    await prepararHaber(page, {
      cuenta: CUENTAS.soloProveedor,
      sucursal: SUCURSAL,
      centroCosto: CENTRO_COSTO,
      proveedor: PROVEEDOR,
    });

    await page.evaluate(() => JKSelectInstances['selTipoComprobante'].clean());
    await page.waitForLoadState('networkidle');

    await expect(page.locator('#COD_PROVEEDOR_HABER_HIDDEN')).toHaveValue('');
    expect(await page.evaluate(() => $('#selSucursalHaber').val() || '')).toBe('');
    expect(await page.evaluate(() => $('#selCentroCostoHaber').val() || '')).toBe('');
  });
});

// ---------- Tarea JKmate #6256: configuracion de la cuenta y regla 0 ----------
// Change: amo-pagos-pasivos-validacion-cuenta-contable. La UI del debe y del haber consulta
// PROC_GET_CUENTA_FONDO_X_CODIGO (sin depender de caja ni usuario) y los SPs rechazan cuentas sin cuenta contable.

const MSJ_SIN_CUENTA_CONTABLE = 'La cuenta no tiene cuenta contable asociada';

// Invoca un webservice desde la pagina y devuelve la primera fila de su respuesta.
async function ejecutarWebservice(page, nombre, params) {
  return page.evaluate(({ nombre, params }) => new Promise((resolve, reject) => {
    WebserviceJKMT.Ejecutar(nombre, params, (r) => resolve(r[0]), (e) => reject(new Error(String(e))), true);
  }), { nombre, params });
}

// PANEL_CUENTAS_DEBE arranca colapsado (FORM_ONLOAD): todo su contenido es "no visible" para Playwright.
// Se verifica el display del .form-group, que es lo que cambian show()/hide()/toggle() del evento.
async function ocultoEnDebe(page, id) {
  return page.evaluate((id) => $('#' + id).closest('.form-group').css('display') === 'none', id);
}

test.describe('Configuracion de la cuenta - UI (#6256)', () => {
  test('debe: cuenta sin cuenta contable muestra el error y limpia selCuentasFondos', async ({ page }) => {
    await abrir(page);
    await seleccionar(page, 'selCuentasFondos', CUENTAS.sinCuentaContable);
    expect(await leerAlerta(page)).toBe(MSJ_SIN_CUENTA_CONTABLE);
    expect(await page.evaluate(() => $('#selCuentasFondos').val() || '')).toBe('');
  });

  test('haber: cuenta sin cuenta contable muestra el error y limpia selCuenta', async ({ page }) => {
    await abrir(page);
    await seleccionar(page, 'selTipoComprobante', TIPO_COMPROBANTE);
    await seleccionar(page, 'selCuenta', CUENTAS.sinCuentaContable);
    expect(await leerAlerta(page)).toBe(MSJ_SIN_CUENTA_CONTABLE);
    expect(await page.evaluate(() => $('#selCuenta').val() || '')).toBe('');
  });

  test('debe: sin centro de costo oculta y limpia sucursal y centro de costo', async ({ page }) => {
    await abrir(page);
    await seleccionar(page, 'selCuentasFondos', CUENTAS.soloProveedor);
    expect(await ocultoEnDebe(page, 'selCentroCosto')).toBe(false);
    await seleccionar(page, 'selSucursal', SUCURSAL);

    await seleccionar(page, 'selCuentasFondos', CUENTAS.sinExigencias);
    expect(await hayAlerta(page)).toBe(false);
    expect(await ocultoEnDebe(page, 'selSucursal')).toBe(true);
    expect(await ocultoEnDebe(page, 'selCentroCosto')).toBe(true);
    expect(await page.evaluate(() => $('#selSucursal').val() || '')).toBe('');
    expect(await ocultoEnDebe(page, 'CLIENTE_ENT')).toBe(true);
    expect(await ocultoEnDebe(page, 'COD_PROVEEDOR_ENT')).toBe(true);
    expect(await ocultoEnDebe(page, 'COD_EMPLEADO_ENT')).toBe(true);
  });

  test('debe: flags ASIGNA_CUENTA_* nulos ocultan los terceros', async ({ page }) => {
    await abrir(page);
    await seleccionar(page, 'selCuentasFondos', CUENTAS.flagsNulos);
    expect(await hayAlerta(page)).toBe(false);
    expect(await ocultoEnDebe(page, 'CLIENTE_ENT')).toBe(true);
    expect(await ocultoEnDebe(page, 'COD_PROVEEDOR_ENT')).toBe(true);
    expect(await ocultoEnDebe(page, 'COD_EMPLEADO_ENT')).toBe(true);
    expect(await ocultoEnDebe(page, 'selSucursal')).toBe(false);
    expect(await ocultoEnDebe(page, 'selCentroCosto')).toBe(false);
  });

  test('haber: cuenta de fondos sin caja abierta aplica igual la configuracion', async ({ page }) => {
    await abrir(page);
    await seleccionar(page, 'selTipoComprobante', TIPO_COMPROBANTE);
    await seleccionar(page, 'selCuenta', CUENTAS.fondosSinCaja);
    expect(await hayAlerta(page)).toBe(false);
    await expect(grupoDe(page, 'selSucursalHaber')).toBeHidden();
    await expect(grupoDe(page, 'selCentroCostoHaber')).toBeHidden();
    await expect(grupoDe(page, 'CLIENTE_HABER_ENT')).toBeHidden();
    await expect(grupoDe(page, 'COD_PROVEEDOR_HABER_ENT')).toBeHidden();
    await expect(grupoDe(page, 'COD_EMPLEADO_HABER_ENT')).toBeHidden();

    // Limpiar la cuenta vuelve al estado inicial: todo visible.
    await page.evaluate(() => JKSelectInstances['selCuenta'].clean());
    await page.waitForLoadState('networkidle');
    await expect(grupoDe(page, 'selSucursalHaber')).toBeVisible();
    await expect(grupoDe(page, 'selCentroCostoHaber')).toBeVisible();
    await expect(grupoDe(page, 'CLIENTE_HABER_ENT')).toBeVisible();
  });
});

test.describe('Regla 0 en los SPs (#6256)', () => {
  test('PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE rechaza una cuenta sin cuenta contable', async ({ page }) => {
    await abrir(page);
    const filtro = await page.evaluate(() => $('#FILTRO').val());
    const r = await ejecutarWebservice(page, 'PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE', {
      FILTRO: filtro, COD_CUENTA: CUENTAS.sinCuentaContable.cod, IMPORTE: 1,
    });
    expect(String(r.RESULTADO)).toBe('0');
    expect(r.MENSAJE_ERROR).toBe(MSJ_SIN_CUENTA_CONTABLE);
  });

  test('PROC_UPD_SEMI_PAGOS_PASI_JK3 rechaza un haber sin cuenta contable sin generar movimiento', async ({ page }) => {
    await abrir(page);
    const { filtro, usuario, usuarioCaja, hoy } = await page.evaluate(() => ({
      filtro: $('#FILTRO').val(), usuario: _usuario.COD_USUARIO, usuarioCaja: _usuario.COD_USUARIO_CAJA,
      hoy: moment().format('YYYY-MM-DD'),
    }));
    const r = await ejecutarWebservice(page, 'PROC_UPD_SEMI_PAGOS_PASI_JK3', {
      FILTRO: filtro,
      COD_TIPO_COMPROBANTE: TIPO_COMPROBANTE.cod,
      COD_USUARIO: usuario,
      COD_USUARIO_CAJA: usuarioCaja,
      COD_CUENTA_HABER: CUENTAS.sinCuentaContable.cod,
      FECHA_EMISION: hoy,
    });
    expect(String(r.RESULTADO)).toBe('0');
    expect(r.MENSAJE_ERROR).toBe(MSJ_SIN_CUENTA_CONTABLE);
    expect(r.COD_MOVIMIENTO_FONDO ?? null).toBeNull();
  });
});

// Revalidacion de los renglones del debe al pagar (task 6.1). Usa semis de SEMI_PAGOS_CUENTAS_PASIVOS_DEBE que
// quedaron en DESARROLLO cargados antes de las reglas (relevados con query_database el 2026-10-08). El pago se
// rechaza, asi que el test no los modifica. Si alguien los borra, hay que buscar otros FILTRO inconsistentes.
const SEMIS_DEBE_INCONSISTENTES = [
  {
    nombre: 'renglon sin centro de costo requerido (despues de un renglon valido)',
    // ITEM 2 DEUDORES POR VENTA con centro de costo (valido); ITEM 3 CHEQUES DE TERCEROS sin centro de costo
    filtro: 2786785,
    mensaje: 'CHEQUES DE TERCEROS: La cuenta requiere centro de costo',
  },
  {
    nombre: 'renglon con cuenta sin cuenta contable',
    // ITEM 1 RETENCIONES IVA (1073742119), sin COD_CUENTA_CONTABLE
    filtro: 2795254,
    mensaje: 'RETENCIONES IVA: La cuenta no tiene cuenta contable asociada',
  },
];
// Haber valido: no es de fondos (no pide caja), con cuenta contable, sin centro de costo ni terceros.
const HABER_SIN_EXIGENCIAS = { cod: 1073742641, desc: '642 - RETENCIONES A PAGAR IRP' };

test.describe('Revalidacion del debe al pagar (#6256)', () => {
  for (const caso of SEMIS_DEBE_INCONSISTENTES) {
    test(`PROC_UPD_SEMI_PAGOS_PASI_JK3 rechaza: ${caso.nombre}`, async ({ page }) => {
      await abrir(page);
      const { usuario, usuarioCaja, hoy } = await page.evaluate(() => ({
        usuario: _usuario.COD_USUARIO, usuarioCaja: _usuario.COD_USUARIO_CAJA,
        hoy: moment().format('YYYY-MM-DD'),
      }));
      const r = await ejecutarWebservice(page, 'PROC_UPD_SEMI_PAGOS_PASI_JK3', {
        FILTRO: caso.filtro,
        COD_TIPO_COMPROBANTE: TIPO_COMPROBANTE.cod,
        COD_TALONARIO: TALONARIO.cod,
        COD_USUARIO: usuario,
        COD_USUARIO_CAJA: usuarioCaja,
        COD_CUENTA_HABER: HABER_SIN_EXIGENCIAS.cod,
        FECHA_EMISION: hoy,
      });
      expect(String(r.RESULTADO)).toBe('0');
      expect(r.MENSAJE_ERROR).toBe(caso.mensaje);
      expect(r.COD_MOVIMIENTO_FONDO ?? null).toBeNull();
    });
  }
});
