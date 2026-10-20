const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// crm_ventas (111741613): cada venta de abono periodico se pinta en #contenedor-ventas con la
// plantilla plantillaCotizacionSS (eventos/111741613-FORM_SCRIPTS.js), que trae la barra roja
// "Adeudado" alimentada por PORCENTAJE_ADEUDADO / IMPORTE_ADEUDADO de
// PROC_GET_CONTRATOS_VENDEDOR_CRM (change dm-crm-ventas-barra-adeudado).
//
// El ritual generico no alcanza: las tarjetas solo se arman al llamar cargarVentas() con un
// vendedor elegido en selVendedores, y el usuario por defecto de Playwright no tiene vendedor
// asignado. Por eso el paso previo elige un vendedor via JKSelectInstances (mismo patron que
// cambiar_lugar_receptaculo.spec.js) y dispara cargarVentas().
//
// Las aserciones son invariantes, no valores de negocio: la barra y el texto siempre quedan entre
// 0 y 100 y nunca muestran undefined/null. VENDEDOR_PRUEBA es un jefe de equipo de DESARROLLO
// (ALFREDO GARRONE, vendedor por defecto del usuario BRODRIGUEZ). En otra base puede no existir o
// no tener ventas: en ese caso el test se omite con motivo en vez de fallar.
const FORMULARIO = '111741613-crm_ventas';
const VENDEDOR_PRUEBA = { cod: 1073741880, nombre: 'ALFREDO GARRONE' };

async function cargarVentasDeVendedor(page) {
  await abrirFormulario({ page, formulario: FORMULARIO });
  await page.waitForFunction(() => !!window.JKSelectInstances && !!JKSelectInstances['selVendedores'],
    null, { timeout: 20000 });
  // selectItem dispara SELVENDEDORES_ONSELECTITEM -> cargarVentas(), que es asincrónica y muestra
  // #LOADINGVENTAS de inmediato. Se lee la visibilidad en la misma evaluación, antes de ceder el hilo.
  const indicadorVisible = await page.evaluate(([cod, nombre]) => {
    JKSelectInstances['selVendedores'].selectItem(cod, nombre);
    return $('#LOADINGVENTAS').is(':visible');
  }, [VENDEDOR_PRUEBA.cod, VENDEDOR_PRUEBA.nombre]);
  expect(indicadorVisible).toBe(true);

  await expect(page.locator('#LOADINGVENTAS')).toBeHidden({ timeout: 180000 });
  await expect(page.locator('#contenedor-ventas')).not.toBeEmpty();
}

test.describe('crm_ventas - barra Adeudado (dm-crm-ventas-barra-adeudado)', () => {
  test('crm_ventas: la barra Adeudado y su porcentaje quedan siempre entre 0 y 100', async ({ page }) => {
    // cargarVentas() trae cientos de tarjetas en una llamada sincronica (~1,5 min en DESARROLLO).
    test.setTimeout(300000);
    await cargarVentasDeVendedor(page);

    const tarjetas = page.locator('#contenedor-ventas .contenedor-agenda-det')
      .filter({ hasText: 'Adeudado:' });
    const cantidad = await tarjetas.count();
    test.skip(cantidad === 0,
      `el vendedor ${VENDEDOR_PRUEBA.cod} no tiene ventas de abono periodico en este entorno`);
    test.info().annotations.push({ type: 'tarjetas', description: `${cantidad} con barra Adeudado` });

    // Se leen todas las tarjetas de una vez en el navegador (pueden ser cientos).
    const valores = await tarjetas.evaluateAll((nodos) => nodos.map((nodo) => {
      const fila = Array.from(nodo.querySelectorAll('.d-flex.align-items-center'))
        .find((f) => f.textContent.includes('Adeudado:'));
      const barra = fila.querySelector('.progress-bar.status-red');
      return {
        texto: nodo.textContent,
        ancho: barra.style.width,
        ariaValor: barra.getAttribute('aria-valuenow'),
        porcentaje: fila.querySelector('.pct-width').textContent.trim(),
      };
    }));

    for (const v of valores) {
      expect(v.texto).not.toMatch(/undefined|null|NaN/);
      expect(v.texto).toContain('Importe adeudado:');
      expect(v.porcentaje).toMatch(/^\d{1,3}%$/);

      const porcentaje = parseInt(v.porcentaje, 10);
      expect(porcentaje).toBeGreaterThanOrEqual(0);
      expect(porcentaje).toBeLessThanOrEqual(100);
      expect(v.ancho).toBe(`${porcentaje}%`);
      expect(v.ariaValor).toBe(String(porcentaje));
    }
  });

  test('crm_ventas: limpiar el vendedor no da error y muestra el aviso', async ({ page }) => {
    test.setTimeout(300000);
    await cargarVentasDeVendedor(page);

    // clean() dispara SELVENDEDORES_ONSELECTITEM -> cargarVentas() con el combo vacío. Antes del fix
    // eso mandaba COD_VENDEDOR: "" al webservice y volvía "Input string was not in a correct format."
    await page.evaluate(() => JKSelectInstances['selVendedores'].clean());

    const alerta = page.locator('#bsmsg-alert');
    const aviso = page.locator('#contenedor-ventas', { hasText: 'Seleccioná un vendedor' });
    await expect(alerta.or(aviso).first()).toBeVisible({ timeout: 30000 });

    const textoAlerta = await alerta.isVisible()
      ? await alerta.locator('.bsmsg-mensaje').textContent()
      : '';
    expect(textoAlerta).toBe('');
    await expect(aviso).toBeVisible();
    await expect(page.locator('#LOADINGVENTAS')).toBeHidden();
  });
});
