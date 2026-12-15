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
const ALIAS_FECHA_NATIVA = `PWTEST_FECHANAT_${SUFIJO}`;
const ALIAS_USUARIO_CAJA_LITERAL = `PWTEST_UCAJA_${SUFIJO}`;
const ALIAS_VENDEDOR_DEFECTO_LITERAL = `PWTEST_VDEF_${SUFIJO}`;
const ALIAS_AUTORREF_CERO = `PWTEST_CERO_${SUFIJO}`;
const ALIAS_TIPO_CUENTA_VALIDO = `PWTEST_TCTA_${SUFIJO}`;
const ALIAS_TIPO_CUENTA_INVALIDO = `PWTEST_TCTAERR_${SUFIJO}`;
// VENDEDOR.NRO_DOCUMENTO es INTEGER (max ~2.1e9) -- el timestamp completo (13 digitos)
// desborda el CAST en PROC_INS_USR_EMP_VEND. Se acota a 8 digitos + 1 digito de fila.
const BASE_NRO_DOCUMENTO = Date.now() % 90000000;
const COD_PERFIL_SEG_INEXISTENTE = '999999999';
const COD_BARRIO_VALIDO = '1073741825'; // existente en la instancia DESARROLLO
// COD_USUARIO_CAJA/COD_VENDEDOR_POR_DEFECTO literales usados en 9.3: registros ya
// existentes en la instancia DESARROLLO (no creados por este spec), para poder validar
// contra ellos sin depender del orden de alta de otras filas del mismo lote.
const COD_USUARIO_CAJA_LITERAL = '1'; // USUARIOS.ALIAS='JMOREL', ya existente
const COD_VENDEDOR_POR_DEFECTO_LITERAL = '1'; // VENDEDOR.NOMBRE='FUTURO', ya existente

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
    // Fechas en formato DD/MM/YYYY: es como vienen las celdas de la plantilla Excel real del
    // cliente (ver tarea 4.6 en tasks.md) -- el evento las convierte a YYYY-MM-DD para Firebird.
    '20/05/1990', '10/01/2026', '', '', '', '', '', '', '', 'Calle Falsa', '123', COD_BARRIO_VALIDO,
  ];
}

function buildFixture() {
  const filaValida = filaBase(ALIAS_VALIDO, `${BASE_NRO_DOCUMENTO}1`);

  const filaCatalogoInexistente = filaBase(ALIAS_CATALOGO_INEXISTENTE, `${BASE_NRO_DOCUMENTO}2`);
  filaCatalogoInexistente[ENCABEZADOS.indexOf('COD_PERFIL_SEG')] = COD_PERFIL_SEG_INEXISTENTE;

  const filaCampoFaltante = filaBase(ALIAS_CAMPO_FALTANTE, `${BASE_NRO_DOCUMENTO}3`);
  filaCampoFaltante[ENCABEZADOS.indexOf('CALLE')] = ''; // CALLE es obligatorio

  // Tarea 8.1: celdas de FECHA_NACIMIENTO/FECHA_INGRESO con formato de fecha nativo
  // de Excel (no de texto) -- antes de la tarea 8.1, XLSX.utils.sheet_to_json sin
  // cellDates:true devolvia el numero de serie interno (ej. 36535) y la fila quedaba
  // marcada como si le faltara el campo obligatorio.
  const filaFechaNativa = filaBase(ALIAS_FECHA_NATIVA, `${BASE_NRO_DOCUMENTO}4`);
  filaFechaNativa[ENCABEZADOS.indexOf('FECHA_NACIMIENTO')] = { excelDate: '20/05/1990' };
  filaFechaNativa[ENCABEZADOS.indexOf('FECHA_INGRESO')] = { excelDate: '10/01/2026' };

  // Tarea 9.3: COD_USUARIO_CAJA/COD_VENDEDOR_POR_DEFECTO con un valor real (distinto de
  // 0), apuntando a un registro ya existente -- debe usarse literal, no autorreferenciarse.
  const filaUsuarioCajaLiteral = filaBase(ALIAS_USUARIO_CAJA_LITERAL, `${BASE_NRO_DOCUMENTO}5`);
  filaUsuarioCajaLiteral[ENCABEZADOS.indexOf('COD_USUARIO_CAJA')] = COD_USUARIO_CAJA_LITERAL;

  const filaVendedorDefectoLiteral = filaBase(ALIAS_VENDEDOR_DEFECTO_LITERAL, `${BASE_NRO_DOCUMENTO}6`);
  filaVendedorDefectoLiteral[ENCABEZADOS.indexOf('COD_VENDEDOR_POR_DEFECTO')] = COD_VENDEDOR_POR_DEFECTO_LITERAL;

  // Tarea 9.6: COD_USUARIO_CAJA=0 y COD_VENDEDOR_POR_DEFECTO=0 (autorreferencia, design.md
  // Decision 12) no deben tratarse como codigo de catalogo inexistente en Validar.
  const filaAutorreferenciaCero = filaBase(ALIAS_AUTORREF_CERO, `${BASE_NRO_DOCUMENTO}7`);
  filaAutorreferenciaCero[ENCABEZADOS.indexOf('COD_USUARIO_CAJA')] = '0';
  filaAutorreferenciaCero[ENCABEZADOS.indexOf('COD_VENDEDOR_POR_DEFECTO')] = '0';

  // Change importar-usuarios-cod-tipo-cuenta: TIPO_CUENTA con uno de los dos valores
  // nuevos agregados al dominio T_TIPO_CUENTA_BANCO -- debe validar y guardar sin error.
  const filaTipoCuentaValido = filaBase(ALIAS_TIPO_CUENTA_VALIDO, `${BASE_NRO_DOCUMENTO}8`);
  filaTipoCuentaValido[ENCABEZADOS.indexOf('TIPO_CUENTA')] = 'Cuenta Vista';

  // TIPO_CUENTA con un valor fuera del dominio -- Validar debe marcar error en la grilla.
  const filaTipoCuentaInvalido = filaBase(ALIAS_TIPO_CUENTA_INVALIDO, `${BASE_NRO_DOCUMENTO}9`);
  filaTipoCuentaInvalido[ENCABEZADOS.indexOf('TIPO_CUENTA')] = 'Billetera Virtual';

  return buildXlsxBuffer([
    {
      name: 'Planilla imp',
      rows: [
        ['Plantilla de prueba generada por Playwright'], // fila 1: se ignora
        ENCABEZADOS, // fila 2: encabezado
        filaValida, // fila 3 -- TIPO_CUENTA vacio: se importa igual, sin error (queda NULL)
        filaCatalogoInexistente,
        filaCampoFaltante,
        filaFechaNativa,
        filaUsuarioCajaLiteral,
        filaVendedorDefectoLiteral,
        filaAutorreferenciaCero,
        filaTipoCuentaValido,
        filaTipoCuentaInvalido,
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
  // 6 filas validas dan de alta (antes de 9.3/9.6 eran 2) -- cada una llama ademas a
  // PROC_ALTA_PROVEEDOR_VENDEDOR (Decision 11). El timeout default (30s) alcanzaba para 2.
  test.setTimeout(100_000);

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
    const filaFechaNativa = filaGrilla(page, 'grillaDatosImportacion', ALIAS_FECHA_NATIVA);
    const filaUsuarioCajaLiteral = filaGrilla(page, 'grillaDatosImportacion', ALIAS_USUARIO_CAJA_LITERAL);
    const filaVendedorDefectoLiteral = filaGrilla(page, 'grillaDatosImportacion', ALIAS_VENDEDOR_DEFECTO_LITERAL);
    const filaAutorreferenciaCero = filaGrilla(page, 'grillaDatosImportacion', ALIAS_AUTORREF_CERO);
    const filaTipoCuentaValido = filaGrilla(page, 'grillaDatosImportacion', ALIAS_TIPO_CUENTA_VALIDO);
    const filaTipoCuentaInvalido = filaGrilla(page, 'grillaDatosImportacion', ALIAS_TIPO_CUENTA_INVALIDO);

    await expect(filaValida).toBeVisible();
    await expect(filaCatalogo).toBeVisible();
    await expect(filaCampo).toBeVisible();
    await expect(filaFechaNativa).toBeVisible();
    await expect(filaUsuarioCajaLiteral).toBeVisible();
    await expect(filaVendedorDefectoLiteral).toBeVisible();
    await expect(filaAutorreferenciaCero).toBeVisible();
    await expect(filaTipoCuentaValido).toBeVisible();
    await expect(filaTipoCuentaInvalido).toBeVisible();

    // 9 filas de "Planilla imp" para este lote -- "Perfiles Seg" (hoja de catalogo) no
    // se cuenta. Se filtra por SUFIJO (no por el total de la grilla) porque SEMI_USR_EMP_VEND
    // acumula filas de corridas anteriores sin deduplicar (decision de diseno explicita).
    await expect(page.locator('#grillaDatosImportacion tbody tr', { hasText: SUFIJO })).toHaveCount(9);

    // MENSAJE_ERROR viene vacio recien cargado (todavia no se corrio Validar).
    await expect(filaValida).not.toContainText('Falta el campo obligatorio');
    await expect(filaValida).not.toContainText('no existe');
  });

  await test.step('Cargar archivo: una celda de fecha con formato nativo de Excel (no texto) se carga sin perder el dato (8.1)', async () => {
    // Antes de la tarea 8.1 esta fila hubiera quedado con FECHA_NACIMIENTO/FECHA_INGRESO
    // sin cargar (parseFechaOrUndefined no reconocia el numero de serie de Excel), y
    // Validar la hubiera marcado con "Falta el campo obligatorio FECHA_NACIMIENTO".
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_FECHA_NATIVA))
      .not.toContainText('Falta el campo obligatorio');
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

  await test.step('Validar: la fila con fecha nativa de Excel valida sin error (8.1)', async () => {
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_FECHA_NATIVA))
      .not.toContainText('Falta el campo obligatorio');
  });

  await test.step('Validar: COD_USUARIO_CAJA/COD_VENDEDOR_POR_DEFECTO literales (registro ya existente) validan sin error (9.3)', async () => {
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_USUARIO_CAJA_LITERAL)).not.toContainText('no existe');
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_VENDEDOR_DEFECTO_LITERAL)).not.toContainText('no existe');
  });

  await test.step('Validar: COD_USUARIO_CAJA=0 y COD_VENDEDOR_POR_DEFECTO=0 no se tratan como codigo de catalogo inexistente (9.6)', async () => {
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_AUTORREF_CERO)).not.toContainText('no existe');
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_AUTORREF_CERO)).not.toContainText('Falta el campo obligatorio');
  });

  await test.step('Validar: TIPO_CUENTA con uno de los valores nuevos del dominio valida sin error', async () => {
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_TIPO_CUENTA_VALIDO)).not.toContainText('no es válido');
  });

  await test.step('Validar: TIPO_CUENTA con un valor fuera del dominio muestra MENSAJE_ERROR', async () => {
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_TIPO_CUENTA_INVALIDO))
      .toContainText("El TIPO_CUENTA 'Billetera Virtual' no es válido");
  });

  await test.step('Guardar: alta exitosa para las filas sin error, mensaje de error para las salteadas (5.5, 8.1, 9.3, 9.6)', async () => {
    // Las filas sin error no deben mostrar ningun mensaje de error tras Validar.
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_VALIDO)).not.toContainText('Falta el campo obligatorio');
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_VALIDO)).not.toContainText('no existe');
    await expect(filaGrilla(page, 'grillaDatosImportacion', ALIAS_FECHA_NATIVA)).not.toContainText('Falta el campo obligatorio');

    await page.locator('#btnGuardar').click();
    await cerrarAlertaSiHay(page);
    await filtrarGrillaPorLote(page, 'grillaResultados');

    await expect(filaGrilla(page, 'grillaResultados', ALIAS_VALIDO)).toContainText('Alta exitosa');
    await expect(filaGrilla(page, 'grillaResultados', ALIAS_CATALOGO_INEXISTENTE)).toContainText('no existe');
    await expect(filaGrilla(page, 'grillaResultados', ALIAS_CAMPO_FALTANTE)).toContainText('Falta el campo obligatorio CALLE');
    // Alta exitosa con la fecha nativa de Excel ya convertida correctamente (8.1) --
    // la verificacion de que ademas quedo un Proveedor asociado (8.2-8.3) es manual (8.7).
    await expect(filaGrilla(page, 'grillaResultados', ALIAS_FECHA_NATIVA)).toContainText('Alta exitosa');
    // 9.3: PROC_LIST_RES_USR_EMP_VEND no expone COD_USUARIO_CAJA/COD_VENDEDOR_POR_DEFECTO
    // (mismo motivo por el que 8.2-8.3 quedo manual en 8.7 -- sin helper de Playwright para
    // consultar Firebird directo) -- se confirma aqui que la fila se dio de alta, y el valor
    // literal grabado en USUARIOS se verifica aparte con una consulta directa (ver tasks.md 9.3).
    await expect(filaGrilla(page, 'grillaResultados', ALIAS_USUARIO_CAJA_LITERAL)).toContainText('Alta exitosa');
    await expect(filaGrilla(page, 'grillaResultados', ALIAS_VENDEDOR_DEFECTO_LITERAL)).toContainText('Alta exitosa');
    // 9.6: la fila con 0/0 tambien se da de alta con normalidad (autorreferencia al propio
    // Usuario/Vendedor recien creado, ver design.md Decision 12).
    await expect(filaGrilla(page, 'grillaResultados', ALIAS_AUTORREF_CERO)).toContainText('Alta exitosa');
    // TIPO_CUENTA con valor nuevo del dominio se persiste sin error; el valor invalido
    // queda excluido del alta con su mensaje de Validar. La verificacion de que
    // EMPLEADOS.TIPO_CUENTA quedo grabado con el valor correcto es manual (tasks.md 3.2).
    await expect(filaGrilla(page, 'grillaResultados', ALIAS_TIPO_CUENTA_VALIDO)).toContainText('Alta exitosa');
    await expect(filaGrilla(page, 'grillaResultados', ALIAS_TIPO_CUENTA_INVALIDO))
      .toContainText("El TIPO_CUENTA 'Billetera Virtual' no es válido");
  });
});
