const { test, expect } = require('@playwright/test');
const { abrirFormulario } = require('../helpers/login');

const INSTANCIA = 'PLENITEST';
const FORMULARIO = '1125813951-salidasFuneraria';

// PROC_GET_SALIDAS_FUN_DIA ya no devuelve Instalacion (change fl-fix-tipo-salida-destino-final) --
// el branch de sala pasa a devolver TIPO_SALIDA='Cierre' y se agrega un branch nuevo
// 'Sin coordinacion' para servicios de hoy/futuros sin sala ni destino. No hay forma de reproducir
// un dia con datos reales y estables de ambas categorias, asi que se sigue mockeando la respuesta
// del webservice (mismo patron que crm_facturacion.spec.js/crm_paso3.spec.js).
function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

function parametroPFecha(postData) {
  const match = (postData || '').match(/PFECHA=([^&]*)/);
  return match ? decodeURIComponent(match[1]) : null;
}

function formatearFechaHoraLocal(fecha) {
  const pad = (n) => String(n).padStart(2, '0');
  return `${fecha.getFullYear()}-${pad(fecha.getMonth() + 1)}-${pad(fecha.getDate())}` +
    `T${pad(fecha.getHours())}:${pad(fecha.getMinutes())}:${pad(fecha.getSeconds())}`;
}

function formatearFechaLocal(fecha) {
  const pad = (n) => String(n).padStart(2, '0');
  return `${fecha.getFullYear()}-${pad(fecha.getMonth() + 1)}-${pad(fecha.getDate())}`;
}

// Textos de longitud realista (tomados de un caso real de PLENITEST: BUSETA MERCEDES TJZ560 /
// HERRERA RUEDA MARIA ISABEL / MEDELLIN -> CEMENTERIO CORREGIMIENTO CAMPO HERMOSO) -- estresan el
// ancho real de las columnas Vehiculo/Empleado y Origen/Destino (ver historial de este spec: con
// textos cortos el bug de columnas superpuestas en vertical no se detectaba).
// A proposito la segunda fila 'Sin coordinacion' (fecha posterior) va despues de la primera, para
// que el assert de orden no pase "por casualidad" si alguien ordena ese branch nuevo al reves.
const FILAS_AGRUPADAS = [
  { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', ORIGEN: 'SALA VELATORIA CENTRAL', DESTINO: 'CEMENTERIO PARQUE MEMORIAL DEL NORTE' },
  { HORA_SALIDA: '2026-01-10T10:30:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Gomez Alvarez Ana Maria', VEHICULO_EMPLEADO: 'BUSETA MERCEDES TJZ560 | HERRERA RUEDA MARIA ISABEL', ORIGEN: 'MEDELLIN', DESTINO: 'CEMENTERIO CORREGIMIENTO CAMPO HERMOSO' },
  { HORA_SALIDA: '2026-01-10T00:00:00', TIPO_SALIDA: 'Sin coordinación', NOMBRE_EXTINTO: 'Diaz Martinez Marta Beatriz', VEHICULO_EMPLEADO: null, ORIGEN: null, DESTINO: null },
  { HORA_SALIDA: '2026-01-11T00:00:00', TIPO_SALIDA: 'Sin coordinación', NOMBRE_EXTINTO: 'Lopez Sanchez Ines Del Carmen', VEHICULO_EMPLEADO: null, ORIGEN: null, DESTINO: null },
];

async function mockearSalidas(page, filas) {
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_SALIDAS_FUN_DIA')) {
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

test('agrupa las filas por TIPO_SALIDA (Cierre antes que Sin coordinación) respetando el orden que entrega el webservice', async ({ page }) => {
  await mockearSalidas(page, FILAS_AGRUPADAS);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filas = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filas).toHaveCount(4);

  await expect(filas.nth(0).locator('.sf-badge')).toHaveClass(/sf-badge--traslado/);
  await expect(filas.nth(0).locator('.sf-badge')).toHaveText('Cierre');
  await expect(filas.nth(1).locator('.sf-badge')).toHaveClass(/sf-badge--traslado/);
  await expect(filas.nth(1).locator('.sf-badge')).toHaveText('Cierre');
  await expect(filas.nth(2).locator('.sf-badge')).toHaveClass(/sf-badge--sin-coordinacion/);
  await expect(filas.nth(2).locator('.sf-badge')).toHaveText('Sin coordinación');
  await expect(filas.nth(3).locator('.sf-badge')).toHaveClass(/sf-badge--sin-coordinacion/);
  await expect(filas.nth(3).locator('.sf-badge')).toHaveText('Sin coordinación');

  await expect(filas.nth(0).locator('.sf-hora')).toHaveText('08:00');
  await expect(filas.nth(1).locator('.sf-hora')).toHaveText('10:30');
});

test('en un viewport vertical (~1080x1920) las 5 columnas de cada fila y del encabezado no se recortan ni se superponen', async ({ page }) => {
  await page.setViewportSize({ width: 1080, height: 1920 });
  await mockearSalidas(page, FILAS_AGRUPADAS);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  await expect(page.locator('#sfFilas .sf-fila-grid.sf-fila')).toHaveCount(4);

  async function boxesDeFila(filaLocator, cantidadEsperada) {
    const columnas = filaLocator.locator('> div');
    await expect(columnas).toHaveCount(cantidadEsperada);
    const boxes = [];
    for (let i = 0; i < cantidadEsperada; i++) {
      const box = await columnas.nth(i).boundingBox();
      expect(box, `columna ${i} sin boundingBox (no deberia estar oculta)`).not.toBeNull();
      boxes.push(box);
    }
    return boxes;
  }

  function verificarSinSolapeNiRecorte(boxes, viewportWidth) {
    for (let i = 0; i < boxes.length - 1; i++) {
      // Tolerancia de 1px por redondeo de subpixel entre columnas de grid.
      expect(boxes[i].x + boxes[i].width).toBeLessThanOrEqual(boxes[i + 1].x + 1);
    }
    const ultima = boxes[boxes.length - 1];
    expect(ultima.x + ultima.width).toBeLessThanOrEqual(viewportWidth + 1);
  }

  const encabezados = await boxesDeFila(page.locator('#salidasFunTV .sf-encabezados'), 5);
  verificarSinSolapeNiRecorte(encabezados, 1080);

  const filas = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  const cantidadFilas = await filas.count();
  for (let f = 0; f < cantidadFilas; f++) {
    const boxes = await boxesDeFila(filas.nth(f), 5);
    verificarSinSolapeNiRecorte(boxes, 1080);
  }
});

test('la navegación de fecha recarga el listado con el PFECHA correspondiente', async ({ page }) => {
  const pfechasSolicitadas = [];

  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_SALIDAS_FUN_DIA')) {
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
  await expect(page.locator('#sfTitulo')).toHaveText('Salidas de hoy');
  await expect(page.locator('.sf-vacio')).toHaveText('Sin salidas programadas para hoy');

  await page.locator('#sfNavSiguiente').click();
  await expect.poll(() => pfechasSolicitadas.length).toBeGreaterThanOrEqual(2);

  const manana = new Date(hoy);
  manana.setDate(manana.getDate() + 1);
  expect(pfechasSolicitadas[1]).toBe(formatearFechaLocal(manana));
  await expect(page.locator('#sfTitulo')).toHaveText('Salidas del día');
  await expect(page.locator('.sf-vacio')).toHaveText('Sin salidas programadas para este día');
});

// NOTA (change fl-fix-filtro-operacion-vehiculo-empleado-salidas-fun-dia): el filtro por
// OPERACION vive 100% en el WHERE de la subquery de PROC_GET_SALIDAS_FUN_DIA -- el front-end
// no filtra nada, solo parsea y muestra el string VEHICULO_EMPLEADO que ya le llega armado. Como
// esta suite mockea la respuesta del webservice (ver nota al principio del archivo), este caso
// no puede ejercitar el WHERE del procedure; eso ya se verificó releyendo el DDL aplicado
// (extract_ddl, task 2.1 del change). Lo que sí cubre es una regresión de display: si el
// VEHICULO_EMPLEADO que devuelve el SP viene con un solo par (el de 'Traslado Destino Final',
// simulando un servicio que también tuvo operadores de 'Traslado Terrestre' ya excluidos por el
// fix), la grilla debe mostrar exactamente ese par y ningún otro.
test('la columna Vehículo / Empleado muestra únicamente los pares que vienen en VEHICULO_EMPLEADO (ya filtrados por operación en el SP)', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T09:00:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Rojas Delgado Pedro Antonio', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', ORIGEN: 'SALA VELATORIA CENTRAL', DESTINO: 'CEMENTERIO PARQUE MEMORIAL DEL NORTE' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const pares = page.locator('#sfFilas .sf-fila-grid.sf-fila').first().locator('.sf-vehiculo-par');
  await expect(pares).toHaveCount(1);
  await expect(pares.nth(0).locator('.sf-vehiculo')).toHaveText('CAMIONETA MERCEDES BENZ SPRINTER AB123CD');
  await expect(pares.nth(0).locator('.sf-empleado')).toHaveText('GONZALEZ RODRIGUEZ MARIA ISABEL');
});

// NOTA (change fl-mostrar-funcion-empleado-salidas-destino-final): la función del operador
// (FUNCIONES_OPERACIONES_SERV_SEP.DESCRIPCION) se compone 100% en PROC_GET_SALIDAS_FUN_DIA, como
// sufijo "[<función>]" dentro del mismo segmento de empleado del VEHICULO_EMPLEADO -- el front-end
// (sfPares/sfArmarFilaVehiculos) no cambia, sigue separando cada par por " | " sin conocer la
// función. Este caso cubre que ese sufijo se muestra tal cual llega, con o sin función cargada.
test('la columna Vehículo / Empleado muestra la función del operador cuando viene en el sufijo de VEHICULO_EMPLEADO', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T09:00:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Rojas Delgado Pedro Antonio', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL [Chofer] ; BUSETA MERCEDES TJZ560 | HERRERA RUEDA MARIA ISABEL', ORIGEN: 'SALA VELATORIA CENTRAL', DESTINO: 'CEMENTERIO PARQUE MEMORIAL DEL NORTE' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const pares = page.locator('#sfFilas .sf-fila-grid.sf-fila').first().locator('.sf-vehiculo-par');
  await expect(pares).toHaveCount(2);
  await expect(pares.nth(0).locator('.sf-empleado')).toHaveText('GONZALEZ RODRIGUEZ MARIA ISABEL [Chofer]');
  await expect(pares.nth(1).locator('.sf-empleado')).toHaveText('HERRERA RUEDA MARIA ISABEL');
});

// NOTA (change fl-truncar-nombre-empleado-salidas-funeraria): el truncamiento del nombre del
// empleado (primera palabra de APELLIDO + primera palabra de NOMBRE) vive 100% en la subquery de
// VEHICULO_EMPLEADO de PROC_GET_SALIDAS_FUN_DIA -- el front-end (sfPares/sfArmarFilaVehiculos)
// no cambia, sigue separando por " | " y mostrando el segmento tal cual llega. Como esta suite
// mockea la respuesta del webservice, este caso no ejercita el truncamiento en sí (eso ya se
// verificó releyendo el DDL aplicado, extract_ddl, task 1.3 del change); lo que sí cubre es que la
// grilla muestra sin alterar el nombre ya truncado que entrega el SP, incluyendo los casos límite
// "Sin empleado" y apellido/nombre de una sola palabra (que el SP deja igual, sin truncar nada).
test('la columna Vehículo / Empleado muestra el nombre del empleado ya truncado (o los casos límite) tal cual llega del SP', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T09:00:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Rojas Delgado Pedro Antonio', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ MARIA [Chofer] ; BUSETA MERCEDES TJZ560 | Sin empleado ; AUTO TRES XYZ999 | PEREZ JUAN', ORIGEN: 'SALA VELATORIA CENTRAL', DESTINO: 'CEMENTERIO PARQUE MEMORIAL DEL NORTE' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const pares = page.locator('#sfFilas .sf-fila-grid.sf-fila').first().locator('.sf-vehiculo-par');
  await expect(pares).toHaveCount(3);
  // Apellido "GONZALEZ RODRIGUEZ" + nombre "MARIA ISABEL" truncado a "GONZALEZ MARIA" por el SP.
  await expect(pares.nth(0).locator('.sf-empleado')).toHaveText('GONZALEZ MARIA [Chofer]');
  // Operador sin empleado asociado: el SP deja el fallback 'Sin empleado'.
  await expect(pares.nth(1).locator('.sf-empleado')).toHaveText('Sin empleado');
  // Apellido y nombre de una sola palabra: el SP no trunca nada, queda igual.
  await expect(pares.nth(2).locator('.sf-empleado')).toHaveText('PEREZ JUAN');
});

// NOTA (change fl-origen-dinamico-refresh-salidas-fun-dia): igual que el caso de
// VEHICULO_EMPLEADO más arriba, la resolución de ORIGEN (SALAS_SEPELIO.NOMBRE vs
// LOCALIDADES.NOMBRE cuando la sala es 'DOMICILIO PARTICULAR') vive 100% en el subquery de
// PROC_GET_SALIDAS_FUN_DIA -- el front-end solo pinta el string ORIGEN que ya le llega armado
// (ver sfPintarFilas). Como esta suite mockea la respuesta del webservice, este caso no ejercita
// el CASE del procedure; eso se verificó releyendo el script aplicado
// (db-scripts/salidas_funeraria, task 1.1 del change). Lo que sí cubre es que la columna Origen
// muestra tal cual el valor que llega, sea nombre de sala o nombre de localidad.
test('la columna Origen muestra el nombre de sala o el nombre de localidad, según lo que devuelva el SP', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', ORIGEN: 'SALA VELATORIA CENTRAL', DESTINO: 'CEMENTERIO PARQUE MEMORIAL DEL NORTE' },
    { HORA_SALIDA: '2026-01-10T10:30:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Gomez Alvarez Ana Maria', VEHICULO_EMPLEADO: 'BUSETA MERCEDES TJZ560 | HERRERA RUEDA MARIA ISABEL', ORIGEN: 'MEDELLIN', DESTINO: 'CEMENTERIO CORREGIMIENTO CAMPO HERMOSO' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(2);

  await expect(filasLocator.nth(0).locator('.sf-origen')).toHaveText('SALA VELATORIA CENTRAL');
  await expect(filasLocator.nth(1).locator('.sf-origen')).toHaveText('MEDELLIN');
});

// change fl-concatenar-lugar-inhumacion-destino-salidas-funeraria: el sufijo "[<lugar inhumación>]"
// se compone 100% en PROC_GET_SALIDAS_FUN_DIA (LEFT JOIN LUGARES_INHUMACIONES) -- el front-end
// (.sf-destino) solo pinta el string DESTINO que ya le llega armado (ver FORM_SCRIPTS.js). Como esta
// suite mockea la respuesta del webservice, este caso no ejercita el JOIN/COALESCE del procedure; eso
// ya se verificó releyendo el DDL aplicado (extract_ddl, task 1.1/1.2 del change). Lo que sí cubre es
// que la columna Destino muestra tal cual el sufijo que llega, y que su ausencia no deja corchetes.
test('la columna Destino muestra el sufijo de lugar de inhumación cuando el SP lo incluye', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', ORIGEN: 'SALA VELATORIA CENTRAL', DESTINO: 'CEMENTERIO PARQUE MEMORIAL DEL NORTE [Panteón Familia Gonzalez, Lote 42]' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(1);
  await expect(filasLocator.nth(0).locator('.sf-destino')).toHaveText('CEMENTERIO PARQUE MEMORIAL DEL NORTE [Panteón Familia Gonzalez, Lote 42]');
});

test('la columna Destino no muestra sufijo cuando el servicio no tiene lugar de inhumación cargado', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', ORIGEN: 'SALA VELATORIA CENTRAL', DESTINO: 'CEMENTERIO PARQUE MEMORIAL DEL NORTE' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(1);
  await expect(filasLocator.nth(0).locator('.sf-destino')).toHaveText('CEMENTERIO PARQUE MEMORIAL DEL NORTE');
});

test('resalta con parpadeo solo la fila Cierre próxima a partir (dentro de 30 minutos y no pasada)', async ({ page }) => {
  const ahora = new Date();
  const proxima = new Date(ahora.getTime() + 15 * 60 * 1000);
  const pasada = new Date(ahora.getTime() - 15 * 60 * 1000);

  const filas = [
    { HORA_SALIDA: formatearFechaHoraLocal(proxima), TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Fila Proxima A Partir', VEHICULO_EMPLEADO: 'AUTO UNO | EMPLEADO UNO', ORIGEN: 'ORIGEN UNO', DESTINO: 'DESTINO UNO', OBSERVACIONES_DEST_FINAL: 'Coordinar con portero, acceso por lateral' },
    { HORA_SALIDA: formatearFechaHoraLocal(pasada), TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Fila Ya Pasada', VEHICULO_EMPLEADO: 'AUTO DOS | EMPLEADO DOS', ORIGEN: 'ORIGEN DOS', DESTINO: 'DESTINO DOS' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila');
  await expect(filasLocator).toHaveCount(2);

  await expect(filasLocator.nth(0)).toHaveClass(/sf-fila--proxima/);
  await expect(filasLocator.nth(1)).not.toHaveClass(/sf-fila--proxima/);

  // La fila próxima tiene observaciones cargadas: el resaltado va sobre .sf-fila completo (que
  // incluye la fila de observaciones como hijo), pero la clase de parpadeo no debe recaer también
  // sobre .sf-observaciones en sí -- las clases CSS no se heredan al hijo, así que alcanza con
  // confirmar que .sf-observaciones no la trae.
  await expect(filasLocator.nth(0).locator('.sf-observaciones')).not.toHaveClass(/sf-fila--proxima/);
});

// COD_SERVICIO_SEPELIO viaja como data-attribute (invisible en UI, ver design.md del change
// fl-salidas-funeraria-doble-clic-servicio-sepelio) y el doble clic reproduce la misma lógica que
// el botón de funeraria_calendario_cierre: Get_Serv_Sep_Fecha -> guardar FILTRO_SS en sesión ->
// recién ahí abrir /abm/consulta_serv_sepelio en una pestaña nueva.
function mockearGetServSepFecha(page, { status = 200, body } = {}) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_SALIDAS_FUN_DIA')) {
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

const FILAS_CON_COD_SERVICIO = [
  { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', ORIGEN: 'SALA VELATORIA CENTRAL', DESTINO: 'CEMENTERIO PARQUE MEMORIAL DEL NORTE', COD_SERVICIO_SEPELIO: 60646 },
];

const FILAS_SIN_COD_SERVICIO = [
  { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', ORIGEN: 'SALA VELATORIA CENTRAL', DESTINO: 'CEMENTERIO PARQUE MEMORIAL DEL NORTE', COD_SERVICIO_SEPELIO: null },
];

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
    if (bodyIncluyeMetodo(postData, 'PROC_GET_SALIDAS_FUN_DIA')) {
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

// PROC_GET_SALIDAS_FUN_DIA ahora compone OBSERVACIONES_DEST_FINAL con coronas/minibus/obs (change
// fl-salidas-funeraria-observaciones-compuestas), asi que ese campo nunca viene vacio y la fila
// adicional se muestra siempre -- ya no hay caso "sin observacion" que oculte el renglon.
test('muestra la fila de observaciones de destino final con el texto compuesto que devuelve el SP, siempre', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', ORIGEN: 'SALA VELATORIA CENTRAL', DESTINO: 'CEMENTERIO PARQUE MEMORIAL DEL NORTE', OBSERVACIONES_DEST_FINAL: 'Coronas: 3 | Utiliza minibus: Si | Obs: Coordinar con portero, acceso por lateral' },
    { HORA_SALIDA: '2026-01-10T10:30:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Gomez Alvarez Ana Maria', VEHICULO_EMPLEADO: 'BUSETA MERCEDES TJZ560 | HERRERA RUEDA MARIA ISABEL', ORIGEN: 'MEDELLIN', DESTINO: 'CEMENTERIO CORREGIMIENTO CAMPO HERMOSO', OBSERVACIONES_DEST_FINAL: 'Coronas: 0 | Utiliza minibus: No | Obs: ' },
    { HORA_SALIDA: '2026-01-10T00:00:00', TIPO_SALIDA: 'Sin coordinación', NOMBRE_EXTINTO: 'Diaz Martinez Marta Beatriz', VEHICULO_EMPLEADO: null, ORIGEN: null, DESTINO: null, OBSERVACIONES_DEST_FINAL: 'Coronas: 0 | Utiliza minibus: No | Obs: ' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(3);

  await expect(filasLocator.nth(0).locator('.sf-observaciones')).toHaveCount(1);
  await expect(filasLocator.nth(0).locator('.sf-observaciones')).toHaveText('Coronas: 3 | Utiliza minibus: Si | Obs: Coordinar con portero, acceso por lateral');

  // CANTIDAD_CORONAS/UTILIZA_MINIBUS en null y sin observación de texto: el SP igual compone el
  // texto (0 / No / vacío) y la fila adicional se muestra igual, ya nunca queda oculta.
  await expect(filasLocator.nth(1).locator('.sf-observaciones')).toHaveCount(1);
  await expect(filasLocator.nth(1).locator('.sf-observaciones')).toHaveText('Coronas: 0 | Utiliza minibus: No | Obs: ');
  await expect(filasLocator.nth(2).locator('.sf-observaciones')).toHaveCount(1);
  await expect(filasLocator.nth(2).locator('.sf-observaciones')).toHaveText('Coronas: 0 | Utiliza minibus: No | Obs: ');
});

test('muestra el texto compuesto completo cuando el servicio tiene coronas, minibus y observación de texto cargados', async ({ page }) => {
  const filas = [
    { HORA_SALIDA: '2026-01-10T08:00:00', TIPO_SALIDA: 'Cierre', NOMBRE_EXTINTO: 'Perez Fernandez Juan Ramon', VEHICULO_EMPLEADO: 'CAMIONETA MERCEDES BENZ SPRINTER AB123CD | GONZALEZ RODRIGUEZ MARIA ISABEL', ORIGEN: 'SALA VELATORIA CENTRAL', DESTINO: 'CEMENTERIO PARQUE MEMORIAL DEL NORTE', OBSERVACIONES_DEST_FINAL: 'Coronas: 5 | Utiliza minibus: Si | Obs: Avisar al portero' },
  ];

  await mockearSalidas(page, filas);
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  const filasLocator = page.locator('#sfFilas .sf-fila-grid.sf-fila');
  await expect(filasLocator).toHaveCount(1);
  await expect(filasLocator.nth(0).locator('.sf-observaciones')).toHaveText('Coronas: 5 | Utiliza minibus: Si | Obs: Avisar al portero');
});
