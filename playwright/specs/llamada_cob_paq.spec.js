const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '100384995-llamada_cob_paq';

// Mismo COD_LLAMADA real que llamada_art.spec.js (ver ese archivo para la consulta con la que se
// eligio): PreServicio sin convertir, con Coberturas ya cargadas (CANT_COB=2) -- necesario para que
// Get_Cob_Llamada (sin mockear, backend real) devuelva al menos una fila y el click handler llegue
// a evaluar la diferencia en vez de cortar con "Por favor agregue una cobertura.".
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

// Mockea PROC_GET_TOTALES_ART_COB_LLAM (lo que ahora consulta obtenerDiferenciaTotal()) y
// Control_llamada_Art_cob (llamado por controlCob() antes de la validacion, para que no dispare su
// propio BSAlert con datos reales impredecibles). El resto de la carga (Get_Cob_Llamada,
// Get_Call_Llamadas, Get_Art_Llamada) sigue contra el backend real.
async function mockearValidacion(page, diferenciaNum) {
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';
    const esMetodo = (nombre) => postData.includes(`_nombreMetodo_=${nombre}`);

    if (esMetodo('Control_llamada_Art_cob')) {
      await route.fulfill(respuestaDataset([]));
      return;
    }
    if (esMetodo('PROC_GET_TOTALES_ART_COB_LLAM')) {
      await route.fulfill(respuestaDataset([{
        TOTAL_ARTICULOS: '$ 100,00',
        TOTAL_COBERTURAS: '$ 100,00',
        DIFERENCIA: `$ ${diferenciaNum.toFixed(2)}`,
        TOTAL_ARTICULOS_NUM: 100,
        TOTAL_COBERTURAS_NUM: 100 - diferenciaNum,
        DIFERENCIA_NUM: diferenciaNum,
      }]));
      return;
    }
    await route.continue();
  });
}

// Navega con ?ord=1: es la unica condicion bajo la cual el click de
// CONTROL_FORM_10038942_CLICK.js evalua tieneDiferenciaEnCero() en vez de solo redirigir a
// /abm/llamada_art (ver ese archivo: `if (esp === null) { location.href = "/abm/llamada_art"; }
// else { ... }`).
async function abrirLlamadaCobPaqParaValidar(page) {
  const { baseUrl } = loadConfig(INSTANCIA);
  await sembrarSesion(page, baseUrl, 'COD_LLAMADA', COD_LLAMADA);
  await sembrarSesion(page, baseUrl, 'TIPO_ED', 'e');
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await page.goto(`${baseUrl}/abm/llamada_cob_paq?ord=1`, { waitUntil: 'networkidle' });
}

test('sin diferencia entre Articulos y Coberturas permite continuar la conversion de PreServicio a Servicio', async ({ page }) => {
  await mockearValidacion(page, 0);
  await abrirLlamadaCobPaqParaValidar(page);

  await page.locator('#CONTROL_FORM_10038942').click();

  const confirmacion = page.locator('#bsmsg-confirm');
  await expect(confirmacion).toBeVisible({ timeout: 10000 });
  await expect(confirmacion.locator('.bsmsg-mensaje')).toContainText('¿Desea convertir el PreServicio a un servicio de sepelio?');
});

test('diferencia entre Articulos y Coberturas fuera de tolerancia bloquea la conversion', async ({ page }) => {
  await mockearValidacion(page, 15.5);
  await abrirLlamadaCobPaqParaValidar(page);

  await page.locator('#CONTROL_FORM_10038942').click();

  const alerta = page.locator('#bsmsg-alert');
  await expect(alerta).toBeVisible({ timeout: 10000 });
  await expect(alerta.locator('.bsmsg-mensaje')).toContainText('Existe una diferencia de montos entre las Coberturas y los Artículos');
});

test('un #hidDiferencia desactualizado no afecta la validacion: se re-consulta PROC_GET_TOTALES_ART_COB_LLAM en el momento del click', async ({ page }) => {
  await mockearValidacion(page, 0);
  await abrirLlamadaCobPaqParaValidar(page);

  // La carga inicial (cargarGrid -> cargarTotalesResumenLlamada) ya dejo el hidden en el valor
  // mockeado (0). Lo corrompemos a proposito a un valor con diferencia, simulando que otro flujo
  // no lo refresco antes del click -- con el bug viejo (leer #hidDiferencia) esto bloquearia la
  // conversion; con el fix debe re-consultar el webservice y seguir permitiendo continuar.
  await page.locator('#hidDiferencia').evaluate((el) => { el.value = '999.99'; });

  await page.locator('#CONTROL_FORM_10038942').click();

  const confirmacion = page.locator('#bsmsg-confirm');
  await expect(confirmacion).toBeVisible({ timeout: 10000 });
  await expect(confirmacion.locator('.bsmsg-mensaje')).toContainText('¿Desea convertir el PreServicio a un servicio de sepelio?');
});
