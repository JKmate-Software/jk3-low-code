const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORM = '1125813952-listadoDeudaPorZonaDetallado';

function registrarLlamadasWebservice(page, llamadas) {
  page.on('request', (request) => {
    if (request.method() === 'POST' && request.postDataJSON) {
      const data = request.postDataJSON();
      if (data && data._nombreMetodo_) {
        llamadas.push({ metodo: data._nombreMetodo_, params: data });
      }
    }
  });
}

test.describe('ListadoDeudaPorZonaDetallado', () => {
  test('carga inicial: la grilla de categorías se llena con CAT_CUOTAS_PERIODICAS', async ({ page }) => {
    const llamadas = [];
    registrarLlamadasWebservice(page, llamadas);

    await abrirFormulario({ page, instancia: 'PLENITEST', formulario: FORM });

    expect(llamadas.some((l) => l.metodo === 'PROC_GET_CAT_CUOTAS_PERIODICAS')).toBe(true);
    await expect(page.locator('#GRILLA_CATEGORIAS tbody tr').first()).toBeVisible();
  });

  test('bloquea la impresión sin fecha_hasta y no llama a ningún webservice ni al reporte', async ({ page }) => {
    const llamadas = [];
    registrarLlamadasWebservice(page, llamadas);
    let seAbrioPestana = false;
    page.on('popup', () => { seAbrioPestana = true; });

    await abrirFormulario({ page, instancia: 'PLENITEST', formulario: FORM });

    await page.fill('#fecha_desde', '2026-01-01');
    await page.fill('#fecha_hasta', '');
    await page.click('#BTN_IMPRIMIR');

    await expect(page.getByText('Debe seleccionar una fecha.')).toBeVisible();

    const metodosGeneracion = ['genfiltro', 'InsertTablaTempFiltro', 'GENERAR_CUOTAS_PER_GRAL'];
    expect(llamadas.some((l) => metodosGeneracion.includes(l.metodo))).toBe(false);
    expect(seAbrioPestana).toBe(false);
  });

  test('con categorías seleccionadas: genfiltro -> InsertTablaTempFiltro por fila -> GENERAR_CUOTAS_PER_GRAL con filtro, y emite el reporte sin punitorio en una pestaña nueva', async ({ page }) => {
    const llamadas = [];
    registrarLlamadasWebservice(page, llamadas);

    await abrirFormulario({ page, instancia: 'PLENITEST', formulario: FORM });

    await page.fill('#fecha_desde', '2026-01-01');
    await page.fill('#fecha_hasta', '2026-01-31');

    // Selecciona la primera fila de la grilla de categorías haciendo click en su celda
    // de selección (extensión DataTables Select - "select-checkbox" es una celda con
    // estilo de checkbox vía CSS, no un <input> real).
    await page.locator('#GRILLA_CATEGORIAS tbody tr').first()
      .locator('td.select-checkbox').click();

    // El reporte se abre con ReporteJKMT.stimulsoft(..., modal=false), es decir en una
    // pestaña nueva (window.open) - no en el modal Bootstrap compartido de la plataforma.
    const [popup] = await Promise.all([
      page.waitForEvent('popup', { timeout: 60000 }),
      page.click('#BTN_IMPRIMIR'),
    ]);
    await popup.waitForLoadState();

    const metodos = llamadas.map((l) => l.metodo);
    const idxGenfiltro = metodos.indexOf('genfiltro');
    const idxInsert = metodos.indexOf('InsertTablaTempFiltro');
    const idxGenerar = metodos.indexOf('GENERAR_CUOTAS_PER_GRAL');

    expect(idxGenfiltro).toBeGreaterThanOrEqual(0);
    expect(idxInsert).toBeGreaterThan(idxGenfiltro);
    expect(idxGenerar).toBeGreaterThan(idxInsert);

    const generar = llamadas.find((l) => l.metodo === 'GENERAR_CUOTAS_PER_GRAL');
    expect(generar.params.FILTRO_CAT_CUOTAS).toBeTruthy();

    const popupUrl = popup.url();
    expect(popupUrl).toContain('_nombreReporte_=listadoDeudaPorZonaDetallado');
    expect(popupUrl).not.toMatch(/FECHA_PUNITORIO=\w/);
  });

  test('sin categorías seleccionadas: GENERAR_CUOTAS_PER_GRAL se llama sin FILTRO_CAT_CUOTAS y el reporte igual se emite en una pestaña nueva', async ({ page }) => {
    const llamadas = [];
    registrarLlamadasWebservice(page, llamadas);

    await abrirFormulario({ page, instancia: 'PLENITEST', formulario: FORM });

    await page.fill('#fecha_desde', '2026-01-01');
    await page.fill('#fecha_hasta', '2026-01-31');

    // Sin filtro, GENERAR_CUOTAS_PER_GRAL recorre todas las categorías - más lento.
    const [popup] = await Promise.all([
      page.waitForEvent('popup', { timeout: 90000 }),
      page.click('#BTN_IMPRIMIR'),
    ]);
    await popup.waitForLoadState();

    expect(llamadas.some((l) => l.metodo === 'InsertTablaTempFiltro')).toBe(false);

    const generar = llamadas.find((l) => l.metodo === 'GENERAR_CUOTAS_PER_GRAL');
    expect(generar).toBeTruthy();
    expect(generar.params.FILTRO_CAT_CUOTAS).toBeUndefined();
  });

  test('si falla la generación de cuotas, notifica el error y no emite el reporte', async ({ page }) => {
    await page.route('**/*', async (route) => {
      const request = route.request();
      if (request.method() === 'POST' && request.postDataJSON) {
        const data = request.postDataJSON();
        if (data && data._nombreMetodo_ === 'genfiltro') {
          await route.fulfill({ status: 500, body: 'error simulado' });
          return;
        }
      }
      await route.continue();
    });

    let seAbrioPestana = false;

    await abrirFormulario({ page, instancia: 'PLENITEST', formulario: FORM });
    page.on('popup', () => { seAbrioPestana = true; });

    await page.fill('#fecha_desde', '2026-01-01');
    await page.fill('#fecha_hasta', '2026-01-31');

    await page.locator('#GRILLA_CATEGORIAS tbody tr').first()
      .locator('td.select-checkbox').click();

    await page.click('#BTN_IMPRIMIR');

    await expect(page.getByText(/no se pudieron generar las cuotas/i)).toBeVisible();
    await expect(page.locator('#spinner')).not.toBeVisible();
    expect(seAbrioPestana).toBe(false);
  });
});
