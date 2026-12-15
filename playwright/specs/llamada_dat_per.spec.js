const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '100384994-llamada_dat_per';

// Tarea JKmate #6010 / openspec change fl-llamada-dat-per-rtn-honduras-y-domicilio-retiro.
//
// Mismo COD_LLAMADA real que llamada_art.spec.js / llamada_cob_paq.spec.js: PreServicio de
// PLENITEST ya con un contrato de Prevision vinculado y un cliente cargado en "Datos del
// Difunto" -- necesario para que cargarData() (disparado por FORM_ONLOAD via
// WebserviceJKMT.Sesion.obtener('COD_LLAMADA', ...)) y el resto del onload rendericen sin
// depender de datos que este spec tendria que crear. No se mockea esa carga completa, solo lo
// puntual de cada escenario (getConfigGeneralXMacroS para los tests de label, buscarClienteBrow
// para los de seleccion de cliente).
const COD_LLAMADA = '1684';

function respuestaDataset(filas) {
  return {
    status: 200,
    contentType: 'application/json',
    body: JSON.stringify({ resultado: { Table: filas }, codError: 0, error: '', tipo: 'dataset' }),
  };
}

async function sembrarSesion(page, baseUrl, index, valor) {
  await page.request.post(`${baseUrl}/sesiones/guardarSesion`, {
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    data: `index=${index}&data=${encodeURIComponent(valor)}&_external_=0`,
  });
}

// _PRECOMPILADORES no lo declara este formulario -- lo arma un script inline del layout que le
// hace PUSH de la lista real de la instalacion (confirmado con un debug spec: un
// Object.defineProperty(writable:false) por si solo no alcanza, el array queda mutado a
// ["PRJ_HONDURAS", "PRJ_COLOMBIA", ...] igual, y como el if/else de FORM_ONLOAD.js chequea
// PRJ_COLOMBIA antes que PRJ_HONDURAS, gana la instalacion real). existePrecompilador() solo
// llama a `_PRECOMPILADORES.indexOf(index)` (api/apiJKMT.js) -- alcanza con un Proxy que
// intercepte ese unico metodo para que responda como si solo existiera la lista de prueba, sin
// importar que la instalacion real le siga agregando entradas al array subyacente.
async function forzarPrecompiladores(page, lista) {
  await page.addInitScript((valores) => {
    const real = [];
    const proxy = new Proxy(real, {
      get(target, prop, receiver) {
        if (prop === 'indexOf') {
          return (needle) => (valores.includes(needle) ? 0 : -1);
        }
        return Reflect.get(target, prop, receiver);
      },
    });
    Object.defineProperty(window, '_PRECOMPILADORES', {
      value: proxy,
      writable: false,
      configurable: false,
    });
  }, lista);
}

// Mockea getConfigGeneralXMacroS (lo que arma #lblReqDoc en el mismo bloque que lee
// existePrecompilador) para no depender de la config real de EXNRODOC de la instalacion.
async function mockearReqDoc(page, requerido) {
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';
    if (postData.includes('_nombreMetodo_=getConfigGeneralXMacroS')) {
      await route.fulfill(respuestaDataset([{ VALOR_BOOLEANO: requerido ? 1 : 0 }]));
      return;
    }
    await route.continue();
  });
}

// buscarClienteBrow (BrowsersJKMT.Iniciar) pega contra /api/browsers/buscar, no contra
// /webservice/wsmetodo (mismo mecanismo que BuscarLoteArticxDeposito en
// funerariaEgresoStock.spec.js) -- se mockea con una sola fila fija para no depender de qué
// clientes existan hoy en la instancia real.
const CLIENTE_BROWSER_TEST = {
  NRO_DOCUMENTO: '99999999',
  NOMBRE: 'JUAN TEST PRUEBA',
  COD_CLIENTE: 555555,
  APELLIDO_SOLO: 'TEST',
  APELLIDO_MATERNO_SOLO: 'PRUEBA',
  NOMBRE_SOLO: 'JUAN',
  NOMBRE_SOLO_DOS: '',
  TELEFONO: '',
  TELEFONO_MOVIL: '',
  CUIT: '',
  EMAIL: '',
  COD_DOMICILIO: null,
  TIPO_DOCUMENTO: 'CC',
};

async function mockearBuscarClienteBrow(page) {
  await page.route('**/api/browsers/buscar', async (route) => {
    await route.fulfill(respuestaDataset([CLIENTE_BROWSER_TEST]));
  });
}

async function abrirLlamadaDatPer(page) {
  const { baseUrl } = loadConfig(INSTANCIA);
  await sembrarSesion(page, baseUrl, 'COD_LLAMADA', COD_LLAMADA);
  await sembrarSesion(page, baseUrl, 'TIPO_ED', 'e');
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

// El wizard de este formulario bloquea el cambio de tab por click en el nav (hay un
// `$('#wizard1').on('show.bs.tab', ..., e => e.preventDefault())` en FORM_SCRIPTS.js) -- la
// unica forma soportada de avanzar es el boton "Siguiente". Con el COD_LLAMADA de prueba
// (que ya tiene Previsión resuelta) alcanzan 2 clicks para llegar a "Datos del Difunto"
// (confirmado navegando la instancia real).
async function irADatosDelDifunto(page) {
  const siguiente = page.getByRole('button', { name: 'Siguiente' });
  await siguiente.click();
  await siguiente.click();
  await expect(page.locator('#txtDomRetFin')).toBeVisible();
}

async function seleccionarPrimeraFilaDelBrowser(page) {
  const modal = page.locator('#modal-brw-frm');
  await expect(modal).toBeVisible();
  await modal.locator('#tabla-brw-abm tbody tr').first().locator('input[type=checkbox]').check();
  await modal.getByRole('button', { name: 'Seleccionar registro' }).click();
  await expect(modal).not.toBeVisible();
}

test('PRJ_HONDURAS con documento requerido muestra "RTN" en el cliente y "RTN *" en el solicitante', async ({ page }) => {
  await forzarPrecompiladores(page, ['PRJ_HONDURAS']);
  await mockearReqDoc(page, true);
  await abrirLlamadaDatPer(page);

  // Mismo patron que las variantes existentes (PRJ_MEXICO/PRJ_ARGENTINA/PRJ_COLOMBIA): en el
  // bloque "requerido" el label del Cliente nunca lleva el sufijo " *", solo el del Solicitante.
  await expect(page.locator('#lblRucCli')).toHaveText('RTN');
  await expect(page.locator('#lblRucSol')).toHaveText('RTN *');
});

test('PRJ_HONDURAS sin documento requerido muestra "RTN" sin sufijo en ambos labels', async ({ page }) => {
  await forzarPrecompiladores(page, ['PRJ_HONDURAS']);
  await mockearReqDoc(page, false);
  await abrirLlamadaDatPer(page);

  await expect(page.locator('#lblRucCli')).toHaveText('RTN');
  await expect(page.locator('#lblRucSol')).toHaveText('RTN');
});

test('seleccionar un cliente por documento en Datos del Difunto deja Domicilio Retiro editable y bloquea el resto de los campos como antes', async ({ page }) => {
  await mockearBuscarClienteBrow(page);
  await abrirLlamadaDatPer(page);
  await irADatosDelDifunto(page);

  const domicilioRetiro = page.locator('#txtDomRetFin');
  const nroDocumento = page.locator('#nro_documento_fin');
  const nombre = page.locator('#txtNomFin');

  await expect(domicilioRetiro).toBeEnabled();

  await nroDocumento.fill('99999999');
  await nroDocumento.blur();
  await seleccionarPrimeraFilaDelBrowser(page);

  await expect(domicilioRetiro).toBeEnabled();
  await expect(nroDocumento).toBeDisabled();
  await expect(nombre).toBeDisabled();
});

test('seleccionar un cliente por nombre y apellido en Datos del Difunto deja Domicilio Retiro editable', async ({ page }) => {
  await mockearBuscarClienteBrow(page);
  await abrirLlamadaDatPer(page);
  await irADatosDelDifunto(page);

  const domicilioRetiro = page.locator('#txtDomRetFin');

  // No se toca #nro_documento_fin: vaciarlo con fill('') dispara su propio evento CHANGE
  // (buscarDifunto() vía 100384994-111749811-NRO_DOCUMENTO_FIN_CHANGE.js) y abriría el mismo
  // browser por otra via, dejando un modal ya abierto antes de llegar al click de más abajo.
  // Alcanza con completar el apellido para ejercitar la entrada alternativa (el botón).
  await page.locator('#txtApePatFin').fill('TEST');

  await expect(domicilioRetiro).toBeEnabled();

  await page.getByRole('button', { name: 'Buscar por nombre y apellido' }).click();
  await seleccionarPrimeraFilaDelBrowser(page);

  await expect(domicilioRetiro).toBeEnabled();
});

test('deseleccionar el cliente (Limpiar datos) mantiene Domicilio Retiro editable y rehabilita el resto de los campos', async ({ page }) => {
  await mockearBuscarClienteBrow(page);
  await abrirLlamadaDatPer(page);
  await irADatosDelDifunto(page);

  const domicilioRetiro = page.locator('#txtDomRetFin');
  const nroDocumento = page.locator('#nro_documento_fin');

  await nroDocumento.fill('99999999');
  await nroDocumento.blur();
  await seleccionarPrimeraFilaDelBrowser(page);
  await expect(nroDocumento).toBeDisabled();

  await page.locator('#btnLimpiarExtinto').click();

  await expect(domicilioRetiro).toBeEnabled();
  await expect(nroDocumento).toBeEnabled();
});

// Tarea JKmate #6320 / openspec change fl-ocultar-botones-cliente-llamada-dat-per-plenitud.
//
// No hay test complementario para "otra instalación mantiene los botones visibles": este servidor
// de QA (PLENITEST) corre de verdad con PRJ_PLENITUD en su _PRECOMPILADORES real (confirmado:
// ["PRJ_COLOMBIA","FACT_SIN_DECIMAL","PRJ_PLENITUD"]), y el truco de forzarPrecompiladores() para
// simular otra instalación no llega a tiempo al chequeo síncrono de FORM_ONLOAD.js (aunque sí
// funciona para los tests de PRJ_HONDURAS de más arriba, que solo agregan un precompilador nuevo en
// vez de negar uno que el servidor real ya tiene). La visibilidad en instalaciones no-PLENITUD se
// validó manualmente contra la instalación real (ver proposal/tasks del change).
test('PRJ_PLENITUD oculta los botones de alta/edicion de cliente y solicitante', async ({ page }) => {
  await forzarPrecompiladores(page, ['PRJ_PLENITUD']);
  await mockearBuscarClienteBrow(page);
  await abrirLlamadaDatPer(page);

  await expect(page.locator('#btnNuevoSolicitante')).toBeHidden();
  await expect(page.locator('#btnNuevoCliente')).toBeHidden();
  await expect(page.locator('#divModDifunto')).toBeHidden();

  // divModDifunto solo se reactiva al confirmar un cliente para el difunto (botón) -- con
  // PRJ_PLENITUD el guard en CONTROL_FORM_10038922_CLICK.js debe mantenerlo oculto incluso ahí.
  await irADatosDelDifunto(page);
  const nroDocumento = page.locator('#nro_documento_fin');
  await nroDocumento.fill('99999999');
  await nroDocumento.blur();
  await seleccionarPrimeraFilaDelBrowser(page);

  await expect(page.locator('#divModDifunto')).toBeHidden();
});
