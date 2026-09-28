const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '1002011527-telecobranzas';

async function abrirForm(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

// El campo "Teléfono 3" (#TelefonoLaboralClienteGestionado) se completa desde BotonVer(...),
// la función global que dispara el botón "Ver" generado dentro de las filas de GrillaDeudores
// (ver eventos/1002011527-FORM_SCRIPTS.js). Llegar a esa fila por UI real exige antes armar una
// base de campaña con el cliente ya cargado (SelectBaseTrabajo -> getDatosCampaniaXBaseCampania),
// que es infraestructura de otro flujo de negocio, no del comportamiento que este spec cubre.
// BotonVer es la misma función que ese botón invoca con los mismos argumentos -- se llama
// directo vía evaluate para ejercitar exactamente el código bajo prueba (el callback de
// getClientesXCodigo que arma TelefonoLaboralClienteGestionado) sin esa infraestructura ajena.
async function invocarBotonVer(page, { codCliente, nombreCliente }) {
  const [response] = await Promise.all([
    page.waitForResponse((res) => {
      const postData = res.request().postData();
      return !!postData
        && postData.includes('_nombreMetodo_=getClientesXCodigo')
        && res.status() === 200;
    }, { timeout: 30000 }),
    page.evaluate(({ codCliente, nombreCliente }) => {
      // eslint-disable-next-line no-undef
      BotonVer(codCliente, 0, 0, nombreCliente, '');
    }, { codCliente, nombreCliente }),
  ]);
  return response;
}

// Datos reales de DESARROLLO (tabla CLIENTES, relevados con una query de solo lectura). Si estos
// datos ya no existen en la instancia al correr el spec, reemplazar por otro COD_CLIENTE con la
// misma combinación (CARACTERISTICA_LABORAL nula en ambos casos, así el valor esperado es
// TELEFONO_LABORAL "pelado", sin prefijo de característica).
const COD_CLIENTE_CON_REFERENCIA = 242263;
const TELEFONO_LABORAL_CON_REFERENCIA = '0271272668';
const NOMBRE_REFERENCIA_TEL = 'FARMACIA';

const COD_CLIENTE_SIN_REFERENCIA = 15542;
const TELEFONO_LABORAL_SIN_REFERENCIA = '021553654';

test('Teléfono 3 concatena el nombre de referencia cuando CLIENTES.NOMBRE_REFERENCIA_TEL tiene valor', async ({ page }) => {
  await abrirForm(page);

  await invocarBotonVer(page, { codCliente: COD_CLIENTE_CON_REFERENCIA, nombreCliente: 'Cliente de prueba' });

  await expect(page.locator('#TelefonoLaboralClienteGestionado'))
    .toHaveValue(`${TELEFONO_LABORAL_CON_REFERENCIA} - ${NOMBRE_REFERENCIA_TEL}`);
});

test('Teléfono 3 muestra solo el teléfono cuando CLIENTES.NOMBRE_REFERENCIA_TEL está vacío', async ({ page }) => {
  await abrirForm(page);

  await invocarBotonVer(page, { codCliente: COD_CLIENTE_SIN_REFERENCIA, nombreCliente: 'Cliente de prueba' });

  await expect(page.locator('#TelefonoLaboralClienteGestionado'))
    .toHaveValue(TELEFONO_LABORAL_SIN_REFERENCIA);
});
