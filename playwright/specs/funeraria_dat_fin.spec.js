const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '100384966-funeraria_dat_fin';

// Extintos reales de PLENITEST (EXTINTOS.ALTURA_CM IS NULL, verificado contra la instancia real).
// Dos codigos distintos: uno se usa solo para el chequeo de "vacio" (nunca se escribe en el),
// el otro para el round-trip de guardado/recarga (queda con ALTURA_CM de prueba tras correr el spec).
const COD_EXTINTO_VACIO = '72296';
const COD_EXTINTO_PARA_GUARDAR = '72295';

// FORM_ONLOAD.js resuelve el extinto actual via WebserviceJKMT.Sesion.obtener("PCOD_EXTINTO", ...),
// que pega contra /sesiones/obtenerSesion (sesion server-side) -- sembrar la sesion antes de
// navegar, mismo patron que funerariaDestinoFinal.spec.js / crm_paso3.spec.js.
async function sembrarExtintoSeleccionado(page, baseUrl, codExtinto) {
  await page.request.post(`${baseUrl}/sesiones/guardarSesion`, {
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    data: `index=PCOD_EXTINTO&data=${codExtinto}&_external_=0`,
  });
}

// cargarDatosFin() (FORM_SCRIPTS.js) es una llamada async SEPARADA que dispara recien despues de
// que #lblCodExt ya tiene valor (misma cadena de Sesion.obtener en FORM_ONLOAD.js, un paso
// despues) -- pinta txtPes/txtAlt/etc. desde la respuesta de Get_Dat_Fin. Registrar el listener
// ANTES de abrirFormulario() (no despues) para no perder la respuesta si ya llego para cuando se
// llama (mismo mecanismo que funerariaDestinoFinal.spec.js).
async function abrirExtinto(page, codExtinto) {
  const { baseUrl } = loadConfig(INSTANCIA);
  await sembrarExtintoSeleccionado(page, baseUrl, codExtinto);
  const cargaDatosCompleta = page.waitForResponse((resp) =>
    resp.url().includes('/webservice/wsmetodo') &&
    (resp.request().postData() || '').includes('_nombreMetodo_=Get_Dat_Fin'));
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await expect(page.locator('#lblCodExt')).toHaveValue(codExtinto, { timeout: 15000 });
  await cargaDatosCompleta;
}

test('un extinto sin altura cargada muestra el control Altura vacio', async ({ page }) => {
  await abrirExtinto(page, COD_EXTINTO_VACIO);
  await expect(page.locator('#txtAlt')).toHaveValue('');
});

test('el valor cargado en Altura persiste al guardar y reabrir la ficha', async ({ page }) => {
  const altura = '175';

  await abrirExtinto(page, COD_EXTINTO_PARA_GUARDAR);
  await page.locator('#txtAlt').fill(altura);

  const [respuestaGuardado] = await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Ext_Ficha')),
    page.getByRole('button', { name: /Guardar Cambios/i }).click(),
  ]);
  const cuerpoGuardado = await respuestaGuardado.json();
  expect(cuerpoGuardado.codError).toBe(0);

  await abrirExtinto(page, COD_EXTINTO_PARA_GUARDAR);
  await expect(page.locator('#txtAlt')).toHaveValue(altura);
});

test('un extinto sin Resolucion Sanitaria cargada muestra el control vacio', async ({ page }) => {
  await abrirExtinto(page, COD_EXTINTO_VACIO);
  await expect(page.locator('#txtResolucionSanitaria')).toHaveValue('');
});

test('el valor cargado en Resolucion Sanitaria persiste al guardar y reabrir la ficha', async ({ page }) => {
  const resolucionSanitaria = 'RS-2026-00123';

  await abrirExtinto(page, COD_EXTINTO_PARA_GUARDAR);
  await page.locator('#txtResolucionSanitaria').fill(resolucionSanitaria);

  const [respuestaGuardado] = await Promise.all([
    page.waitForResponse((resp) =>
      resp.url().includes('/webservice/wsmetodo') &&
      (resp.request().postData() || '').includes('_nombreMetodo_=Insertar_Ext_Ficha')),
    page.getByRole('button', { name: /Guardar Cambios/i }).click(),
  ]);
  const cuerpoGuardado = await respuestaGuardado.json();
  expect(cuerpoGuardado.codError).toBe(0);

  await abrirExtinto(page, COD_EXTINTO_PARA_GUARDAR);
  await expect(page.locator('#txtResolucionSanitaria')).toHaveValue(resolucionSanitaria);
});

test('el control Resolucion Sanitaria no acepta mas de 200 caracteres', async ({ page }) => {
  await abrirExtinto(page, COD_EXTINTO_VACIO);
  await expect(page.locator('#txtResolucionSanitaria')).toHaveAttribute('maxlength', '200');
});
