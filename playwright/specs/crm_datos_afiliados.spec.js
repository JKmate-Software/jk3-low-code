const { test } = require('@playwright/test');

// crm_datos_afiliados (1002011645) - precarga y bloqueo del codigo postal segun la colonia
// (change dm-precarga-bloqueo-codigo-postal-afiliados).
//
// Todo el comportamiento vive detras de existePrecompilador("PRJ_MEXICO") y DESARROLLO solo tiene
// PRJ_PARAGUAY activo en TABLA_PRECOMPILADORES (ver crm_clientes.spec.js), asi que no hay forma de
// ejercitarlo contra esta instancia sin mockear el precompilador. Ademas el formulario redirige a
// /abm/crm_cotizado si no encuentra la sesion 'datosDelPlanSeleccionado'. Por decision del
// desarrollador (2026-09-25) los escenarios se validan con verificacion manual en una instancia con
// PRJ_MEXICO (ver tasks.md del change, seccion 6); este spec queda como marcador para cuando haya
// una instancia de testing con ese precompilador.
test.describe('crm_datos_afiliados - codigo postal por colonia (PRJ_MEXICO)', () => {
  test.skip(true, 'Requiere instancia con PRJ_MEXICO activo; DESARROLLO solo tiene PRJ_PARAGUAY.');

  test('al seleccionar una colonia con CP, codigo_postal muestra ese CP', async () => {});
  test('al cambiar de colonia, codigo_postal se reemplaza', async () => {});
  test('colonia sin CP deja codigo_postal vacio', async () => {});
  test('codigo_postal esta deshabilitado aun vacio', async () => {});
  test('al cambiar la localidad, codigo_postal se limpia', async () => {});
});
