const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'CREAR';
const FORMULARIO = '1111111512-usuarios';

// Change: ba-abm-clientes-usuarios-sidebar (ver openspec/changes/ba-abm-clientes-usuarios-sidebar,
// capability usuarios/datagrid-clientes-usuarios). Datagrid nuevo "Clientes relacionados"
// (CONTROL_FORM_170772580 / grilla 170772581) agregado al ABM de Usuarios, TABLA_ASOCIADA =
// CLIENTES_USUARIOS. El <select> real de la columna COD_CLIENTE (SELECT AJAX) queda oculto --
// SelectJKMT lo reemplaza por un widget propio (textbox de búsqueda + dropdown). Cada fila tiene,
// en la columna "Accion", dos pares de íconos superpuestos: icon-guardar-selectgrid/
// icon-cancelar-selectgrid (visibles solo en la fila que se está agregando/editando) e
// icon-editar-selectgrid/icon-eliminar-selectgrid (visibles en el resto de las filas ya
// confirmadas) -- no hay un botón "Guardar"/"Editar"/"Borrar" de grilla aparte como en otros
// datagrids de relación de este formulario (confirmado corriendo el spec e inspeccionando el DOM
// real, no hay otro precedente en la suite para este patrón de ícono inline).
//
// Usuario de prueba: COD_USUARIO 10189 (ALIAS "usuarioprueba"), relevado con una query de solo
// lectura (SELECT ... FROM USUARIOS WHERE NOT EXISTS (SELECT 1 FROM CLIENTES_USUARIOS ...)) como
// un usuario sin ninguna fila previa en CLIENTES_USUARIOS. Cliente de prueba: COD_CLIENTE 501518
// ("IMPLANTES QUIRURGICOS S.A."), primer registro real de CLIENTES.
//
// Importante: el test NO limpia la relación que crea -- si se vuelve a correr, borrar antes a mano
// la fila de CLIENTES_USUARIOS (COD_USUARIO 10189, COD_CLIENTE 501518) desde el ABM (ver nota de
// abajo, un setup/teardown automático en el mismo spec resultó poco confiable).
//
// Causa raíz del flakiness diagnosticada (instrumentando request/response de la página y el DOM del
// widget en varias corridas reales contra CREAR):
// 1. SelectJKMT ata el handler de búsqueda al input de la fila nueva de forma asincrónica después de
//    insertarla en el DOM -- tipear antes de que termine de atarlo no dispara ninguna búsqueda AJAX.
//    `.pressSequentially()` sólo (sin un `.fill('')` previo) nunca llegó a disparar la búsqueda en
//    las corridas de esta sesión -- `.fill('')` antes de tipear sí la dispara de forma confiable
//    (dispara el 'input' del que depende el widget para (re)inicializar la búsqueda, aunque el
//    propio widget no reaccione a `.fill()` para completar un valor real).
// 2. El dropdown (`.dropdown-menu` de Bootstrap) se abre con un click sobre el input, pero es un
//    toggle -- reclickear con el dropdown ya abierto lo cierra.
// 3. Con (1) y (2) resueltos, el `<a data-itemtext>` del cliente buscado SÍ aparece en el DOM con el
//    texto correcto, pero el contenedor `.dropdown-menu` pierde la clase `show` de forma consistente
//    (el widget parece reconstruir la lista en cada búsqueda sin reaplicarla) -- un detalle cosmético
//    del menú, no de la selección en sí. Por eso se espera que el `<a>` esté ATTACHED (no VISIBLE) y
//    se lo clickea de forma nativa (`el.click()` vía `evaluate`, que no depende de la visibilidad
//    CSS) -- confirmado que ese click nativo sí dispara la selección real (el campo se deshabilita,
//    toma el valor del cliente, y la relación termina persistida en CLIENTES_USUARIOS).
const ALIAS_USUARIO_TEST = 'usuarioprueba';
const NOMBRE_CLIENTE_TEST = 'IMPLANTES QUIRURGICOS S.A.';

test('alta de una relación CLIENTES_USUARIOS desde el datagrid nuevo del ABM de Usuarios', async ({ page }) => {
  // Timeout default (30s) no alcanza para el retry generoso del buscador de cliente (ver nota de
  // causa raíz más abajo) -- la búsqueda AJAX de este widget resultó intermitente también en el
  // backend de esta instancia, no solo en el timing del lado del browser.
  test.setTimeout(60_000);
  page.on('dialog', (dialog) => dialog.accept());

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  // La grilla principal de "Registros" ya lista todos los usuarios (sin paginar vía AJAX) -- el
  // registro de prueba ya está en el DOM, alcanza con seleccionar su fila por el radio "SEL". El
  // registro carga primero en modo solo lectura -- hace falta "Editar" antes de tocar el datagrid.
  const fila = page.locator('table tbody tr', { hasText: ALIAS_USUARIO_TEST }).first();
  await fila.locator('input[type="radio"]').click();
  // Esperar a que el registro realmente haya cargado (no solo que el botón exista) -- el campo
  // Alias (CONTROL_FORM_4775) se llena de forma asincrónica tras seleccionar la fila.
  await expect(page.locator('#CONTROL_FORM_4775')).toHaveValue(ALIAS_USUARIO_TEST);

  const botonEditar = page.locator('#boton-barra-editar');
  await expect(botonEditar).toBeVisible();
  await expect(async () => {
    await botonEditar.click();
    await expect(botonEditar).toBeHidden({ timeout: 2000 });
  }).toPass({ timeout: 15000 });

  const grid = page.locator('#CONTROL_FORM_170772581');
  await expect(async () => {
    await page.locator('a:has-text("Clientes relacionados")').first().click();
    await expect(grid).toBeVisible({ timeout: 2000 });
  }).toPass({ timeout: 15000 });

  await expect(grid.locator('tbody tr', { hasText: NOMBRE_CLIENTE_TEST })).toHaveCount(0);

  // Alta de fila: Agregar -> completar el selector de cliente -> confirmar la fila.
  await page.locator('button[onclick*="agregarFilaGrilla(\'CONTROL_FORM_170772581\'"]').first().click();

  const filaNueva = grid.locator('tbody tr').last();
  const selectCliente = filaNueva.getByRole('textbox');
  const opcionCliente = filaNueva.locator(`a[data-itemtext="${NOMBRE_CLIENTE_TEST}"]`);
  const dropdownCliente = filaNueva.locator('.dropdown-menu').first();
  // Ver nota de causa raíz arriba: reintentar click (solo si el dropdown no está ya abierto) +
  // fill('') + tipeo hasta que el item buscado esté ATTACHED (no VISIBLE -- el contenedor pierde la
  // clase `show` aunque la búsqueda haya funcionado), y clickearlo de forma nativa.
  await expect(async () => {
    if (!(await dropdownCliente.isVisible())) {
      await selectCliente.click();
    }
    await selectCliente.fill('');
    await selectCliente.pressSequentially(NOMBRE_CLIENTE_TEST, { delay: 100 });
    await expect(opcionCliente).toBeAttached({ timeout: 5000 });
  }).toPass({ timeout: 45_000 });
  await opcionCliente.evaluate((el) => el.click());

  await expect(selectCliente).toBeDisabled();
  await expect(selectCliente).toHaveValue(NOMBRE_CLIENTE_TEST);

  // Confirmar la fila con el ícono check inline (no hay botón "Guardar" de grilla separado).
  await filaNueva.locator('.icon-guardar-selectgrid').click();

  // Recién al grabar el registro completo se persiste la fila en CLIENTES_USUARIOS.
  await page.locator('#boton-barra-guardar').click();
  await expect(botonEditar).toBeVisible();
  // Grabar dispara un refresco de la página que deja al link del tab temporalmente no-accionable
  // (en medio de un reflow/recarga) -- un timeout de click largo (default) puede consumir todo el
  // presupuesto del toPass en un solo intento; acotarlo para que haya margen de reintentar.
  await expect(async () => {
    await page.locator('a:has-text("Clientes relacionados")').first().click({ timeout: 3000 });
    await expect(grid).toBeVisible({ timeout: 2000 });
  }).toPass({ timeout: 20000 });
  await expect(grid.locator('tbody tr', { hasText: NOMBRE_CLIENTE_TEST })).toBeVisible();
});
