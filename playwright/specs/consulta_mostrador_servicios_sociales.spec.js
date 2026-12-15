const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Datos reales de la instancia DESARROLLO (tablas CLIENTES / CLIENTES_ESCANEOS), elegidos porque:
// - PROC_ESCANEOS_CLIENTES(66) devuelve exactamente 1 fila con RUTA y DESCRIPCION no nulos --
//   evita el TypeError que tira el filtro de FORM_SCRIPTS.js#cargaescaneo (`el.RUTA.length`)
//   contra un escaneo con RUTA null, que sí ocurre con otros clientes de la misma tabla.
// - El precompilador PRJ_ODONTOS NO está activo en esta instancia (confirmado contra
//   TABLA_PRECOMPILADORES) -- exactamente la condición bajo la que GRDDOCUMENTOS_ONPINTARCELDA
//   devolvía undefined para toda la fila antes del fix.
const COD_CLIENTE = '66';
const DESCRIPCION_ESPERADA = 'CLI.: CAROZIN';
const RUTA_ESPERADA =
  'http://telemedicina.jakemate.net:7951/api/Files/attachments/others/F3F7ABA922DEB4BB34D8B266D936A15F.xlsx';

async function abrirForm(page) {
  await abrirFormulario({
    page,
    instancia: 'DESARROLLO',
    formulario: '1000010134-ConsultaMostradorServiciosSociales',
  });
}

// Carga el cliente directo en el campo oculto txtcodclie. El flujo real de búsqueda de cliente
// (BuscaDatos -> BrowsersJKMT.Iniciar('CONSULTA_CO_TITULAR_FILTRO', ...)) es un mecanismo aparte
// que no toca este fix -- acá interesa únicamente el renderizado de la grilla de documentos una
// vez que hay un cliente cargado.
async function cargarCliente(page, codCliente) {
  await page.evaluate((cod) => {
    $('#txtcodclie').val(cod);
  }, codCliente);
}

// Abre el form, carga el cliente y entra a la solapa "Documentos", devolviendo la única fila
// renderizada de grddocumentos -- setup común a ambos tests de este archivo.
async function abrirGrillaDocumentos(page) {
  await abrirForm(page);
  await cargarCliente(page, COD_CLIENTE);

  const espera = page.waitForResponse(
    (res) => (res.request().postData() || '').includes('escaneosClientes'),
  );
  await page.locator('#TAB_TAB_DOCU').click();
  await espera;

  const filas = page.locator('#grddocumentos tbody tr');
  await expect(filas).toHaveCount(1);
  return filas.first();
}

test('la grilla de Documentos muestra Ruta/Descripcion/Accion reales, no "undefined"', async ({ page }) => {
  const fila = await abrirGrillaDocumentos(page);

  // Orden real de columnas en el tbody renderizado (sin columna SEL: MULTISELECCION=0/BUSCADOR=0
  // en grddocumentos): ACCION, RUTA, DESCRIPCION -- el mismo orden visual del thead.
  const celdaAccion = fila.locator('td').nth(0);
  const celdaRuta = fila.locator('td').nth(1);
  const celdaDescripcion = fila.locator('td').nth(2);

  await expect(fila).not.toContainText('undefined');
  await expect(celdaRuta).toHaveText(RUTA_ESPERADA);
  await expect(celdaDescripcion).toHaveText(DESCRIPCION_ESPERADA);
  await expect(celdaAccion.locator('a')).toBeVisible();
});

test('la columna Accion abre la URL recibida directo en una ventana nueva, sin pasar por getftp', async ({ page }) => {
  const fila = await abrirGrillaDocumentos(page);
  const celdaAccion = fila.locator('td').nth(0);

  // Si verarchivo() volviera a caer en el flujo de resolución de archivo (rama PRJ_ODONTOS o el
  // getftp por defecto con FOLDER: "visaciones"), dispararía este request -- no debe pasar cuando
  // el valor ya es una URL absoluta.
  let getftpDisparado = false;
  page.on('request', (req) => {
    const data = req.postData() || '';
    if (data.includes('controlador=archivos') && data.includes('metodo=getftp')) {
      getftpDisparado = true;
    }
  });

  const [popup] = await Promise.all([
    page.waitForEvent('popup'),
    celdaAccion.locator('a').click(),
  ]);
  await popup.waitForLoadState('domcontentloaded').catch(() => {});

  expect(popup.url()).toBe(RUTA_ESPERADA);
  expect(getftpDisparado).toBe(false);

  await popup.close();
});
