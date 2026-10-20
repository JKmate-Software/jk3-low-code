const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '111741575-manuales';

const COD_MANUAL_FUNERARIA = 1;

// "UNICA" (COD_MODULO=8): unico modulo de MODULOS_DE_MANUALES sin ayudas vinculadas en
// MODULOS_AYUDAS (confirmado via query_database antes de escribir este spec) - vincularlo/
// desvincularlo de "Funeraria" durante el test no hace aparecer nada en mis_manuales.spec.js
// (PROC_GET_MANUALES_USUARIO solo trae modulos con al menos una ayuda).
const COD_MODULO_TEST = 8;
const NOMBRE_MODULO_TEST = 'UNICA';

// Manual de prueba dedicado (db-scripts/mis_manuales/aplicados/
// 20260915-manual-prueba-e2e-alcance-empresa.sql), con "Modulo E2E Alcance Empresa" ya vinculado
// (ORDEN=1) - se usa para el caso de "modulo ya vinculado" en vez de un modulo del manual piloto
// real "Funeraria", porque hace upsert de ORDEN (ver design.md > "Comportamiento real de 'no
// duplicar'") y este manual es de prueba: pisarle el ORDEN durante el test no afecta nada real.
const COD_MANUAL_PRUEBA = 2;
const COD_MODULO_YA_VINCULADO = 13;
const NOMBRE_MODULO_YA_VINCULADO = 'Modulo E2E Alcance Empresa';

async function abrirManual(page, codManual) {
  const { baseUrl } = loadConfig(INSTANCIA);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await page.goto(`${baseUrl}/abm/manuales?estado=1&clave=${codManual}`, { waitUntil: 'networkidle' });
}

async function entrarEnEdicion(page) {
  await page.getByRole('button', { name: 'Editar' }).click();
}

function filaGrillaModulos(page, nombreModulo) {
  return page.locator('table tbody tr', { hasText: nombreModulo });
}

async function agregarModulo(page, cod, desc, orden) {
  await entrarEnEdicion(page);
  await page.getByRole('button', { name: 'Agregar' }).click();

  const filaNueva = page.locator('table tbody tr').last();
  await page.evaluate(
    ({ cod, desc }) => {
      const claves = Object.keys(JKSelectInstances).filter((k) => k.startsWith('CONTROL_GRID_1117410160_1_ROW_'));
      JKSelectInstances[claves[claves.length - 1]].selectItem(cod, desc);
    },
    { cod, desc }
  );
  await filaNueva.locator('input[type="number"]').fill(String(orden));
  await filaNueva.locator('.icon-guardar-selectgrid').click();
  await page.getByRole('button', { name: 'Guardar' }).click();
}

// Quita (si existe) el vinculo de COD_MODULO_TEST antes de correr el test, para que el spec sea
// repetible sin depender de si una corrida anterior lo dejo vinculado.
async function asegurarModuloTestDesvinculado(page) {
  await entrarEnEdicion(page);
  const fila = filaGrillaModulos(page, NOMBRE_MODULO_TEST);
  if ((await fila.count()) > 0) {
    await fila.locator('.icon-eliminar-selectgrid').click();
    await page.getByRole('button', { name: 'Guardar' }).click();
  } else {
    await page.getByRole('button', { name: 'Cancelar' }).click();
  }
}

test('vincular un modulo nuevo via la grilla lo persiste en MANUALES_MODULOS', async ({ page }) => {
  await abrirManual(page, COD_MANUAL_FUNERARIA);
  await asegurarModuloTestDesvinculado(page);

  await abrirManual(page, COD_MANUAL_FUNERARIA);
  await agregarModulo(page, COD_MODULO_TEST, NOMBRE_MODULO_TEST, 99);

  await abrirManual(page, COD_MANUAL_FUNERARIA);
  await expect(filaGrillaModulos(page, NOMBRE_MODULO_TEST)).toBeVisible();
});

test('vincular un modulo ya vinculado hace upsert de ORDEN sin duplicar la fila', async ({ page }) => {
  await abrirManual(page, COD_MANUAL_PRUEBA);
  await agregarModulo(page, COD_MODULO_YA_VINCULADO, NOMBRE_MODULO_YA_VINCULADO, 42);

  await abrirManual(page, COD_MANUAL_PRUEBA);
  const filaModulo = filaGrillaModulos(page, NOMBRE_MODULO_YA_VINCULADO);
  await expect(filaModulo).toHaveCount(1);
  await expect(filaModulo.locator('td').nth(1)).toHaveText('42');
});
