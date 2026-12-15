// Spec puntual (escape hatch, design D5).
//
// El frame de medios de cobro no es un ABM navegable por su cuenta: se embebe en un
// formulario contenedor (acá `abm/cambio_medio_cobro`) y sus controles recién se
// renderizan al abrir la solapa "Modalidad de Cobro". El ritual genérico se queda en
// la solapa por defecto, así que ese paso previo es lo que justifica un spec propio.
//
// `111741427-cambio_medio_cobro` queda también en el manifiesto: el genérico cubre la
// solapa por defecto y este spec la otra. La doble ejecución está declarada en la
// entrada del formulario en playwright/formularios.json (campo `specPuntual`).

const { test } = require('@playwright/test');

const { smokeFormulario, describir } = require('../helpers/smoke');

const FORMULARIO = '111741427-cambio_medio_cobro';

test(`${FORMULARIO} — solapa Modalidad de Cobro (frame de medios de cobro) responde`, async ({ page }) => {
  const conteos = await smokeFormulario({
    page,
    formulario: FORMULARIO,
    pasoPrevio: async (pagina) => {
      await pagina.getByRole('tab', { name: 'Modalidad de Cobro' }).click();
    },
  });
  test.info().annotations.push({ type: 'controles', description: describir(conteos) });
});
