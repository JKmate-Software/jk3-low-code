const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = 'crm_ventas';

// Ver openspec/changes/quitar-hardcodeo-resumen-crm-ventas: el panel de resumen que encabeza la
// grilla de ventas del vendedor (control HTMLBOX CONTROL_FORM_1117410860) mostraba 3 valores
// hardcodeados (Venta/En mora/Comisiones en mora) sin ningun calculo real detras. Este spec
// verifica que ya no se muestran esos valores fijos y que en su lugar aparece el aviso de
// "calculo no disponible", y que la grilla de contratos (que si es dinamica) sigue funcionando.

test('el panel de resumen no muestra valores hardcodeados y avisa que el calculo no esta disponible', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const panel = page.locator('#CONTROL_FORM_1117410860');
  await expect(panel).toBeVisible();

  const texto = await panel.innerText();

  expect(texto).toContain('Venta:');
  expect(texto).toContain('En mora:');
  expect(texto).toContain('Comisiones en mora:');
  expect(texto).toContain('Cálculo no disponible: funcionalidad en desarrollo.');

  // Los valores que estaban hardcodeados no deben volver a aparecer.
  expect(texto).not.toContain('$390,213');
  expect(texto).not.toContain('$3,725');
});

test('la grilla de contratos del vendedor sigue cargando via cargarVentas()', async ({ page }) => {
  const respuestaContratos = page.waitForResponse((res) => {
    const postData = res.request().postData();
    return !!postData
      && postData.includes('_nombreMetodo_=PROC_GET_CONTRATOS_VENDEDOR_CRM')
      && res.status() === 200;
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  // BUSCARVENTA_KEYUP dispara cargarVentas() con un debounce de 300ms - forzamos un keyup
  // (sin depender de que el usuario logueado tenga un vendedor por defecto) tipeando y
  // borrando un caracter en el buscador.
  const buscador = page.locator('#BUSCARVENTA');
  await buscador.click();
  await buscador.pressSequentially(' ');
  await buscador.press('Backspace');

  await respuestaContratos;

  const contenedor = page.locator('#contenedor-ventas');
  const texto = (await contenedor.innerText()).trim();

  // Segun cargarVentas(): o rindio al menos una tarjeta de contrato, o el mensaje explicito
  // de "no hay ventas" - cualquiera de los dos confirma que la llamada se proceso sin romperse.
  const tieneContratos = await contenedor.locator('.contenedor-agenda-det').count() > 0;
  const sinVentas = texto.includes('No tiene ventas cerradas');

  expect(tieneContratos || sinVentas).toBeTruthy();
});

// Ver openspec/changes/dm-agregar-filtro-fechas-crm-ventas: se agrega un filtro de rango de
// fechas sobre FECHA_EMISION para la grilla de contratos del vendedor. Los controles se llaman
// FILTRO_FECHA_DESDE/FILTRO_FECHA_HASTA (no FECHA_DESDE/FECHA_HASTA a secas - esos IDs quedaron
// reservados por un intento anterior descartado del mismo formulario y el compilador los ignora
// silenciosamente); los parametros que se envian al webservice si se llaman FECHA_DESDE/
// FECHA_HASTA, tal cual estan registrados en PROC_GET_CONTRATOS_VENDEDOR_CRM. El filtro NO se
// aplica solo al completar las fechas: recien se dispara al hacer click en el boton
// APLICARFILTROFECHA (evento click -> cargarVentas()).

test('completar el rango de fechas no dispara la recarga por si solo', async ({ page }) => {
  const llamadas = [];
  page.on('request', (req) => {
    const postData = req.postData();
    if (postData && postData.includes('_nombreMetodo_=PROC_GET_CONTRATOS_VENDEDOR_CRM')) {
      llamadas.push(postData);
    }
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await page.waitForTimeout(1000);
  const llamadasTrasCarga = llamadas.length;

  await page.locator('#FILTRO_FECHA_DESDE').fill('2020-01-01');
  await page.locator('#FILTRO_FECHA_HASTA').fill('2020-12-31');
  await page.waitForTimeout(1000);

  expect(llamadas.length).toBe(llamadasTrasCarga);
});

test('click en Aplicar filtro envia FECHA_DESDE/FECHA_HASTA a PROC_GET_CONTRATOS_VENDEDOR_CRM', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await page.locator('#FILTRO_FECHA_DESDE').fill('2020-01-01');
  await page.locator('#FILTRO_FECHA_HASTA').fill('2020-12-31');

  const respuestaConFiltro = page.waitForResponse((res) => {
    const postData = res.request().postData();
    return !!postData
      && postData.includes('_nombreMetodo_=PROC_GET_CONTRATOS_VENDEDOR_CRM')
      && res.status() === 200;
  });

  await page.locator('#APLICARFILTROFECHA').click();

  const respuesta = await respuestaConFiltro;
  const postData = respuesta.request().postData();

  expect(postData).toContain('FECHA_DESDE=2020-01-01');
  expect(postData).toContain('FECHA_HASTA=2020-12-31');
});

test('con el rango de fechas vacio no se envian FECHA_DESDE/FECHA_HASTA y la grilla sigue igual que antes', async ({ page }) => {
  const respuestaSinFiltro = page.waitForResponse((res) => {
    const postData = res.request().postData();
    return !!postData
      && postData.includes('_nombreMetodo_=PROC_GET_CONTRATOS_VENDEDOR_CRM')
      && res.status() === 200;
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  // Mismo mecanismo que el test anterior de la grilla: forzamos la carga vía BUSCARVENTA sin
  // tocar los controles de fecha (quedan en su valor por defecto, vacío).
  const buscador = page.locator('#BUSCARVENTA');
  await buscador.click();
  await buscador.pressSequentially(' ');
  await buscador.press('Backspace');

  const respuesta = await respuestaSinFiltro;
  const postData = respuesta.request().postData();

  // El JS omite la clave por completo cuando el control está vacío (no manda "" ni null).
  expect(postData).not.toContain('FECHA_DESDE=');
  expect(postData).not.toContain('FECHA_HASTA=');

  const contenedor = page.locator('#contenedor-ventas');
  const texto = (await contenedor.innerText()).trim();
  const tieneContratos = await contenedor.locator('.contenedor-agenda-det').count() > 0;
  const sinVentas = texto.includes('No tiene ventas cerradas');

  expect(tieneContratos || sinVentas).toBeTruthy();
});
