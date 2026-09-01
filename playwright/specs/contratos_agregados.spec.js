const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'DESARROLLO';
const FORMULARIO = 'contratos_agregados';

test.beforeEach(async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
});

test('carga GRILLA_AGREGADOS con la columna Tipo de Agregado visible al buscar', async ({ page }) => {
  await page.locator('#btnBuscar').click();

  // Columna ya existente antes de este change - confirma que la grilla efectivamente
  // renderizo resultados/encabezados (y no quedo vacia por algun error de busqueda). El
  // header real es un <th data-campo="..."> de DataTables; DataTables clona el thead
  // (scrolling header) asi que hay 2 matches - .first() apunta al header interactivo real
  // (confirmado corriendo este test: el primero tiene tabindex/sorting, el clon no).
  await expect(page.locator('th[data-campo="COD_CONFIGURACION"]').first()).toBeVisible();

  // Columna nueva del change mostrar-planes-adicionales-en-contratos-agregados
  // (agregar_columna_grilla + compilar_y_previsualizar sobre GRILLA_AGREGADOS, formId 111741486).
  const headerTipoAgregado = page.locator('th[data-campo="TIPO_AGREGADO"]').first();
  await expect(headerTipoAgregado).toBeVisible();
  await expect(headerTipoAgregado).toContainText('Tipo de Agregado');

  // Columna nueva de este change (ticket-74387-mostrar-nombre-plan-en-contratos-agregados):
  // CONTROL_GRID_111748031_22, CAMPO=NOMBRE_PLAN, TITULO="Plan Adicional".
  const headerNombrePlan = page.locator('th[data-campo="NOMBRE_PLAN"]').first();
  await expect(headerNombrePlan).toBeVisible();
  await expect(headerNombrePlan).toContainText('Plan Adicional');
});

test('un plan adicional individual agregado a un integrante existente aparece como "Plan adicional"', async ({ page }) => {
  // Caso de prueba generado por Diego contra el contrato 630347 (mismo COD_CONFIGURACION que
  // playwright/local/DESARROLLO.json usa para 100841137-modificarcontratos): se agrego un plan
  // adicional individual (clickPlanAdicInd() -> PROC_INSERT_ADIC -> CONFIG_CLIENTE_SERV_ADIC_TEMP,
  // FECHA_ALTA de hoy) para AGUILERA LOPEZ GLADIOLINA (doc. 5716653), un integrante que ya estaba
  // en el contrato, y se genero/actualizo la solicitud correspondiente en PRE_CONFIG_PENDIENTES
  // (via abm/listadoContratos) con la misma fecha. Acotamos la busqueda a la fecha de hoy en vez
  // de filtrar por COD_CONFIGURACION (esta ficha no tiene ese filtro en el UI) - confirmado que
  // hoy es la unica fila en todo el sistema para esa fecha.
  const hoy = new Date().toISOString().slice(0, 10);

  await page.locator('#fechaDesde').fill(hoy);
  await page.locator('#fechaHasta').fill(hoy);
  await page.locator('#btnBuscar').click();

  const fila = page.locator('#GRILLA_AGREGADOS tbody tr', { hasText: 'AGUILERA LOPEZ GLADIOLINA' });
  await expect(fila).toHaveCount(1);
  await expect(fila).toContainText('Plan adicional');
  await expect(fila).not.toContainText('Agregado nuevo');

  // Change ticket-74387-mostrar-nombre-plan-en-contratos-agregados: la fila de plan adicional
  // muestra el nombre del plan agregado (PLAN_SERVICIOS_SOCIALES.DESCRIPCION via PS, columna
  // NOMBRE_PLAN). Confirmado contra PROC_GET_CONTRATOS_AGREGADOS(NULL,NULL,NULL,NULL,630347) que
  // el plan de este caso es "CREMACION PROMO PARQUE".
  await expect(fila).toContainText('CREMACION PROMO PARQUE');
});
