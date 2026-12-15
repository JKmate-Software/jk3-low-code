const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// Change: ba-dashboard-tickets-cliente-accesos-rapidos (ver openspec/changes/
// ba-dashboard-tickets-cliente-accesos-rapidos). Cubre las 2 capabilities de este change sobre
// 170421167-dashboardTicketsCliente:
// - accesos-rapidos: bloque "Qué querés hacer" con 4 cards (Nuevo ticket, Consultar tickets, Mis
//   facturas, Mi agenda) en reemplazo de los paneles embebidos "Mis tickets"/"Facturas recientes" y
//   del botón suelto "Nuevo ticket"; "Novedades y noticias" no cambia. El panel "Presupuestos" se
//   eliminó por completo (pedido en vivo del desarrollador, contradice el Non-Goal original de la
//   propuesta -- ver spec.md, Requirement "Remoción del panel Presupuestos").
// - estado-cuenta-presupuestos-aprobados: quinta card "Presupuestos aprobados" en el bloque de
//   estadísticas, alimentada por el campo nuevo PRESUPUESTOS_APROBADOS_MES de
//   PROC_GET_DASH_TICKETS_RESUMEN/getDashTicketsResumen.
//
// El valor de la card de estadísticas se testea con la respuesta real del webservice mockeada
// (page.route sobre **/webservice/wsmetodo, mismo patrón que dashboardTicketsInterno.spec.js) para
// no depender de que el script de db-scripts/dashboardTicketsCliente/pendientes/ ya esté aplicado
// contra la base ni del estado de datos real de la instancia.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421167-dashboardTicketsCliente';

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

function mockearWebservice(page, nombreMetodo, table) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, nombreMetodo)) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: table }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });
}

async function abrirDashboard(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

test('el bloque "Qué querés hacer" reemplaza a los paneles Mis tickets/Facturas recientes y al botón Nuevo ticket suelto', async ({ page }) => {
  await abrirDashboard(page);

  await expect(page.getByText('Qué querés hacer')).toBeVisible();
  await expect(page.locator('#GRID_TICKETS')).toHaveCount(0);
  await expect(page.locator('#GRID_FACTURAS')).toHaveCount(0);
  await expect(page.locator('#nuevoTicket')).toHaveCount(0);
});

test('el panel Presupuestos ya no existe y el bloque Novedades y noticias sigue presente sin cambios', async ({ page }) => {
  await abrirDashboard(page);

  await expect(page.locator('#CONTROL_FORM_17042335')).toHaveCount(0);
  await expect(page.getByText('Ver Presupuestos')).toHaveCount(0);
  await expect(page.getByText('Novedades y noticias')).toBeVisible();
});

test('la card NUEVO TICKET navega a /abm/ingreso_reclamo', async ({ page }) => {
  await abrirDashboard(page);

  await page.locator('a.action-card[href="/abm/ingreso_reclamo"]').click();
  await expect(page).toHaveURL(/\/abm\/ingreso_reclamo/);
});

test('la card MIS TICKETS navega a /abm/misTickets', async ({ page }) => {
  await abrirDashboard(page);

  await page.locator('a.action-card[href="/abm/misTickets"]').click();
  await expect(page).toHaveURL(/\/abm\/misTickets/);
});

test('la card MIS FACTURAS navega a /abm/misFacturas', async ({ page }) => {
  await abrirDashboard(page);

  await page.locator('a.action-card[href="/abm/misFacturas"]').click();
  await expect(page).toHaveURL(/\/abm\/misFacturas/);
});

test('la card MI AGENDA navega a /abm/agendaEvento', async ({ page }) => {
  await abrirDashboard(page);

  await page.locator('a.action-card[href="/abm/agendaEvento"]').click();
  await expect(page).toHaveURL(/\/abm\/agendaEvento/);
});

test('la card "Presupuestos aprobados" muestra el valor devuelto por getDashTicketsResumen', async ({ page }) => {
  await mockearWebservice(page, 'getDashTicketsResumen', [{
    TICKETS_ABIERTOS: 2,
    TICKETS_ABIERTOS_EN_PROGRESO: 1,
    TICKETS_CERRADOS_ANIO: 10,
    TOTAL_PENDIENTE_FACTURAS: '1.234,56',
    PRESUPUESTOS_PENDIENTES: 3,
    PRESUPUESTOS_APROBADOS_MES: 7,
  }]);

  await abrirDashboard(page);

  await expect(page.locator('#stat_presupuestos_aprobados')).toHaveText('7');
});

// Change: ba-modal-novedades-bienvenida-dashboard-tickets-cliente (ver openspec/changes/
// ba-modal-novedades-bienvenida-dashboard-tickets-cliente). Cubre la capability
// dashboardTicketsCliente/modal-novedades-bienvenida: modal de onboarding "Novedades" que se abre
// automáticamente en el onLoad, una única vez por login (marcada como vista vía sessionStorage,
// clave 'novedades_bienvenida_vista'). No toca ni depende de "Novedades y noticias"
// (CONTROL_FORM_1704231, capability accesos-rapidos), que sigue siendo un bloque distinto.

test('la modal "Novedades" se abre automáticamente en el primer ingreso, mostrando el slide 1', async ({ page }) => {
  await abrirDashboard(page);

  await expect(page.locator('#MODAL_NOVEDADES_BIENVENIDA')).toBeVisible();
  await expect(page.locator('#novedades_bienvenida_titulo')).toContainText('Bienvenida a la nueva plataforma');
  await expect(page.locator('#novedades_bienvenida_btn_siguiente')).toHaveText('Siguiente');
});

test('click en "Siguiente" dos veces avanza el carrusel hasta el slide 3 y el botón pasa a decir "Finalizar"', async ({ page }) => {
  await abrirDashboard(page);

  await page.locator('#novedades_bienvenida_btn_siguiente').click();
  await expect(page.locator('#novedades_bienvenida_titulo')).toContainText('Cómo cargar un ticket');
  await expect(page.locator('#novedades_bienvenida_btn_siguiente')).toHaveText('Siguiente');

  await page.locator('#novedades_bienvenida_btn_siguiente').click();
  await expect(page.locator('#novedades_bienvenida_titulo')).toContainText('Cómo consultar tus tickets');
  await expect(page.locator('#novedades_bienvenida_btn_siguiente')).toHaveText('Finalizar');
});

test('click en "Finalizar" en el slide 3 cierra la modal', async ({ page }) => {
  await abrirDashboard(page);

  await page.locator('#novedades_bienvenida_btn_siguiente').click();
  await page.locator('#novedades_bienvenida_btn_siguiente').click();
  await page.locator('#novedades_bienvenida_btn_siguiente').click();

  await expect(page.locator('#MODAL_NOVEDADES_BIENVENIDA')).toBeHidden();
});

test('la modal no vuelve a abrirse automáticamente al reingresar sin volver a loguearse', async ({ page }) => {
  await abrirDashboard(page);

  await page.locator('#novedades_bienvenida_btn_omitir').click();
  await expect(page.locator('#MODAL_NOVEDADES_BIENVENIDA')).toBeHidden();

  await page.reload({ waitUntil: 'networkidle' });
  await expect(page.locator('#MODAL_NOVEDADES_BIENVENIDA')).toBeHidden();
});

test('click en "Omitir" en el slide 1 cierra la modal sin pasar por los otros slides', async ({ page }) => {
  await abrirDashboard(page);

  await page.locator('#novedades_bienvenida_btn_omitir').click();

  await expect(page.locator('#MODAL_NOVEDADES_BIENVENIDA')).toBeHidden();
});

// Change: ba-centralizar-colores-badges-stat-cards (ver openspec/changes/
// ba-centralizar-colores-badges-stat-cards). Cubre la capability
// shared/centralizacion-estilos-badges-stat-cards sobre 170421167-dashboardTicketsCliente: sus
// stat-cards (data-stat-estado: FINALIZADO, PRESUPUESTO PENDIENTE, PRESUPUESTO APROBADO;
// data-stat-metrica: tickets-abiertos, facturas-pendiente-pago) toman `--card-accent` del mismo
// mecanismo centralizado de la Plantilla "Portal de Tickets" que dashboardTicketsInterno.spec.js.
// No se mockea ningún webservice -- `--card-accent` se fija por el atributo `data-stat-*` estático
// del HTML compilado, independiente de los datos reales que traiga PROC_GET_DASH_TICKETS_RESUMEN.
test('cada stat-card (estado o métrica) tiene un --card-accent resuelto (no vacío) por el esquema centralizado', async ({ page }) => {
  await abrirDashboard(page);

  const cards = page.locator('[data-stat-estado], [data-stat-metrica]');
  await expect(cards).not.toHaveCount(0);

  const accents = await cards.evaluateAll((els) =>
    els.map((el) => getComputedStyle(el).getPropertyValue('--card-accent').trim())
  );
  for (const accent of accents) {
    expect(accent).not.toBe('');
  }
});

// Prueba cruzada: "FINALIZADO" y "PRESUPUESTO APROBADO" son los dos estados de stat-card que
// aparecen EXACTAMENTE igual (mismo valor literal de data-stat-estado) tanto en este dashboard
// (cliente) como en 170421174-dashboardTicketsInterno (interno) -- confirmado contra ambos
// form.html. Son dos aplicaciones distintas (puertos/credenciales distintos, ver
// playwright/local/CREAR.json) que comparten la misma Plantilla "Portal de Tickets" -- si de
// verdad hay una única fuente de verdad de color (Requirement "Fuente única de color para badges y
// stat-cards" de specs/shared/centralizacion-estilos-badges-stat-cards/spec.md), el --card-accent
// resuelto para el mismo estado debe coincidir entre ambas.
test('el color de las stat-cards "Finalizados" y "Presupuesto aprobado" es el mismo en dashboardTicketsCliente y dashboardTicketsInterno', async ({ page }) => {
  const ESTADOS_COMPARTIDOS = ['FINALIZADO', 'PRESUPUESTO APROBADO'];

  async function accentsPorEstado(formulario) {
    await abrirFormulario({ page, instancia: INSTANCIA, formulario });
    const resultado = {};
    for (const estado of ESTADOS_COMPARTIDOS) {
      resultado[estado] = await page.locator(`[data-stat-estado="${estado}"]`)
        .evaluate((el) => getComputedStyle(el).getPropertyValue('--card-accent').trim());
    }
    return resultado;
  }

  const accentsInterno = await accentsPorEstado('170421174-dashboardTicketsInterno');
  const accentsCliente = await accentsPorEstado(FORMULARIO);

  for (const estado of ESTADOS_COMPARTIDOS) {
    expect(accentsCliente[estado], `--card-accent de "${estado}" en dashboardTicketsCliente`).not.toBe('');
    expect(accentsCliente[estado], `--card-accent de "${estado}" no coincide entre dashboardTicketsCliente y dashboardTicketsInterno`).toBe(accentsInterno[estado]);
  }
});

// Change: ba-tickets-loading-component-performance (ver openspec/changes/
// ba-tickets-loading-component-performance). Cubre dashboardTicketsCliente/overlay-carga-componentes
// para 2 de sus 3 componentes: el panel de stat cards y el carrusel de novedades. El 3er componente
// del spec de este change (panel de presupuesto, getDashPresupuestoCliente) quedó explícitamente
// fuera de alcance -- ver tasks.md 3.1: el panel `#badge-pendientes-presupuesto`/`#badge-aprobados`
// que alimentaba ya no existe en form.html (lo reemplazó el bloque "Qué querés hacer" de
// ba-dashboard-tickets-cliente-accesos-rapidos, cubierto más arriba en este archivo), así que no hay
// overlay que agregar para esa llamada.
//
// Mismo mecanismo de delay artificial que dashboardTicketsInterno.spec.js, por la misma razón
// (abrirFormulario espera networkidle, que no resuelve hasta que el webservice demorado responde).
function mockearWebserviceConDelay(page, nombreMetodo, table, delayMs) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, nombreMetodo)) {
      await new Promise((resolve) => setTimeout(resolve, delayMs));
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: table }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    // fallback() (no continue()): con varios mockearWebserviceConDelay apilados en el mismo test
    // (ver "se ocultan de forma independiente"), continue() manda la request directo a la red real
    // salteando los handlers registrados ANTES -- fallback() sí los encadena correctamente.
    await route.fallback();
  });
}

test('el overlay del panel de stat cards aparece mientras getDashTicketsResumen está en curso y se oculta al resolver', async ({ page }) => {
  await mockearWebserviceConDelay(page, 'getDashTicketsResumen', [{}], 500);
  const apertura = abrirDashboard(page);

  const overlay = page.locator('#CONTROL_FORM_1704212 .spinner-carga-overlay');
  // Timeout ampliado: abrirDashboard() incluye todo el flujo de login antes de llegar a esta
  // página, que puede tardar más que el timeout default de expect() (5s).
  await expect(overlay).toBeVisible({ timeout: 20000 });
  await expect(overlay).toHaveCount(0);

  await apertura;
});

test('el overlay del carrusel de novedades aparece mientras HD_GET_ARTICULOS_XCAT está en curso y se oculta al resolver', async ({ page }) => {
  await mockearWebserviceConDelay(page, 'HD_GET_ARTICULOS_XCAT', [
    { TITULO: 'Novedad de prueba', NOMBRE_CATEGORIA: 'FORMULARIOS', SLUG: 'novedad-prueba' },
  ], 500);
  const apertura = abrirDashboard(page);

  const overlay = page.locator('#carrusel-noticias .spinner-carga-overlay');
  await expect(overlay).toBeVisible({ timeout: 20000 });
  await expect(overlay).toHaveCount(0);

  await apertura;
});

test('los overlays del panel de stat cards y del carrusel de novedades se ocultan de forma independiente', async ({ page }) => {
  // Delays bien separados a propósito: el overhead acumulado de IPC de Playwright entre
  // aserciones sucesivas puede comerse cientos de ms, y un gap chico entre delays puede hacer que
  // una aserción "sigue visible" se evalúe después de que ese overlay ya se ocultó solo, sin que
  // haya ningún bug real de por medio.
  await mockearWebserviceConDelay(page, 'getDashTicketsResumen', [{}], 500);
  await mockearWebserviceConDelay(page, 'HD_GET_ARTICULOS_XCAT', [
    { TITULO: 'Novedad de prueba', NOMBRE_CATEGORIA: 'FORMULARIOS', SLUG: 'novedad-prueba' },
  ], 4000);
  const apertura = abrirDashboard(page);

  const overlayStats = page.locator('#CONTROL_FORM_1704212 .spinner-carga-overlay');
  const overlayCarrusel = page.locator('#carrusel-noticias .spinner-carga-overlay');

  await expect(overlayStats).toBeVisible({ timeout: 20000 });
  await expect(overlayCarrusel).toBeVisible({ timeout: 20000 });

  await expect(overlayStats).toHaveCount(0);
  await expect(overlayCarrusel).toBeVisible();

  await expect(overlayCarrusel).toHaveCount(0, { timeout: 10000 });
  await apertura;
});
