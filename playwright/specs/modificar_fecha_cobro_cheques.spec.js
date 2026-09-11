const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '111161040-modificar_fecha_cobro_cheques';

// Datos reales de la instancia DESARROLLO (tabla CHEQUES), elegidos con:
//   SELECT FIRST 1 C.COD_CHEQUE, C.NRO_CHEQUE FROM CHEQUES C
//   WHERE C.COD_CHEQUERA IS NOT NULL
//     AND C.FECHA_EMISION IS NOT NULL AND C.FECHA_COBRO IS NOT NULL AND C.FECHA_VENCIMIENTO IS NOT NULL
//     AND [NOT] EXISTS (SELECT 1 FROM DET_CONCILIACIONES_BANCARIAS D WHERE D.COD_CHEQUE = C.COD_CHEQUE)
//   ORDER BY C.COD_CHEQUE DESC
// Las 3 fechas NOT NULL son necesarias porque un cheque con alguna fecha en NULL dispara un bug ya
// existente en 111161040-11116912-CONTROL_FORM_11116912_CLICK.js (moment(null).format(...) pinta
// el texto literal "Invalid date" en el campo, y ese valor se reenvía tal cual al guardar) --
// no relacionado con este change, no lo dispares eligiendo un cheque con fechas incompletas.
// NRO_CHEQUE_NO_CONCILIADO: sin fila en DET_CONCILIACIONES_BANCARIAS -> el guardado debe persistir.
// NRO_CHEQUE_CONCILIADO: con fila en DET_CONCILIACIONES_BANCARIAS -> el guardado debe bloquearse.
// Si algún día uno de los dos cambia de estado (se concilia / se desconcilia), re-elegir con la
// misma consulta.
const NRO_CHEQUE_NO_CONCILIADO = '4459914';
const NRO_CHEQUE_CONCILIADO = '9878929';

async function abrirForm(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

// Abre el browser "buscaCheques" (BTN_BUSCAR_CHEQUE) y filtra por NRO_CHEQUE en el buscador
// genérico del modal (#campo-busqueda-frm / #valor-busqueda-frm / botón "Buscar"). Los valores de
// prueba (NRO_CHEQUE_NO_CONCILIADO/CONCILIADO) son únicos: con un único resultado,
// BrowsersJKMT.buscar() selecciona la fila sola y cierra el modal, sin necesidad de tildar un
// checkbox ni clickear "Seleccionar registro" -- confirmado inspeccionando la app real.
async function buscarCheque(page, nroCheque) {
  await page.locator('#BTN_BUSCAR_CHEQUE').click();

  const modal = page.locator('#modal-brw-frm');
  await expect(modal).toBeVisible();

  await modal.locator('#campo-busqueda-frm').selectOption('NRO_CHEQUE');
  await modal.locator('#valor-busqueda-frm').fill(nroCheque);
  await modal.getByRole('button', { name: 'Buscar', exact: true }).click();

  await expect(modal).not.toBeVisible({ timeout: 10000 });
  await expect(page.locator('#NRO_CHEQUE')).toHaveValue(nroCheque);
}

test('editar Beneficiario de un cheque no conciliado y confirmar el guardado persiste el nuevo valor', async ({ page }) => {
  await abrirForm(page);
  await buscarCheque(page, NRO_CHEQUE_NO_CONCILIADO);

  const nuevoBeneficiario = `PW BENEFICIARIO ${Date.now()}`;
  await page.locator('#BENEFICIARIO').fill(nuevoBeneficiario);
  await page.locator('#BTN_ACTUALIZAR').click();

  const confirmacion = page.locator('#bsmsg-confirm');
  await expect(confirmacion).toBeVisible();
  await confirmacion.getByRole('button', { name: 'Si' }).click();

  const alertaExito = page.locator('#bsmsg-alert');
  await expect(alertaExito).toBeVisible();
  await expect(alertaExito.locator('.bsmsg-mensaje')).toContainText('El proceso fue realizado con éxito');

  // El propio evento hace location.reload(true) recién al aceptar el alert de éxito.
  const recarga = page.waitForNavigation({ waitUntil: 'networkidle' });
  await alertaExito.getByRole('button').first().click();
  await recarga;

  await buscarCheque(page, NRO_CHEQUE_NO_CONCILIADO);
  await expect(page.locator('#BENEFICIARIO')).toHaveValue(nuevoBeneficiario);
});

test('editar Beneficiario de un cheque presentado en conciliación bancaria bloquea el guardado completo', async ({ page }) => {
  await abrirForm(page);
  await buscarCheque(page, NRO_CHEQUE_CONCILIADO);

  const beneficiarioOriginal = await page.locator('#BENEFICIARIO').inputValue();
  const beneficiarioIntentado = `PW BENEFICIARIO BLOQUEADO ${Date.now()}`;
  await page.locator('#BENEFICIARIO').fill(beneficiarioIntentado);
  await page.locator('#BTN_ACTUALIZAR').click();

  // Cheque en conciliación: consultaConciliacion devuelve RESULTADO=1 y el evento va directo al
  // BSAlert de bloqueo, sin pasar por el BSConfirm de "¿Está seguro...?".
  const alertaBloqueo = page.locator('#bsmsg-alert');
  await expect(alertaBloqueo).toBeVisible();
  await expect(alertaBloqueo.locator('.bsmsg-mensaje')).toContainText('Actualización no permitida, existe en conciliación bancaria');
  await alertaBloqueo.getByRole('button').first().click();

  await buscarCheque(page, NRO_CHEQUE_CONCILIADO);
  await expect(page.locator('#BENEFICIARIO')).toHaveValue(beneficiarioOriginal);
});
