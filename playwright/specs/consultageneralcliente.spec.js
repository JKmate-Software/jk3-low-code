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
