const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// frame_medios_cobros (1002011678) es un Frame embebido, no un ABM navegable por su cuenta -
// el propio formulario contenedor es quien tiene que llamar a FRAME_MODCOBRO_AsignarCliente()/
// FRAME_MODCOBRO_cargarMedioCobro(). Lo abrimos embebido en abm/cambio_medio_cobro (uno de los
// formularios reales que lo usa) e invocamos esas mismas dos funciones publicas directamente -
// es exactamente lo que dispara la UI real (ver eventos SELMEDIOSCOBROS_ONSELECTITEM.js y
// CONTROL_FORM_111748587_CLICKBUSCAR.js de cambio_medio_cobro), sin depender de manejar los
// widgets de busqueda/select-ajax que no tienen todavia un patron establecido en esta suite.
const FORMULARIO = '111741427-cambio_medio_cobro';

async function abrirTabModalidadCobro(page) {
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
  await page.getByRole('tab', { name: 'Modalidad de Cobro' }).click();
}

async function cargarMedioCobro(page, codCliente, codMedioCobro) {
  await page.evaluate(({ codCliente, codMedioCobro }) => {
    FRAME_MODCOBRO_AsignarCliente(codCliente);
    FRAME_MODCOBRO_cargarMedioCobro(codMedioCobro);
  }, { codCliente, codMedioCobro });
  await page.waitForTimeout(500);
}

// Detecta, sin alterar la respuesta, si se invoco un metodo de webservice puntual (por
// _nombreMetodo_ en el body POST url-encoded) - independiente del host/path exacto.
function espiarLlamadaWebservice(page, nombreMetodo) {
  let llamado = false;
  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';
    if (request.method() === 'POST' && postData.includes(`_nombreMetodo_=${nombreMetodo}`)) {
      llamado = true;
    }
    await route.continue();
  });
  return () => llamado;
}

test('Banco con Titular/Tipo Documento/Nro Documento propios: se muestran sin consultar al cliente', async ({ page }) => {
  await abrirTabModalidadCobro(page);
  const seLlamoDatosCliente = espiarLlamadaWebservice(page, 'PROC_GET_CLIENTES_X_CODIGO');

  // Medio de cobro real de DESARROLLO con fila completa en MEDIOS_COBROS_BANCOS.
  await cargarMedioCobro(page, 425212, 1074059284);

  await expect(page.locator('#FRAME_MODCOBRO_BAN_TITULAR')).toHaveValue('dsfssdfd');
  await expect(page.locator('#FRAME_MODCOBRO_BAN_NRODOC')).toHaveValue('23434234');
  expect(seLlamoDatosCliente()).toBe(false);
});

test('Banco existente: FRAME_MODCOBRO_BAN_BANCO muestra el nombre del banco, no el codigo', async ({ page }) => {
  await abrirTabModalidadCobro(page);

  // Mismo medio de cobro real usado en el primer test (fila completa en MEDIOS_COBROS_BANCOS,
  // con un COD_BANCO real).
  await cargarMedioCobro(page, 425212, 1074059284);

  const valorBanco = await page.locator('#FRAME_MODCOBRO_BAN_BANCO').inputValue();
  expect(valorBanco).not.toBe('');
  // No conocemos el nombre exacto de antemano (no consultamos la DB solo para el texto del
  // test) - alcanza con descartar que sea el codigo numerico crudo.
  expect(valorBanco).not.toMatch(/^\d+$/);
});

test('Banco con Titular/Tipo Documento/Nro Documento en NULL: se completan con los datos del cliente', async ({ page }) => {
  await abrirTabModalidadCobro(page);

  // Medio de cobro real de DESARROLLO con fila en MEDIOS_COBROS_BANCOS pero los 3 campos en NULL.
  await cargarMedioCobro(page, 51106, 37378);

  await expect(page.locator('#FRAME_MODCOBRO_BAN_TITULAR')).toHaveValue('JACQUET RODRIGUEZ JOEL QUINTIN');
  await expect(page.locator('#FRAME_MODCOBRO_BAN_NRODOC')).toHaveValue('2075099');
});

test('Banco sin ninguna fila en MEDIOS_COBROS_BANCOS: se mantiene el fallback completo al cliente', async ({ page }) => {
  await abrirTabModalidadCobro(page);

  // Medio de cobro real de DESARROLLO tipo Banco sin fila en MEDIOS_COBROS_BANCOS.
  await cargarMedioCobro(page, 48820, 37708);

  await expect(page.locator('#FRAME_MODCOBRO_BAN_TITULAR')).toHaveValue('CABALLERO LOPEZ MARIANO');
  await expect(page.locator('#FRAME_MODCOBRO_BAN_NRODOC')).toHaveValue('1830853');
});

test('Banco con solo Titular en NULL: completa unicamente Titular, respeta Tipo Documento/Nro Documento propios', async ({ page }) => {
  await abrirTabModalidadCobro(page);

  // No existe hoy en DESARROLLO ningun medio de cobro Banco con solo TITULAR en NULL (los otros
  // dos campos cargados) - se mockea la respuesta de PROC_GET_MEDIOS_COB_BANCOS para ejercitar
  // ese caso puntual sin depender de un INSERT de fixture.
  await page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_GET_MEDIOS_COB_BANCOS')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({
          codError: 0,
          tipo: 'storedProcedure',
          resultado: [{
            COD_BANCO: 1,
            TIPO_CUENTA: 'CC',
            NRO_CUENTA: '456',
            CBU: '0000000000000000000000',
            TITULAR: null,
            TIPO_DOCUMENTO: 'D.N.I.',
            NRO_DOCUMENTO: '99999999',
            DIA_COBRO: null,
          }],
        }),
      });
      return;
    }
    await route.continue();
  });

  // El COD_MEDIO_COBRO no importa - la respuesta de PROC_GET_MEDIOS_COB_BANCOS esta mockeada.
  // COD_CLIENTE 425212 (NOMBRE real: "jk jk") para poder afirmar el valor que completa Titular.
  await cargarMedioCobro(page, 425212, 1074059284);

  await expect(page.locator('#FRAME_MODCOBRO_BAN_TITULAR')).toHaveValue('jk jk');
  await expect(page.locator('#FRAME_MODCOBRO_BAN_TIPODOC_JKSEARCH')).toHaveValue('D.N.I.');
  await expect(page.locator('#FRAME_MODCOBRO_BAN_NRODOC')).toHaveValue('99999999');
});
