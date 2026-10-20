const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

// change fl-separar-contratos-prevision-prenecesidad (Tarea JKmate #6398).
//
// No se pudo correr este spec ni explorar en vivo contra esta instancia durante la implementacion
// (no existe playwright/local/PLENITEST.json en este checkout, y el toolchain de Playwright no esta
// instalado aca -- ver playwright/README.md). Los selectores (#GRIDPREVISION, #MODARTPREV,
// #DETARTPREV) estan confirmados contra el form.json/form.html compilado real del formulario nuevo;
// confirmar y ajustar con el toolchain real antes de dar la seccion de testing por cerrada.

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1125813955-funeraria_contratos_prevision';

// Servicio real de PLENITEST con contratos de prevision (SERVICIO_SEPELIO_ARTICULOS.COD_CONFIGURACION
// = 634671, "SOL NUEVA POR WEB"), verificado contra datos reales -- ver design.md del change.
const COD_SERVICIO_SEPELIO = '60644';
const DESCRIPCION_PREVISION = 'SOL NUEVA POR WEB';
const CANTIDAD_ARTICULOS_CUBIERTOS = 29;

// FORM_onLoad.js resuelve el servicio actual via WebserviceJKMT.Sesion.obtener("PCOD_SERVICIO_SEPELIO", ...),
// que pega contra /sesiones/obtenerSesion (sesion server-side) -- sembrar la sesion antes de navegar,
// mismo patron que funerariaDestinoFinal.spec.js / crm_paso3.spec.js.
async function sembrarServicioSeleccionado(page, baseUrl, codServicioSepelio) {
  await page.request.post(`${baseUrl}/sesiones/guardarSesion`, {
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    data: `index=PCOD_SERVICIO_SEPELIO&data=${codServicioSepelio}&_external_=0`,
  });
}

async function abrirServicio(page, codServicioSepelio) {
  const { baseUrl } = loadConfig(INSTANCIA);
  await sembrarServicioSeleccionado(page, baseUrl, codServicioSepelio);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await expect(page.locator('#lblCodSerSep')).toHaveValue(codServicioSepelio, { timeout: 15000 });
}

test('lista los contratos de prevision del servicio', async ({ page }) => {
  await abrirServicio(page, COD_SERVICIO_SEPELIO);
  const fila = page.locator('#GRIDPREVISION table tbody tr', { hasText: DESCRIPCION_PREVISION });
  await expect(fila).toHaveCount(1);
});

test('Ver detalle abre el modal con los articulos cubiertos por la configuracion de prevision', async ({ page }) => {
  await abrirServicio(page, COD_SERVICIO_SEPELIO);

  const [respuestaDetalle] = await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=PROC_LIST_ART_X_CONTR_PREV')),
    page.getByText('Detalle').first().click(),
  ]);
  const articulos = await respuestaDetalle.json();
  expect(articulos.length).toBe(CANTIDAD_ARTICULOS_CUBIERTOS);

  await expect(page.locator('#MODARTPREV')).toBeVisible();
  const filas = page.locator('#DETARTPREV table tbody tr');
  await expect(filas).toHaveCount(CANTIDAD_ARTICULOS_CUBIERTOS);
});
