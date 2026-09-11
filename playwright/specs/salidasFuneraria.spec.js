const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1125813951-salidasFuneraria';

// El control #salidasFunTV siempre pide PROC_GET_SALIDAS_FUN_DIA sin PFECHA (usa CURRENT_DATE
// del lado del SP, sin forma de pisarla desde la URL) -- no hay manera de reproducir un dia con
// datos reales de ambos tipos de forma estable dia a dia. Se mockea la respuesta del webservice
// (mismo patron que crm_facturacion.spec.js/crm_paso3.spec.js) para no depender de datos de HOY
// ni de un INSERT de fixture en SERVICIO_SEPELIO.
function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

// Ya viene en el orden que el SP corregido (ORDER BY agrupado, ver design.md - Decisions) tiene
// que devolver: las dos filas de Traslado primero (por HORA_SALIDA ascendente) y recien despues
// las dos de Instalacion (tambien ascendente) -- a proposito la primera Instalacion (09:00) es mas
// temprana que la segunda Traslado (10:30), para que el assert no pase "por casualidad" si alguien
// vuelve a ordenar solo por HORA_SALIDA en el futuro.
// Textos de longitud realista (tomados de un caso real de PLENITEST: BUSETA MERCEDES TJZ560 /
// HERRERA RUEDA MARIA ISABEL / MEDELLIN -> CEMENTERIO CORREGIMIENTO CAMPO HERMOSO). La primera
// version de este spec usaba textos cortos ("Auto 1 | Empleado 1") que nunca estresaban el ancho
// real de las columnas -- paso el test pero en el monitor vertical real las columnas Vehiculo/
// Empleado y Origen/Destino se pisaban entre si (a los hijos de grid/flex les faltaba min-width: 0,
// asi que no se achicaban por debajo del ancho de su contenido). Estos textos largos son los que
// hacen que ese bug se vuelva a detectar si alguien lo reintroduce.
const FILAS_AMBOS_TIPOS = [
  { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Traslado', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', ORIGEN: 'SALA VELATORIA CENTRAL', DESTINO: 'CEMENTERIO PARQUE MEMORIAL DEL NORTE' },
  { HORA_SALIDA: '2026-01-10T10:30:00', TIPO_SALIDA: 'Traslado', NOMBRE_EXTINTO: 'Gomez Alvarez Ana Maria', VEHICULO_EMPLEADO: 'BUSETA MERCEDES TJZ560 | HERRERA RUEDA MARIA ISABEL', ORIGEN: 'MEDELLIN', DESTINO: 'CEMENTERIO CORREGIMIENTO CAMPO HERMOSO' },
  { HORA_SALIDA: '2026-01-10T09:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Diaz Martinez Marta Beatriz', VEHICULO_EMPLEADO: 'FURGON RENAULT MASTER XY789Z | FERNANDEZ CASTRO JOSE LUIS', ORIGEN: 'ENTIDAD ASOCIACION MUTUAL DEL SUR', DESTINO: 'SALA VELATORIA SAN MARTIN' },
  { HORA_SALIDA: '2026-01-10T09:45:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Lopez Sanchez Ines Del Carmen', VEHICULO_EMPLEADO: 'CAMIONETA FORD TRANSIT WZ456K | ROMERO GIMENEZ CARLOS ALBERTO', ORIGEN: 'ENTIDAD COOPERATIVA DE SERVICIOS FUNEBRES', DESTINO: 'SALA VELATORIA LOS ALAMOS' },
];

async function mockearSalidas(page, filas) {
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_SALIDAS_FUN_DIA')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: filas }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });
}

test('agrupa las filas por TIPO_SALIDA (Traslado antes que Instalacion) respetando el orden que entrega el webservice', async ({ page }) => {
  await mockearSalidas(page, FILAS_AMBOS_TIPOS);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filas = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filas).toHaveCount(4);

  await expect(filas.nth(0).locator('.sf-badge')).toHaveClass(/sf-badge--traslado/);
  await expect(filas.nth(1).locator('.sf-badge')).toHaveClass(/sf-badge--traslado/);
  await expect(filas.nth(2).locator('.sf-badge')).toHaveClass(/sf-badge--instalacion/);
  await expect(filas.nth(3).locator('.sf-badge')).toHaveClass(/sf-badge--instalacion/);

  await expect(filas.nth(0).locator('.sf-hora')).toHaveText('08:00');
  await expect(filas.nth(1).locator('.sf-hora')).toHaveText('10:30');
  await expect(filas.nth(2).locator('.sf-hora')).toHaveText('09:00');
  await expect(filas.nth(3).locator('.sf-hora')).toHaveText('09:45');
});

test('en un viewport vertical (~1080x1920) las 5 columnas de cada fila y del encabezado no se recortan ni se superponen', async ({ page }) => {
  await page.setViewportSize({ width: 1080, height: 1920 });
  await mockearSalidas(page, FILAS_AMBOS_TIPOS);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await expect(page.locator('#sfFilas .sf-fila-grid.sf-fila')).toHaveCount(4);

  async function boxesDeFila(filaLocator, cantidadEsperada) {
    const columnas = filaLocator.locator('> div');
    await expect(columnas).toHaveCount(cantidadEsperada);
    const boxes = [];
    for (let i = 0; i < cantidadEsperada; i++) {
      const box = await columnas.nth(i).boundingBox();
      expect(box, `columna ${i} sin boundingBox (no deberia estar oculta)`).not.toBeNull();
      boxes.push(box);
    }
    return boxes;
  }

  function verificarSinSolapeNiRecorte(boxes, viewportWidth) {
    for (let i = 0; i < boxes.length - 1; i++) {
      // Tolerancia de 1px por redondeo de subpixel entre columnas de grid.
      expect(boxes[i].x + boxes[i].width).toBeLessThanOrEqual(boxes[i + 1].x + 1);
    }
    const ultima = boxes[boxes.length - 1];
    expect(ultima.x + ultima.width).toBeLessThanOrEqual(viewportWidth + 1);
  }

  const encabezados = await boxesDeFila(page.locator('#salidasFunTV .sf-encabezados'), 5);
  verificarSinSolapeNiRecorte(encabezados, 1080);

  const filas = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  const cantidadFilas = await filas.count();
  for (let f = 0; f < cantidadFilas; f++) {
    const boxes = await boxesDeFila(filas.nth(f), 5);
    verificarSinSolapeNiRecorte(boxes, 1080);
  }
});
