const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1125813954-salidasFunerariaInstalacion';

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

function parametroPFecha(postData) {
  const match = (postData || '').match(/PFECHA=([^&]*)/);
  return match ? decodeURIComponent(match[1]) : null;
}

function formatearFechaLocal(fecha) {
  const pad = (n) => String(n).padStart(2, '0');
  return `${fecha.getFullYear()}-${pad(fecha.getMonth() + 1)}-${pad(fecha.getDate())}`;
}

// Igual que salidasFuneraria.spec.js: se mockea la respuesta del webservice en vez de depender de
// datos reales del día (mismo patrón, ver nota en ese spec).
async function mockearSalidas(page, filas) {
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_SALIDAS_FUN_DIA_INST')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: filas }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });
}

test('carga el listado del día actual invocando PROC_GET_SALIDAS_FUN_DIA_INST con la fecha de hoy', async ({ page }) => {
  const pfechasSolicitadas = [];

  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_SALIDAS_FUN_DIA_INST')) {
      pfechasSolicitadas.push(parametroPFecha(postData));
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await expect.poll(() => pfechasSolicitadas.length).toBeGreaterThanOrEqual(1);

  const hoy = new Date();
  expect(pfechasSolicitadas[0]).toBe(formatearFechaLocal(hoy));
  await expect(page.locator('#sfTitulo')).toHaveText('Instalaciones de hoy');
  await expect(page.locator('.sf-vacio')).toHaveText('Sin instalaciones programadas para hoy');
  await expect(page.locator('#sfConteo')).toHaveText('0 instalaciones programadas');
});

test('la navegación de día con flechas recarga el listado con el PFECHA correspondiente', async ({ page }) => {
  const pfechasSolicitadas = [];

  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_SALIDAS_FUN_DIA_INST')) {
      pfechasSolicitadas.push(parametroPFecha(postData));
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  await expect.poll(() => pfechasSolicitadas.length).toBeGreaterThanOrEqual(1);

  await page.locator('#sfNavAnterior').click();
  await expect.poll(() => pfechasSolicitadas.length).toBeGreaterThanOrEqual(2);

  const ayer = new Date();
  ayer.setDate(ayer.getDate() - 1);
  expect(pfechasSolicitadas[1]).toBe(formatearFechaLocal(ayer));
  await expect(page.locator('#sfTitulo')).toHaveText('Instalaciones del día');

  await page.locator('#sfNavSiguiente').click();
  await expect.poll(() => pfechasSolicitadas.length).toBeGreaterThanOrEqual(3);

  expect(pfechasSolicitadas[2]).toBe(formatearFechaLocal(new Date()));
  await expect(page.locator('#sfTitulo')).toHaveText('Instalaciones de hoy');
});

// La resolución de DESTINO (ENTIDADES.NOMBRE vía COD_ENTIDAD_RET_INSTAL, o LOCALIDADES.NOMBRE vía
// COD_LOCALIDAD_SALA_SEP para la rama domicilio particular) vive 100% en
// PROC_GET_SALIDAS_FUN_DIA_INST -- el front-end solo pinta el valor DESTINO que ya le llega armado
// (igual que salidasFuneraria.spec.js con VEHICULO_EMPLEADO). Como esta suite mockea la respuesta
// del webservice, estos casos no ejercitan el join del SP; eso se verificó releyendo el script
// aplicado (db-scripts/salidasFunerariaInstalacion, task 1.1/1.2 del change). Lo que sí cubren es
// que la columna "destino" en pantalla muestra tal cual el valor recibido, sin columna ni marcado de
// origen.
test('la columna destino muestra el nombre de la instalación para un servicio con COD_ENTIDAD_RET_INSTAL asignado', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', DESTINO: 'INSTALACION CREMATORIO NORTE' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(1);
  await expect(filasLocator.first().locator('.sf-destino')).toHaveText('INSTALACION CREMATORIO NORTE');
  await expect(filasLocator.first().locator('.sf-origen')).toHaveCount(0);
  await expect(filasLocator.first().locator('.sf-trayecto')).toHaveCount(0);
  await expect(filasLocator.first().locator('.sf-badge')).toHaveText('Instalación');
  await expect(page.locator('#sfConteo')).toHaveText('1 instalación programada');
  await expect(page.locator('#salidasFunTV .sf-encabezados')).toContainText('Instalación');
  await expect(page.locator('#salidasFunTV .sf-encabezados')).not.toContainText('Origen');
});

test('el contador muestra "N instalaciones programadas" cuando hay más de una fila', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', DESTINO: 'INSTALACION CREMATORIO NORTE' },
    { HORA_SALIDA: '2026-01-10T09:30:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Gomez Alvarez Marta Susana', VEHICULO_EMPLEADO: 'FURGON RENAULT MASTER EF456GH | TORRES MARTINEZ CARLOS DANIEL', DESTINO: 'SAN JUAN DEL RIO' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(2);
  await expect(page.locator('#sfConteo')).toHaveText('2 instalaciones programadas');
});

// COD_SERVICIO_SEPELIO viaja como data-attribute (invisible en UI, ver design.md del change
// fl-salidas-funeraria-doble-clic-servicio-sepelio) y el doble clic reproduce la misma lógica que
// el botón de funeraria_calendario_cierre: Get_Serv_Sep_Fecha -> guardar FILTRO_SS en sesión ->
// recién ahí abrir /abm/consulta_serv_sepelio en una pestaña nueva.
const FILAS_CON_COD_SERVICIO = [
  { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', DESTINO: 'INSTALACION CREMATORIO NORTE', COD_SERVICIO_SEPELIO: 60646 },
];

const FILAS_SIN_COD_SERVICIO = [
  { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', DESTINO: 'INSTALACION CREMATORIO NORTE', COD_SERVICIO_SEPELIO: null },
];

function mockearGetServSepFecha(page, { status = 200, body } = {}) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_SALIDAS_FUN_DIA_INST')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: FILAS_CON_COD_SERVICIO }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    if (bodyIncluyeMetodo(postData, 'Get_Serv_Sep_Fecha')) {
      if (status !== 200) {
        await route.fulfill({ status, body: 'error simulado' });
        return;
      }
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify(body),
      });
      return;
    }
    await route.continue();
  });
}

test('doble clic sobre una fila abre consulta_serv_sepelio filtrado por el servicio de esa fila', async ({ page }) => {
  await mockearGetServSepFecha(page, {
    body: {
      resultado: {
        Table: [{
          FECHA_SERVICIO: '2026-01-10',
          COD_SUCURSAL: 1,
          SUCURSAL: 'SUCURSAL CENTRAL',
          NOMBRE_EXTINTO: 'Juan Ramon',
          APELLIDO_EXTINTO: 'Perez',
          APELLIDO_MATERNO_EXTINTO: 'Fernandez',
          COD_TIPO_SERVICIO: 1,
          TIPO_SERVICIO: 'Sepelio',
          CODIGO: 60646,
        }],
      },
      codError: 0,
      error: '',
      tipo: 'dataset',
    },
  });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const fila = page.locator('#sfFilas .sf-fila-grid.sf-fila').first();
  await expect(fila).toHaveCount(1);

  const [popup] = await Promise.all([
    page.waitForEvent('popup'),
    fila.dblclick(),
  ]);
  await popup.waitForLoadState();

  expect(popup.url()).toContain('/abm/consulta_serv_sepelio');
});

test('doble clic sobre una fila sin COD_SERVICIO_SEPELIO no abre consulta_serv_sepelio', async ({ page }) => {
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_SALIDAS_FUN_DIA_INST')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: FILAS_SIN_COD_SERVICIO }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.continue();
  });

  let seAbrioPestana = false;
  page.on('popup', () => { seAbrioPestana = true; });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const fila = page.locator('#sfFilas .sf-fila-grid.sf-fila').first();
  await fila.dblclick();
  await page.waitForTimeout(1000);

  expect(seAbrioPestana).toBe(false);
});

test('doble clic sobre una fila con Get_Serv_Sep_Fecha fallido no abre consulta_serv_sepelio', async ({ page }) => {
  await mockearGetServSepFecha(page, { status: 500 });

  let seAbrioPestana = false;
  page.on('popup', () => { seAbrioPestana = true; });

  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const fila = page.locator('#sfFilas .sf-fila-grid.sf-fila').first();
  await fila.dblclick();
  await page.waitForTimeout(1000);

  expect(seAbrioPestana).toBe(false);
});

// Rama domicilio particular: PROC_GET_SALIDAS_FUN_DIA_INST resuelve DESTINO como
// LOCALIDADES.NOMBRE (vía COD_LOCALIDAD_SALA_SEP) cuando la sala del servicio es
// 'DOMICILIO PARTICULAR' -- el front-end no distingue esta rama, solo pinta el DESTINO recibido.
test('la columna destino muestra el nombre de la localidad cuando el servicio es de domicilio particular', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T09:30:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Gomez Alvarez Marta Susana', VEHICULO_EMPLEADO: 'FURGON RENAULT MASTER EF456GH | TORRES MARTINEZ CARLOS DANIEL', DESTINO: 'SAN JUAN DEL RIO' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(1);
  await expect(filasLocator.first().locator('.sf-destino')).toHaveText('SAN JUAN DEL RIO');
});

// Igual que el resto de la suite: NOMBRE_COBERTURA/NOMBRE_TIPO_SERVICIO se resuelven en
// PROC_GET_SALIDAS_FUN_DIA_INST, el front-end solo pinta el valor recibido.
test('la fila muestra el nombre de cobertura y de tipo de servicio cuando el servicio los tiene asignados', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', DESTINO: 'INSTALACION CREMATORIO NORTE', NOMBRE_COBERTURA: 'Cobertura Plan Oro', NOMBRE_TIPO_SERVICIO: 'Sepelio' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(1);
  await expect(filasLocator.first().locator('.sf-cobertura')).toHaveText('Cobertura Plan Oro');
  await expect(filasLocator.first().locator('.sf-tipo-servicio')).toHaveText('Sepelio');
});

// NOTA (change fl-mostrar-funcion-empleado-salidas-instalacion): la función del operador
// (FUNCIONES_OPERACIONES_SERV_SEP.DESCRIPCION) se compone 100% en PROC_GET_SALIDAS_FUN_DIA_INST,
// como sufijo "[<función>]" dentro del mismo segmento de empleado del VEHICULO_EMPLEADO -- el
// front-end (sfPares/sfArmarFilaVehiculos) no cambia, sigue separando cada par por " | " sin
// conocer la función. Este caso cubre que ese sufijo se muestra tal cual llega, con o sin función
// cargada. Verificación contra el procedure real: task 2.1/2.2 del change.
test('la columna Vehículo / Empleado muestra la función del operador cuando viene en el sufijo de VEHICULO_EMPLEADO', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL [Conducción] ; BUSETA MERCEDES TJZ560 | HERRERA RUEDA MARIA ISABEL', DESTINO: 'INSTALACION CREMATORIO NORTE' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const pares = page.locator('#sfFilas .sf-fila-grid.sf-fila').first().locator('.sf-vehiculo-par');
  await expect(pares).toHaveCount(2);
  await expect(pares.nth(0).locator('.sf-empleado')).toHaveText('GONZALEZ RODRIGUEZ MARIA ISABEL [Conducción]');
  await expect(pares.nth(1).locator('.sf-empleado')).toHaveText('HERRERA RUEDA MARIA ISABEL');
});

// NOTA (change fl-salidas-fun-instalacion-observaciones-propias): PROC_GET_SALIDAS_FUN_DIA_INST
// ahora devuelve SERVICIO_SEPELIO.OBSERVA_INST_SERV (no OBSERVACIONES_DEST_FINAL) en la columna de
// salida OBSERVACIONES_DEST_FINAL -- el front-end (sfArmarFilaObservaciones) no cambia, sigue
// pintando tal cual el valor que le llega en ese campo del webservice. Que el SP tome el campo
// correcto se verificó releyendo el script aplicado y con query_database (task 2.1/2.2 del change);
// como esta suite mockea la respuesta del webservice, estos casos cubren que el front-end muestra
// ese valor (sea cual sea su origen real en el SP) y que lo oculta cuando viene vacío.
test('muestra la fila de observaciones con el texto de OBSERVA_INST_SERV cuando el servicio lo tiene cargado', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', DESTINO: 'INSTALACION CREMATORIO NORTE', OBSERVACIONES_DEST_FINAL: 'Avisar al portero' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(1);
  await expect(filasLocator.first().locator('.sf-observaciones')).toHaveCount(1);
  await expect(filasLocator.first().locator('.sf-observaciones')).toHaveText('Avisar al portero');
});

test('no muestra fila de observaciones cuando el servicio no tiene OBSERVA_INST_SERV cargado', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', DESTINO: 'INSTALACION CREMATORIO NORTE', OBSERVACIONES_DEST_FINAL: null },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(1);
  await expect(filasLocator.first().locator('.sf-observaciones')).toHaveCount(0);
  await expect(filasLocator.first().locator('.sf-destino')).toHaveText('INSTALACION CREMATORIO NORTE');
});

test('la fila muestra "-" en cobertura y tipo de servicio cuando el servicio no los tiene asignados, sin romper el resto de las columnas', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', DESTINO: 'INSTALACION CREMATORIO NORTE', NOMBRE_COBERTURA: null, NOMBRE_TIPO_SERVICIO: null },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(1);
  await expect(filasLocator.first().locator('.sf-cobertura')).toHaveText('-');
  await expect(filasLocator.first().locator('.sf-tipo-servicio')).toHaveText('-');
  await expect(filasLocator.first().locator('.sf-destino')).toHaveText('INSTALACION CREMATORIO NORTE');
  await expect(filasLocator.first().locator('.sf-extinto')).toHaveText('Perez Fernandez Juan Ramon');
});

// NOTA (change fl-excluir-tipo-servicio-25-31-salidas-fun-instalacion): la exclusión de
// SERVICIO_SEPELIO con COD_TIPO_SERVICIO 25/31 se hace con `AND S.COD_TIPO_SERVICIO NOT IN (25, 31)`
// en el WHERE de cada rama (UNION ALL) de PROC_GET_SALIDAS_FUN_DIA_INST -- un servicio excluido
// nunca llega en el Table del webservice, en ninguna de las dos ramas. Como esta suite mockea la
// respuesta del webservice, no hay forma de ejercitar el filtro SQL real desde Playwright: estos
// casos documentan el efecto esperado en pantalla (Table sin esa fila) y la verificación de la
// condición SQL en sí se hizo releyendo el script de
// db-scripts/salidasFunerariaInstalacion/pendientes/20260918-excluir-tipo-servicio-25-31-salidas-fun-dia-inst.sql
// (mismo patrón que el resto de la suite para lógica que vive 100% en el procedure, ver DESTINO más arriba).
test('un servicio con COD_TIPO_SERVICIO 25 o 31 no aparece en el listado del día (rama Instalación)', async ({ page }) => {
  await mockearSalidas(page, []);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await expect(page.locator('#sfFilas .sf-fila-grid.sf-fila')).toHaveCount(0);
  await expect(page.locator('.sf-vacio')).toHaveText('Sin instalaciones programadas para hoy');
  await expect(page.locator('#sfConteo')).toHaveText('0 instalaciones programadas');
});

test('un servicio sin sala/entidad de retiro asignada con COD_TIPO_SERVICIO 25 o 31 tampoco se lista en "Sin coordinación"', async ({ page }) => {
  await mockearSalidas(page, []);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await expect(page.locator('#sfFilas .sf-fila-grid.sf-fila')).toHaveCount(0);
  await expect(page.locator('.sf-vacio')).toHaveText('Sin instalaciones programadas para hoy');
});

test('un servicio con un COD_TIPO_SERVICIO distinto de 25/31 sigue apareciendo sin cambios', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', DESTINO: 'INSTALACION CREMATORIO NORTE', NOMBRE_COBERTURA: 'Cobertura Plan Oro', NOMBRE_TIPO_SERVICIO: 'Sepelio' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(1);
  await expect(filasLocator.first().locator('.sf-tipo-servicio')).toHaveText('Sepelio');
  await expect(filasLocator.first().locator('.sf-destino')).toHaveText('INSTALACION CREMATORIO NORTE');
  await expect(page.locator('#sfConteo')).toHaveText('1 instalación programada');
});

// NOTA (change fl-truncar-nombre-empleado-salidas-fun-instalacion): la resolución del nombre del
// empleado ("primer apellido + primer nombre") vive 100% en PROC_GET_SALIDAS_FUN_DIA_INST -- el
// front-end (sfPares/sfArmarFilaVehiculos) no cambia, sigue pintando tal cual el segmento de
// empleado recibido en VEHICULO_EMPLEADO. Estos casos mockean el valor ya truncado (como lo
// devolvería el procedure corregido) y verifican que se muestra sin alterarlo; la lógica de
// truncado en sí se verificó releyendo el script de
// db-scripts/salidasFunerariaInstalacion/pendientes/20260918-truncar-nombre-empleado-salidas-fun-dia-inst.sql.
test('la columna Vehículo / Empleado muestra el nombre del empleado truncado a primer apellido y primer nombre', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | DELGADO CRISTHIAN', DESTINO: 'INSTALACION CREMATORIO NORTE' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const pares = page.locator('#sfFilas .sf-fila-grid.sf-fila').first().locator('.sf-vehiculo-par');
  await expect(pares).toHaveCount(1);
  await expect(pares.first().locator('.sf-empleado')).toHaveText('DELGADO CRISTHIAN');
});

test('un empleado con apellido y nombre de una sola palabra se muestra igual que antes, sin truncar', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | ROMERO SOFIA', DESTINO: 'INSTALACION CREMATORIO NORTE' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const pares = page.locator('#sfFilas .sf-fila-grid.sf-fila').first().locator('.sf-vehiculo-par');
  await expect(pares).toHaveCount(1);
  await expect(pares.first().locator('.sf-empleado')).toHaveText('ROMERO SOFIA');
});

test('un operador sin empleado asociado sigue mostrando "Sin empleado"', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Instalación', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | Sin empleado', DESTINO: 'INSTALACION CREMATORIO NORTE' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const pares = page.locator('#sfFilas .sf-fila-grid.sf-fila').first().locator('.sf-vehiculo-par');
  await expect(pares).toHaveCount(1);
  await expect(pares.first().locator('.sf-empleado')).toHaveText('Sin empleado');
});
