// Spec puntual (escape hatch, design D5).
//
// El frame de domicilios se embebe dentro de `abm/clientes`, en la solapa "Datos
// adicionales". El ritual genérico abre el formulario en su solapa por defecto, así
// que nunca llega a renderizar estos controles: el paso "abrir la solapa" no se
// puede inferir desde el DOM inicial. Eso, y solo eso, es lo que justifica un spec
// propio — el resto (entornos, sesión, disponibilidad, aserciones) es el mismo
// mecanismo que usa el genérico.
//
// `1111111486-clientes` queda también en el manifiesto: el genérico cubre la solapa
// por defecto y este spec la otra. La doble ejecución está declarada en la entrada
// del formulario en playwright/formularios.json (campo `specPuntual`).

const { test } = require('@playwright/test');

const { smokeFormulario, describir } = require('../helpers/smoke');

const FORMULARIO = '1111111486-clientes';

test(`${FORMULARIO} — solapa Datos adicionales (frame de domicilios) responde`, async ({ page }) => {
  const conteos = await smokeFormulario({
    page,
    formulario: FORMULARIO,
    pasoPrevio: async (pagina) => {
      await pagina.locator('#TAB_tpDatosAdicionales').click();
    },
  });
  test.info().annotations.push({ type: 'controles', description: describir(conteos) });
});
