const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1125813945-articulosHelpdesk';

// COD_ARTICULO_HELPDESK = 1 ("¿Como crear usuarios?"), uno de los articulos migrados
// existentes en la base de PLENITEST. La convencion de URL para abrir un registro puntual
// del ABM (confirmada en vivo con Claude in Chrome: la grilla de registros arma este mismo
// querystring al hacer click en una fila) es estado=1&clave=<id>&_external_=&browser-sel=<id>.
const COD_ARTICULO_EXISTENTE = 1;

test('abrir un registro existente carga sin error y sin ningun control de contenido ni de estado', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  const { baseUrl } = loadConfig(INSTANCIA);
  await page.goto(
    `${baseUrl}/abm/articulosHelpdesk?estado=1&clave=${COD_ARTICULO_EXISTENTE}&_external_=&browser-sel=${COD_ARTICULO_EXISTENTE}`,
    { waitUntil: 'networkidle' }
  );

  // Metadata del header sigue presente.
  await expect(page.locator('#titulo')).not.toHaveValue('');
  await expect(page.locator('#slug')).not.toHaveValue('');

  // Sin editor de contenido enriquecido ni campo de estado del header.
  await expect(page.locator('#editorContenidojs')).toHaveCount(0);
  await expect(page.locator('#contenido')).toHaveCount(0);
  await expect(page.getByText('Estado', { exact: true })).toHaveCount(0);

  // No quedo ningun mensaje de error de carga.
  await expect(page.locator('.alert-danger')).toHaveCount(0);
});
