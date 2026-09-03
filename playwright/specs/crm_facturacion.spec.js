const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = 'crm_facturacion';

// Precarga de Comercializadora (macro CRMCOMERDF) en el paso de Facturacion del alta de
// contrato CRM - ver openspec/changes/precargar-comercializadora-default-crm-facturacion.
//
// El control COD_COMERCIALIZADORA (SELECT AJAX) no depende del stepper (cod_pre_contrato en
// sesion) - precargarComercializadoraPorDefecto() se dispara en FORM_ONLOAD sin condicionarse
// a eso, asi que se puede ejercitar navegando directo a /abm/crm_facturacion.

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

test('precarga la Comercializadora desde la macro CRMCOMERDF cuando el campo esta vacio', async ({ page }) => {
  // No hardcodeamos el codigo/nombre esperado: los tomamos de la respuesta real del
  // backend para no atar el test a un valor de configuracion que puede cambiar. Lo que
  // este test valida es el contrato "lo que devuelve el backend es lo que termina
  // seleccionado en pantalla", no un valor de negocio puntual.
  const respuestaMacro = page.waitForResponse(res =>
    bodyIncluyeMetodo(res.request().postData(), 'PROC_GET_CONFIG_GENERAL_X_MACRO') && res.status() === 200
  );
  const respuestaComercializadora = page.waitForResponse(res =>
    bodyIncluyeMetodo(res.request().postData(), 'ws_comercializadora_x_cod') && res.status() === 200
  );

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const macroJson = await (await respuestaMacro).json();
  const filaMacro = macroJson?.resultado?.Table?.[0];

  test.skip(!filaMacro || filaMacro.VALOR_ENTERO == null,
    'La macro CRMCOMERDF no tiene VALOR_ENTERO cargado en esta instancia - no hay nada que precargar para ejercitar este escenario.');

  const comercializadoraJson = await (await respuestaComercializadora).json();
  const filaComercializadora = comercializadoraJson?.resultado?.Table?.[0];

  test.skip(!filaComercializadora,
    `ws_comercializadora_x_cod no devolvio ninguna fila para COD_ENTIDAD=${filaMacro.VALOR_ENTERO} - la comercializadora configurada en CRMCOMERDF no existe/esta inactiva.`);

  await expect(page.locator('#COD_COMERCIALIZADORA')).toHaveValue(String(filaComercializadora.COD_ENTIDAD));
  await expect(page.locator('#COD_COMERCIALIZADORA_JKSEARCH')).toHaveValue(filaComercializadora.NOMBRE);
});

test('deja la Comercializadora vacia cuando la macro CRMCOMERDF no tiene valor', async ({ page }) => {
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_CONFIG_GENERAL_X_MACRO')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  // Le damos tiempo a la cadena de precarga (que en este escenario no deberia hacer nada
  // mas alla del primer llamado) para terminar de resolver antes de afirmar el estado final.
  await page.waitForTimeout(1500);

  await expect(page.locator('#COD_COMERCIALIZADORA')).toHaveValue('');
  await expect(page.locator('#COD_COMERCIALIZADORA_JKSEARCH')).toHaveValue('');
  // No afirmamos "cero pageerrors": este sitio ya tiene un "$ is not defined" preexistente
  // e independiente de este change (se reproduce igual en formularios sin tocar, ej.
  // crm_inicio) - lo que este escenario tiene que probar es que nuestra funcion no agrega
  // un error visible para el usuario, no que la pagina este 100% libre de ruido ajeno.
  await expect(page.locator('#bsmsg-alert')).not.toBeVisible();
});

test('no pisa una Comercializadora elegida a mano mientras la precarga todavia esta resolviendo', async ({ page }) => {
  const COD_MACRO = 1073742635;
  const NOMBRE_MACRO = 'ATALAYA DE INMUEBLES (precarga)';
  const COD_MANUAL = 1073742596;
  const NOMBRE_MANUAL = 'AUTOMOVIL SUPPLI (elegida a mano)';

  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();

    if (bodyIncluyeMetodo(postData, 'PROC_GET_CONFIG_GENERAL_X_MACRO')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({
          resultado: { Table: [{ MACRO: 'CRMCOMERDF', VALOR_ENTERO: COD_MACRO }] },
          codError: 0, error: '', tipo: 'dataset',
        }),
      });
      return;
    }

    if (bodyIncluyeMetodo(postData, 'ws_comercializadora_x_cod')) {
      // Demoramos la respuesta a proposito para simular que el usuario alcanza a elegir
      // a mano ANTES de que esta segunda llamada de la precarga resuelva (Decision 3 de
      // design.md - el guard se re-chequea justo antes de selectItem).
      await new Promise((resolve) => setTimeout(resolve, 1200));
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({
          resultado: { Table: [{ COD_ENTIDAD: COD_MACRO, NOMBRE: NOMBRE_MACRO }] },
          codError: 0, error: '', tipo: 'dataset',
        }),
      });
      return;
    }

    await route.continue();
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  // La primera llamada (macro) ya deberia haber resuelto rapido; justo despues, y antes de
  // que la segunda (demorada) responda, simulamos la seleccion manual del usuario llamando
  // a la misma API que usa el widget cuando el usuario elige una opcion del dropdown.
  await page.waitForTimeout(300);
  await page.evaluate(({ cod, nombre }) => {
    JKSelectInstances['COD_COMERCIALIZADORA'].selectItem(cod, nombre);
  }, { cod: COD_MANUAL, nombre: NOMBRE_MANUAL });

  await expect(page.locator('#COD_COMERCIALIZADORA')).toHaveValue(String(COD_MANUAL));

  // Esperamos a que la respuesta demorada de ws_comercializadora_x_cod termine de resolver
  // y confirmamos que la seleccion manual del usuario sigue intacta (no se piso).
  await page.waitForTimeout(1500);

  await expect(page.locator('#COD_COMERCIALIZADORA')).toHaveValue(String(COD_MANUAL));
  await expect(page.locator('#COD_COMERCIALIZADORA_JKSEARCH')).toHaveValue(NOMBRE_MANUAL);
});
