const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '1002011661-crm_paso3';
const COD_PROCESO_SISTEMA = '1002011661';

// crm_paso3 (paso 3 "Beneficiarios" del wizard CRM: crm_paso1 -> crm_paso2 -> crm_paso3) depende
// enteramente de la variable de sesion server-side 'planSeleccionado' (armada normalmente por
// crm_paso1/crm_paso2, con cod_configuracion adentro) y, para pintar el carrusel de
// beneficiarios, tambien de 'grupoFamiliarDatos' (edad de cada integrante) - sin ellas la
// pantalla se queda colgada en "...Cargando informacion en pantalla..." o tira un BSAlert de
// "No se encontro esta variable de sesion" y nunca renderiza el carrusel. Como crm_paso1 no
// esta checkeado out en este workspace y no hay forma de reanudar el wizard desde la UI, estos
// tests siembran esas dos variables de sesion directamente contra los endpoints reales
// /sesiones/guardarSesion, usando datos REALES de un COD_CONFIGURACION de prueba (ver
// credenciales.porFormulario["1002011661-crm_paso3"].COD_CONFIGURACION en
// playwright/local/DESARROLLO.json, override opcional: env var COD_CONFIGURACION_TEST). Ese
// COD_CONFIGURACION necesita tener al menos un beneficiario ya cargado via
// ws_crm_listar_beneficiarios_plan_ (lo que arma paso2 al cotizar).
//
// IMPORTANTE: 'ws_crm_agregar_beneficiario' (el guardado real) SIEMPRE se intercepta con
// page.route en estos tests - nunca lo dejamos pegar contra el backend real, para no escribir
// filas de prueba en PRE_CONFIG_CLIENTE de un COD_CONFIGURACION que puede ser real. Lo que se
// verifica es el payload saliente, no el efecto en la base.
function obtenerCodConfiguracionTest() {
  if (process.env.COD_CONFIGURACION_TEST) return process.env.COD_CONFIGURACION_TEST;
  const config = loadConfig(INSTANCIA);
  const override = config.credenciales?.porFormulario?.[FORMULARIO];
  return override?.COD_CONFIGURACION || '';
}

const COD_CONFIGURACION_TEST = obtenerCodConfiguracionTest();

async function llamarWsmetodo(page, baseUrl, body) {
  const res = await page.request.post(`${baseUrl}/webservice/wsmetodo`, {
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    data: `${body}&_COD_PROCESO_SISTEMA_=${COD_PROCESO_SISTEMA}&_external_=0`,
  });
  return (await res.json()).resultado.Table;
}

async function sembrarSesion(page, baseUrl, index, valor) {
  await page.request.post(`${baseUrl}/sesiones/guardarSesion`, {
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    data: `index=${index}&data=${encodeURIComponent(typeof valor === 'string' ? valor : JSON.stringify(valor))}&_external_=0`,
  });
}

function fechaNacimientoParaEdad(edad) {
  const hoy = new Date();
  return `${hoy.getFullYear() - edad}-${String(hoy.getMonth() + 1).padStart(2, '0')}-${String(hoy.getDate()).padStart(2, '0')}`;
}

// Arma planSeleccionado + grupoFamiliarDatos a partir de beneficiarios reales de
// COD_CONFIGURACION_TEST (o una lista sintetica, para el escenario de duplicados que necesita
// un segundo integrante que esta config real no tiene) y navega a /abm/crm_paso3.
async function abrirPaso3ConSesion(page, { armarBeneficiarios } = {}) {
  const cfg = loadConfig(INSTANCIA);

  const beneficiariosReales = await llamarWsmetodo(page, cfg.baseUrl,
    `COD_CONFIG=${COD_CONFIGURACION_TEST}&_nombreMetodo_=ws_crm_listar_beneficiarios_plan_`);
  test.skip(beneficiariosReales.length === 0,
    `ws_crm_listar_beneficiarios_plan_ no devolvio beneficiarios para COD_CONFIGURACION=${COD_CONFIGURACION_TEST} - el fixture de prueba ya no es valido en esta instancia.`);

  const codMonedaPrincipal = (await llamarWsmetodo(page, cfg.baseUrl,
    '_nombreMetodo_=getMonedaPrincipal'))[0].COD_MONEDA;

  const beneficiarios = armarBeneficiarios ? await armarBeneficiarios(page, beneficiariosReales) : beneficiariosReales;

  await sembrarSesion(page, cfg.baseUrl, 'planSeleccionado', {
    cod_configuracion: Number(COD_CONFIGURACION_TEST),
    cod_producto: beneficiarios[0].COD_PRODUCTO,
    monto_plan: beneficiarios[0].IMPORTE,
    nombre_plan: 'PLAN DE PRUEBA (Playwright E2E)',
    cod_Plantilla: 0,
    codModalidadCobranza: 0,
    // Tiene que matchear la moneda principal real: si no coincide, un branch de formateo de
    // moneda en obtenerSessiones() revienta con un TypeError (accede a .COTIZACION de un
    // elemento que no encuentra) y aborta en silencio el resto del onload -el carrusel nunca
    // se termina de armar.
    codMoneda: codMonedaPrincipal,
    codSucursal: 0,
  });

  const grupoFamiliarDatos = [...beneficiarios]
    .sort((a, b) => a.ORDEN - b.ORDEN)
    .map((b) => ({ orden: b.ORDEN, codigoParentesco: b.COD_CATEGORIA_AFILIADO, parentesco: b.CATEGORIA_AFILIADO, edad: b.EDAD }));
  await sembrarSesion(page, cfg.baseUrl, 'grupoFamiliarDatos', grupoFamiliarDatos);

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  // El carrusel tarda un momento en terminar de armarse tras la cadena de webservices del
  // onload (ver comentario de arriba) - esperamos a que el primer input de documento este
  // realmente en el DOM en vez de un timeout fijo.
  await page.locator('#NRO_DOCUMENTO0').first().waitFor({ state: 'attached', timeout: 15000 });

  return beneficiarios;
}

// Completa los campos obligatorios de UN integrante del carrusel que no son NRO_DOCUMENTO (para
// aislar la validacion de documento del resto de validarDatos()). Descubierto empiricamente
// contra esta instancia (macro CRMDOMICIL="SOLO_PROVINCIA" + precompilador PRJ_FUTURO activo):
// apellido/nombre/tipo de documento/fecha de nacimiento (edad exacta)/genero/telefono
// movil/email son obligatorios para cualquier integrante; persona y telefono de referencia solo
// se piden para el integrante 0 (el template los renderiza solo para `i == 0`, ver
// FORM_SCRIPTS.js ~linea 2536).
async function llenarCamposComunesIntegrante(page, i, edad) {
  await page.locator(`#APELLIDO${i}`).fill(`Apellido Prueba ${i}`);
  await page.locator(`#NOMBRE${i}`).fill(`Nombre Prueba ${i}`);
  await page.locator(`#TIPO_DOCUMENTO${i}`).selectOption({ index: 1 });
  await page.locator(`#FECHA_NACIMIENTO${i}`).fill(fechaNacimientoParaEdad(edad));
  await page.evaluate((idx) => JKSelectInstances[`GENERO${idx}`].selectItem('Masculino', 'Masculino'), i);
  await page.locator(`#TELEFONO_MOVIL${i}`).fill('0981123456');
  await page.locator(`#EMAIL${i}`).fill(`prueba${i}@example.com`);
  if (i === 0) {
    await page.locator('#PERSONA_REFERENCIA0').fill('Referencia Prueba');
    await page.locator('#TELEFONO_REFERENCIA0').fill('0981000000');
  }
}

function alertaVisible(page) {
  return page.locator('#bsmsg-alert');
}

test.beforeEach(async () => {
  test.skip(!COD_CONFIGURACION_TEST,
    `Falta COD_CONFIGURACION en playwright/local/${INSTANCIA}.json (credenciales.porFormulario["${FORMULARIO}"]), o la env var COD_CONFIGURACION_TEST`);
});

test('el input de NRO_DOCUMENTO descarta espacios en blanco tipeados o pegados', async ({ page }) => {
  await abrirPaso3ConSesion(page);

  const input = page.locator('#NRO_DOCUMENTO0').first();

  // Tipear solo espacios -> el input queda vacio (no se inserta ningun espacio).
  await input.click();
  await page.keyboard.type('   ');
  await expect(input).toHaveValue('');

  // Pegar un valor con espacios -> quedan solo los caracteres, sin espacios.
  await input.evaluate((el, valor) => {
    el.value = valor;
    el.dispatchEvent(new Event('input', { bubbles: true }));
  }, ' 123 456 ');
  await expect(input).toHaveValue('123456');
});

test('un NRO_DOCUMENTO de solo espacios se trata como campo vacio y no permite continuar', async ({ page }) => {
  await abrirPaso3ConSesion(page);

  // Completamos apellido/nombre/tipo de documento para aislar la validacion de NRO_DOCUMENTO -
  // sin esto, validarDatos() corta antes por esos campos y nunca llegamos a evaluar el nro de
  // documento.
  await page.locator('#APELLIDO0').fill('Apellido Prueba');
  await page.locator('#NOMBRE0').fill('Nombre Prueba');
  await page.locator('#TIPO_DOCUMENTO0').selectOption({ index: 1 });

  const input = page.locator('#NRO_DOCUMENTO0').first();
  await input.click();
  await page.keyboard.type('   ');
  await expect(input).toHaveValue('');

  await page.locator('button:has-text("Siguiente")').first().click();

  // NOTA: el spec.md de este change espera literalmente el mensaje "Debe ingresar nro de
  // documento para cada persona.", pero el orden real de los chequeos en validarDatos()
  // (preexistente, no tocado por este change) evalua primero "(tipo_doc != null && nro_doc ==
  // '') || (tipo_doc == null && nro_doc != '')" (linea ~792 de FORM_SCRIPTS.js) ANTES de la
  // obligatoriedad puntual de NRO_DOCUMENTO (linea ~803) - con tipo de documento seleccionado y
  // nro de documento vacio tras el trim, el mensaje real que dispara es el de abajo. Lo que
  // este test prueba (y lo que importa del fix) es el efecto observable: el campo se trata
  // como vacio y el guardado no continua - no el string exacto de un mensaje que depende de un
  // chequeo ajeno a este change. Convendria corregir spec.md con openspec-update-change para
  // que quede fiel a este comportamiento real.
  await expect(alertaVisible(page)).toContainText('documento');
});

test('detecta un documento duplicado entre integrantes aunque uno tenga espacios perimetrales que no pasaron por el filtro de tipeo', async ({ page }) => {
  let segundoBeneficiario;

  const beneficiarios = await abrirPaso3ConSesion(page, {
    armarBeneficiarios: async (pg, reales) => {
      const base = reales[0];
      segundoBeneficiario = { ...base, ORDEN: (base.ORDEN || 1) + 1, COD_CLIENTE: base.COD_CLIENTE + 1 };
      const dosBeneficiarios = [base, segundoBeneficiario];

      // Esta config real solo tiene un beneficiario - mockeamos la respuesta de
      // ws_crm_listar_beneficiarios_plan_ para simular un segundo integrante y poder ejercitar
      // la deteccion de duplicados entre dos integrantes del carrusel.
      await pg.route('**/webservice/wsmetodo', async (route) => {
        const post = route.request().postData() || '';
        if (post.includes('_nombreMetodo_=ws_crm_listar_beneficiarios_plan_&')) {
          await route.fulfill({
            status: 200,
            contentType: 'application/json',
            body: JSON.stringify({ resultado: { Table: dosBeneficiarios }, codError: 0, error: '', tipo: 'dataset' }),
          });
          return;
        }
        await route.continue();
      });

      return dosBeneficiarios;
    },
  });

  const nroDocumentoComun = '30999888';

  // Integrante 0: completo y valido, con el documento "limpio".
  await llenarCamposComunesIntegrante(page, 0, beneficiarios[0].EDAD);
  await page.locator('#NRO_DOCUMENTO0').first().fill(nroDocumentoComun);

  // Avanzamos al integrante 1 con la flecha del carrusel (siguienteCarruselItem(), NO el boton
  // "Siguiente"): esa flecha no corre validarDatos(), asi que no hace falta que el integrante 0
  // este mas completo que lo de arriba para poder pasar al siguiente.
  await page.locator('a[href="javascript:siguienteCarruselItem()"]').click();
  await page.locator('#carrusel-item-1').waitFor({ state: 'visible' });

  await llenarCamposComunesIntegrante(page, 1, segundoBeneficiario.EDAD);

  // Mismo documento que el integrante 0, pero seteado con espacios perimetrales SIN pasar por
  // el evento 'input' (simulando un valor que llega ya con espacios por otra via, ej. un
  // autocompletado/pegado que no dispara el filtro de la task 1.1) - esto es justamente lo que
  // task 2.2 (trim() de ambos lados de la comparacion) tiene que seguir detectando.
  await page.locator('#NRO_DOCUMENTO1').first().evaluate((el, valor) => { el.value = valor; }, `  ${nroDocumentoComun}  `);

  await page.locator('button:has-text("Siguiente")').first().click();

  await expect(alertaVisible(page)).toContainText(
    'El nro de documento del cliente ya fue cargado para otro beneficiario dentro de esta solicitud.');
});

test('un integrante con documento valido sin espacios permite continuar y llega recortado al guardado (no-regresion)', async ({ page }) => {
  const beneficiarios = await abrirPaso3ConSesion(page);

  let payloadCapturado = null;
  await page.route('**/webservice/wsmetodo', async (route) => {
    const post = route.request().postData() || '';
    if (post.includes('_nombreMetodo_=ws_crm_agregar_beneficiario')) {
      payloadCapturado = post;
      // Nunca dejamos que esto pegue contra el backend real - fulfillamos una respuesta de
      // exito sintetica para no escribir una fila de prueba en PRE_CONFIG_CLIENTE.
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [{ RESULTADO: 1, MENSAJE_ERROR: '' }] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });

  await llenarCamposComunesIntegrante(page, 0, beneficiarios[0].EDAD);

  // Seteamos el valor con espacios perimetrales SIN disparar el evento 'input' (bypaseando el
  // filtro de tipeo de la task 1.1), para probar puntualmente el trim() de la task 3.1 en el
  // armado de `parametros` antes de ws_crm_agregar_beneficiario - no el filtro de ingreso, que
  // ya cubre el primer test de este archivo.
  await page.locator('#NRO_DOCUMENTO0').first().evaluate((el) => { el.value = '  30111222  '; });

  await page.locator('button:has-text("Siguiente")').first().click();

  // Con todos los campos obligatorios completos, no deberia quedar ningun alert de validacion
  // en pantalla - si algo faltara, este expect lo va a mostrar en el mensaje de fallo.
  await expect(alertaVisible(page)).not.toBeVisible();

  expect(payloadCapturado).not.toBeNull();
  const parametros = new URLSearchParams(payloadCapturado);
  expect(parametros.get('NRO_DOCUMENTO')).toBe('30111222');
});
