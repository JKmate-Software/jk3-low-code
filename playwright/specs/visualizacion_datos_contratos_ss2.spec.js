// ANULADO - 2026-10-06: spec desactivado a pedido del desarrollador.
// Usa loadConfig() de helpers/login.js, que ya no existe (reemplazado por entornoActivo()),
// y la llamada a nivel de modulo rompia la carga de toda la suite ("loadConfig is not a function").
// Para reactivarlo: descomentar y migrar obtenerCodConfiguracionTest() a entornoActivo().

// const { test, expect } = require('@playwright/test');
// const { abrirFormulario, loadConfig } = require('../helpers/login');

// const INSTANCIA = 'DESARROLLO';
// const FORMULARIO = '100841134-visualizacion_datos_contratos_ss2';

// // Contrato de prueba: sus integrantes principales deben tener TIPO_DOCUMENTO y NRO_DOCUMENTO
// // cargados en PRE_CONFIG_CLIENTE. Por defecto 652207 (DESARROLLO, titular "Jacinto Garcia",
// // "D.N.I. 663333444"). Override: credenciales.porFormulario["100841134-visualizacion_datos_contratos_ss2"]
// // .COD_CONFIGURACION en playwright/local/DESARROLLO.json, o la env var COD_CONFIGURACION_TEST
// // (si se usa otro contrato, ajustar tambien DOCUMENTO_TITULAR_ESPERADO).
// const COD_CONFIGURACION_DEFAULT = '652207';
// const DOCUMENTO_TITULAR_ESPERADO = process.env.DOCUMENTO_TITULAR_TEST ?? 'D.N.I. 663333444';

// function obtenerCodConfiguracionTest() {
//   if (process.env.COD_CONFIGURACION_TEST) return process.env.COD_CONFIGURACION_TEST;

//   const config = loadConfig(INSTANCIA);
//   const override = config.credenciales?.porFormulario?.[FORMULARIO];
//   return override?.COD_CONFIGURACION || COD_CONFIGURACION_DEFAULT;
// }

// const COD_CONFIGURACION_TEST = obtenerCodConfiguracionTest();

// test.beforeEach(async ({ page }) => {
//   await abrirFormulario({
//     page,
//     instancia: INSTANCIA,
//     formulario: `${FORMULARIO}?COD_CONFIGURACION=${COD_CONFIGURACION_TEST}`,
//   });
//   await expect(page.locator('#tabla_planes_principales tbody tr').first()).toBeVisible();
// });

// test('la columna "Nro documento" esta entre "Plan" e "Importe" en planes principales', async ({ page }) => {
//   const encabezados = page.locator('#tabla_planes_principales thead th:visible');
//   const textos = (await encabezados.allInnerTexts()).map(t => t.trim());

//   const indicePlan = textos.indexOf('Plan');
//   expect(indicePlan).toBeGreaterThanOrEqual(0);
//   expect(textos[indicePlan + 1]).toBe('Nro documento');
//   // Sin PRJ_COL_JDPAZ el encabezado es "Importe"; con JDPAZ, inicializarFormJardines() lo renombra a "Valor $".
//   expect(['Importe', 'Valor $']).toContain(textos[indicePlan + 2]);
// });

// test('cada fila tiene la misma cantidad de celdas que encabezados y muestra el documento del integrante', async ({ page }) => {
//   const encabezados = page.locator('#tabla_planes_principales thead th:visible');
//   const textos = (await encabezados.allInnerTexts()).map(t => t.trim());
//   const indiceDocumento = textos.indexOf('Nro documento');
//   expect(indiceDocumento).toBeGreaterThanOrEqual(0);

//   const filas = page.locator('#tabla_planes_principales tbody tr');
//   const cantidadFilas = await filas.count();
//   expect(cantidadFilas).toBeGreaterThan(0);

//   for (let i = 0; i < cantidadFilas; i++) {
//     const celdas = filas.nth(i).locator('td');
//     await expect(celdas).toHaveCount(textos.length);
//     const documento = (await celdas.nth(indiceDocumento).innerText()).trim();
//     expect(documento).not.toMatch(/null|undefined/);
//   }

//   // generarDatosContrato() pone al TITULAR en la primera fila.
//   const documentoTitular = (await filas.first().locator('td').nth(indiceDocumento).innerText()).trim();
//   expect(documentoTitular).toBe(DOCUMENTO_TITULAR_ESPERADO);
// });

// // Contrato con copias del mismo plan adicional por integrante en CONFIG_CLIENTE_SERV_ADIC_TEMP
// // (mismo COD_CONFIGURACION + ORDEN + COD_PLAN_SERVICIO_SOCIAL, distinto ORDEN_DET_CFG). Por defecto
// // 648463 (DESARROLLO): 4 integrantes con nombre cargado, "CREMACION PROMO PARQUE" cada uno.
// // Override: env var COD_CONFIGURACION_DUP_TEST. Usar un contrato con nombres cargados: con nombre
// // vacio, dos integrantes distintos con el mismo plan se ven iguales en la tabla.
// const COD_CONFIGURACION_DUP_TEST = process.env.COD_CONFIGURACION_DUP_TEST || '648463';

// test.describe('adicionales individuales', () => {
//   test.beforeEach(async ({ page }) => {
//     await abrirFormulario({
//       page,
//       instancia: INSTANCIA,
//       formulario: `${FORMULARIO}?COD_CONFIGURACION=${COD_CONFIGURACION_DUP_TEST}`,
//     });
//     await expect(page.locator('#tabla_planes_individuales tbody tr').first()).toBeVisible();
//   });

//   test('no muestra dos filas con el mismo integrante y plan', async ({ page }) => {
//     const filas = page.locator('#tabla_planes_individuales tbody tr');
//     const cantidadFilas = await filas.count();
//     const claves = [];

//     for (let i = 0; i < cantidadFilas; i++) {
//       const celdas = filas.nth(i).locator('td');
//       const nombre = (await celdas.nth(0).innerText()).trim();
//       const plan = (await celdas.nth(1).innerText()).trim();
//       claves.push(`${nombre}|${plan}`);
//     }

//     expect(new Set(claves).size).toBe(claves.length);
//   });
// });

// // Beneficiarios (CONFIG_CUOTA_PER_BENEF_TEMP) de adicionales individuales, via PROC_LIST_ADIC_IND_CONTRATO_TMP y
// // PROC_LIST_BENEF_ADIC_IND_TMP. 642731 (DESARROLLO): el integrante orden 1 tiene el plan 46 en dos filas de 38000,
// // cada una con un beneficiario -> una fila de 76000 con boton y 2 beneficiarios. 648463: sin beneficiarios
// // (650303 no sirve: no tiene cabecera en CONFIG_CUOTAS_PER_TEMP y el formulario no carga ninguna tabla).
// const COD_CONFIGURACION_BENEF_TEST = process.env.COD_CONFIGURACION_BENEF_TEST || '642731';
// const COD_CONFIGURACION_SIN_BENEF_TEST = process.env.COD_CONFIGURACION_SIN_BENEF_TEST || '648463';

// async function abrirContrato(page, codConfiguracion) {
//   await abrirFormulario({
//     page,
//     instancia: INSTANCIA,
//     formulario: `${FORMULARIO}?COD_CONFIGURACION=${codConfiguracion}`,
//   });
//   await expect(page.locator('#tabla_planes_individuales tbody tr').first()).toBeVisible();
// }

// test.describe('beneficiarios de adicionales individuales', () => {
//   test('agrupa el plan con importe sumado y abre la modal con sus beneficiarios', async ({ page }) => {
//     await abrirContrato(page, COD_CONFIGURACION_BENEF_TEST);

//     const filasConBoton = page.locator('#tabla_planes_individuales tbody tr').filter({ has: page.locator('button') });
//     await expect(filasConBoton).toHaveCount(1);

//     const importe = (await filasConBoton.first().locator('td').nth(2).innerText()).replace(/\D/g, '');
//     expect(importe).toBe('76000');

//     await filasConBoton.first().locator('button').click();
//     const modal = page.locator('#MODAL_BENEFICIARIOS');
//     await expect(modal).toBeVisible();
//     await expect(modal).toContainText('AGUERO MARICELA ELIZABETH');
//     await expect(modal).toContainText('prueba');
//     await expect(modal).toContainText('C.I. 123');
//   });

//   test('sin beneficiarios no muestra boton', async ({ page }) => {
//     await abrirContrato(page, COD_CONFIGURACION_SIN_BENEF_TEST);
//     await expect(page.locator('#tabla_planes_individuales tbody button')).toHaveCount(0);
//   });
// });
