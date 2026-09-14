const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '100384967-funeraria_des_fin';

// Servicios reales de PLENITEST sin observacion de destino final guardada
// (SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL IS NULL, verificado contra la instancia real).
// Dos codigos distintos: uno se usa solo para el chequeo de "vacio" (nunca se escribe en el),
// el otro para el round-trip de guardado/recarga (queda con texto de prueba tras correr el spec).
const COD_SERVICIO_SEPELIO_VACIO = '190698';
// 60646 ya tiene destino final cargado (COD_ENTIDAD_DESTINO, mismo servicio usado como fixture
// conocido por formulario_servicio_sepelios.spec.js) -- necesario para que guardarF() en
// FORM_SCRIPTS.js pueda mandar un ENTIDAD/fechas validos junto con OBSERVACIONES_DF; un servicio
// completamente en blanco (sin destino final nunca guardado, ej. 190697) hace que Insertar_Dest_Final
// devuelva codError 999 "input string was not in a correct format" -- bug preexistente del guardado
// general del formulario al omitir esos parametros opcionales, no relacionado con este change.
const COD_SERVICIO_SEPELIO_PARA_GUARDAR = '60646';

// FORM_ONLOAD.js resuelve el servicio actual via WebserviceJKMT.Sesion.obtener("PCOD_SERVICIO_SEPELIO", ...),
// que pega contra /sesiones/obtenerSesion (sesion server-side) -- NO lee querystring directamente
// (confirmado con un spec de debug: el mismo query param ?COD_SERVICIO_SEPELIO=X en la URL deja
// #lblCodSerSep vacio). Sembrar la sesion antes de navegar, mismo patron que crm_paso3.spec.js
// (/sesiones/guardarSesion).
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

test('el texto cargado en Observaciones persiste al guardar y recargar el formulario', async ({ page }) => {
  const texto = `Observacion de prueba playwright ${COD_SERVICIO_SEPELIO_PARA_GUARDAR}`;

  await abrirServicio(page, COD_SERVICIO_SEPELIO_PARA_GUARDAR);
  await page.locator('#txtObsDestFin').fill(texto);

  const [respuestaGuardado] = await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Dest_Final')),
    page.getByRole('button', { name: /Guardar Cambios/i }).click(),
  ]);
  const cuerpoGuardado = await respuestaGuardado.json();
  expect(cuerpoGuardado.codError).toBe(0);

  await abrirServicio(page, COD_SERVICIO_SEPELIO_PARA_GUARDAR);
  await expect(page.locator('#txtObsDestFin')).toHaveValue(texto);
});

test('un servicio sin observacion guardada muestra el control de Observaciones vacio', async ({ page }) => {
  await abrirServicio(page, COD_SERVICIO_SEPELIO_VACIO);
  await expect(page.locator('#txtObsDestFin')).toHaveValue('');
});
