const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Datos reales de la instancia DESARROLLO (tabla PROVEEDORES), elegidos porque:
// - CUIT_UNICO matchea exactamente un proveedor habilitado.
// - CUIT_MULTIPLE (prefijo) matchea 10 proveedores habilitados.
// - CUIT_INEXISTENTE no matchea ningun proveedor.
// - CUIT_INACTIVO matchea exactamente un proveedor con FECHA_INHABILITACION seteada.
const CUIT_UNICO = '80003485-6';
const RAZON_SOCIAL_CUIT_UNICO = 'GRUPO GONZALEZ GIMENEZ Y CIA S.A.C';
const COD_PROVEEDOR_CUIT_UNICO = '1073741827';
const CUIT_MULTIPLE = '800016';
const CUIT_INEXISTENTE = '99999999-9';
const CUIT_INACTIVO = '39741255867';
const RAZON_SOCIAL_CUIT_INACTIVO = 'JUAN CARLOS ROIKO SOLIS';

const PROVEEDOR_ROW_SELECTOR = '[data-COD_PROCESO_SISTEMA_CONTROL="100203771"]';
const CUIT_ROW_SELECTOR = '[data-COD_PROCESO_SISTEMA_CONTROL="1117412207"]';

async function abrirForm(page) {
  await abrirFormulario({
    page,
    instancia: 'DESARROLLO',
    formulario: '1002011707-ver_comprobantes_proveedores',
  });
}

// Llena CUIT, dispara blur y espera la respuesta real del webservice de resolucion
// (PROC_GET_PROVEEDORES_X_CUIT) antes de devolver el control -- evita carreras contra
// el callback asincronico que decide si autocompleta, alerta o abre el browser.
async function resolverPorCuit(page, valorCuit) {
  const espera = page.waitForResponse(
    (res) => (res.request().postData() || '').includes('PROC_GET_PROVEEDORES_X_CUIT'),
  );
  await page.locator('#CUIT').fill(valorCuit);
  await page.locator('#CUIT').blur();
  await espera;
}

function interceptarFiltrar(page) {
  let payload = null;
  page.on('request', (req) => {
    const data = req.postData();
    if (data && data.includes('getComprobanteProveedorXFiltrado')) {
      payload = data;
    }
  });
  return {
    get: () => payload,
    reset: () => {
      payload = null;
    },
  };
}

test('tildar CHECK_CUIT deshabilita CHECK_PROVEEDOR/PROVEEDOR y viceversa', async ({ page }) => {
  await abrirForm(page);

  const checkCuit = page.locator('#CHECK_CUIT');
  const checkProveedor = page.locator('#CHECK_PROVEEDOR');
  const cuit = page.locator('#CUIT');
  const proveedor = page.locator('#PROVEEDOR');

  await expect(proveedor).toBeDisabled();
  await expect(cuit).toBeDisabled();

  await page.locator('label[for="CHECK_CUIT"]').click();
  await expect(checkCuit).toBeChecked();
  await expect(cuit).toBeEnabled();
  await expect(checkProveedor).not.toBeChecked();
  await expect(proveedor).toBeDisabled();

  await page.locator('label[for="CHECK_PROVEEDOR"]').click();
  await expect(checkProveedor).toBeChecked();
  await expect(proveedor).toBeEnabled();
  await expect(checkCuit).not.toBeChecked();
  await expect(cuit).toBeDisabled();
});

test('buscar por un CUIT existente con una sola coincidencia autocompleta PROVEEDOR sin abrir modal', async ({ page }) => {
  await abrirForm(page);

  await page.locator('label[for="CHECK_CUIT"]').click();
  await resolverPorCuit(page, CUIT_UNICO);

  await expect(page.locator('#PROVEEDOR')).toHaveValue(RAZON_SOCIAL_CUIT_UNICO);
  await expect(page.locator('#modal-brw-frm')).not.toBeVisible();
  await expect(page.locator('#bsmsg-alert.show')).not.toBeVisible();
});

test('buscar por un CUIT inexistente muestra la alerta', async ({ page }) => {
  await abrirForm(page);

  await page.locator('label[for="CHECK_CUIT"]').click();
  await resolverPorCuit(page, CUIT_INEXISTENTE);

  const alerta = page.locator('#bsmsg-alert.show');
  await expect(alerta).toBeVisible();
  await expect(alerta.locator('.bsmsg-mensaje')).toContainText('No se encontró ningún proveedor con ese CUIT');
  await expect(page.locator('#PROVEEDOR')).toHaveValue('');
});

test('buscar por un CUIT con multiples coincidencias abre el browser getProveedoresXCuit', async ({ page }) => {
  await abrirForm(page);

  await page.locator('label[for="CHECK_CUIT"]').click();
  await resolverPorCuit(page, CUIT_MULTIPLE);

  const modal = page.locator('#modal-brw-frm');
  await expect(modal).toBeVisible();
  await expect(modal.locator('.modal-title')).toHaveText('Buscador de registros');

  const filas = modal.locator('#tabla-brw-abm tbody tr');
  await expect(filas).toHaveCount(10);

  const primeraFila = filas.first();
  const razonSocialEsperada = await primeraFila.locator('td').nth(2).innerText();
  const cuitEsperado = await primeraFila.locator('td').nth(3).innerText();
  await primeraFila.locator('input[type=checkbox]').check();
  await modal.getByRole('button', { name: 'Seleccionar registro' }).click();

  await expect(modal).not.toBeVisible();
  await expect(page.locator('#PROVEEDOR')).toHaveValue(razonSocialEsperada);
  await expect(page.locator('#CUIT')).toHaveValue(cuitEsperado);
});

test('click en la lupa del control CUIT sin tipear un CUIT previo abre el browser y completa PROVEEDOR y CUIT al elegir una fila', async ({ page }) => {
  await abrirForm(page);

  await page.locator('label[for="CHECK_CUIT"]').click();
  await page.locator(`${CUIT_ROW_SELECTOR} .btnbuscar`).click();

  const modal = page.locator('#modal-brw-frm');
  await expect(modal).toBeVisible();

  const primeraFila = modal.locator('#tabla-brw-abm tbody tr').first();
  const razonSocialEsperada = await primeraFila.locator('td').nth(2).innerText();
  const cuitEsperado = await primeraFila.locator('td').nth(3).innerText();
  await primeraFila.locator('input[type=checkbox]').check();
  await modal.getByRole('button', { name: 'Seleccionar registro' }).click();

  await expect(modal).not.toBeVisible();
  await expect(page.locator('#PROVEEDOR')).toHaveValue(razonSocialEsperada);
  await expect(page.locator('#CUIT')).toHaveValue(cuitEsperado);
});

test('buscar un proveedor por razon social con multiples coincidencias completa CUIT al elegir una fila del browser BrowserProveedores', async ({ page }) => {
  await abrirForm(page);

  await page.locator('label[for="CHECK_PROVEEDOR"]').click();
  await page.locator('#PROVEEDOR').fill('GRUPO');
  await page.locator(`${PROVEEDOR_ROW_SELECTOR} .btnbuscar`).click();

  const modal = page.locator('#modal-brw-frm');
  await expect(modal).toBeVisible();

  const primeraFila = modal.locator('#tabla-brw-abm tbody tr').first();
  const razonSocialEsperada = await primeraFila.locator('td').nth(1).innerText();
  const cuitEsperado = await primeraFila.locator('td').nth(4).innerText();
  await primeraFila.locator('input[type=checkbox]').check();
  await modal.getByRole('button', { name: 'Seleccionar registro' }).click();

  await expect(modal).not.toBeVisible();
  await expect(page.locator('#PROVEEDOR')).toHaveValue(razonSocialEsperada);
  await expect(page.locator('#CUIT')).toHaveValue(cuitEsperado);
});

test('filtrar comprobantes tras resolver el proveedor por CUIT devuelve los mismos resultados que resolverlo por razon social', async ({ page }) => {
  await abrirForm(page);
  const filtrarReq = interceptarFiltrar(page);

  // Resuelve via CHECK_CUIT
  await page.locator('label[for="CHECK_CUIT"]').click();
  await resolverPorCuit(page, CUIT_UNICO);
  await expect(page.locator('#PROVEEDOR')).toHaveValue(RAZON_SOCIAL_CUIT_UNICO);

  await page.locator('#FILTRAR').click();
  await expect.poll(filtrarReq.get).toContain(`COD_PROVEEDOR_ENTRA=${COD_PROVEEDOR_CUIT_UNICO}`);
  const payloadViaCuit = filtrarReq.get();
  filtrarReq.reset();

  // Vuelve a resolver el MISMO proveedor via CHECK_PROVEEDOR (razon social)
  await page.locator('label[for="CHECK_PROVEEDOR"]').click();
  await page.locator('#PROVEEDOR').fill('GRUPO GONZALEZ');
  await page.locator(`${PROVEEDOR_ROW_SELECTOR} .btnbuscar`).click();
  await expect(page.locator('#PROVEEDOR')).toHaveValue(RAZON_SOCIAL_CUIT_UNICO);

  await page.locator('#FILTRAR').click();
  await expect.poll(filtrarReq.get).toContain(`COD_PROVEEDOR_ENTRA=${COD_PROVEEDOR_CUIT_UNICO}`);
  const payloadViaRazonSocial = filtrarReq.get();

  expect(payloadViaRazonSocial).toBe(payloadViaCuit);
});

test('buscar por el CUIT de un proveedor inactivo lo resuelve igual que uno activo', async ({ page }) => {
  await abrirForm(page);

  await page.locator('label[for="CHECK_CUIT"]').click();
  await resolverPorCuit(page, CUIT_INACTIVO);

  await expect(page.locator('#PROVEEDOR')).toHaveValue(RAZON_SOCIAL_CUIT_INACTIVO);
  await expect(page.locator('#modal-brw-frm')).not.toBeVisible();
  await expect(page.locator('#bsmsg-alert.show')).not.toBeVisible();
});

test('click en el boton de limpiar del control CUIT deja CUIT y PROVEEDOR vacios', async ({ page }) => {
  await abrirForm(page);

  await page.locator('label[for="CHECK_CUIT"]').click();
  await resolverPorCuit(page, CUIT_UNICO);
  await expect(page.locator('#PROVEEDOR')).toHaveValue(RAZON_SOCIAL_CUIT_UNICO);

  await page.locator(`${CUIT_ROW_SELECTOR} .btnlimpiar`).click();

  await expect(page.locator('#CUIT')).toHaveValue('');
  await expect(page.locator('#PROVEEDOR')).toHaveValue('');
});
