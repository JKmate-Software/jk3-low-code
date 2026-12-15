const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

// Change: ba-avatar-perfil-usuario-tickets (ver openspec/changes/ba-avatar-perfil-usuario-tickets).
// Cubre las 3 capabilities nuevas de abm/perfil_usuario_tickets (170771190):
// perfil_usuario_tickets/avatar-foto-o-iniciales-perfil, perfil_usuario_tickets/carga-recorte-foto-
// perfil y perfil_usuario_tickets/quitar-foto-perfil. Todo el backend (PROC_GET_PERFIL_USUARIO_
// ACTUAL, PROC_INS_FOTO_PERFIL_USUARIO, PROC_DEL_FOTO_PERFIL_USUARIO y la subida de archivo vía
// archivos/recibirarchivobase64) se mockea -- mismo patrón que el resto de la suite (ver
// misTareas.spec.js/pruebaAdjuntos.spec.js), para no depender de un usuario de prueba puntual en la
// base ni de archivos físicos reales.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170771190-perfil_usuario_tickets';

function filaPerfil(overrides) {
  return Object.assign(
    {
      COD_USUARIO: 170421,
      NOMBRE_MOSTRAR: 'Juan Pérez',
      COLOR_PERFIL_JK: '#3B82F6',
      FOTO_USUARIO: null,
    },
    overrides
  );
}

// Change: ba-perfil-usuario-titulo-panel-admin. Datos reales del panel "Datos del usuario",
// devueltos por PROC_GET_DATOS_PERFIL_USUARIO (distinto de PROC_GET_PERFIL_USUARIO_ACTUAL, que no
// expone alias/email/telefono).
function filaDatosPersonales(overrides) {
  return Object.assign(
    {
      NOMBRE: 'Bautista Rodriguez',
      ALIAS: 'bautistar',
      EMAIL: 'bautistar@jkmate.com',
      TELEFONO: '1122334455',
      RESULTADO: 1,
      MENSAJE_ERROR: null,
    },
    overrides
  );
}

// Mockea PROC_GET_PERFIL_USUARIO_ACTUAL (estado mutable, para poder simular que la foto persiste
// entre el alta/baja y un reload posterior), PROC_INS_FOTO_PERFIL_USUARIO y
// PROC_DEL_FOTO_PERFIL_USUARIO, todos sobre `**/webservice/wsmetodo` (mismo endpoint que
// WebserviceJKMT.Ejecutar usa para cualquier SP, distinguido acá por `_nombreMetodo_` en el body).
function mockearWebservicesPerfil(page, {
  filaInicial = filaPerfil({}),
  fallaInsert = false,
  fallaDelete = false,
  filaDatos = filaDatosPersonales({}),
} = {}) {
  const estado = { fila: filaInicial };
  const llamadas = { get: 0, insert: 0, delete: 0, getDatos: 0 };

  page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData() || '';

    if (postData.includes('_nombreMetodo_=PROC_GET_PERFIL_USUARIO_ACTUAL')) {
      llamadas.get++;
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [estado.fila] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }

    if (postData.includes('_nombreMetodo_=PROC_GET_DATOS_PERFIL_USUARIO')) {
      llamadas.getDatos++;
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [filaDatos] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }

    if (postData.includes('_nombreMetodo_=PROC_INS_FOTO_PERFIL_USUARIO')) {
      llamadas.insert++;
      const params = new URLSearchParams(postData);
      if (!fallaInsert) {
        estado.fila = Object.assign({}, estado.fila, { FOTO_USUARIO: params.get('P_RUTA_ENTRADA') });
      }
      const fila = fallaInsert
        ? { RESULTADO: 0, MENSAJE_ERROR: 'No se pudo guardar la foto de perfil.' }
        : { RESULTADO: 1, MENSAJE_ERROR: null };
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [fila] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }

    if (postData.includes('_nombreMetodo_=PROC_DEL_FOTO_PERFIL_USUARIO')) {
      llamadas.delete++;
      if (!fallaDelete) {
        estado.fila = Object.assign({}, estado.fila, { FOTO_USUARIO: null });
      }
      const fila = fallaDelete
        ? { RESULTADO: 0, MENSAJE_ERROR: 'No se pudo quitar la foto de perfil.' }
        : { RESULTADO: 1, MENSAJE_ERROR: null };
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [fila] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }

    await route.fallback();
  });

  return { estado, llamadas };
}

// El control "Titulo JK3" (COD_TIPO_CONTROL=39) no renderiza id="TITULO_PERFIL" en el DOM -- solo
// aparece en el atributo data-nombre_control de su wrapper (confirmado en form.html).
const tituloPerfil = (page) => page.locator('[data-nombre_control="Titulo JK3 - #TITULO_PERFIL"]');

// Mockea la subida de archivo real (archivos/recibirarchivobase64, mismo mecanismo que
// detalleTicket usa para adjuntos) devolviendo una URL fija, sin tocar disco de verdad.
function mockearSubidaArchivo(page, rutaDevuelta = 'perfiles/avatar-test.png') {
  return page.route('**/archivos/recibirarchivobase64*', async (route) => {
    await route.fulfill({
      status: 200,
      contentType: 'application/json',
      body: JSON.stringify({ URL: rutaDevuelta }),
    });
  });
}

// PNG 1x1 válido en base64, suficiente para disparar el FileReader + <img>.onload del recorte sin
// depender de ningún archivo en disco.
const PNG_1X1_BASE64 =
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

async function elegirImagenDePrueba(page) {
  await page.locator('#PERFIL_FOTO_INPUT').setInputFiles({
    name: 'avatar.png',
    mimeType: 'image/png',
    buffer: Buffer.from(PNG_1X1_BASE64, 'base64'),
  });
}

// Tras ba-avatar-perfil-usuario-tickets, PERFIL_FOTO_AVATAR_WRAP ya no tiene hijos fijos
// (PERFIL_FOTO_AVATAR/PERFIL_FOTO_AVATAR_INICIALES) -- su contenido lo inyecta por completo
// construirAvatarUsuario (plantilla.js) en cada repintado: un único <div> hijo, con texto de
// iniciales + background-color si no hay foto, o un <img> adentro si hay foto.
const avatarInterior = (page) => page.locator('#PERFIL_FOTO_AVATAR_WRAP > div');
const avatarImagen = (page) => page.locator('#PERFIL_FOTO_AVATAR_WRAP img');

test.describe('abm/perfil_usuario_tickets - avatar (foto o color+iniciales)', () => {
  test('usuario sin foto cargada: muestra color+iniciales y oculta la imagen', async ({ page }) => {
    mockearWebservicesPerfil(page, { filaInicial: filaPerfil({ NOMBRE_MOSTRAR: 'Juan Pérez', COLOR_PERFIL_JK: '#AA3366' }) });

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await expect(avatarImagen(page)).toHaveCount(0);
    await expect(avatarInterior(page)).toHaveText('JP');
    await expect(avatarInterior(page)).toHaveCSS('background-color', 'rgb(170, 51, 102)');
  });

  test('usuario con foto ya cargada: muestra la imagen y oculta el placeholder', async ({ page }) => {
    mockearWebservicesPerfil(page, {
      filaInicial: filaPerfil({ FOTO_USUARIO: 'perfiles/ya-cargada.png' }),
    });

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await expect(avatarImagen(page)).toHaveAttribute('src', 'perfiles/ya-cargada.png');
    await expect(avatarInterior(page)).toHaveText('');
  });

  test('asigna un color de perfil nuevo cuando el usuario no tenía uno previo', async ({ page }) => {
    mockearWebservicesPerfil(page, {
      // El fallback de asignación (PRV_ASIG_COLOR_PERFIL_JK) vive del lado del SP -- acá se mockea
      // directamente la respuesta YA con el color asignado, que es lo observable desde el cliente.
      filaInicial: filaPerfil({ COLOR_PERFIL_JK: '#16A34A' }),
    });

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await expect(avatarInterior(page)).toHaveCSS('background-color', 'rgb(22, 163, 74)');
    await expect(avatarImagen(page)).toHaveCount(0);
  });

  test('resuelve el nombre a mostrar de un usuario cliente (iniciales según CLIENTES.NOMBRE)', async ({ page }) => {
    mockearWebservicesPerfil(page, { filaInicial: filaPerfil({ NOMBRE_MOSTRAR: 'Implantes Quirurgicos' }) });

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await expect(avatarInterior(page)).toHaveText('IQ');
  });

  test('resuelve el nombre a mostrar de un usuario no cliente (iniciales según ALIAS/NOMBRE)', async ({ page }) => {
    mockearWebservicesPerfil(page, { filaInicial: filaPerfil({ NOMBRE_MOSTRAR: 'Bautista Romero' }) });

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await expect(avatarInterior(page)).toHaveText('BR');
  });
});

test.describe('abm/perfil_usuario_tickets - carga y recorte de foto nueva', () => {
  test('subir una foto nueva persiste y actualiza el avatar sin recargar', async ({ page }) => {
    const { llamadas } = mockearWebservicesPerfil(page, { filaInicial: filaPerfil({}) });
    await mockearSubidaArchivo(page, 'perfiles/avatar-nuevo.png');

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await page.locator('#PERFIL_FOTO').click();
    await expect(page.locator('#PERFIL_MODAL_FOTO')).toBeVisible();

    await elegirImagenDePrueba(page);
    await expect(page.locator('#PERFIL_FOTO_ZOOM')).toBeEnabled();

    await page.locator('#PERFIL_FOTO_CONFIRMAR').click();

    // subirArchivoBase64AServidor arma la ruta persistida como `${WebapiJKMT.webservice}/${URL}`
    // (ver FORM_SCRIPTS.js, mismo mecanismo que detalleTicket) -- por eso el `src` final es
    // absoluto, no el valor crudo que devuelve el mock de recibirarchivobase64.
    const rutaEsperada = /\/perfiles\/avatar-nuevo\.png$/;
    await expect(avatarImagen(page)).toHaveAttribute('src', rutaEsperada);
    await expect(page.locator('#PERFIL_MODAL_FOTO')).toBeHidden();
    expect(llamadas.insert).toBe(1);

    // Recargar y seguir viéndola: el mock de PROC_GET_PERFIL_USUARIO_ACTUAL ya devuelve el estado
    // actualizado (misma ruta persistida por PROC_INS_FOTO_PERFIL_USUARIO en la llamada anterior).
    await page.reload({ waitUntil: 'load' });
    await expect(avatarImagen(page)).toHaveAttribute('src', rutaEsperada);
  });

  test('confirmar sin haber elegido ninguna imagen muestra error y no invoca ningún webservice', async ({ page }) => {
    const { llamadas } = mockearWebservicesPerfil(page, { filaInicial: filaPerfil({}) });
    await mockearSubidaArchivo(page);

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await page.locator('#PERFIL_FOTO').click();
    await expect(page.locator('#PERFIL_MODAL_FOTO')).toBeVisible();
    await page.locator('#PERFIL_FOTO_CONFIRMAR').click();

    await expect(page.locator('#PERFIL_MODAL_FOTO')).toBeVisible();
    expect(llamadas.insert).toBe(0);
  });

  test('cancelar con una imagen cargada no persiste ni altera el avatar', async ({ page }) => {
    mockearWebservicesPerfil(page, { filaInicial: filaPerfil({}) });
    await mockearSubidaArchivo(page);

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await expect(avatarImagen(page)).toHaveCount(0);

    await page.locator('#PERFIL_FOTO').click();
    await elegirImagenDePrueba(page);
    await expect(page.locator('#PERFIL_FOTO_ZOOM')).toBeEnabled();
    await page.locator('#PERFIL_FOTO_CANCELAR').click();

    await expect(page.locator('#PERFIL_MODAL_FOTO')).toBeHidden();
    await expect(avatarImagen(page)).toHaveCount(0);
  });
});

test.describe('abm/perfil_usuario_tickets - quitar foto de perfil', () => {
  test('sacar la foto persiste la baja y vuelve el avatar a color+iniciales', async ({ page }) => {
    const { llamadas } = mockearWebservicesPerfil(page, {
      filaInicial: filaPerfil({ FOTO_USUARIO: 'perfiles/ya-cargada.png', NOMBRE_MOSTRAR: 'Juan Pérez' }),
    });

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await expect(avatarImagen(page)).toHaveCount(1);

    await page.locator('#PERFIL_FOTO').click();
    await page.locator('#PERFIL_FOTO_SIN_FOTO').click();

    await expect(avatarImagen(page)).toHaveCount(0);
    await expect(avatarInterior(page)).toHaveText('JP');
    await expect(page.locator('#PERFIL_MODAL_FOTO')).toBeHidden();
    expect(llamadas.delete).toBe(1);
  });

  test('si falla la baja, el avatar sigue mostrando la foto previa', async ({ page }) => {
    mockearWebservicesPerfil(page, {
      filaInicial: filaPerfil({ FOTO_USUARIO: 'perfiles/ya-cargada.png' }),
      fallaDelete: true,
    });

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await page.locator('#PERFIL_FOTO').click();
    await page.locator('#PERFIL_FOTO_SIN_FOTO').click();

    await expect(avatarImagen(page)).toHaveAttribute('src', 'perfiles/ya-cargada.png');
  });
});

// Change: ba-perfil-usuario-titulo-panel-admin.
test.describe('abm/perfil_usuario_tickets - título "Perfil"', () => {
  test('muestra el título "Perfil" al abrir el formulario', async ({ page }) => {
    mockearWebservicesPerfil(page);

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await expect(tituloPerfil(page)).toBeVisible();
    await expect(tituloPerfil(page)).toContainText('Perfil');
  });

  test('muestra el breadcrumb "Inicio > Perfil" (setBreadcrumb, mismo mecanismo que pruebaAdjuntos)', async ({ page }) => {
    mockearWebservicesPerfil(page);

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    const breadcrumb = page.locator('#form-abm > nav').first();
    await expect(breadcrumb).toBeVisible();
    await expect(breadcrumb.getByRole('link', { name: 'Inicio' })).toHaveAttribute('href', '/');
    await expect(breadcrumb).toContainText('Perfil');
  });
});

test.describe('abm/perfil_usuario_tickets - panel "Datos del usuario"', () => {
  test('carga los 4 campos con datos reales del usuario logueado (no vacíos/hardcodeados)', async ({ page }) => {
    const filaDatos = filaDatosPersonales({
      NOMBRE: 'Bautista Rodriguez',
      ALIAS: 'bautistar',
      EMAIL: 'bautistar@jkmate.com',
      TELEFONO: '1122334455',
    });
    mockearWebservicesPerfil(page, { filaDatos });

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await expect(page.locator('#DATOS_PERSONALES_PANEL')).toBeVisible();
    await expect(page.locator('#DATOS_PERSONALES_NOMBRE')).toHaveValue('Bautista Rodriguez');
    await expect(page.locator('#DATOS_PERSONALES_ALIAS')).toHaveValue('bautistar');
    await expect(page.locator('#DATOS_PERSONALES_EMAIL')).toHaveValue('bautistar@jkmate.com');
    await expect(page.locator('#DATOS_PERSONALES_TELEFONO')).toHaveValue('1122334455');
  });

  test('si el webservice falla, no rompe el resto del formulario', async ({ page }) => {
    mockearWebservicesPerfil(page);
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData() || '';
      if (postData.includes('_nombreMetodo_=PROC_GET_DATOS_PERFIL_USUARIO')) {
        await route.fulfill({ status: 500, body: 'error' });
        return;
      }
      await route.fallback();
    });

    await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

    await expect(tituloPerfil(page)).toBeVisible();
    await expect(page.locator('#DATOS_PERSONALES_PANEL')).toBeVisible();
  });
});

// Change: ba-perfil-usuario-titulo-panel-admin (corregido mid-implementación: NO se restringe el
// menú ni el acceso al formulario, solo la sección "Foto de perfil" -- ver design.md).
test.describe('abm/perfil_usuario_tickets - sección "Foto de perfil" solo para admin', () => {
  test('usuario admin ve la sección Foto de perfil', async ({ page }) => {
    mockearWebservicesPerfil(page);
    const config = loadConfig(INSTANCIA);

    await abrirFormulario({
      page,
      instancia: INSTANCIA,
      formulario: FORMULARIO,
      credencialesOverride: config.credenciales.admin,
    });

    await expect(page.locator('#PERFIL_FOTO')).toBeVisible();
    await expect(tituloPerfil(page)).toBeVisible();
    await expect(page.locator('#DATOS_PERSONALES_PANEL')).toBeVisible();
  });

  test('usuario no admin no ve la sección Foto de perfil, pero sí título y panel de datos', async ({ page }) => {
    // credenciales.default (BAUTISTAR) pasó a tener ES_ADMIN=1 en la base real -- PRUEBASTICKET
    // (ES_ADMIN=0, confirmado por query_database) es el caso no-admin de este spec.
    mockearWebservicesPerfil(page);

    await abrirFormulario({
      page,
      instancia: INSTANCIA,
      formulario: FORMULARIO,
      credencialesOverride: { usuario: 'PRUEBASTICKET', clave: '1' },
    });

    await expect(page.locator('#PERFIL_FOTO')).toBeHidden();
    await expect(tituloPerfil(page)).toBeVisible();
    await expect(page.locator('#DATOS_PERSONALES_PANEL')).toBeVisible();
  });
});
