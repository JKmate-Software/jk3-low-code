const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

// DESARROLLO solo tiene PRJ_PARAGUAY activo en TABLA_PRECOMPILADORES (consultado directo antes de
// escribir este spec) -- PRJ_ROVIEDO no esta disponible aca, asi que este spec solo cubre el caso
// "PRJ generico" (selSucursal oculto). El caso PRJ_ROVIEDO (selSucursal visible) queda pendiente
// para verificacion en una instancia con ese precompilador activo (ver tasks.md del change
// dm-mostrar-sucursal-solo-prj-roviedo).
const INSTANCIA = 'DESARROLLO';
const FORMULARIO = '111741626-crm_cotizacion_productos';

test('sin PRJ_ROVIEDO activo, el select de Sucursal queda oculto', async ({ page }) => {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await expect(page.locator('#selSucursal')).toBeHidden();
});
