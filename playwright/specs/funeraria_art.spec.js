// Spec puntual (escape hatch, design D5) para fl-pesificar-articulos-sepelio-uf (task 7.2).
//
// El boton "Agregar Plan" (#btnAgregar, handler
// JK3-ADA/Forms/100384964-funeraria_art/eventos/100384964-10038222-BTNAGREGAR_CLICK.js) ejecuta
// de forma real el webservice Insertar_Art_Sep_Plan (alta masiva de articulos por plan de venta
// modelo) -- la via que ahora pesifica segun COD_MONEDA del plan (PROC_INSERT_ART_SSEP_X_PLA_MOD2).
// El ritual generico nunca lo clickea (no muta datos por diseno), asi que el paso "agregar por
// plan" no se puede inferir desde el DOM inicial: eso es lo que justifica este spec puntual.
//
// A nivel SMOKE (el formulario abre y responde sin error): solo se verifica que el click no
// produzca error de consola ni 5xx, mockeando el webservice para no mutar datos reales en
// DESARROLLO en cada corrida. NUNCA se verifica aca que la moneda/cotizacion guardada sea
// correcta -- eso sigue siendo verificacion manual (ver tasks.md 8.2).
//
// `100384964-funeraria_art` queda tambien en el manifiesto: el generico cubre la vista por
// defecto y este spec el flujo de "Agregar Plan". La doble ejecucion esta declarada en la entrada
// del formulario en playwright/formularios.json (campo `specPuntual`).

const { test, expect } = require('@playwright/test');
const { abrirFormulario, entornoActivo } = require('../helpers/login');
const { observarErrores } = require('../helpers/smoke');

const FORMULARIO = '100384964-funeraria_art';

// COD_SERVICIO_SEPELIO real de DESARROLLO sin articulos cargados (CANT_ART=0), para que
// BTNAGREGAR_CLICK tome la rama directa a agregarArticulosPlan() sin el BSConfirmAsync de
// "el detalle ya tiene articulos" (elegido con:
//   SELECT FIRST 5 S.COD_SERVICIO_SEPELIO,
//     (SELECT COUNT(*) FROM SERVICIO_SEPELIO_ARTICULOS A WHERE A.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO AND COALESCE(A.ANULADO,0)=0) AS CANT_ART
//   FROM SERVICIO_SEPELIO S ORDER BY S.COD_SERVICIO_SEPELIO DESC
// ). servicioSepelioPermiteCambios() (FORM_SCRIPTS.js) siempre devuelve true hoy, no bloquea.
const COD_SERVICIO_SEPELIO = '190697';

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
    data: `index=${index}&data=${encodeURIComponent(typeof valor === 'string' ? valor : JSON.stringify(valor))}&_external_=0`,
  });
}

async function abrirFunerariaArt(page) {
  const { baseUrl } = entornoActivo();
  // FORM_ONLOAD.js resuelve el servicio con WebserviceJKMT.Sesion.obtener("PCOD_SERVICIO_SEPELIO", ...)
  await sembrarSesion(page, baseUrl, 'PCOD_SERVICIO_SEPELIO', COD_SERVICIO_SEPELIO);
  await abrirFormulario({ page, formulario: FORMULARIO });
}

test('Agregar Plan responde sin error de consola ni 5xx (smoke)', async ({ page }) => {
  const { erroresConsola, respuestas500 } = observarErrores(page);

  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';
    const esMetodo = (nombre) => postData.includes(`_nombreMetodo_=${nombre}`);
    if (esMetodo('Insertar_Art_Sep_Plan')) {
      await route.fulfill(respuestaDataset([{ RESULTADO: 0, MENSAJE_ERROR: '' }]));
      return;
    }
    await route.continue();
  });

  await abrirFunerariaArt(page);

  // #ddlPlan/#ddlConVen son SELECT AJAX (mismo widget que llamada_art): el handler lee el valor
  // real con $(...).val() sobre el <select> oculto, asi que alcanza con setearlo ahi directo --
  // el valor en si no importa, Insertar_Art_Sep_Plan esta mockeado sin mirar los parametros.
  await page.evaluate(() => {
    $('#ddlPlan').val('1').trigger('change');
    $('#ddlConVen').val('1').trigger('change');
  });

  await page.locator('#btnAgregar').click();
  await page.waitForLoadState('networkidle');

  expect(respuestas500).toEqual([]);
  expect(erroresConsola).toEqual([]);
});
