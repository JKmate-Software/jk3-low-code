const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1125813940-funeraria_calendario_cierre';

// FORM_ONLOAD.js siempre calcula la recaudacion contra la fecha real del dia (moment(),
// ver design.md - Decisions: el procedure nunca usa CURRENT_DATE directo, pero el cliente
// si usa "hoy"). Para un spec repetible se mockea Date/moment a una fecha historica fija
// con datos ya consolidados en PLENITEST, en vez de depender de la fecha de corrida.
async function forzarFechaHoy(page, fechaISO) {
  await page.addInitScript((fecha) => {
    const fechaFija = new Date(fecha + 'T12:00:00');
    const OriginalDate = Date;
    class FechaMock extends OriginalDate {
      constructor(...args) {
        if (args.length === 0) {
          super(fechaFija.getTime());
        } else {
          super(...args);
        }
      }
      static now() {
        return fechaFija.getTime();
      }
    }
    window.Date = FechaMock;
  }, fechaISO);
}

// Verificado contra la base real (query_database): PROC_GET_RECAUDACION_SERV_SEP('2025-05-13')
// devuelve TOTAL_COBRADO_DIA=7025000, suma de 3 comprobantes reales cobrados directos ese dia
// (COD_SERVICIO_SEPELIO no nulo, ANULADO=0, COD_CREDITO nulo, PENDIENTE=0) -- cubre el
// escenario "Comprobante cobrado directamente (no financiado)" de spec.md. Formateado con
// PROC_GET_FORMATO__MONEDA por defecto de esta instancia ($ prefijo, '.' miles, ',' decimal).
const FECHA_REFERENCIA = '2025-05-13';
const TOTAL_COBRADO_DIA_ESPERADO = '$ 7.025.000,00';

// Verificado contra la base real (query_database) tras aplicar el script de
// db-scripts/funeraria_calendario_cierre/pendientes/20261015-pendiente-cobro-historico-proc-get-recaudacion-serv-sep.sql:
// el pendiente historico (no financiado via PENDIENTE=1 + financiado via TOTAL - cuotas pagadas
// no anuladas, sin acotar por fecha) da 466549652.09 -- no cambia segun la fecha de referencia
// porque ninguna de las dos consultas internas filtra por fecha.
const OTRA_FECHA_REFERENCIA_MES_DISTINTO = '2026-01-20';
const PENDIENTE_COBRO_ESPERADO = '$ 466.549.652,09';

test('el pendiente de cobro historico no cambia entre fechas de referencia de distintos meses', async ({ page }) => {
  await forzarFechaHoy(page, FECHA_REFERENCIA);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await expect(page.locator('#pendienteCobroBtn')).toContainText(PENDIENTE_COBRO_ESPERADO, { timeout: 15000 });

  await forzarFechaHoy(page, OTRA_FECHA_REFERENCIA_MES_DISTINTO);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await expect(page.locator('#pendienteCobroBtn')).toContainText(PENDIENTE_COBRO_ESPERADO, { timeout: 15000 });
});

test('los 3 indicadores de recaudacion muestran un valor con formato de moneda al abrir el formulario', async ({ page }) => {
  await forzarFechaHoy(page, FECHA_REFERENCIA);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const patronMoneda = /\$\s?[\d.,]+/;

  await expect(page.locator('#recaudacionTotalMes')).toContainText(patronMoneda, { timeout: 15000 });
  await expect(page.locator('#recaudacionDia')).toContainText(patronMoneda);
  await expect(page.locator('#pendienteCobroBtn')).toContainText(patronMoneda);
});

test('recaudacion del dia coincide con el total cobrado directo conocido de la fecha de prueba', async ({ page }) => {
  await forzarFechaHoy(page, FECHA_REFERENCIA);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await expect(page.locator('#recaudacionDia')).toContainText(TOTAL_COBRADO_DIA_ESPERADO, { timeout: 15000 });
});

// Tarea JKmate #6370 - modal de detalle al hacer clic en "PENDIENTE DE COBRO". El control paso de
// HTMLBOX (11258237, id="pendienteCobro") a BUTTON (11258264, id="pendienteCobroBtn") durante la
// implementacion: se verifico con Playwright que este motor JK3 no dispara click sobre un HTMLBOX
// aunque tenga un evento CLICK guardado -- confirmado por comparacion directa con el boton
// "Consultar" (1125848, que no se toca en este change) -- ver design.md/proposal.md. Verificado
// contra la base real (query_database): PROC_GET_DET_PEND_COB_SERV_SEP('2025-05-13') devuelve 247 filas cuya suma de
// MONTO (591475709.000) coincide exactamente con TOTAL_PENDIENTE_COBRO de
// PROC_GET_RECAUDACION_SERV_SEP para la misma fecha -- cubre el escenario "La suma del detalle es
// coherente con el total del recuadro" de specs/funeraria_calendario_cierre/detalle-pendiente-cobro.
const DETALLE_PENDIENTE_COBRO_ESPERADO = '$ 591.475.709,00';

// Tarea JKmate #6406 - columna "Estado de Deuda" + cambio de grain (una fila por credito en vez de
// una fila agregada por servicio). Verificado contra la base real tras aplicar
// db-scripts/funeraria_calendario_cierre/aplicados/20261020-agregar-estado-deuda-det-pend-cob.sql:
// PROC_GET_DET_PEND_COB_SERV_SEP('2025-05-13') pasa de 247 a 253 filas (6 filas nuevas por
// servicios con mas de un credito con cuotas impagas) -- la suma de MONTO se mantiene igual
// (591475709.00) porque el cambio es de granularidad, no de criterio de inclusion.
const DETALLE_PENDIENTE_COBRO_FILAS_ESPERADAS = 253;

// Servicio con un unico credito (18112) con cuotas impagas -- fila unica con ESTADO_DEUDA resuelto.
const SERVICIO_UN_CREDITO_CODIGO = '0147';
const SERVICIO_UN_CREDITO_ESTADO_DEUDA = 'ACTIVO';
const SERVICIO_UN_CREDITO_MONTO = '$ 6.334.000,00';

test('clic en el recuadro PENDIENTE DE COBRO abre la modal con la grilla de detalle', async ({ page }) => {
  await forzarFechaHoy(page, FECHA_REFERENCIA);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await expect(page.locator('#pendienteCobroBtn')).toContainText(DETALLE_PENDIENTE_COBRO_ESPERADO, { timeout: 15000 });

  await page.locator('#pendienteCobroBtn').click();

  await expect(page.locator('#modalDetallePendCobro')).toBeVisible();
  await expect(page.locator('#gridDetallePendCobro table tbody tr').first()).toBeVisible({ timeout: 15000 });
});

test('la grilla de detalle muestra las columnas esperadas y el total coincide con el recuadro', async ({ page }) => {
  await forzarFechaHoy(page, FECHA_REFERENCIA);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await page.locator('#pendienteCobroBtn').click();
  const grid = page.locator('#gridDetallePendCobro');
  await expect(grid.locator('table tbody tr').first()).toBeVisible({ timeout: 15000 });

  // El grid pagina (DataTables, 10 filas por pagina por defecto) -- se valida el texto de
  // columnas/total contra el header y el pie "Mostrando ... de 247 entradas", no un conteo
  // crudo de <tr> en la pagina actual.
  await expect(grid.locator('th', { hasText: 'Código' }).first()).toBeVisible();
  await expect(grid.locator('th', { hasText: 'Fecha Inicio' }).first()).toBeVisible();
  await expect(grid.locator('th', { hasText: 'Fallecido' }).first()).toBeVisible();
  await expect(grid.locator('th', { hasText: 'Monto' }).first()).toBeVisible();
  await expect(grid.locator('th', { hasText: 'Estado de Deuda' }).first()).toBeVisible();

  await expect(grid).toContainText(`de ${DETALLE_PENDIENTE_COBRO_FILAS_ESPERADAS} entradas`);

  // La modal es de solo consulta (ver design.md - Decisions): sin botones de Agregar/Editar/Borrar.
  await expect(page.locator('#fila-navegando-11258263')).toBeHidden();

  await page.locator('#modalDetallePendCobro .close').click();
  await expect(page.locator('#modalDetallePendCobro')).toBeHidden();

  // Reabrir no debe duplicar filas ni dejar la grilla en estado de carga.
  await page.locator('#pendienteCobroBtn').click();
  await expect(grid.locator('table tbody tr').first()).toBeVisible({ timeout: 15000 });
  await expect(grid).toContainText(`de ${DETALLE_PENDIENTE_COBRO_FILAS_ESPERADAS} entradas`);
});

// Servicio con un unico credito (18112, servicio 59181) con cuotas impagas: una sola fila, con
// ESTADO_DEUDA resuelto desde CREDITOS.COD_ESTADO_DEUDA -> ESTADOS_DEUDAS.ESTADO. Cubre el escenario
// "Un servicio con cuotas impagas de un credito aparece en el detalle" de
// specs/funeraria_calendario_cierre/detalle-pendiente-cobro.
test('un servicio con un unico credito con cuotas impagas muestra una sola fila con su estado de deuda', async ({ page }) => {
  await forzarFechaHoy(page, FECHA_REFERENCIA);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await page.locator('#pendienteCobroBtn').click();
  const grid = page.locator('#gridDetallePendCobro');
  await expect(grid.locator('table tbody tr').first()).toBeVisible({ timeout: 15000 });

  // Se filtra por el MONTO formateado (unico en el dataset) y no por CODIGO: el buscador de
  // DataTables matchea por substring sobre texto concatenado de la fila, y CODIGO "0147" tambien
  // matchea "01472"/"01478"/"01479" de otros servicios -- confirmado con query_database.
  const buscador = page.locator('#gridDetallePendCobro .dataTables_filter input[type="search"]');
  await buscador.waitFor({ state: 'visible' });
  await buscador.fill(SERVICIO_UN_CREDITO_MONTO);

  const filas = grid.locator('table tbody tr');
  await expect(filas).toHaveCount(1);
  await expect(filas.first()).toContainText(SERVICIO_UN_CREDITO_CODIGO);
  await expect(filas.first()).toContainText(SERVICIO_UN_CREDITO_ESTADO_DEUDA);
});
