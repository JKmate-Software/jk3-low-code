// Ritual smoke genérico: un test por cada formulario del manifiesto
// (playwright/formularios.json), contra cada entorno configurado.
//
// El nombre del test incluye el identificador del formulario, así que el filtro
// documentado alcanza a estos tests igual que a los specs puntuales:
//
//   npm test -- -g "ver_movimientos_fondos"
//   npm test -- -g "ver_movimientos_fondos" --project=DESARROLLO
//
// Qué verifica exactamente el ritual está en helpers/smoke.js. Qué NO verifica
// está en playwright/README.md: esto responde "¿el formulario abre y sus controles
// responden?", nunca "¿el circuito de negocio funciona?".

const { test } = require('@playwright/test');

const { smokeFormulario, describir } = require('../helpers/smoke');
const { formulariosDelRitualGenerico, idFormulario } = require('../helpers/manifiesto');

const formularios = formulariosDelRitualGenerico();

test.describe('smoke', () => {
  for (const entrada of formularios) {
    const formulario = idFormulario(entrada);

    test(`${formulario} abre y sus controles responden`, async ({ page }) => {
      const conteos = await smokeFormulario({ page, formulario });
      // ejercitados/encontrados por tipo de control, para ver de un vistazo qué
      // llegó a accionarse y qué estaba presente pero deshabilitado.
      test.info().annotations.push({ type: 'controles', description: describir(conteos) });
    });
  }
});
