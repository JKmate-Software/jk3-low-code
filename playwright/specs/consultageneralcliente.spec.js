const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '1002011519-consultageneralcliente';

// Datos reales de la instancia PLENITEST (tabla CLIENTES / CONTRATOS_CLIENTES), elegidos porque:
// - COD_CLIENTE_CON_FALLECIMIENTO es titular de un contrato (buscado por Codigo de Cliente) y
//   tiene CLIENTES.FECHA_FALLECIMIENTO = 2026-07-06 cargada (change consultageneralcliente-titular-
//   fallecido, ver ALTER PROCEDURE PROC_CONTRATOS_CLIENTES_PAR en
//   db-scripts/consultageneralcliente/aplicados/).
// - COD_CLIENTE_SIN_FALLECIMIENTO es titular de un contrato sin FECHA_FALLECIMIENTO cargada.
const COD_CLIENTE_CON_FALLECIMIENTO = '6627231';
const NRO_REGISTRO_CON_FALLECIMIENTO = '14927';
const FECHA_FALLECIMIENTO_ESPERADA = '06/07/2026';

const COD_CLIENTE_SIN_FALLECIMIENTO = '4792238';
const NRO_REGISTRO_SIN_FALLECIMIENTO = '15007';

const BUSCADOR_CLIENTES_CONTAINER = '[data-COD_PROCESO_SISTEMA_CONTROL="100842237"]';

async function abrirFormPlenitest(page) {
  await abrirFormulario({ page, instancia: 'PLENITEST', formulario: FORMULARIO });
}

// Busca un cliente por Codigo de Cliente (tab "Buscar por Cliente") y selecciona el unico
// resultado del modal "Buscador de registros" -- mismo patron que ver_comprobantes_proveedores.spec.js.
async function buscarClientePorCodigo(page, codCliente) {
  await page.locator('label[for="RadioButtonCodigo2"]').click();
  await page.locator('#BUSCADOR_CLIENTES').fill(codCliente);
  await page.locator(BUSCADOR_CLIENTES_CONTAINER).locator('.btnbuscar').click();

  const modal = page.locator('#modal-brw-frm');
  await expect(modal).toBeVisible();

  const fila = modal.locator('#tabla-brw-abm tbody tr').first();
  await fila.locator('input[type=checkbox]').check();
  await modal.getByRole('button', { name: 'Seleccionar registro' }).click();
  await expect(modal).not.toBeVisible();
}

// GRILLAHOJA2 clona el thead (scrolling header de DataTables) -- el indice de columna se calcula
// sobre el thead real (.first(), con tabindex/sorting) para despues indexar la fila de datos.
async function celdaPorCampo(page, filaLocator, campo) {
  const headers = page.locator('#GRILLAHOJA2 thead tr').first().locator('th');
  const total = await headers.count();
  for (let i = 0; i < total; i++) {
    if ((await headers.nth(i).getAttribute('data-campo')) === campo) {
      return filaLocator.locator('td').nth(i);
    }
  }
  throw new Error(`No se encontro columna con data-campo="${campo}" en GRILLAHOJA2`);
}

test('columna Fallecimiento de GRILLAHOJA2 muestra la fecha para un titular con CLIENTES.FECHA_FALLECIMIENTO cargada', async ({ page }) => {
  await abrirFormPlenitest(page);
  await buscarClientePorCodigo(page, COD_CLIENTE_CON_FALLECIMIENTO);

  const grilla = page.locator('#GRILLAHOJA2');
  const headerFallecimiento = grilla.locator('th[data-campo="FECHA_FALLECIMIENTO"]').first();
  await expect(headerFallecimiento).toBeVisible();
  await expect(headerFallecimiento).toContainText('Fallecimiento');

  const fila = grilla.locator('tbody tr', { hasText: NRO_REGISTRO_CON_FALLECIMIENTO });
  await expect(fila).toHaveCount(1);

  const celda = await celdaPorCampo(page, fila, 'FECHA_FALLECIMIENTO');
  await expect(celda).toHaveText(FECHA_FALLECIMIENTO_ESPERADA);
});

test('columna Fallecimiento de GRILLAHOJA2 queda vacia para un titular sin fallecimiento registrado', async ({ page }) => {
  await abrirFormPlenitest(page);
  await buscarClientePorCodigo(page, COD_CLIENTE_SIN_FALLECIMIENTO);

  const grilla = page.locator('#GRILLAHOJA2');
  const fila = grilla.locator('tbody tr', { hasText: NRO_REGISTRO_SIN_FALLECIMIENTO });
  await expect(fila).toHaveCount(1);

  const celda = await celdaPorCampo(page, fila, 'FECHA_FALLECIMIENTO');
  await expect(celda).toHaveText('');
});

// Datos reales de DESARROLLO (relevados con una query de solo lectura contra CONTRATOS_CLIENTES /
// CONTRATOS / CONTRATOS_PARCELAS): el cliente 28785 tiene exactamente 2 propuestas en
// GRILLAHOJA2 -- 490 (fila 0, con parcela real asignada COD_PARCELA=93297335) y 825 (fila 1, sin
// parcela asociada) -- eligido porque cubre ambos escenarios del requirement con un unico cliente.
// Si estos datos ya no existen en la instancia al correr el spec, reemplazar por otro COD_CLIENTE
// con la misma combinacion (al menos una propuesta con parcela y una sin parcela).
const COD_CLIENTE = '28785';
const PROPUESTA_CON_PARCELA = '490 / Cont: 954';
const PROPUESTA_SIN_PARCELA = '825 / Cont: 405';
const COD_PARCELA_ESPERADO = '93297335';

async function abrirFormDesarrollo(page) {
  await abrirFormulario({
    page,
    instancia: 'DESARROLLO',
    formulario: `${FORMULARIO}?codCliente=${COD_CLIENTE}`,
  });
}

function filaGrilla(page, texto) {
  return page.locator('#GRILLAHOJA2 tbody tr', { hasText: texto });
}

// GRILLAHOJA2 no tiene columna CLAVE_PRIMARIA -- FuncionesGrillas.seleccionado() devuelve el
// indice de fila, no un campo de negocio -- por eso la seleccion real se hace clickeando la celda
// "SEL" (select-checkbox de DataTables Select), igual que dispara el usuario en el formulario real.
async function seleccionarFila(fila) {
  await fila.locator('td.select-checkbox').click();
}

test.describe('consultageneralcliente - Ver Parcela', () => {
  test('el boton Ver Parcela permanece siempre visible, tenga o no parcela asociada la fila seleccionada', async ({ page }) => {
    await abrirFormDesarrollo(page);

    const filaSinParcela = filaGrilla(page, PROPUESTA_SIN_PARCELA);
    await seleccionarFila(filaSinParcela);
    await expect(page.locator('#BotonVerParcela')).toBeVisible();

    const filaConParcela = filaGrilla(page, PROPUESTA_CON_PARCELA);
    await seleccionarFila(filaConParcela);
    await expect(page.locator('#BotonVerParcela')).toBeVisible();
  });

  test('click en Ver Parcela con una propuesta sin parcela asociada muestra un aviso y no abre el modal', async ({ page }) => {
    await abrirFormDesarrollo(page);

    const fila = filaGrilla(page, PROPUESTA_SIN_PARCELA);
    await seleccionarFila(fila);

    await page.locator('#BotonVerParcela').click();

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    await expect(page.locator('#bsmsg-alert .bsmsg-mensaje')).toContainText('no tiene una parcela asociada');
    await expect(page.locator('#MODAL_INFO_PARCELA')).not.toBeVisible();
  });

  test('click en Ver Parcela sin ninguna fila seleccionada muestra un aviso distinto pidiendo seleccionar una fila', async ({ page }) => {
    await abrirFormDesarrollo(page);

    await page.locator('#BotonVerParcela').click();

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    await expect(page.locator('#bsmsg-alert .bsmsg-mensaje')).toContainText(/seleccion.*fila/i);
    await expect(page.locator('#MODAL_INFO_PARCELA')).not.toBeVisible();
  });

  test('click en Ver Parcela con una propuesta con parcela abre el modal con el iframe apuntando a esa parcela', async ({ page }) => {
    await abrirFormDesarrollo(page);

    const fila = filaGrilla(page, PROPUESTA_CON_PARCELA);
    await seleccionarFila(fila);
    await expect(page.locator('#BotonVerParcela')).toBeVisible();

    await page.locator('#BotonVerParcela').click();

    await expect(page.locator('#MODAL_INFO_PARCELA')).toBeVisible();
    await expect(page.locator('#FrameInfoParcela')).toHaveAttribute(
      'src',
      new RegExp(`/abm/infoparcelas\\?COD_PARCELA=${COD_PARCELA_ESPERADO}$`)
    );
  });
});

// Tab "Servicios Utilizados" -- change amo-consultageneralcliente-tab-servicios-utilizados.
// PROC_GET_SERV_ADQ_DISP_X_CLI / PROC_GET_SERV_UTIL_X_CLI_PROP leen HIST_ARTICULOS_ADQUIRIDOS,
// que en esta instancia (DESARROLLO) esta vacia (0 filas, verificado con query_database) -- por
// eso los escenarios con datos poblados mockean la respuesta del webservice en vez de depender de
// un COD_CLIENTE real con filas, con el mismo patron de page.route que ya usa
// crm_facturacion.spec.js. El escenario "sin servicios adquiridos" si pega contra la instancia
// real (cualquier cliente sirve, ya que la tabla esta vacia para todos hoy).

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

function respuestaWsVacia() {
  return { resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' };
}

function respuestaWsConFilas(filas) {
  return { resultado: { Table: filas }, codError: 0, error: '', tipo: 'dataset' };
}

const TAB_SERVICIOS_UTILIZADOS = '#TAB_CONTROL_FORM_1117412261';
const COD_CLIENTE_SIN_SERVICIOS = '3903566';

async function abrirTabServiciosUtilizados(page) {
  await page.locator(TAB_SERVICIOS_UTILIZADOS).click();
}

async function abrirFormDesarrolloConCliente(page, codCliente) {
  await abrirFormulario({
    page,
    instancia: 'DESARROLLO',
    formulario: `${FORMULARIO}?codCliente=${codCliente}`,
  });
}

async function celdaPorCampoEnGrilla(page, idGrilla, filaLocator, campo) {
  const headers = page.locator(`#${idGrilla} thead tr`).first().locator('th');
  const total = await headers.count();
  for (let i = 0; i < total; i++) {
    if ((await headers.nth(i).getAttribute('data-campo')) === campo) {
      return filaLocator.locator('td').nth(i);
    }
  }
  throw new Error(`No se encontro columna con data-campo="${campo}" en #${idGrilla}`);
}

test.describe('consultageneralcliente - Servicios Utilizados', () => {
  test('ambas grillas quedan vacias para un cliente sin servicios adquiridos, sin error visible', async ({ page }) => {
    await abrirFormDesarrolloConCliente(page, COD_CLIENTE_SIN_SERVICIOS);
    await abrirTabServiciosUtilizados(page);

    // "tbody tr" no sirve para "vacia": DataTables renderiza una fila placeholder ("Ningun dato
    // disponible en esta tabla") cuando no hay datos, que cuenta como 1 tr. Una fila de datos
    // real siempre trae su celda de seleccion (td.select-checkbox, ver DataTables Select) -- la
    // placeholder no. Contar esa celda es lo que efectivamente distingue "vacia" de "con datos".
    await expect(page.locator('#GrillaServDisponibles tbody tr td.select-checkbox')).toHaveCount(0);
    await expect(page.locator('#GrillaServUtilizados tbody tr td.select-checkbox')).toHaveCount(0);
    await expect(page.locator('#bsmsg-alert')).not.toBeVisible();
  });

  test('GrillaServDisponibles muestra una fila por articulo cuando el cliente tiene servicios disponibles', async ({ page }) => {
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_GET_SERV_ADQ_DISP_X_CLI')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify(respuestaWsConFilas([
            { RESERVADO_A: 'CLI: Juan Perez', DESCRIPCION: 'Nicho Doble', CANTIDAD: 2 },
          ])),
        });
        return;
      }
      await route.continue();
    });

    await abrirFormDesarrolloConCliente(page, COD_CLIENTE_SIN_SERVICIOS);
    await abrirTabServiciosUtilizados(page);

    const fila = page.locator('#GrillaServDisponibles tbody tr').first();
    await expect(page.locator('#GrillaServDisponibles tbody tr')).toHaveCount(1);
    await expect(await celdaPorCampoEnGrilla(page, 'GrillaServDisponibles', fila, 'RESERVADO_A')).toHaveText('CLI: Juan Perez');
    await expect(await celdaPorCampoEnGrilla(page, 'GrillaServDisponibles', fila, 'DESCRIPCION')).toHaveText('Nicho Doble');
    await expect(await celdaPorCampoEnGrilla(page, 'GrillaServDisponibles', fila, 'CANTIDAD')).toHaveText('2');
  });

  test('GrillaServUtilizados muestra el detalle de bajas cuando el cliente tiene consumos propios', async ({ page }) => {
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_GET_SERV_UTIL_X_CLI_PROP')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify(respuestaWsConFilas([
            { FECHA: '2026-01-15', NRO_COMPROBANTE: '0001-00012345', CANTIDAD: 1, DESCRIPCION: 'Nicho Doble', RESERVADO_A: 'CLI: Juan Perez' },
          ])),
        });
        return;
      }
      await route.continue();
    });

    await abrirFormDesarrolloConCliente(page, COD_CLIENTE_SIN_SERVICIOS);
    await abrirTabServiciosUtilizados(page);

    const fila = page.locator('#GrillaServUtilizados tbody tr').first();
    await expect(page.locator('#GrillaServUtilizados tbody tr')).toHaveCount(1);
    await expect(await celdaPorCampoEnGrilla(page, 'GrillaServUtilizados', fila, 'FECHA')).toHaveText('15-01-2026');
    await expect(await celdaPorCampoEnGrilla(page, 'GrillaServUtilizados', fila, 'NRO_COMPROBANTE')).toHaveText('0001-00012345');
    await expect(await celdaPorCampoEnGrilla(page, 'GrillaServUtilizados', fila, 'RESERVADO_A')).toHaveText('CLI: Juan Perez');
  });

  test('la columna Reservado a nunca queda vacia en GrillaServUtilizados', async ({ page }) => {
    // El COALESCE(HA.OBSERVACION, '') que garantiza esto vive en PROC_GET_SERV_UTIL_X_CLI_PROP
    // (ver db-scripts/consultageneralcliente/aplicados/), no en JS -- lo unico que puede probar
    // este test a nivel frontend es que la grilla no "vacia" ese valor al renderizarlo.
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_GET_SERV_UTIL_X_CLI_PROP')) {
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify(respuestaWsConFilas([
            { FECHA: '2026-02-01', NRO_COMPROBANTE: '0001-00099999', CANTIDAD: 1, DESCRIPCION: 'Cripta', RESERVADO_A: 'CLI: Maria Gomez' },
          ])),
        });
        return;
      }
      await route.continue();
    });

    await abrirFormDesarrolloConCliente(page, COD_CLIENTE_SIN_SERVICIOS);
    await abrirTabServiciosUtilizados(page);

    const fila = page.locator('#GrillaServUtilizados tbody tr').first();
    const celda = await celdaPorCampoEnGrilla(page, 'GrillaServUtilizados', fila, 'RESERVADO_A');
    await expect(celda).not.toHaveText('');
    await expect(celda).toHaveText('CLI: Maria Gomez');
  });

  test('al cambiar de cliente consultado, ambas grillas se limpian antes de que lleguen los datos del cliente nuevo', async ({ page }) => {
    let clienteConsultado = null;

    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();

      if (bodyIncluyeMetodo(postData, 'PROC_GET_SERV_ADQ_DISP_X_CLI')) {
        if (clienteConsultado === 'A') {
          await route.fulfill({
            status: 200,
            contentType: 'application/json',
            body: JSON.stringify(respuestaWsConFilas([
              { RESERVADO_A: 'CLI: Cliente A', DESCRIPCION: 'Nicho Doble', CANTIDAD: 1 },
            ])),
          });
        } else {
          // Demoramos la respuesta del segundo cliente para poder afirmar, en el medio, que la
          // grilla ya esta vacia (limpiarGrillas() corre sincronico antes de las llamadas WS).
          await new Promise((resolve) => setTimeout(resolve, 800));
          await route.fulfill({
            status: 200,
            contentType: 'application/json',
            body: JSON.stringify(respuestaWsVacia()),
          });
        }
        return;
      }
      await route.continue();
    });

    clienteConsultado = 'A';
    await abrirFormDesarrolloConCliente(page, COD_CLIENTE_SIN_SERVICIOS);
    await abrirTabServiciosUtilizados(page);
    await expect(page.locator('#GrillaServDisponibles tbody tr td.select-checkbox')).toHaveCount(1);

    // Cambio de cliente disparado llamando directo a MostrarTablas() (la misma funcion que
    // invoca cualquiera de los flujos de busqueda reales, ver FORM_SCRIPTS.js) en vez de pasar
    // por el modal interactivo de busqueda -- evita acoplar este test a un flujo de UI que no es
    // lo que esta bajo prueba acá (el contrato bajo prueba es "limpiarGrillas() corre antes que
    // la respuesta del webservice", no el buscador de clientes en si, ya cubierto en otros specs).
    clienteConsultado = 'B';
    await page.evaluate(() => MostrarTablas('28785'));

    // Justo despues de disparar el cambio (y antes de que la respuesta demorada del cliente B
    // resuelva), la fila del cliente A ya no deberia estar.
    await expect(page.locator('#GrillaServDisponibles tbody tr td.select-checkbox')).toHaveCount(0);
  });
});

// Formato de moneda -- change rg-consultageneralcliente-formato-moneda-honduras (tarea JKmate #6098).
// Datos reales de DESARROLLO (relevados con query_database de solo lectura):
// - 187797: una fila en SALDOS_A_FAVOR con SALDO 12000 (getSaldosXcodcliente2 -> SUM 12000),
//   6 filas en PROC_CONS_CRED_CUOPER_PAR (GRILLA4, SALDO en 0 e IMPORTE > 0) y ~196 cobros en
//   PROC_GET_COBROS_CLI (GRILLA_PAGOS_CLI).
// - 187030: sin filas en SALDOS_A_FAVOR (PROC_GET_SALDOS_A_FAVOR_PARAM vacio).
// El formato lo resuelve el framework (clase jk_Moneda + variables globales D_* que carga
// PROC_GET_FORMATO__MONEDA): el test lee esas D_* del runtime y arma el valor esperado con ellas,
// asi el spec no depende del simbolo de moneda de la instancia. Criterio acordado con el
// desarrollador: un importe entero en grilla se muestra sin decimales ("$ 60.500", "$ 0"), que es
// el comportamiento estandar de jk_Moneda; el alert y #SALDO si fuerzan D_CANT_DECIMALES.
const COD_CLIENTE_CON_SALDO_FAVOR = '187797';
const SALDO_FAVOR_ESPERADO = 12000;
const COD_CLIENTE_SIN_SALDO_FAVOR = '187030';

async function abrirConCliente(page, codCliente) {
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: `${FORMULARIO}?codCliente=${codCliente}` });
}

async function formatoInstalacion(page) {
  return page.evaluate(() => ({
    prefijo: D_PREFIJO, sufijo: D_SUFIJO, miles: D_SEPARADOR_MILES,
    decimal: D_SEPARADOR_DECIMAL, decimales: D_CANT_DECIMALES,
  }));
}

// Formateo independiente del framework, solo a partir de las D_* (para no validar el framework
// contra si mismo).
function formatear(numero, f, conDecimales) {
  const neg = numero < 0;
  const [ent, dec] = (conDecimales ? Math.abs(numero).toFixed(f.decimales) : String(Math.abs(numero))).split('.');
  let r = ent.replace(/\B(?=(\d{3})+(?!\d))/g, f.miles) + (dec !== undefined ? f.decimal + dec : '');
  r = f.prefijo + r + f.sufijo;
  return neg ? '-' + r : r;
}

function aNumero(texto, f) {
  let n = texto.trim().replace(f.prefijo.trim(), '').replace(f.sufijo, '').trim();
  n = n.split(f.miles).join('').replace(f.decimal, '.');
  return Number(n);
}

// Celdas visibles (texto + alineacion) de una columna, ubicada por el data-campo del <th> real
// (thead clonado por DataTables -> .first()), mas los datos crudos de FuncionesGrillas.data.
async function columna(page, idGrilla, campo) {
  return page.evaluate(({ idGrilla, campo }) => {
    const ths = $('#' + idGrilla + ' thead tr').first().find('th');
    const idx = ths.toArray().findIndex((th) => $(th).attr('data-campo') === campo);
    if (idx < 0) throw new Error('No hay columna ' + campo + ' en ' + idGrilla);
    const filas = (FuncionesGrillas.data(idGrilla) || {}).filas || [];
    const celdas = $('#' + idGrilla + ' tbody tr').toArray()
      .filter((tr) => $(tr).find('td').length > 1)
      .map((tr) => {
        const td = $(tr).find('td').get(idx);
        return { texto: td.textContent.trim(), align: getComputedStyle(td).textAlign };
      });
    return {
      thClass: ths.get(idx).className,
      tablaDataTables: $(ths.get(idx)).attr('aria-controls'),
      celdas,
      crudos: filas.map((f) => f[campo]),
    };
  }, { idGrilla, campo });
}

// GRILLA_PAGOS_CLI vive en la pestana "Pagos Clientes", oculta al abrir el formulario.
const TAB_PAGOS_CLIENTES = '#TAB_CONTROL_FORM_1117411082';

// El BSAlert de saldo a favor es modal: hay que cerrarlo antes de clickear otra cosa.
async function cerrarAlertaSaldoFavor(page) {
  const alerta = page.locator('#bsmsg-alert');
  const aparecio = await alerta.waitFor({ state: 'visible', timeout: 8000 }).then(() => true).catch(() => false);
  if (aparecio) {
    await alerta.locator('button').first().click();
    await alerta.waitFor({ state: 'hidden', timeout: 5000 });
  }
}

async function esperarGrilla(page, idGrilla) {
  if (idGrilla === 'GRILLA_PAGOS_CLI') {
    await cerrarAlertaSaldoFavor(page);
    await page.locator(TAB_PAGOS_CLIENTES).click();
  }
  await expect(page.locator(`#${idGrilla} tbody tr td.select-checkbox, #${idGrilla} tbody tr td:nth-child(2)`).first())
    .toBeAttached({ timeout: 20000 });
  await page.waitForLoadState('networkidle');
}

test.describe('consultageneralcliente - formato de moneda (#6098)', () => {
  test('AC-01: cliente con saldo a favor muestra el alert formateado segun la instalacion, sin "$" hardcodeado', async ({ page }) => {
    await abrirConCliente(page, COD_CLIENTE_CON_SALDO_FAVOR);
    const f = await formatoInstalacion(page);

    const mensaje = page.locator('#bsmsg-alert .bsmsg-mensaje');
    await expect(mensaje).toBeVisible({ timeout: 15000 });
    await expect(mensaje).toHaveText(`El cliente tiene un saldo a favor de: ${formatear(SALDO_FAVOR_ESPERADO, f, true)}`);
    // El codigo viejo armaba "$" + formatearNumeroinicio(...) -> "$12.000" pegado.
    await expect(mensaje).not.toHaveText(/: \$\d/);
  });

  test('AC-01 (rama BSNotify): con Bootstrap 5 el aviso sale por BSNotify con el mismo formato', async ({ page }) => {
    await abrirConCliente(page, COD_CLIENTE_CON_SALDO_FAVOR);
    const f = await formatoInstalacion(page);
    await cerrarAlertaSaldoFavor(page);

    // DESARROLLO corre Bootstrap 4 (rama BSAlert): se fuerza la deteccion a 5 y se captura el
    // mensaje de BSNotify sin mostrarlo, para cubrir la otra rama de validarSaldoFavorCliente().
    await page.evaluate((cod) => {
      window.__notify = [];
      window.detectarBootstrapVersion = () => 5;
      window.BSNotify = (mensaje, tipo) => { window.__notify.push({ mensaje, tipo }); };
      validarSaldoFavorCliente(cod);
    }, COD_CLIENTE_CON_SALDO_FAVOR);

    await expect.poll(() => page.evaluate(() => window.__notify), { timeout: 15000 }).toEqual([
      { mensaje: `El cliente tiene un saldo a favor de: ${formatear(SALDO_FAVOR_ESPERADO, f, true)}`, tipo: 'info' },
    ]);
  });

  test('AC-02: cliente sin filas en PROC_GET_SALDOS_A_FAVOR_PARAM no muestra el aviso ni tira error', async ({ page }) => {
    const errores = [];
    page.on('pageerror', (e) => errores.push(e));
    await abrirConCliente(page, COD_CLIENTE_SIN_SALDO_FAVOR);
    await page.waitForLoadState('networkidle');
    await page.waitForTimeout(1500);

    await expect(page.locator('#bsmsg-alert .bsmsg-mensaje', { hasText: 'saldo a favor' })).toHaveCount(0);
    const deSaldoFavor = errores.filter((e) => /validarSaldoFavorCliente/.test(e.stack || ''));
    expect(deSaldoFavor.map(String)).toEqual([]);
  });

  test('AC-04: #SALDO es texto de solo lectura y muestra el importe formateado', async ({ page }) => {
    await abrirConCliente(page, COD_CLIENTE_CON_SALDO_FAVOR);
    const f = await formatoInstalacion(page);
    const saldo = page.locator('#SALDO');

    await expect(saldo).toHaveAttribute('type', 'text');
    await expect(saldo).toHaveClass(/jk_Moneda/);
    await expect(saldo).toHaveJSProperty('readOnly', true);
    await expect(saldo).toHaveValue(formatear(SALDO_FAVOR_ESPERADO, f, true), { timeout: 15000 });
  });

  test('AC-05: columnas monetarias de GRILLA_PAGOS_CLI y GRILLA4 formateadas y alineadas a la derecha', async ({ page }) => {
    await abrirConCliente(page, COD_CLIENTE_CON_SALDO_FAVOR);
    const f = await formatoInstalacion(page);

    for (const [grilla, campo] of [['GRILLA_PAGOS_CLI', 'TOTAL'], ['GRILLA4', 'IMPORTE']]) {
      await esperarGrilla(page, grilla);
      const col = await columna(page, grilla, campo);
      expect(col.thClass, `${grilla}.${campo} sin jk_Moneda`).toContain('jk_Moneda');
      expect(col.celdas.length, `${grilla} sin filas`).toBeGreaterThan(0);
      // DataTables pagina/reordena las filas, asi que cada celda se compara contra el conjunto de
      // importes crudos del webservice ya formateados con las D_*.
      const esperados = new Set(col.crudos.map((v) => formatear(Number(v), f, false)));
      for (const c of col.celdas) {
        expect(esperados.has(c.texto), `${grilla}.${campo}: "${c.texto}" no es un importe crudo formateado`).toBe(true);
        expect(c.align, `${grilla}.${campo} alineacion`).toBe('right');
      }
    }
  });

  test('AC-06: importe en cero se muestra formateado, no como celda vacia', async ({ page }) => {
    await abrirConCliente(page, COD_CLIENTE_CON_SALDO_FAVOR);
    const f = await formatoInstalacion(page);
    await esperarGrilla(page, 'GRILLA4');

    const col = await columna(page, 'GRILLA4', 'SALDO');
    test.skip(!col.crudos.some((v) => Number(v) === 0), 'El cliente ya no tiene filas con SALDO 0 en GRILLA4.');
    const cero = formatear(0, f, false);
    expect(col.celdas.filter((c) => c.texto === cero).length).toBe(col.crudos.filter((v) => Number(v) === 0).length);
    for (const c of col.celdas) expect(c.texto).not.toBe('');
  });

  test('AC-08: la columna CANTIDAD de GrillaContado no lleva formato de moneda', async ({ page }) => {
    await abrirConCliente(page, COD_CLIENTE_CON_SALDO_FAVOR);
    const f = await formatoInstalacion(page);
    await esperarGrilla(page, 'GrillaContado');

    const col = await columna(page, 'GrillaContado', 'CANTIDAD');
    expect(col.thClass).not.toContain('jk_Moneda');
    for (const c of col.celdas) {
      if (c.texto) expect(c.texto.startsWith(f.prefijo.trim())).toBe(false);
    }
  });

  test('AC-09: ordenar GRILLA_PAGOS_CLI por Importe es numerico', async ({ page }) => {
    // FALLA CONOCIDA (framework, no el formulario): cFuncionesGrillas.js convierte un importe 0 en
    // "&nbsp;" (`if (valortd == "")`, y 0 == "" es true en JS); esa celda hace que DataTables no
    // detecte la columna como num-fmt y ordene como texto ("$ 97.100" antes que "$ 426.000").
    // test.fail() mantiene la asercion del requerimiento: cuando se corrija el framework este test
    // va a "fallar por pasar" y hay que quitar esta linea.
    test.fail(true, 'Bug de framework: 0 -> &nbsp; en cFuncionesGrillas.js rompe el orden num-fmt de DataTables');
    await abrirConCliente(page, COD_CLIENTE_CON_SALDO_FAVOR);
    const f = await formatoInstalacion(page);
    await esperarGrilla(page, 'GRILLA_PAGOS_CLI');

    const th = page.locator('#GRILLA_PAGOS_CLI thead tr').first().locator('th[data-campo="TOTAL"]');
    for (const sentido of ['asc', 'desc']) {
      await th.click();
      await expect(th).toHaveClass(new RegExp(`sorting_${sentido}`));
      const valores = (await columna(page, 'GRILLA_PAGOS_CLI', 'TOTAL')).celdas.map((c) => aNumero(c.texto, f));
      const esperado = [...valores].sort((a, b) => (sentido === 'asc' ? a - b : b - a));
      expect(valores, `orden ${sentido}`).toEqual(esperado);
    }
  });

  test('AC-10: el buscador de GRILLA_PAGOS_CLI sigue filtrando', async ({ page }) => {
    await abrirConCliente(page, COD_CLIENTE_CON_SALDO_FAVOR);
    await esperarGrilla(page, 'GRILLA_PAGOS_CLI');

    const antes = await columna(page, 'GRILLA_PAGOS_CLI', 'NRO_COMPROBANTE');
    const nro = antes.celdas[0].texto;
    // activarBuscador usa el filtro de DataTables: su input queda atado (aria-controls) a la tabla
    // real DataTables_Table_N, no al id de la grilla.
    const buscador = page.locator(`input[type=search][aria-controls="${antes.tablaDataTables}"]`);
    await buscador.fill(nro);

    const filas = await columna(page, 'GRILLA_PAGOS_CLI', 'NRO_COMPROBANTE');
    expect(filas.celdas.length).toBeGreaterThan(0);
    for (const c of filas.celdas) expect(c.texto).toContain(nro);
  });
});
