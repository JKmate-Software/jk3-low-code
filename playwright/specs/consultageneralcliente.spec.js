const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1002011519-consultageneralcliente';

// Datos reales de la instancia PLENITEST (tabla CLIENTES / CONTRATOS_CLIENTES), elegidos porque:
// - COD_CLIENTE_CON_FALLECIMIENTO es titular de un contrato (buscado por Codigo de Cliente) y
//   tiene CLIENTES.FECHA_FALLECIMIENTO = 2026-07-06 cargada (change consultageneralcliente-titular-
//   fallecido, ver ALTER PROCEDURE PROC_CONTRATOS_CLIENTES_PAR en
//   db-scripts/consultageneralcliente/aplicados/).
// - COD_CLIENTE_SIN_FALLECIMIENTO es titular de un contrato sin FECHA_FALLECIMIENTO cargada.
const COD_CLIENTE_CON_FALLECIMIENTO = '6627231';
const NRO_REGISTRO_CON_FALLECIMIENTO = '14927';
const FECHA_FALLECIMIENTO_ESPERADA = '06/07/2026';

const COD_CLIENTE_SIN_FALLECIMIENTO = '4792238';
const NRO_REGISTRO_SIN_FALLECIMIENTO = '15007';

const BUSCADOR_CLIENTES_CONTAINER = '[data-COD_PROCESO_SISTEMA_CONTROL="100842237"]';

async function abrirForm(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

// Busca un cliente por Codigo de Cliente (tab "Buscar por Cliente") y selecciona el unico
// resultado del modal "Buscador de registros" -- mismo patron que ver_comprobantes_proveedores.spec.js.
async function buscarClientePorCodigo(page, codCliente) {
  await page.locator('label[for="RadioButtonCodigo2"]').click();
  await page.locator('#BUSCADOR_CLIENTES').fill(codCliente);
  await page.locator(BUSCADOR_CLIENTES_CONTAINER).locator('.btnbuscar').click();

  const modal = page.locator('#modal-brw-frm');
  await expect(modal).toBeVisible();

  const fila = modal.locator('#tabla-brw-abm tbody tr').first();
  await fila.locator('input[type=checkbox]').check();
  await modal.getByRole('button', { name: 'Seleccionar registro' }).click();
  await expect(modal).not.toBeVisible();
}

// GRILLAHOJA2 clona el thead (scrolling header de DataTables) -- el indice de columna se calcula
// sobre el thead real (.first(), con tabindex/sorting) para despues indexar la fila de datos.
async function celdaPorCampo(page, filaLocator, campo) {
  const headers = page.locator('#GRILLAHOJA2 thead tr').first().locator('th');
  const total = await headers.count();
  for (let i = 0; i < total; i++) {
    if ((await headers.nth(i).getAttribute('data-campo')) === campo) {
      return filaLocator.locator('td').nth(i);
    }
  }
  throw new Error(`No se encontro columna con data-campo="${campo}" en GRILLAHOJA2`);
}

test('columna Fallecimiento de GRILLAHOJA2 muestra la fecha para un titular con CLIENTES.FECHA_FALLECIMIENTO cargada', async ({ page }) => {
  await abrirForm(page);
  await buscarClientePorCodigo(page, COD_CLIENTE_CON_FALLECIMIENTO);

  const grilla = page.locator('#GRILLAHOJA2');
  const headerFallecimiento = grilla.locator('th[data-campo="FECHA_FALLECIMIENTO"]').first();
  await expect(headerFallecimiento).toBeVisible();
  await expect(headerFallecimiento).toContainText('Fallecimiento');

  const fila = grilla.locator('tbody tr', { hasText: NRO_REGISTRO_CON_FALLECIMIENTO });
  await expect(fila).toHaveCount(1);

  const celda = await celdaPorCampo(page, fila, 'FECHA_FALLECIMIENTO');
  await expect(celda).toHaveText(FECHA_FALLECIMIENTO_ESPERADA);
});

test('columna Fallecimiento de GRILLAHOJA2 queda vacia para un titular sin fallecimiento registrado', async ({ page }) => {
  await abrirForm(page);
  await buscarClientePorCodigo(page, COD_CLIENTE_SIN_FALLECIMIENTO);

  const grilla = page.locator('#GRILLAHOJA2');
  const fila = grilla.locator('tbody tr', { hasText: NRO_REGISTRO_SIN_FALLECIMIENTO });
  await expect(fila).toHaveCount(1);

  const celda = await celdaPorCampo(page, fila, 'FECHA_FALLECIMIENTO');
  await expect(celda).toHaveText('');
});
