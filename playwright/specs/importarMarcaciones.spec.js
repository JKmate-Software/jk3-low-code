const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1112514008-ImportarMarcaciones';

// PoblarGrilla (eventos/1112514008-FORM_SCRIPTS.js) es la funcion que puebla GRILLA_IMP desde
// WS_PROC_GET_HORARIOS_IMP -- ver openspec/changes/fl-fix-race-condition-poblargrilla-importarmarcaciones.
// En vez de reproducir el flujo completo de importacion (subir CSV + Procesar, que en el path
// real dispara PoblarGrilla hasta 3 veces seguidas segun proposal.md), se invoca la funcion
// global directamente via page.evaluate -- mismo patron que frame_medios_cobros.spec.js con
// FRAME_MODCOBRO_AsignarCliente/FRAME_MODCOBRO_cargarMedioCobro -- para forzar invocaciones
// concurrentes deterministicas sin depender de datos reales de importacion.

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

function filaHorario(nombre, tipo = 'I') {
  return {
    ZONA: 'ZONA TEST',
    SUCURSAL: 'SUCURSAL TEST',
    NOMBRE: nombre,
    FECHA: '2026-01-10 08:00:00',
    TIPO_RESGISTRO: tipo,
    OBSERVACIONES: '',
  };
}

// handler recibe (route, postData) solo para las llamadas a WS_PROC_GET_HORARIOS_IMP; el resto
// de los metodos (login, etc.) sigue de largo sin mockear.
async function mockearHorarios(page, handler) {
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';
    if (!bodyIncluyeMetodo(postData, 'WS_PROC_GET_HORARIOS_IMP')) {
      await route.continue();
      return;
    }
    await handler(route, postData);
  });
}

test('invocaciones repetidas de PoblarGrilla mientras hay una carga en curso no rompen la grilla ni disparan el error de DataTables', async ({ page }) => {
  const erroresPagina = [];
  page.on('pageerror', (err) => erroresPagina.push(err.message));

  const filas = [filaHorario('MARCADOR_OVERLAP_1'), filaHorario('MARCADOR_OVERLAP_2')];

  await mockearHorarios(page, async (route) => {
    // Demora fija para garantizar una ventana de solapamiento deterministica -- sin esto, si la
    // respuesta real vuelve muy rapido en el entorno de test, las 3 invocaciones podrian no
    // llegar a solaparse nunca y el escenario no reproduciria nada.
    await new Promise((resolve) => setTimeout(resolve, 1500));
    await route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify({ resultado: { Table: filas }, codError: 0, error: '', tipo: 'dataset' }),
    });
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  // Equivalente a las 3 invocaciones sincronicas que dispara Procesar() (una por cada bloque
  // if(resultados)/if(resultados2)/if(resultados3) exitoso) durante una importacion real, sin
  // esperar respuesta entre una y otra.
  await page.evaluate(() => {
    PoblarGrilla('WS_PROC_GET_HORARIOS_IMP', { PFILTRO: 'test-overlap' }, 'GRILLA_IMP');
    PoblarGrilla('WS_PROC_GET_HORARIOS_IMP', { PFILTRO: 'test-overlap' }, 'GRILLA_IMP');
    PoblarGrilla('WS_PROC_GET_HORARIOS_IMP', { PFILTRO: 'test-overlap' }, 'GRILLA_IMP');
  });

  await expect(page.locator('#GRILLA_IMP tbody tr')).toHaveCount(filas.length, { timeout: 8000 });

  const erroresParentNode = erroresPagina.filter((m) => m.includes("reading 'parentNode'"));
  expect(erroresParentNode).toEqual([]);
});

test('una invocacion normal de PoblarGrilla puebla la grilla correctamente', async ({ page }) => {
  const filas = [filaHorario('MARCADOR_NORMAL_1'), filaHorario('MARCADOR_NORMAL_2', 'E')];

  await mockearHorarios(page, async (route) => {
    await route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify({ resultado: { Table: filas }, codError: 0, error: '', tipo: 'dataset' }),
    });
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await page.evaluate(() => {
    PoblarGrilla('WS_PROC_GET_HORARIOS_IMP', { PFILTRO: 'test-normal' }, 'GRILLA_IMP');
  });

  await expect(page.locator('#GRILLA_IMP tbody tr')).toHaveCount(filas.length, { timeout: 5000 });
  await expect(page.locator('#GRILLA_IMP tbody tr', { hasText: 'MARCADOR_NORMAL_1' })).toBeVisible();
  await expect(page.locator('#GRILLA_IMP tbody tr', { hasText: 'MARCADOR_NORMAL_2' })).toBeVisible();
});

test('coalescea invocaciones repetidas mientras hay una carga en curso y termina mostrando los parametros de la ultima invocacion', async ({ page }) => {
  const filasPrimera = [filaHorario('MARCADOR_PRIMERA')];
  const filasSegunda = [filaHorario('MARCADOR_SEGUNDA_1'), filaHorario('MARCADOR_SEGUNDA_2')];
  const llamadas = [];

  await mockearHorarios(page, async (route, postData) => {
    const esSegunda = postData.includes('MARCADOR_FILTRO_SEGUNDA');
    llamadas.push(esSegunda ? 'segunda' : 'primera');

    if (!esSegunda) {
      // Demora la primera respuesta para dejar una ventana donde llega la segunda invocacion --
      // simula, por ejemplo, un refresco disparado justo despues de grabar informacion mientras
      // la carga anterior todavia estaba en curso.
      await new Promise((resolve) => setTimeout(resolve, 1500));
    }

    await route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify({
        resultado: { Table: esSegunda ? filasSegunda : filasPrimera },
        codError: 0, error: '', tipo: 'dataset',
      }),
    });
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await page.evaluate(() => {
    PoblarGrilla('WS_PROC_GET_HORARIOS_IMP', { PFILTRO: 'MARCADOR_FILTRO_PRIMERA' }, 'GRILLA_IMP');
  });

  // Se espera a que la primera invocacion efectivamente haya disparado su llamada al webservice
  // (cargandoGrillaImp ya en true) antes de disparar la segunda -- si no, ambas podrian llegar a
  // ejecutarse en el mismo tick y la segunda no ejercitaria el guard de coalescing.
  await page.waitForTimeout(300);

  await page.evaluate(() => {
    PoblarGrilla('WS_PROC_GET_HORARIOS_IMP', { PFILTRO: 'MARCADOR_FILTRO_SEGUNDA' }, 'GRILLA_IMP');
  });

  await expect(page.locator('#GRILLA_IMP tbody tr')).toHaveCount(filasSegunda.length, { timeout: 8000 });
  await expect(page.locator('#GRILLA_IMP tbody tr', { hasText: 'MARCADOR_SEGUNDA_1' })).toBeVisible();
  await expect(page.locator('#GRILLA_IMP tbody tr', { hasText: 'MARCADOR_SEGUNDA_2' })).toBeVisible();
  await expect(page.locator('#GRILLA_IMP tbody tr', { hasText: 'MARCADOR_PRIMERA' })).toHaveCount(0);

  // La segunda invocacion nunca dispara una llamada de red en paralelo (queda coalescida en
  // recargaPendienteParams) -- solo hay 2 llamadas reales al webservice: la primera, y la
  // recarga automatica que se dispara al completarse con los parametros de la ultima invocacion
  // recibida.
  expect(llamadas).toEqual(['primera', 'segunda']);
});
