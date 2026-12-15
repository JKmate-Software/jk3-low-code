const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '111741703-parcelas_contiguas';

async function abrirForm(page) {
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: FORMULARIO });
}

// Datos reales de DESARROLLO (tabla PARCELA, relevados con query_database de solo lectura).
// PROC_GET_PARCELA_X_LEG (detrás del browser buscarParcelaxLeg, código existente no tocado por
// este change) solo emite una parcela si tiene al menos una fila asociada en PROPUESTA -- una
// parcela sin propuestas existe en PARCELA pero el browser nunca la encuentra. Verificado con
// SELECT * FROM PROC_GET_PARCELA_X_LEG('A-13-2027') que sí la devuelve.
const COD_PARCELA_REAL = '93258367';
const LEGAJO_REAL = 'A-13-2027';

// PROC_DATOS_PARCELAS_CONTIGUAS2 (del que depende PROC_DATOS_PARCELAS_CONTIG_JK3) es un SP
// Honduras-specific (ver proposal.md - Why, {$IFDEF PRJ_HONDURAS}) que en esta instancia
// (TABLA_PRECOMPILADORES solo tiene activo PRJ_PARAGUAY) compila como stub vacio -- confirmado
// con query_database y, en runtime, con una prueba manual del desarrollador (2026-09-21): buscar
// cualquier parcela real termina siempre en el camino de error (RESULTADO=0), nunca en el mapa.
// Por eso los escenarios de render (grilla 6x6/3x3, origen, manzana, celda vacia, color) llaman
// directo a renderMapaParcelasContiguas() -- la misma funcion que consume la respuesta real del
// webservice -- con datos que replican exactamente el contrato de columnas documentado en
// design.md, en vez de depender de datos reales de CONTIGUAS2 que no existen en este entorno.
// El escenario de integracion real (mas abajo) SI pega contra el webservice real, sin mockear
// nada, y verifica exactamente el camino de error que ya confirmo el desarrollador a mano.

function celdaMock({ fila, columna, codParcela, legajo, esOrigen = 0, esMismaManzana = 0, colorWeb = null, inhumados = null }) {
  return {
    RESULTADO: 1,
    MENSAJE_ERROR: '',
    FILA: fila,
    COLUMNA: columna,
    COD_PARCELA: codParcela,
    LEGAJO: legajo,
    SALIDA_PARCELA: 'Parcela ' + fila + '-' + columna,
    ESTADO_PARCELA: 'LIBRE',
    NIVELES_VEND: '0',
    NIVELES_OCUP: '0',
    PROPUESTAS: '',
    COLOR_WEB: colorWeb,
    INHUMADOS: inhumados,
    ES_ORIGEN: esOrigen,
    ES_MISMA_MANZANA: esMismaManzana,
  };
}

function celdaVaciaMock({ fila, columna }) {
  return {
    RESULTADO: 1, MENSAJE_ERROR: '', FILA: fila, COLUMNA: columna, COD_PARCELA: null,
    LEGAJO: null, SALIDA_PARCELA: null, ESTADO_PARCELA: null, NIVELES_VEND: null,
    NIVELES_OCUP: null, PROPUESTAS: null, COLOR_WEB: null, ES_ORIGEN: 0, ES_MISMA_MANZANA: 0,
  };
}

// Grilla 6x6 (VISTA_IN=1): origen en (3,2); las 4 celdas del bloque 2x2 que lo contiene
// ((2,2),(2,3),(3,2),(3,3)) comparten manzana; (0,0) es una celda de borde sin parcela fisica.
function gridGrande({ conColor }) {
  const celdas = [];
  for (let fila = 0; fila < 6; fila++) {
    for (let columna = 0; columna < 6; columna++) {
      if (fila === 0 && columna === 0) {
        celdas.push(celdaVaciaMock({ fila, columna }));
        continue;
      }
      const esOrigen = fila === 3 && columna === 2 ? 1 : 0;
      const esMismaManzana = (fila === 2 || fila === 3) && (columna === 2 || columna === 3) ? 1 : 0;
      celdas.push(celdaMock({
        fila, columna, esOrigen, esMismaManzana,
        codParcela: 900000 + fila * 10 + columna,
        legajo: 'LEG-' + fila + '-' + columna,
        colorWeb: conColor ? '#a4a0a0' : null,
      }));
    }
  }
  return celdas;
}

// Recorte 3x3 (VISTA_IN=0) centrado en el mismo origen (3,2) -- FILA 2..4, COLUMNA 1..3.
function gridChica({ conColor }) {
  const celdas = [];
  for (let fila = 2; fila <= 4; fila++) {
    for (let columna = 1; columna <= 3; columna++) {
      const esOrigen = fila === 3 && columna === 2 ? 1 : 0;
      celdas.push(celdaMock({
        fila, columna, esOrigen,
        codParcela: 900000 + fila * 10 + columna,
        legajo: 'LEG-' + fila + '-' + columna,
        colorWeb: conColor ? '#a4a0a0' : null,
      }));
    }
  }
  return celdas;
}

// Grilla 6x6 donde las columnas 0 y 1 no tienen NINGUNA parcela real (caso real observado con
// datos de Honduras: parques donde el mapa 6x6 queda con columnas/filas enteras fuera del
// terreno físico) -- deben recortarse del render, a diferencia de una celda vacía aislada.
function gridConColumnasVacias() {
  const celdas = [];
  for (let fila = 0; fila < 6; fila++) {
    for (let columna = 0; columna < 6; columna++) {
      if (columna < 2) {
        celdas.push(celdaVaciaMock({ fila, columna }));
        continue;
      }
      const esOrigen = fila === 3 && columna === 2 ? 1 : 0;
      celdas.push(celdaMock({
        fila, columna, esOrigen,
        codParcela: 900000 + fila * 10 + columna,
        legajo: 'LEG-' + fila + '-' + columna,
      }));
    }
  }
  return celdas;
}

test.describe('parcelas_contiguas - render del mapa (via renderMapaParcelasContiguas, datos que replican el contrato del webservice)', () => {
  test('grilla grande (6x6): origen resaltado, celdas de la misma manzana distinguidas, celda de borde vacia sin color', async ({ page }) => {
    await abrirForm(page);
    await page.evaluate((datos) => renderMapaParcelasContiguas(datos), gridGrande({ conColor: true }));

    await expect(page.locator('#MAPA_GRID .celda-parcela')).toHaveCount(36);

    const origen = page.locator('#MAPA_GRID .celda-origen');
    await expect(origen).toHaveCount(1);
    await expect(origen).toHaveText(/LEG-3-2/);

    await expect(page.locator('#MAPA_GRID .celda-manzana')).toHaveCount(4);

    const vacia = page.locator('#MAPA_GRID .celda-vacia');
    await expect(vacia).toHaveCount(1);
    await expect(vacia).toHaveText('');
    await expect(vacia).not.toHaveAttribute('style', /background-color/);

    await expect(page.locator('#MAPA_LEGAJO_LABEL')).toHaveText('Legajo: LEG-3-2');
  });

  test('cambio a vista chica (3x3): 9 celdas con el origen centrado', async ({ page }) => {
    await abrirForm(page);
    await page.evaluate((datos) => renderMapaParcelasContiguas(datos), gridChica({ conColor: true }));

    const celdas = page.locator('#MAPA_GRID .celda-parcela');
    await expect(celdas).toHaveCount(9);
    await expect(page.locator('#MAPA_GRID .celda-origen')).toHaveCount(1);

    // Orden de render = FILA/COLUMNA ascendente -> el origen (3,2) es la 5ta celda (indice 4),
    // el centro exacto de una grilla de 9 celdas en orden de fila/columna.
    await expect(celdas.nth(4)).toHaveClass(/celda-origen/);
  });

  test('alternar "Sin color": ninguna celda con parcela muestra background-color, el resto de la info se mantiene', async ({ page }) => {
    await abrirForm(page);
    await page.evaluate((datos) => renderMapaParcelasContiguas(datos), gridGrande({ conColor: false }));

    const celdasConDatos = page.locator('#MAPA_GRID .celda-parcela:not(.celda-vacia)');
    await expect(celdasConDatos).toHaveCount(35);

    const total = await celdasConDatos.count();
    for (let i = 0; i < total; i++) {
      expect(await celdasConDatos.nth(i).getAttribute('style')).toBeFalsy();
    }
    await expect(page.locator('#MAPA_GRID .celda-origen')).toHaveCount(1);
    await expect(page.locator('#MAPA_LEGAJO_LABEL')).toHaveText('Legajo: LEG-3-2');
  });

  test('RESULTADO=0: muestra el mensaje de error y no dibuja ninguna celda', async ({ page }) => {
    await abrirForm(page);
    // Estado previo con datos, para confirmar que efectivamente se limpian al llegar el error.
    await page.evaluate((datos) => renderMapaParcelasContiguas(datos), gridGrande({ conColor: true }));
    await expect(page.locator('#MAPA_GRID .celda-parcela')).toHaveCount(36);

    await page.evaluate(() => renderMapaParcelasContiguas([
      { RESULTADO: 0, MENSAJE_ERROR: 'No se encontró la parcela consultada.' },
    ]));

    await expect(page.locator('#MAPA_GRID .celda-parcela')).toHaveCount(0);
    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    await expect(page.locator('#bsmsg-alert .bsmsg-mensaje')).toContainText('No se encontró la parcela consultada.');
  });

  test('celda con inhumados muestra la lista; celda sin inhumados no agrega esa línea', async ({ page }) => {
    await abrirForm(page);
    const datos = gridChica({ conColor: false });
    // El origen (3,2) tiene inhumados; el resto de las celdas no trae la propiedad.
    datos.find((c) => c.ES_ORIGEN === 1).INHUMADOS = 'Juan Pérez, María Gómez';

    await page.evaluate((d) => renderMapaParcelasContiguas(d), datos);

    const origen = page.locator('#MAPA_GRID .celda-origen');
    await expect(origen).toContainText('Inhumados: Juan Pérez, María Gómez');

    const otras = page.locator('#MAPA_GRID .celda-parcela:not(.celda-origen)');
    const total = await otras.count();
    for (let i = 0; i < total; i++) {
      await expect(otras.nth(i)).not.toContainText('Inhumados');
    }
  });

  test('columnas sin ninguna parcela real se recortan del mapa (no se muestran como celdas vacías)', async ({ page }) => {
    await abrirForm(page);
    await page.evaluate((datos) => renderMapaParcelasContiguas(datos), gridConColumnasVacias());

    // 6 filas x 4 columnas reales (se recortaron las 2 columnas totalmente vacías).
    await expect(page.locator('#MAPA_GRID .celda-parcela')).toHaveCount(24);
    await expect(page.locator('#MAPA_GRID .celda-vacia')).toHaveCount(0);

    const gridTemplateColumns = await page.locator('#MAPA_GRID').evaluate((el) => el.style.gridTemplateColumns);
    expect(gridTemplateColumns).toBe('repeat(4, 1fr)');
  });
});

test.describe('parcelas_contiguas - integracion real (webservice y browser reales, sin mocks)', () => {
  test('buscar por legajo selecciona la parcela y consulta el webservice real; el resultado esperado en esta instancia ES el camino de error (CONTIGUAS2 es un stub aca, ver tasks.md - 1.4)', async ({ page }) => {
    await abrirForm(page);

    await page.locator('#BUSCAR_LEGAJO').fill(LEGAJO_REAL);
    await page.locator('[data-COD_PROCESO_SISTEMA_CONTROL="1117412266"] .btnbuscar').click();

    // El browser buscarParcelaxLeg auto-selecciona cuando la búsqueda trae un único resultado
    // (caso exacto: el legajo real usado matchea una sola parcela) -- no llega a mostrarse el
    // modal de selección múltiple, el callback de aceptado se dispara directo.
    await expect(page.locator('#BUSCAR_LEGAJO')).toHaveValue(LEGAJO_REAL);
    await expect(page.locator('#COD_BUSCAR_LEGAJO')).toHaveValue(COD_PARCELA_REAL);

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    await expect(page.locator('#bsmsg-alert .bsmsg-mensaje')).toContainText('No se encontró la parcela consultada.');
    await expect(page.locator('#MAPA_GRID .celda-parcela')).toHaveCount(0);
  });
});
