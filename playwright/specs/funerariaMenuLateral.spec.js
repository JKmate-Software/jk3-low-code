const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

// change fl-separar-contratos-prevision-prenecesidad (Tarea JKmate #6398).
//
// El menu lateral de funeraria (PROC_GET_MENU_LAT_FUN, via el webservice GetMenuLateralServSep) no
// se arma desde el JS de ningun formulario puntual -- el desarrollador confirmo que se renderiza
// "arriba" dentro de cada formulario de funeraria al abrirlo desde consulta_serv_sepelio (mecanismo
// de plantilla/layout compartido, no encontrado en eventos/*.js ni en form.html de los formularios
// explorados). No se pudo confirmar el selector exacto del contenedor del menu ni correr este spec
// en vivo (no existe playwright/local/PLENITEST.json en este checkout, y el toolchain de Playwright
// no esta instalado aca -- ver playwright/README.md). Se usa un locator por texto (NOMBRE del item,
// "Contratos de Previsión") en vez de un selector de contenedor puntual -- ajustar con el toolchain
// real si el layout no expone el texto directamente como contenido visible de un link.
//
// Se abre funeraria_des_fin (item "Destino Final", ORDEN=1 -- casi siempre habilitado) como
// formulario de referencia para ver el menu renderizado; no es el formulario bajo prueba.

const INSTANCIA = 'PLENITEST';
const FORMULARIO_REFERENCIA = '100384967-funeraria_des_fin';
const TEXTO_ITEM_PREVISION = 'Contratos de Previsión';

// Servicio con TIPO_SERVICIO.CONTRATOS_PREV_UTILI = 1 (verificado contra datos reales -- mismo
// fixture que funerariaContratosPrevision.spec.js / consulta_serv_sepelio.spec.js).
const COD_SERVICIO_SEPELIO_CON_PREVISION = '60644';
// COD_SERVICIO_SEPELIO con CONTRATOS_PREV_UTILI = 0 (mismo fixture CODIGO_DISTINTOS de
// consulta_serv_sepelio.spec.js).
const COD_SERVICIO_SEPELIO_SIN_PREVISION = '60647';

async function sembrarServicioSeleccionado(page, baseUrl, codServicioSepelio) {
  await page.request.post(`${baseUrl}/sesiones/guardarSesion`, {
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    data: `index=PCOD_SERVICIO_SEPELIO&data=${codServicioSepelio}&_external_=0`,
  });
}

async function abrirFormularioConServicio(page, codServicioSepelio) {
  const { baseUrl } = loadConfig(INSTANCIA);
  await sembrarServicioSeleccionado(page, baseUrl, codServicioSepelio);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_REFERENCIA });
}

test('el menu lateral incluye "Contratos de Previsión" cuando el tipo de servicio lo habilita', async ({ page }) => {
  await abrirFormularioConServicio(page, COD_SERVICIO_SEPELIO_CON_PREVISION);
  await expect(page.getByText(TEXTO_ITEM_PREVISION)).toBeVisible();
});

test('el menu lateral NO incluye "Contratos de Previsión" cuando el tipo de servicio no lo habilita', async ({ page }) => {
  await abrirFormularioConServicio(page, COD_SERVICIO_SEPELIO_SIN_PREVISION);
  await expect(page.getByText(TEXTO_ITEM_PREVISION)).toHaveCount(0);
});
