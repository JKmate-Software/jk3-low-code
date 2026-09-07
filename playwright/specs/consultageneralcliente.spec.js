const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '1002011519-consultageneralcliente';

// Datos reales de DESARROLLO (relevados con una query de solo lectura contra CONTRATOS_CLIENTES /
// CONTRATOS / CONTRATOS_PARCELAS): el cliente 28785 tiene exactamente 2 propuestas en
// GRILLAHOJA2 -- 490 (fila 0, con parcela real asignada COD_PARCELA=93297335) y 825 (fila 1, sin
// parcela asociada) -- eligido porque cubre ambos escenarios del requirement con un unico cliente.
// Si estos datos ya no existen en la instancia al correr el spec, reemplazar por otro COD_CLIENTE
// con la misma combinacion (al menos una propuesta con parcela y una sin parcela).
const COD_CLIENTE = '28785';
const PROPUESTA_CON_PARCELA = '490 / Cont: 954';
const PROPUESTA_SIN_PARCELA = '825 / Cont: 405';
const COD_PARCELA_ESPERADO = '93297335';

async function abrirForm(page) {
  await abrirFormulario({
    page,
    instancia: 'DESARROLLO',
    formulario: `${FORMULARIO}?codCliente=${COD_CLIENTE}`,
  });
}

function filaGrilla(page, texto) {
  return page.locator('#GRILLAHOJA2 tbody tr', { hasText: texto });
}

// GRILLAHOJA2 no tiene columna CLAVE_PRIMARIA -- FuncionesGrillas.seleccionado() devuelve el
// indice de fila, no un campo de negocio -- por eso la seleccion real se hace clickeando la celda
// "SEL" (select-checkbox de DataTables Select), igual que dispara el usuario en el formulario real.
async function seleccionarFila(fila) {
  await fila.locator('td.select-checkbox').click();
}

test.describe('consultageneralcliente - Ver Parcela', () => {
  test('el boton Ver Parcela permanece siempre visible, tenga o no parcela asociada la fila seleccionada', async ({ page }) => {
    await abrirForm(page);

    const filaSinParcela = filaGrilla(page, PROPUESTA_SIN_PARCELA);
    await seleccionarFila(filaSinParcela);
    await expect(page.locator('#BotonVerParcela')).toBeVisible();

    const filaConParcela = filaGrilla(page, PROPUESTA_CON_PARCELA);
    await seleccionarFila(filaConParcela);
    await expect(page.locator('#BotonVerParcela')).toBeVisible();
  });

  test('click en Ver Parcela con una propuesta sin parcela asociada muestra un aviso y no abre el modal', async ({ page }) => {
    await abrirForm(page);

    const fila = filaGrilla(page, PROPUESTA_SIN_PARCELA);
    await seleccionarFila(fila);

    await page.locator('#BotonVerParcela').click();

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    await expect(page.locator('#bsmsg-alert .bsmsg-mensaje')).toContainText('no tiene una parcela asociada');
    await expect(page.locator('#MODAL_INFO_PARCELA')).not.toBeVisible();
  });

  test('click en Ver Parcela sin ninguna fila seleccionada muestra un aviso distinto pidiendo seleccionar una fila', async ({ page }) => {
    await abrirForm(page);

    await page.locator('#BotonVerParcela').click();

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    await expect(page.locator('#bsmsg-alert .bsmsg-mensaje')).toContainText(/seleccion.*fila/i);
    await expect(page.locator('#MODAL_INFO_PARCELA')).not.toBeVisible();
  });

  test('click en Ver Parcela con una propuesta con parcela abre el modal con el iframe apuntando a esa parcela', async ({ page }) => {
    await abrirForm(page);

    const fila = filaGrilla(page, PROPUESTA_CON_PARCELA);
    await seleccionarFila(fila);
    await expect(page.locator('#BotonVerParcela')).toBeVisible();

    await page.locator('#BotonVerParcela').click();

    await expect(page.locator('#MODAL_INFO_PARCELA')).toBeVisible();
    await expect(page.locator('#FrameInfoParcela')).toHaveAttribute(
      'src',
      new RegExp(`/abm/infoparcelas\\?COD_PARCELA=${COD_PARCELA_ESPERADO}$`)
    );
  });
});
