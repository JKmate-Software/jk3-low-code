const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1118515015-funeraria_datos_generales';

// Servicio real de PLENITEST con Tipo de Servicio cargado -- CONSULTA_SERV_SEPELIOS_FECHA2 (detrás
// de Get_Serv_Sep_Fecha) hace INNER JOIN TIPO_SERVICIO, así que cualquier servicio que aparezca ahí
// ya tiene COD_TIPO_SERVICIO no nulo. Mismo servicio ya usado como fixture real conocido por
// funerariaDestinoFinal.spec.js.
const COD_SERVICIO_SEPELIO = '60646';

// FORM_ONLOAD.js resuelve el servicio actual vía WebserviceJKMT.Sesion.obtener("PCOD_SERVICIO_SEPELIO", ...)
// -- misma sesión server-side que funerariaDestinoFinal.spec.js, no querystring.
async function sembrarServicioSeleccionado(page, baseUrl, codServicioSepelio) {
  await page.request.post(`${baseUrl}/sesiones/guardarSesion`, {
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    data: `index=PCOD_SERVICIO_SEPELIO&data=${codServicioSepelio}&_external_=0`,
  });
}

// cargarDatos() (FORM_SCRIPTS.js) es la que llama a Get_Serv_Sep_Fecha y recién ahí hace
// JKSelectInstances["ddlTipSer"].selectItem(...) con el COD_TIPO_SERVICIO/TIPO_SERVICIO real del
// servicio -- hay que esperar esa respuesta antes de mirar el control, si no todavía está vacío.
async function abrirServicio(page, codServicioSepelio) {
  const { baseUrl } = loadConfig(INSTANCIA);
  await sembrarServicioSeleccionado(page, baseUrl, codServicioSepelio);
  const datosCargados = page.waitForResponse((resp) =>
    resp.url().includes('/webservice/wsmetodo') &&
    (resp.request().postData() || '').includes('_nombreMetodo_=Get_Serv_Sep_Fecha'));
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await datosCargados;
}

// existePrecompilador() solo llama a _PRECOMPILADORES.indexOf(index) (api/apiJKMT.js) -- mismo
// mecanismo ya usado en funerariaDestinoFinal.spec.js para simular la ausencia de un precompilador
// sin depender de una segunda instancia real.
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

// change fl-bloquear-tipo-servicio-plenitud (tarea JKmate #6130).
//
// El input `#ddlTipSer_JKSEARCH` de un select ajax es SIEMPRE readonly/disabled en el markup base
// de JK3 (es de solo click, nunca de tipeo libre) -- confirmado con un spec de debug: ese atributo
// no cambia con o sin PRJ_PLENITUD, así que no sirve como señal de "bloqueado". El bloqueo real de
// JKSelectInstances[...].disabled() (skills/api/api-selectores.md) actúa sobre los botones
// `#..._JKBTNCARET` (abre el desplegable) y `#..._JKBTNCLEAN` (limpia la selección) -- confirmado
// contra la instancia real: con el bloqueo activo el caret queda `disabled` y clickearlo no abre
// `#ddlTipSer_JKMENU`; sin el bloqueo, el caret está habilitado y el click sí lo llena de opciones.
//
// PRJ_PLENITUD está activo de forma REAL en esta instancia (confirmado contra
// TABLA_PRECOMPILADORES) -- no hace falta forzarlo para el caso positivo.
test('en PRJ_PLENITUD, Tipo de Servicio queda bloqueado y sigue mostrando el valor cargado', async ({ page }) => {
  await abrirServicio(page, COD_SERVICIO_SEPELIO);

  await expect(page.locator('#ddlTipSer_JKBTNCARET')).toBeDisabled();
  await expect(page.locator('#ddlTipSer_JKBTNCLEAN')).toBeDisabled();
  await expect(page.locator('#ddlTipSer_JKSEARCH')).not.toHaveValue('');

  await page.locator('#ddlTipSer_JKBTNCARET').click({ force: true });
  await expect(page.locator('#ddlTipSer_JKMENU')).toBeEmpty();
});

test('sin PRJ_PLENITUD, Tipo de Servicio sigue editable', async ({ page }) => {
  await forzarPrecompiladores(page, []);
  await abrirServicio(page, COD_SERVICIO_SEPELIO);

  await expect(page.locator('#ddlTipSer_JKBTNCARET')).toBeEnabled();
  await expect(page.locator('#ddlTipSer_JKBTNCLEAN')).toBeEnabled();

  await page.locator('#ddlTipSer_JKBTNCARET').click();
  await expect(page.locator('#ddlTipSer_JKMENU li').first()).toBeVisible();
});
