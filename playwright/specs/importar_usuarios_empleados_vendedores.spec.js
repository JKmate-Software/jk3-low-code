const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');
const { buildXlsxBuffer } = require('../helpers/xlsx-builder');

// Cada corrida usa un sufijo unico (timestamp) para ALIAS/NRO_DOCUMENTO: la tabla de
// staging SEMI_USR_EMP_VEND no tiene deduplicacion (decision de diseno explicita) y
// Guardar da de alta USUARIOS/EMPLEADOS/VENDEDOR reales contra la instancia DESARROLLO,
// asi que hace falta evitar colisiones entre corridas sin depender de limpiar datos.
const SUFIJO = Date.now().toString();
const ALIAS_VALIDO = `PWTEST_OK_${SUFIJO}`;
const ALIAS_CATALOGO_INEXISTENTE = `PWTEST_CAT_${SUFIJO}`;
const ALIAS_CAMPO_FALTANTE = `PWTEST_REQ_${SUFIJO}`;
// VENDEDOR.NRO_DOCUMENTO es INTEGER (max ~2.1e9) -- el timestamp completo (13 digitos)
// desborda el CAST en PROC_INS_USR_EMP_VEND. Se acota a 8 digitos + 1 digito de fila.
const BASE_NRO_DOCUMENTO = Date.now() % 90000000;
const COD_PERFIL_SEG_INEXISTENTE = '999999999';
const COD_BARRIO_VALIDO = '1073741825'; // existente en la instancia DESARROLLO

const ENCABEZADOS = [
  'ALIAS', 'CLAVE_ACCESO', 'EMAIL', 'COD_PERFIL_SEG', 'COD_USUARIO_CAJA',
  'COD_VENDEDOR_POR_DEFECTO', 'VER_TODAS_CAJAS', 'PERMITE_OTORGAR_DESCUENTOS',
  'PERMITE_EDITAR_PUNITORIOS', 'PERMITE_CAMBIAR_CAJA', 'COD_CATEGORIA', 'COD_EQUIPO',
  'LIQUIDA_COMISIONES', 'COD_ORIGEN', 'COD_FUENTE', 'COD_CAPACITADOR', 'COD_RECLUTADOR',
  'COD_PADRINO', 'APELLIDO_PATERNO', 'APELLIDO_MATERNO', 'NOMBRE_SOLO', 'COD_CAT_EMPLEADO',
  'COD_ESTADO_CIVIL', 'COD_NACIONALIDAD', 'TIPO_DOCUMENTO', 'NRO_DOCUMENTO', 'TELEFONO',
  'TELEFONO_MOVIL', 'SEXO', 'FECHA_NACIMIENTO', 'FECHA_INGRESO', 'EMAIL_CORPORATIVO',
  'EMAIL_LABORAL', 'COD_PROFESION', 'COD_NIVEL_EDUCACIONAL', 'COD_BANCO_PAGO',
  'TIPO_CUENTA', 'NRO_CUENTA', 'CALLE', 'NRO', 'COD_BARRIO',
];

function filaBase(alias, nroDocumento) {
  return [
    alias, 'Clave123', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '',
    'Apellido Test', '', 'Nombre Test', '', '', '', 'C.I.', nroDocumento, '', '', '',
    '1990-05-20', '2026-01-10', '', '', '', '', '', '', '', 'Calle Falsa', '123', COD_BARRIO_VALIDO,
  ];
}

function buildFixture() {
  const filaValida = filaBase(ALIAS_VALIDO, `${BASE_NRO_DOCUMENTO}1`);

  const filaCatalogoInexistente = filaBase(ALIAS_CATALOGO_INEXISTENTE, `${BASE_NRO_DOCUMENTO}2`);
  filaCatalogoInexistente[ENCABEZADOS.indexOf('COD_PERFIL_SEG')] = COD_PERFIL_SEG_INEXISTENTE;

  const filaCampoFaltante = filaBase(ALIAS_CAMPO_FALTANTE, `${BASE_NRO_DOCUMENTO}3`);
  filaCampoFaltante[ENCABEZADOS.indexOf('CALLE')] = ''; // CALLE es obligatorio

  return buildXlsxBuffer([
    {
      name: 'Planilla imp',
      rows: [
        ['Plantilla de prueba generada por Playwright'], // fila 1: se ignora
        ENCABEZADOS, // fila 2: encabezado
        filaValida, // fila 3
        filaCatalogoInexistente,
        filaCampoFaltante,
      ],
    },
    // Hoja de catalogo adicional: no debe leerse ni afectar la cantidad de filas cargadas.
    { name: 'Perfiles Seg', rows: [['COD_PERFIL_SEGURIDAD', 'DESCRIPCION'], ['1', 'Administrador']] },
  ]);
}

function filaGrilla(page, idGrilla, alias) {
  return page.locator(`#${idGrilla} tbody tr`, { hasText: alias });
}

// BSAlert() (site.js) abre un modal Bootstrap (#bsmsg-alert) que no se autocierra y bloquea
// clicks posteriores hasta descartarlo -- cada boton (Cargar/Validar/Guardar) dispara uno.
async function cerrarAlertaSiHay(page) {
  const modal = page.locator('#bsmsg-alert.show');
  try {
    await modal.waitFor({ state: 'visible', timeout: 3000 });
  } catch {
    return; // no aparecio ningun alert
  }
  await modal.getByRole('button').first().click();
  await modal.waitFor({ state: 'hidden' });
}

// SEMI_USR_EMP_VEND acumula filas de corridas anteriores (sin deduplicar, decision de diseno
// explicita) y la grilla (DataTables) pagina de a 10 filas -- sin filtrar, una fila de esta
// corrida puede terminar en una pagina no visible. Se usa el buscador nativo de DataTables
// (filtra sobre todas las paginas) acotado a este lote via SUFIJO.
async function filtrarGrillaPorLote(page, idGrilla) {
  const buscador = page.locator(`#${idGrilla} .dataTables_filter input[type="search"]`);
  await buscador.waitFor({ state: 'visible' });
  await buscador.fill(SUFIJO);
}

test('carga, valida y guarda un lote de importacion de usuarios/empleados/vendedores', async ({ page }) => {
  await abrirFormulario({
    page,
    instancia: 'DESARROLLO',
    formulario: '111741698-importar_usuarios_empleados_vendedores',
  });

  await test.step('Cargar archivo: las filas de "Planilla imp" quedan en la grilla sin error (5.1), las hojas de catalogo se ignoran (5.2)', async () => {
    await page.setInputFiles('#inputFileToLoad', {
      name: 'planilla-importacion.xlsx',
      mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      buffer: buildFixture(),
    });

    await page.locator('#btnCargarArchivo').click();
    await cerrarAlertaSiHay(page);
    await filtrarGrillaPorLote(page, 'grillaDatosImportacion');

    const filaValida = filaGrilla(page, 'grillaDatosImportacion', ALIAS_VALIDO);
    const filaCatalogo = filaGrilla(page, 'grillaDatosImportacion', ALIAS_CATALOGO_INEXISTENTE);
    const filaCampo = filaGrilla(page, 'grillaDatosImportacion', ALIAS_CAMPO_FALTANTE);

    await expect(filaValida).toBeVisible();
    await expect(filaCatalogo).toBeVisible();
    await expect(filaCampo).toBeVisible();

    // Solo 3 filas de "Planilla imp" para este lote -- "Perfiles Seg" (hoja de catalogo) no
    // se cuenta. Se filtra por SUFIJO (no por el total de la grilla) porque SEMI_USR_EMP_VEND
    // acumula filas de corridas anteriores sin deduplicar (decision de diseno explicita).
    await expect(page.locator('#grillaDatosImportacion tbody tr', { hasText: SUFIJO })).toHaveCount(3);

    // MENSAJE_ERROR viene vacio recien cargado (todavia no se corrio Validar).
    await expect(filaValida).not.toContainText('Falta el campo obligatorio');
    await expect(filaValida).not.toContainText('no existe');
  });

  await test.step('Validar: fila con codigo de catalogo inexistente muestra MENSAJE_ERROR (5.3)', async () => {
    await page.locator('#btnValidar').click();
    await cerrarAlertaSiHay(page);
    await filtrarGrillaPorLote(page, 'grillaDatosImportacion');

    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_CATALOGO_INEXISTENTE))
      .toContainText('no existe');
  });

  await test.step('Validar: fila con campo obligatorio vacio muestra MENSAJE_ERROR (5.4)', async () => {
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_CAMPO_FALTANTE))
      .toContainText('Falta el campo obligatorio CALLE');
  });

  await test.step('Guardar: alta exitosa para la fila sin error, mensaje de error para las salteadas (5.5)', async () => {
    // La fila valida no debe mostrar ningun mensaje de error tras Validar.
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_VALIDO)).not.toContainText('Falta el campo obligatorio');
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_VALIDO)).not.toContainText('no existe');

    await page.locator('#btnGuardar').click();
    await cerrarAlertaSiHay(page);
    await filtrarGrillaPorLote(page, 'grillaResultados');

    await expect(filaGrilla(page, 'grillaResultados', ALIAS_VALIDO)).toContainText('Alta exitosa');
    await expect(filaGrilla(page, 'grillaResultados', ALIAS_CATALOGO_INEXISTENTE)).toContainText('no existe');
    await expect(filaGrilla(page, 'grillaResultados', ALIAS_CAMPO_FALTANTE)).toContainText('Falta el campo obligatorio CALLE');
  });
});
