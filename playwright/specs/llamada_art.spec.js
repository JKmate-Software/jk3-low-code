const { test, expect } = require('@playwright/test');
const { abrirFormulario, entornoActivo } = require('../helpers/login');
const { observarErrores } = require('../helpers/smoke');

const FORMULARIO = '100384996-llamada_art';

// COD_LLAMADA real de DESARROLLO: PreServicio sin convertir (COD_SERVICIO_SEPELIO IS NULL), con
// Articulos y Coberturas ya cargados (elegido con:
//   SELECT FIRST 10 CCL.COD_LLAMADA,
//     (SELECT COUNT(*) FROM CALL_CENTER_LLAMADAS_ARTICULOS A WHERE A.COD_LLAMADA = CCL.COD_LLAMADA AND COALESCE(A.ANULADO,0)=0) AS CANT_ART,
//     (SELECT COUNT(*) FROM CALL_CENTER_COBERTURAS C WHERE C.COD_LLAMADA = CCL.COD_LLAMADA) AS CANT_COB
//   FROM CALL_CENTER_LLAMADAS CCL WHERE CCL.COD_SERVICIO_SEPELIO IS NULL ORDER BY CCL.COD_LLAMADA DESC
// ) - necesario para que el resto del onload (cargarGrid2, etc, no tocado por este change) renderice
// sin errores contra el backend real. PROC_GET_TOTALES_ART_COB_LLAM, PROC_CANT_ART_X_SERV_CALL_LLAM,
// Control_llamada_Art_cob y Get_Art_Llamada se mockean en cada test: los valores reales de esta
// llamada no importan para ejercitar iniciarValidacion(), se fuerza lo que necesita cada escenario.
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
    data: `index=${index}&data=${encodeURIComponent(typeof valor === 'string' ? valor : JSON.stringify(valor))}&_external_=0`,
  });
}

// Mockea los webservices que consulta iniciarValidacion() (directamente o via controlCob()), para
// poder ejercitar la rama de diferencia sin depender de si los totales reales de COD_LLAMADA
// cambian con el tiempo. Todo lo demas (el resto del onload) sigue pegando contra el backend real.
async function mockearValidacion(page, { diferenciaNum, formatoLabelDistinto = false }) {
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';
    const esMetodo = (nombre) => postData.includes(`_nombreMetodo_=${nombre}`);

    if (esMetodo('PROC_CANT_ART_X_SERV_CALL_LLAM')) {
      await route.fulfill(respuestaDataset([{ RESULTADO: 0, MENSAJE: '' }]));
      return;
    }
    if (esMetodo('Control_llamada_Art_cob')) {
      await route.fulfill(respuestaDataset([]));
      return;
    }
    if (esMetodo('PROC_GET_TOTALES_ART_COB_LLAM')) {
      const diferenciaTexto = formatoLabelDistinto
        ? `USD ${Math.abs(diferenciaNum).toFixed(2)}`
        : `$ ${diferenciaNum.toFixed(2)}`;
      await route.fulfill(respuestaDataset([{
        TOTAL_ARTICULOS: '$ 100,00',
        TOTAL_COBERTURAS: '$ 100,00',
        DIFERENCIA: diferenciaTexto,
        TOTAL_ARTICULOS_NUM: 100,
        TOTAL_COBERTURAS_NUM: 100 - diferenciaNum,
        DIFERENCIA_NUM: diferenciaNum,
      }]));
      return;
    }
    if (esMetodo('Get_Art_Llamada')) {
      await route.fulfill(respuestaDataset([{ COD_ARTICULO: 'ART-TEST', ORDEN: 1 }]));
      return;
    }
    await route.continue();
  });
}

async function abrirLlamadaArt(page) {
  const { baseUrl } = entornoActivo();
  await sembrarSesion(page, baseUrl, 'COD_LLAMADA', COD_LLAMADA);
  await sembrarSesion(page, baseUrl, 'TIPO_ED', 'e');
  await abrirFormulario({ page, formulario: FORMULARIO });
}

test('sin diferencia entre Articulos y Coberturas permite continuar la conversion de PreServicio a Servicio', async ({ page }) => {
  await mockearValidacion(page, { diferenciaNum: 0 });
  await abrirLlamadaArt(page);

  await page.locator('#CONTROL_FORM_10038954').click();

  const confirmacion = page.locator('#bsmsg-confirm');
  await expect(confirmacion).toBeVisible({ timeout: 10000 });
  await expect(confirmacion.locator('.bsmsg-mensaje')).toContainText('¿Desea convertir el PreServicio a un servicio de sepelio?');
});

test('diferencia entre Articulos y Coberturas fuera de tolerancia bloquea la conversion', async ({ page }) => {
  await mockearValidacion(page, { diferenciaNum: 15.5 });
  await abrirLlamadaArt(page);

  await page.locator('#CONTROL_FORM_10038954').click();

  const alerta = page.locator('#bsmsg-alert');
  await expect(alerta).toBeVisible({ timeout: 10000 });
  await expect(alerta.locator('.bsmsg-mensaje')).toContainText('Existe una diferencia de montos entre las Coberturas y los Artículos');
});

test('un formato de moneda distinto en el label de diferencia no afecta el resultado (compara DIFERENCIA_NUM, no el texto)', async ({ page }) => {
  await mockearValidacion(page, { diferenciaNum: 0, formatoLabelDistinto: true });
  await abrirLlamadaArt(page);

  // El label queda con un formato que el viejo comparador de texto ("$ 0,00"/"$ -0,00") no
  // reconocería como "sin diferencia" -- la validación debe ignorarlo y usar DIFERENCIA_NUM.
  await expect(page.locator('#lblDiferencia')).toHaveText('USD 0.00');

  await page.locator('#CONTROL_FORM_10038954').click();

  const confirmacion = page.locator('#bsmsg-confirm');
  await expect(confirmacion).toBeVisible({ timeout: 10000 });
  await expect(confirmacion.locator('.bsmsg-mensaje')).toContainText('¿Desea convertir el PreServicio a un servicio de sepelio?');
});

// Smoke de fl-pesificar-articulos-sepelio-uf (task 7.1): "Agregar Plan" es el camino de alta
// masiva de articulos por plan de venta modelo (CONTROL_FORM_10038949_CLICK.js -> webservice
// Insertar_Art_Llamada), la via que ahora pesifica segun COD_MONEDA del plan. A nivel smoke SOLO
// se verifica que el boton responda sin error de consola ni 5xx -- nunca que la moneda/cotizacion
// guardada sea correcta (eso es verificacion manual, ver tasks.md 8.2).
test('Agregar Plan responde sin error de consola ni 5xx (smoke)', async ({ page }) => {
  const { erroresConsola, respuestas500 } = observarErrores(page);

  // Get_Art_Llamada_Plan mockeado a vacio para que artGrillaPlan.length===0 y el click handler
  // vaya directo a obtenerArticulosYInsertar() sin el BSConfirmAsync de "ya tiene articulos"
  // (ese dialogo es otro flujo de UI, fuera del alcance de este smoke puntual).
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';
    const esMetodo = (nombre) => postData.includes(`_nombreMetodo_=${nombre}`);
    if (esMetodo('Get_Art_Llamada_Plan')) {
      await route.fulfill(respuestaDataset([]));
      return;
    }
    if (esMetodo('Get_Art_Plan_Venta_Cond')) {
      await route.fulfill(respuestaDataset([
        { COD_ARTICULO: 'ART-TEST', CANTIDAD: 1, PRECIO_UNITARIO: 100, DESCUENTO_MONTO: 0 },
      ]));
      return;
    }
    if (esMetodo('Insertar_Art_Llamada')) {
      await route.fulfill(respuestaDataset([{ RESULTADO: 0, MENSAJE_ERROR: '' }]));
      return;
    }
    await route.continue();
  });

  await abrirLlamadaArt(page);

  // #ddlPlan/#ddlConVen son SELECT AJAX: JK3 los reemplaza visualmente por un input de busqueda
  // (#ddlPlan_JKSEARCH) + menu propio, pero el handler del boton lee el valor real con
  // $(...).val() sobre el <select> oculto -- alcanza con setearlo ahi directo. El valor en si no
  // importa para este smoke: los webservices de abajo estan mockeados sin mirar que
  // PCOD_PLAN_VENTA/PCOD_COND_VENTA llegaron.
  await page.evaluate(() => {
    $('#ddlPlan').val('1').trigger('change');
    $('#ddlConVen').val('1').trigger('change');
  });

  await page.locator('#CONTROL_FORM_10038949').click();
  await page.waitForLoadState('networkidle');

  expect(respuestas500).toEqual([]);
  expect(erroresConsola).toEqual([]);
});
