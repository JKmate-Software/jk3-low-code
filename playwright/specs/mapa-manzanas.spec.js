const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const FORMULARIO = '1002011517-mapaManzanas';
const INSTANCIA = 'futuronuevo';

const CHECK_MANT = '#CHECKMANTENIMIENTOS';
const CHECK_TIPO = '#CHECKTIPOSCONTR';
const GRIS_POR_DEFECTO = '#c7c2c2';

async function abrirMapa(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
}

// COD_PARCELA es numerico y empieza con digito: '#' + cod no es un selector CSS valido sin
// escapar (la sintaxis CSS no permite que un id empiece con un digito tras el '#'), aunque el
// atributo id="..." real en el HTML no tiene ese problema. Selector por atributo en vez de '#'.
function parcelaLocator(page, codParcela) {
  return page.locator(`[id="${codParcela}"]`);
}

// Los dos checkboxes son "custom-control" de Bootstrap: el <input> real esta en el DOM pero
// visualmente tapado por su <label class="custom-control-label"> (mismo patron que intercepta
// pointer-events en .check()/.uncheck() directos sobre el input). Clickear el label es lo que
// hace un usuario real y es lo que efectivamente togglea el input por debajo.
async function clickearCheckDeModo(page, idCheck) {
  await page.locator(`label[for="${idCheck}"]`).click();
}

// El color real de cada parcela se compara contra window.datosParcelasManzanaActual (la
// misma cache que usa cambiarModo() en el propio formulario) en vez de contra un valor
// hardcodeado: los colores dependen de datos reales de la instancia (ESTADOS_DEUDAS,
// TIPOS_CONTRATOS), no de un fixture fijo.
function datosDibujados(page) {
  return page.evaluate(() => window.datosParcelasManzanaActual || []);
}

// Mismo criterio que colorDeParcela() en FORM_SCRIPTS.js: si el valor no viene con '#' (los
// COLOR_WEB de la base no siempre lo traen), se antepone antes de usarlo. Sin esto, un color
// sin '#' es un valor CSS invalido: la asignacion se ignora en silencio y el color computado
// queda en el negro heredado por defecto, no en el color real esperado.
// getComputedStyle normaliza cualquier color a rgb(...), así que se compara contra ese mismo
// formato en vez de contra el string hex crudo.
function rgbDeHex(page, valorCrudo) {
  const hex = valorCrudo ? (valorCrudo.startsWith('#') ? valorCrudo : '#' + valorCrudo) : GRIS_POR_DEFECTO;
  return page.evaluate((h) => {
    const div = document.createElement('div');
    div.style.color = h;
    document.body.appendChild(div);
    const rgb = getComputedStyle(div).color;
    div.remove();
    return rgb;
  }, hex);
}

function alerta(page) {
  return page.locator('#bsmsg-alert');
}

async function cerrarAlertaSiHay(page) {
  const boton = alerta(page).locator('button').last();
  const visible = await boton.isVisible().catch(() => false);
  if (visible) {
    await boton.click();
    await alerta(page).waitFor({ state: 'hidden', timeout: 5000 }).catch(() => null);
  }
}

// De las 91 manzanas de esta instancia (futuronuevo), solo 2 tienen MANZANA.HABILTADA_MAPA = 1
// y de esas solo esta tiene parcelas (60) - confirmado por query_database el 2026-09-21.
// Recorrer #ListaManzanas manzana por manzana hasta encontrar una habilitada es demasiado
// lento/fragil (cada intento sobre una deshabilitada dispara un BSAlert bloqueante), asi que
// se usa el deep-link que ya soporta FORM_ONLOAD.js (RequestJKMT.Query.get("COD_MANZANA")) en
// vez de manejar el listado de zonas/manzanas por UI. Si esta manzana deja de estar habilitada
// o pierde sus parcelas, los tests que dependen de ella se saltean con un mensaje explicito en
// vez de fallar por timeout.
const COD_MANZANA_HABILITADA = 1310; // "MANZANA 2 CENIZARIO"

async function dibujarManzanaHabilitada(page) {
  const pedidoDatos = page.waitForResponse(
    (res) =>
      res.request().method() === 'POST' &&
      res.url().includes('webservice/wsmetodo') &&
      (res.request().postData() || '').includes('datosMapaPacXMan'),
    { timeout: 15000 }
  ).catch(() => null);

  const urlActual = new URL(page.url());
  urlActual.searchParams.set('COD_MANZANA', String(COD_MANZANA_HABILITADA));
  await page.goto(urlActual.toString(), { waitUntil: 'networkidle' });

  await pedidoDatos;
  await cerrarAlertaSiHay(page);
  await page.waitForLoadState('networkidle');

  const datos = await datosDibujados(page);
  test.skip(
    datos.length === 0,
    `La manzana ${COD_MANZANA_HABILITADA} ya no tiene parcelas dibujables en esta instancia.`
  );
  return datos.length;
}

test.describe('Mapa de Manzanas - modos de coloreado por mantenimiento y tipo de contrato', () => {

  test('modo por defecto (ambos checks destildados) colorea por ESTADOS_PARCELA.COLOR_WEB', async ({ page }) => {
    await abrirMapa(page);
    await dibujarManzanaHabilitada(page);

    await expect(page.locator(CHECK_MANT)).not.toBeChecked();
    await expect(page.locator(CHECK_TIPO)).not.toBeChecked();

    const datos = await datosDibujados(page);
    for (const parcela of datos.slice(0, 5)) {
      const esperado = await rgbDeHex(page, parcela.COLOR_WEB);
      await expect(parcelaLocator(page, parcela.COD_PARCELA)).toHaveCSS('fill', esperado);
    }
  });

  test('tildar Visualizar Mantenimientos colorea por estado de mantenimiento y actualiza la leyenda', async ({ page }) => {
    await abrirMapa(page);
    await dibujarManzanaHabilitada(page);
    const datos = await datosDibujados(page);

    await clickearCheckDeModo(page, 'CHECKMANTENIMIENTOS');
    await expect(page.locator(CHECK_TIPO)).not.toBeChecked();

    for (const parcela of datos.slice(0, 5)) {
      const esperado = await rgbDeHex(page, parcela.COLOR_MANT_WEB);
      await expect(parcelaLocator(page, parcela.COD_PARCELA)).toHaveCSS('fill', esperado);
    }

    const estadosPresentes = new Set(datos.map((p) => p.ESTADO_MANT || 'SIN MANT'));
    const textoLeyenda = await page.locator('#Estados').innerText();
    for (const estado of estadosPresentes) {
      expect(textoLeyenda).toContain(estado);
    }
  });

  test('tildar Visualizar Tipos Contratos colorea por tipo de contrato y actualiza la leyenda', async ({ page }) => {
    await abrirMapa(page);
    await dibujarManzanaHabilitada(page);
    const datos = await datosDibujados(page);

    await clickearCheckDeModo(page, 'CHECKTIPOSCONTR');
    await expect(page.locator(CHECK_MANT)).not.toBeChecked();

    for (const parcela of datos.slice(0, 5)) {
      const esperado = await rgbDeHex(page, parcela.COLOR_TIPO_CONT_WEB);
      await expect(parcelaLocator(page, parcela.COD_PARCELA)).toHaveCSS('fill', esperado);
    }

    const tiposPresentes = new Set(
      datos.map((p) => (p.COD_ESTADO_TIPO_CONT != null ? p.TIPO_CONTRATO : 'SIN CONTRATO'))
    );
    const textoLeyenda = await page.locator('#Estados').innerText();
    for (const tipo of tiposPresentes) {
      expect(textoLeyenda).toContain(tipo);
    }
  });

  test('tildar un check destilda el otro (exclusion mutua)', async ({ page }) => {
    await abrirMapa(page);
    await dibujarManzanaHabilitada(page);

    await clickearCheckDeModo(page, 'CHECKMANTENIMIENTOS');
    await expect(page.locator(CHECK_MANT)).toBeChecked();

    await clickearCheckDeModo(page, 'CHECKTIPOSCONTR');
    await expect(page.locator(CHECK_TIPO)).toBeChecked();
    await expect(page.locator(CHECK_MANT)).not.toBeChecked();

    await clickearCheckDeModo(page, 'CHECKMANTENIMIENTOS');
    await expect(page.locator(CHECK_MANT)).toBeChecked();
    await expect(page.locator(CHECK_TIPO)).not.toBeChecked();
  });

  test('cambiar de modo no dispara una request nueva a datosMapaPacXMan', async ({ page }) => {
    await abrirMapa(page);
    await dibujarManzanaHabilitada(page);

    const pedidosDatos = [];
    page.on('request', (req) => {
      if ((req.postData() || '').includes('datosMapaPacXMan')) {
        pedidosDatos.push(req.url());
      }
    });

    await clickearCheckDeModo(page, 'CHECKMANTENIMIENTOS');
    await clickearCheckDeModo(page, 'CHECKTIPOSCONTR');
    await clickearCheckDeModo(page, 'CHECKTIPOSCONTR');
    await page.waitForTimeout(500);

    expect(pedidosDatos).toHaveLength(0);
  });

  test('una parcela con COD_ESTADO_MANT = -1 aparece etiquetada SIN MANT', async ({ page }) => {
    await abrirMapa(page);
    await dibujarManzanaHabilitada(page);
    const datos = await datosDibujados(page);
    const sinMant = datos.find((p) => p.COD_ESTADO_MANT === -1);
    test.skip(!sinMant, 'Ninguna parcela dibujada quedo sin mantenimiento (COD_ESTADO_MANT = -1).');

    await clickearCheckDeModo(page, 'CHECKMANTENIMIENTOS');

    const esperado = await rgbDeHex(page, sinMant.COLOR_MANT_WEB);
    await expect(parcelaLocator(page, sinMant.COD_PARCELA)).toHaveCSS('fill', esperado);
    await expect(page.locator('#Estados')).toContainText('SIN MANT');
  });

  test('los checks quedan deshabilitados en "Todas las Manzanas" y habilitados al dibujar una manzana', async ({ page }) => {
    await abrirMapa(page);
    await dibujarManzanaHabilitada(page);

    await expect(page.locator(CHECK_MANT)).toBeEnabled();
    await expect(page.locator(CHECK_TIPO)).toBeEnabled();

    // #BuscarManzanas ("Todas Las Manzanas") queda oculto por FORM_SCRIPTS.js
    // ($("#BuscarManzanas").hide(), sin ningun .show() posterior en el formulario) - es
    // codigo pre-existente, ajeno a este change. click({force:true}) no alcanza (Playwright
    // sigue exigiendo visibilidad para el click real), asi que se dispara el evento DOM
    // directamente para ejercitar el mismo handler (BUSCARMANZANAS_CLICK) que un usuario
    // dispararia si el boton fuera visible, sin depender de que lo sea.
    await page.locator('#BuscarManzanas').dispatchEvent('click');
    await expect(page.locator(CHECK_MANT)).toBeDisabled();
    await expect(page.locator(CHECK_TIPO)).toBeDisabled();

    await dibujarManzanaHabilitada(page);
    await expect(page.locator(CHECK_MANT)).toBeEnabled();
    await expect(page.locator(CHECK_TIPO)).toBeEnabled();
  });

  test('una parcela resaltada en amarillo por Alerta() permanece amarilla al cambiar de modo', async ({ page }) => {
    await abrirMapa(page);
    await dibujarManzanaHabilitada(page);
    const datos = await datosDibujados(page);
    const parcela = datos[0];

    // Alerta() normalmente se dispara al seleccionar una parcela via el browser de
    // busqueda (BuscarParcela/BuscarDNI/etc.); se invoca aca directamente sobre la
    // primera parcela dibujada para ejercitar la misma funcion real del formulario sin
    // depender de esa UI de busqueda, que no es el objeto de este caso.
    await page.evaluate((cod) => {
      window.Alerta(cod, 'test', 0);
    }, parcela.COD_PARCELA);

    await expect(parcelaLocator(page, parcela.COD_PARCELA)).toHaveCSS('fill', 'rgb(255, 255, 0)');

    await clickearCheckDeModo(page, 'CHECKMANTENIMIENTOS');
    await expect(parcelaLocator(page, parcela.COD_PARCELA)).toHaveCSS('fill', 'rgb(255, 255, 0)');

    await clickearCheckDeModo(page, 'CHECKTIPOSCONTR');
    await expect(parcelaLocator(page, parcela.COD_PARCELA)).toHaveCSS('fill', 'rgb(255, 255, 0)');
  });
});

test.describe('Mapa de Manzanas - fondo blanco y ancho de parcela para el LEGAJO', () => {

  test('el poligono de fondo de la manzana (class Manzana) es blanco, no negro', async ({ page }) => {
    await abrirMapa(page);
    await dibujarManzanaHabilitada(page);

    const fill = await page
      .locator('#SvgManzana polygon.Manzana')
      .evaluate((el) => getComputedStyle(el).fill);
    expect(fill).toBe('rgb(255, 255, 255)');
  });

});

// Reemplaza al test del 22/09 "el rectangulo de cada parcela es igual o mas ancho que su LEGAJO
// renderizado": ensanchar el poligono invadia a las parcelas contiguas (change
// rg-mapamanzanas-fuente-legajo-ajustada). Ahora el poligono no se toca y se reduce la fuente.
test.describe('Mapa de Manzanas - fuente del LEGAJO ajustada y capa de textos', () => {

  test('los puntos de cada parcela son los de datosMapaPacXMan (no se ensancha)', async ({ page }) => {
    await abrirMapa(page);
    await dibujarManzanaHabilitada(page);

    // Los puntos dibujados son X/Y del SP menos el minimo de getPuntosManzana (menorX/menorY), que
    // el test no conoce. Se compara entonces el ancho: max(X) - min(X) del poligono dibujado debe
    // ser igual al de los puntos crudos, que no depende de ese desplazamiento.
    const diferencias = await page.evaluate(() => {
      const resultado = [];
      (window.datosParcelasManzanaActual || []).forEach((p) => {
        const poligono = document.querySelector(`#SvgManzana polygon.Parcela[id="${p.COD_PARCELA}"]`);
        if (!poligono) {
          return;
        }
        const xs = poligono.getAttribute('points').trim().split(/\s+/).map((par) => parseFloat(par.split(',')[0]));
        const xsDatos = [p.X_PUNTO_UNO, p.X_PUNTO_DOS, p.X_PUNTO_TRES, p.X_PUNTO_CUATRO];
        resultado.push({
          cod: p.COD_PARCELA,
          anchoDibujado: Math.max(...xs) - Math.min(...xs),
          anchoDatos: Math.max(...xsDatos) - Math.min(...xsDatos),
        });
      });
      return resultado;
    });

    expect(diferencias.length).toBeGreaterThan(0);
    for (const { cod, anchoDibujado, anchoDatos } of diferencias) {
      expect(anchoDibujado, `parcela ${cod}: ancho dibujado vs. ancho de los datos`).toBeCloseTo(anchoDatos, 3);
    }
  });

  test('el LEGAJO de cada parcela entra en el ancho real de su poligono', async ({ page }) => {
    await abrirMapa(page);
    await dibujarManzanaHabilitada(page);

    // Mismo padding y fuente minima que ajustarFuenteLegajos() en FORM_SCRIPTS.js: las que
    // quedaron en la fuente minima pueden no entrar y se excluyen del chequeo de ancho.
    const medidas = await page.evaluate(() => {
      const resultado = [];
      document.querySelectorAll('#SvgManzana .CapaTextos text.LegajoParcela').forEach((texto) => {
        const cod = texto.getAttribute('data-cod-parcela');
        const poligono = document.querySelector(`#SvgManzana polygon.Parcela[id="${cod}"]`);
        if (!poligono) {
          return;
        }
        resultado.push({
          cod,
          anchoPoligono: poligono.getBBox().width,
          anchoTexto: texto.getComputedTextLength(),
          fuente: parseFloat(texto.getAttribute('font-size')),
        });
      });
      return resultado;
    });

    expect(medidas.length).toBeGreaterThan(0);
    for (const { cod, anchoPoligono, anchoTexto, fuente } of medidas) {
      if (fuente <= 6) {
        continue;
      }
      expect(anchoTexto + 8, `parcela ${cod}: ancho de LEGAJO + padding vs. ancho de poligono`).toBeLessThanOrEqual(
        anchoPoligono + 0.5
      );
    }
  });

  test('los nombres de inhumado largos quedan dentro de su parcela y debajo del LEGAJO', async ({ page }) => {
    await abrirMapa(page);

    // La manzana de prueba no tiene inhumados: se inyectan nombres largos (con apellidos largos, como
    // los de las manzanas CPC-x de JARDINES DE PAZ CEIBEÑOS) en la respuesta de datosMapaPacXMan, solo
    // en el navegador del test, para ejercitar ajustarNombresParcela() sin tocar la base.
    const nombres = [
      'DAVILA MARROQUIN LETICIA GUADALUPE',
      'RAMIREZ MARTINEZ BEXY YOLIBETH',
      'VELASQUEZ JULIO EDUARDO',
      'CARCAMO CARDENAS JESUS',
    ];
    await page.route('**/webservice/wsmetodo**', async (route) => {
      if (!(route.request().postData() || '').includes('datosMapaPacXMan')) {
        return route.continue();
      }
      const res = await route.fetch();
      let json;
      try {
        json = JSON.parse(await res.text());
      } catch (e) {
        return route.fulfill({ response: res });
      }
      let i = 0;
      const recorrer = (o) => {
        if (Array.isArray(o)) {
          o.forEach(recorrer);
          return;
        }
        if (o && typeof o === 'object') {
          if ('COD_PARCELA' in o) {
            o.NOMBRE_INHUMADO = nombres[i % nombres.length];
            i++;
          }
          Object.values(o).forEach(recorrer);
        }
      };
      recorrer(json);
      return route.fulfill({ response: res, body: JSON.stringify(json) });
    });

    await dibujarManzanaHabilitada(page);

    const resultado = await page.evaluate(() => {
      const fuera = [];
      let total = 0;
      document.querySelectorAll('#SvgManzana .CapaTextos text.NombreInhumado').forEach((t) => {
        const cod = t.getAttribute('data-cod-parcela');
        const pol = document.querySelector(`#SvgManzana polygon.Parcela[id="${cod}"]`);
        const legajo = document.querySelector(`#SvgManzana .CapaTextos text.LegajoParcela[data-cod-parcela="${cod}"]`);
        const bp = pol.getBBox();
        const bl = legajo.getBBox();
        const fuenteNombre = parseFloat(t.getAttribute('font-size'));
        const fuenteLegajo = parseFloat(legajo.getAttribute('font-size'));
        total++;
        if (fuenteNombre > fuenteLegajo) {
          fuera.push({ cod, motivo: `fuente nombre ${fuenteNombre} > legajo ${fuenteLegajo}` });
        }
        t.querySelectorAll('tspan').forEach((ts) => {
          const b = ts.getBBox();
          const tol = 0.5;
          if (b.x < bp.x - tol || b.x + b.width > bp.x + bp.width + tol) {
            fuera.push({ cod, motivo: `ancho: "${ts.textContent}"` });
          }
          if (b.y < bl.y + bl.height - tol || b.y + b.height > bp.y + bp.height + tol) {
            fuera.push({ cod, motivo: `alto: "${ts.textContent}"` });
          }
        });
      });
      return { total, fuera };
    });

    expect(resultado.total).toBeGreaterThan(0);
    expect(resultado.fuera).toEqual([]);
  });

  test('los textos estan en la capa CapaTextos, despues de todas las parcelas', async ({ page }) => {
    await abrirMapa(page);
    await dibujarManzanaHabilitada(page);

    const estructura = await page.evaluate(() => {
      const svg = document.querySelector('#SvgManzana');
      const capa = svg.querySelector('g.CapaTextos');
      const poligonos = Array.from(svg.querySelectorAll('polygon.Parcela'));
      const ultimoPoligono = poligonos[poligonos.length - 1];
      return {
        textosDentroDeParcela: svg.querySelectorAll('a[id^="P_"] text').length,
        hayCapa: !!capa,
        legajosEnCapa: capa ? capa.querySelectorAll('text.LegajoParcela').length : 0,
        cantidadParcelas: poligonos.length,
        capaDespuesDeParcelas: !!(capa && ultimoPoligono &&
          (ultimoPoligono.compareDocumentPosition(capa) & Node.DOCUMENT_POSITION_FOLLOWING)),
        pointerEventsTexto: capa && capa.querySelector('text')
          ? getComputedStyle(capa.querySelector('text')).pointerEvents : null,
      };
    });

    expect(estructura.textosDentroDeParcela).toBe(0);
    expect(estructura.hayCapa).toBe(true);
    expect(estructura.legajosEnCapa).toBe(estructura.cantidadParcelas);
    expect(estructura.capaDespuesDeParcelas).toBe(true);
    expect(estructura.pointerEventsTexto).toBe('none');
  });
});
