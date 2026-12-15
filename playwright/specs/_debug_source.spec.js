const { test } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

test('find verarchivo source file v2', async ({ page }) => {
  const hits = [];
  page.on('response', async res => {
    const url = res.url();
    try {
      const ct = res.headers()['content-type'] || '';
      if (!/javascript|json|text|html/i.test(ct)) return;
      const body = await res.text();
      if (body.includes('function verarchivo') || body.includes('verarchivo(')) {
        hits.push({url, ct, snippet: body.substring(Math.max(0, body.indexOf('verarchivo')-100), body.indexOf('verarchivo')+100)});
      }
    } catch (e) {}
  });
  await abrirFormulario({ page, instancia: 'DESARROLLO', formulario: '1000010134-ConsultaMostradorServiciosSociales' });
  await page.evaluate(() => { $('#txtcodclie').val('66'); });
  await page.locator('#TAB_TAB_DOCU').click();
  await page.waitForTimeout(2000);
  console.log('---HITS---');
  console.log(JSON.stringify(hits, null, 2));
})
