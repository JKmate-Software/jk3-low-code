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

// Version generica de celdaPorCampo para grillas sin clon de thead (GrillaServiciosContratos,
// GRILLA_SERV_SEPELIO): el thead real vive en la misma tabla que el tbody.
async function celdaPorCampoGrilla(page, grillaId, filaLocator, campo) {
  const headers = page.locator(`#${grillaId} thead tr`).first().locator('th');
  const total = await headers.count();
  for (let i = 0; i < total; i++) {
    if ((await headers.nth(i).getAttribute('data-campo')) === campo) {
      return filaLocator.locator('td').nth(i);
    }
  }
  throw new Error(`No se encontro columna con data-campo="${campo}" en #${grillaId}`);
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

// Aviso "titular fallecido" (change fl-consultageneralcliente-aviso-titular-fallecido, tarea #7128).
// Datos de PLENITEST, con el fixture
// db-scripts/consultageneralcliente/datos-prueba/titular-fallecido-con-beneficiarios.sql cargado
// (CLIENTES.FECHA_FALLECIMIENTO = 2026-11-15 para 6637573):
// - 6627231: titular fallecido de la propuesta 14922.
// - 6637573: titular de las propuestas 14935 y 14936; ademas beneficiario de otras 11 propuestas,
//   que no deben aparecer en el aviso.
// - 7438411: beneficiario de la propuesta 14936 (el cliente buscado no es el titular).
// - 4792238: sin titulares fallecidos.
const AVISO = '#AVISO_TITULAR_FALLECIDO';
const LINEA_14922 = 'La propuesta 14922 tiene el titular fallecido (06/07/2026)';
const LINEA_14935 = 'La propuesta 14935 tiene el titular fallecido (15/11/2026)';
const LINEA_14936 = 'La propuesta 14936 tiene el titular fallecido (15/11/2026)';

// El HTMLBOX vive dentro de un div.form-group: ese contenedor es el que se muestra u oculta.
function contenedorAviso(page) {
  return page.locator(AVISO).locator('..');
}

function lineasAviso(page) {
  return page.locator(`${AVISO} .alert-danger > div`);
}

test.describe('consultageneralcliente - aviso titular fallecido', () => {
  test.beforeEach(async ({ page }) => {
    page.on('dialog', async (dialog) => {
      console.log(`[dialogo ${dialog.type()}] ${dialog.message()}`);
      await dialog.dismiss();
    });
  });

  test('cliente titular fallecido: aviso con su propuesta', async ({ page }) => {
    await abrirFormPlenitest(page);
    await buscarClientePorCodigo(page, '6627231');

    await expect(contenedorAviso(page)).toBeVisible();
    await expect(page.locator(`${AVISO} .alert-danger`)).toBeVisible();
    await expect(lineasAviso(page)).toHaveText([LINEA_14922]);
  });

  test('varias propuestas con titular fallecido, sin las que es beneficiario', async ({ page }) => {
    await abrirFormPlenitest(page);
    await buscarClientePorCodigo(page, '6637573');

    await expect(contenedorAviso(page)).toBeVisible();
    await expect(lineasAviso(page)).toHaveText([LINEA_14935, LINEA_14936]);
  });

  test('cliente buscado beneficiario: aviso con la propuesta del titular fallecido', async ({ page }) => {
    await abrirFormPlenitest(page);
    await buscarClientePorCodigo(page, '7438411');

    await expect(contenedorAviso(page)).toBeVisible();
    await expect(lineasAviso(page)).toHaveText([LINEA_14936]);
  });

  test('cliente sin titular fallecido: aviso oculto', async ({ page }) => {
    await abrirFormPlenitest(page);
    await buscarClientePorCodigo(page, '4792238');
    await expect(page.locator('#GRILLAHOJA2 tbody tr', { hasText: NRO_REGISTRO_SIN_FALLECIMIENTO })).toHaveCount(1);

    await expect(contenedorAviso(page)).toBeHidden();
    await expect(page.locator(AVISO)).toBeEmpty();
  });

  test('buscar otro cliente limpia el aviso del anterior', async ({ page }) => {
    await abrirFormPlenitest(page);
    await buscarClientePorCodigo(page, '6627231');
    await expect(lineasAviso(page)).toHaveText([LINEA_14922]);

    // En PLENITEST falta el webservice PROC_GET_CESIONES_X_CLIENTE (otro change) y cada busqueda
    // abre un BSAlert con el error, que tapa el buscador: se cierra antes de buscar de nuevo.
    const modalMensaje = page.locator('#bsmsg-alert');
    const aparecio = await modalMensaje.waitFor({ state: 'visible', timeout: 5000 }).then(() => true, () => false);
    if (aparecio) {
      await modalMensaje.getByRole('button', { name: 'Cerrar' }).click();
      await expect(modalMensaje).toBeHidden();
    }

    await buscarClientePorCodigo(page, '4792238');
    await expect(page.locator('#GRILLAHOJA2 tbody tr', { hasText: NRO_REGISTRO_SIN_FALLECIMIENTO })).toHaveCount(1);

    await expect(contenedorAviso(page)).toBeHidden();
    await expect(page.locator(AVISO)).toBeEmpty();
  });
});

// Mismo cliente COD_CLIENTE_CON_FALLECIMIENTO (6627231): su unico contrato (COD_CONTRATO=14927)
// tiene un servicio de sepelio asociado con COD_TIPO_SERVICIO="ANCLAS" (verificado por query_database
// contra LIST_SERVSEP_CONTRATO_X_CLI(6627231) al implementar el change
// fl-consulta-general-cliente-tipo-servicio-inhumaciones). La fila se identifica por el nombre del
// extinto en la columna Extintos, unico para este cliente en la instancia.
test('pestaña Servicios Contratos: columna Tipo Servicio muestra el tipo de servicio otorgado cuando el contrato tiene servicio de sepelio asociado', async ({ page }) => {
  await abrirFormPlenitest(page);
  await buscarClientePorCodigo(page, COD_CLIENTE_CON_FALLECIMIENTO);

  await page.locator('#TAB_CONTROL_FORM_10020268').click();

  const grilla = page.locator('#GrillaServiciosContratos');
  const headerTipoServicio = grilla.locator('th[data-campo="TIPO_SERVICIO_OTORGADO"]').first();
  await expect(headerTipoServicio).toBeVisible();
  await expect(headerTipoServicio).toContainText('Tipo Servicio');

  const fila = grilla.locator('tbody tr', { hasText: 'GOMEZ CANO DEBORA DEL SOCORRO' });
  await expect(fila).toHaveCount(1);

  const celda = await celdaPorCampoGrilla(page, 'GrillaServiciosContratos', fila, 'TIPO_SERVICIO_OTORGADO');
  await expect(celda).toHaveText('ANCLAS');
});

// Mismo cliente: ObtenerSerSepXCliente(6627231) devuelve un unico servicio de sepelio
// (COD_SERVICIO_SEPELIO=166367) con TIPO_SERVICIO poblado tras el join agregado a
// TIPO_SERVICIO. La fila se identifica por el nombre del fallecido, unico para este cliente.
test('pestaña Serv. sepelio: columna Tipo servicio queda poblada en vez de vacia', async ({ page }) => {
  await abrirFormPlenitest(page);
  await buscarClientePorCodigo(page, COD_CLIENTE_CON_FALLECIMIENTO);

  await page.locator('#TAB_CONTROL_FORM_11250502').click();

  const grilla = page.locator('#GRILLA_SERV_SEPELIO');
  const headerTipoServicio = grilla.locator('th[data-campo="TIPO_SERVICIO"]').first();
  await expect(headerTipoServicio).toBeVisible();

  const fila = grilla.locator('tbody tr', { hasText: 'GOMEZ CANO' });
  await expect(fila).toHaveCount(1);

  const celda = await celdaPorCampoGrilla(page, 'GRILLA_SERV_SEPELIO', fila, 'TIPO_SERVICIO');
  await expect(celda).not.toHaveText('');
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
