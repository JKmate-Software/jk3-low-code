const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig, gotoConReintento } = require('../helpers/login');

// Change: ba-unificar-modal-adjuntar-archivo-tickets (ver openspec/changes/
// ba-unificar-modal-adjuntar-archivo-tickets). Reemplaza el modal "adjunto pendiente" que
// introdujo ba-alertar-adjunto-pendiente-guardar-emisionreclamo: el input de Adjunto
// (#CONTROL_FORM_1704259) ahora sube el archivo automáticamente al seleccionarlo (clase
// jkmt-dropzone-file, sin botón "Agregar"), así que ya no puede existir un estado de "archivo
// seleccionado pero no agregado" que bloquee el guardado -- ver capability (modificada)
// emisionreclamo/alerta-adjunto-pendiente-guardar.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421171-emisionreclamo';

const PNG_FIXTURE = {
  name: 'adjunto-test.png',
  mimeType: 'image/png',
  buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
};

function instalarMocks(page) {
  let llamadasInsertReclamo = 0;
  let llamadasInsertArchivoBd = 0;

  page.route('**/*', async (route) => {
    const request = route.request();
    const postData = request.postData() || '';

    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_GET_CONFIG_GENERAL_X_MACRO')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ VALOR_ENTERO: '100' }] }),
      });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_INSERT_MENSAJE_RECLAMO_JK3')) {
      llamadasInsertReclamo++;
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ COD_MENSAJE_CLIENTE: 555, COD_RECLAMO_RES: 999 }] }),
      });
      return;
    }
    if (request.method() === 'POST' && postData.includes('_nombreMetodo_=Insertar_Archivo_SAC_Recl')) {
      llamadasInsertArchivoBd++;
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ RESULTADO: 1, MENSAJE_ERROR: null }] }),
      });
      return;
    }
    if (request.url().includes('recibirarchivobase64')) {
      await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ URL: 'adjuntos/test-fixture.png' }) });
      return;
    }

    await route.continue();
  });

  return {
    getLlamadasInsertReclamo: () => llamadasInsertReclamo,
    getLlamadasInsertArchivoBd: () => llamadasInsertArchivoBd,
  };
}

async function abrirEmisionReclamo(page) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });

  // COD_CATEGORIA_MENSAJE es un INPUT HIDDEN que el propio formulario completa leyendo
  // ?codCatMensaje de la URL (ver asignarCodCategoriaMensajeDesdeUrl en FORM_SCRIPTS.js) - no hay
  // forma de completarlo desde la UI, así que se vuelve a navegar con ese querystring.
  const config = loadConfig(INSTANCIA);
  const credenciales = config.credenciales.porFormulario[FORMULARIO] || config.credenciales.default;
  const baseUrl = credenciales.baseUrl || config.baseUrl;
  await gotoConReintento(page, `${baseUrl}/abm/emisionreclamo?codCatMensaje=1`, { waitUntil: 'load' });
}

async function completarCamposObligatorios(page) {
  await page.locator('#TITULO').fill('Titulo de prueba');
  await page.locator('#MENSAJE').fill('Descripcion de prueba');
  await page.locator('#TIPO_SISTEMA').selectOption('CRM');
}

// Change: ba-emisionreclamo-orden-validacion-bsnotify (ver openspec/changes/
// ba-emisionreclamo-orden-validacion-bsnotify). Cubre emisionreclamo/orden-validacion-guardado y
// emisionreclamo/mensaje-titulo-descripcion-separado (Titulo/Descripcion en líneas separadas en el
// mensaje grabado). No se depende del DOM de BSNotify (sin convención propia en esta suite para
// leerlo, ver nota de la suite misTareas) -- se verifica por efecto: el reclamo no se guarda.
test.describe('abm/emisionreclamo - orden de validación al guardar (emisionreclamo/orden-validacion-guardado)', () => {
  test('falta el título: no guarda aunque haya un archivo recién seleccionado (se sube solo, no bloquea ni habilita el guardado)', async ({ page }) => {
    const mocks = instalarMocks(page);
    await abrirEmisionReclamo(page);
    await page.locator('#MENSAJE').fill('Descripcion de prueba');
    await page.locator('#TIPO_SISTEMA').selectOption('CRM');
    await page.setInputFiles('#CONTROL_FORM_1704259', PNG_FIXTURE);

    await page.locator('#CONTROL_FORM_1704266').click();

    expect(mocks.getLlamadasInsertReclamo()).toBe(0);
  });

  test('reclamo completo: guarda y el mensaje graba Titulo/Descripcion en líneas separadas', async ({ page }) => {
    let parametrosInsertReclamo = null;
    page.on('request', (request) => {
      const postData = request.postData() || '';
      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_INSERT_MENSAJE_RECLAMO_JK3')) {
        parametrosInsertReclamo = postData;
      }
    });
    const mocks = instalarMocks(page);
    await abrirEmisionReclamo(page);
    await page.locator('#TITULO').fill('abc');
    await page.locator('#MENSAJE').fill('123');
    await page.locator('#TIPO_SISTEMA').selectOption('CRM');

    await page.locator('#CONTROL_FORM_1704266').click();

    await expect.poll(() => mocks.getLlamadasInsertReclamo()).toBe(1);
    const mensajeDecodificado = decodeURIComponent(parametrosInsertReclamo.replace(/\+/g, ' '));
    expect(mensajeDecodificado).toContain('Titulo: abc');
    expect(mensajeDecodificado).toContain('Descripcion: 123');

    // Navegación post-BSNotify vía setTimeout (ver design.md): sin callback onClose de BSAlert,
    // espera el delay y confirma que sigue navegando a la misma URL que antes del cambio.
    await page.waitForURL(/\/misTickets(\?|$)/, { timeout: 10000 });
  });
});

// Change: ba-proceso-sistema-default-eimsionreclamo (ver openspec/changes/
// ba-proceso-sistema-default-eimsionreclamo). El select "Formulario" (COD_PROCESO_SISTEMA, SELECT
// AJAX) quedaba con su primera fila auto-seleccionada al cargar el dataset sin que el usuario lo
// tocara. Se descartó agregar una fila vacía al DATASET (rompía la búsqueda/selección del propio
// control) y se optó por limpiar la selección en FORM_ONLOAD vía
// `$("#COD_PROCESO_SISTEMA").SelectJKMT().clean()` -- cubre emisionreclamo/proceso-sistema-sin-seleccion-manual.
test.describe('abm/emisionreclamo - proceso sistema sin selección manual (emisionreclamo/proceso-sistema-sin-seleccion-manual)', () => {
  test('el select "Formulario" carga sin ningún valor preseleccionado', async ({ page }) => {
    instalarMocks(page);
    await abrirEmisionReclamo(page);

    await expect(page.locator('#COD_PROCESO_SISTEMA')).toHaveValue('');
  });

  test('guardar un ticket sin tocar el campo "Formulario" no envía COD_PROCESO_SISTEMA', async ({ page }) => {
    let parametrosInsertReclamo = null;
    page.on('request', (request) => {
      const postData = request.postData() || '';
      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_INSERT_MENSAJE_RECLAMO_JK3')) {
        parametrosInsertReclamo = postData;
      }
    });
    const mocks = instalarMocks(page);
    await abrirEmisionReclamo(page);
    await expect(page.locator('#COD_PROCESO_SISTEMA')).toHaveValue('');
    await completarCamposObligatorios(page);

    await page.locator('#CONTROL_FORM_1704266').click();

    await expect.poll(() => mocks.getLlamadasInsertReclamo()).toBe(1);
    const mensajeDecodificado = decodeURIComponent(parametrosInsertReclamo.replace(/\+/g, ' '));
    expect(mensajeDecodificado).not.toContain('COD_PROCESO_SISTEMA=');
  });

  test('seleccionar manualmente un proceso en "Formulario" guarda ese COD_PROCESO_SISTEMA', async ({ page }) => {
    let parametrosInsertReclamo = null;
    page.on('request', (request) => {
      const postData = request.postData() || '';
      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_INSERT_MENSAJE_RECLAMO_JK3')) {
        parametrosInsertReclamo = postData;
      }
    });
    const mocks = instalarMocks(page);
    await abrirEmisionReclamo(page);
    await expect(page.locator('#COD_PROCESO_SISTEMA')).toHaveValue('');

    await page.evaluate(() => {
      JKSelectInstances['COD_PROCESO_SISTEMA'].selectItem(3, 'abm/soporte');
    });
    await expect(page.locator('#COD_PROCESO_SISTEMA')).toHaveValue('3');
    await completarCamposObligatorios(page);

    await page.locator('#CONTROL_FORM_1704266').click();

    await expect.poll(() => mocks.getLlamadasInsertReclamo()).toBe(1);
    const mensajeDecodificado = decodeURIComponent(parametrosInsertReclamo.replace(/\+/g, ' '));
    expect(mensajeDecodificado).toContain('COD_PROCESO_SISTEMA=3');
  });
});

// Reemplaza al describe 'alerta de adjunto pendiente al guardar' (capability ya REMOVED en
// openspec/changes/ba-unificar-modal-adjuntar-archivo-tickets/specs/emisionreclamo/
// alerta-adjunto-pendiente-guardar/spec.md). Cubre los requirements ADDED de esa misma capability:
// "Guardado sin bloqueo por adjunto" y "Adjunto e input fuera de un panel compartido".
test.describe('abm/emisionreclamo - adjunto con upload automático (emisionReclamo/alerta-adjunto-pendiente-guardar)', () => {
  test('seleccionar un archivo lo sube solo: aparece en la grilla sin presionar ningún botón', async ({ page }) => {
    instalarMocks(page);
    await abrirEmisionReclamo(page);

    const grilla = page.locator('[data-nombre_control="SELGRID - #CONTROL_FORM_1704263"]');
    await expect(grilla).toBeHidden();

    await page.setInputFiles('#CONTROL_FORM_1704259', PNG_FIXTURE);

    await expect(grilla).toBeVisible();
  });

  test('archivo seleccionado y Guardar: el ticket se crea sin abrir ningún modal de adjunto pendiente', async ({ page }) => {
    const mocks = instalarMocks(page);
    await abrirEmisionReclamo(page);
    await completarCamposObligatorios(page);
    await page.setInputFiles('#CONTROL_FORM_1704259', PNG_FIXTURE);

    await page.locator('#CONTROL_FORM_1704266').click();

    await expect(page.locator('#modal-adjunto-pendiente')).toHaveCount(0);
    await expect.poll(() => mocks.getLlamadasInsertReclamo()).toBe(1);
    await expect.poll(() => mocks.getLlamadasInsertArchivoBd()).toBe(1);
  });

  test('input vacío al guardar sigue el flujo normal sin ningún modal relacionado a adjuntos', async ({ page }) => {
    const mocks = instalarMocks(page);
    await abrirEmisionReclamo(page);
    await completarCamposObligatorios(page);

    await page.locator('#CONTROL_FORM_1704266').click();

    await expect(page.locator('#modal-adjunto-pendiente')).toHaveCount(0);
    await expect.poll(() => mocks.getLlamadasInsertReclamo()).toBe(1);
    expect(mocks.getLlamadasInsertArchivoBd()).toBe(0);
  });

  test('el modal de adjunto pendiente y el botón Agregar ya no existen en el formulario', async ({ page }) => {
    instalarMocks(page);
    await abrirEmisionReclamo(page);

    await expect(page.locator('#modal-adjunto-pendiente')).toHaveCount(0);
    await expect(page.locator('#BTN_AGREGAR_AD')).toHaveCount(0);
  });

  test('el input de Adjunto aparece debajo de Descripción, sin el botón Agregar ni el panel #1704291 que lo agrupaba con la grilla y el botón', async ({ page }) => {
    instalarMocks(page);
    await abrirEmisionReclamo(page);

    const input = page.locator('#CONTROL_FORM_1704259');
    await expect(input).toHaveClass(/jkmt-dropzone-file/);

    // El panel general #1704291 que antes agrupaba input + grilla + botón ya no existe. El input
    // pasa a ancho completo (col-12, igual que en misTareas/detalleTicket/detalleTicketInterno --
    // la clase jkmt-dropzone-file no respeta un ancho más angosto) y aparece después de MENSAJE
    // (Descripción) dentro del mismo panel general.
    await expect(page.locator('[data-COD_PROCESO_SISTEMA_CONTROL="1704291"]')).toHaveCount(0);
    const inputWrapper = page.locator('.form-group[data-COD_PROCESO_SISTEMA_CONTROL="1704259"]');
    await expect(inputWrapper).toHaveClass(/col-12/);
  });

  test('la grilla de adjuntos vive en su propio panel (panel-sin-header), anidado dentro del panel general debajo del input', async ({ page }) => {
    instalarMocks(page);
    await abrirEmisionReclamo(page);

    const grilla = page.locator('[data-nombre_control="SELGRID - #CONTROL_FORM_1704263"]');
    const panelGrilla = page.locator('[data-nombre_control="PANEL - #CONTROL_FORM_170772712"]');
    await expect(panelGrilla.locator('.card')).toHaveClass(/panel-sin-header/);
    await expect(panelGrilla.locator(grilla)).toHaveCount(1);

    // El panel de la grilla está anidado dentro del mismo panel general #17042102 que el input,
    // no en la raíz del formulario, y aparece después de él en el DOM.
    const posInput = await page.locator('.form-group[data-COD_PROCESO_SISTEMA_CONTROL="1704259"]').evaluate((el) => {
      let i = 0; let n = el;
      while ((n = n.previousElementSibling) !== null) i++;
      return i;
    });
    const posPanel = await panelGrilla.evaluate((el) => {
      let i = 0; let n = el;
      while ((n = n.previousElementSibling) !== null) i++;
      return i;
    });
    expect(posPanel).toBeGreaterThan(posInput);
  });
});

// Change: ba-ampliar-formatos-adjuntos-permitidos (tarea JKmate #7089, spec: emisionreclamo/
// formatos-adjuntos-permitidos). emisionReclamo no validaba ninguna extensión al adjuntar -- este
// change introduce por primera vez el mismo set unificado que el resto del módulo de tickets,
// rechazando explícitamente video. Se verifica por efecto (visibilidad de la grilla de staging),
// siguiendo la misma convención que el resto de esta suite para no depender del DOM de BSNotify.
test.describe('abm/emisionreclamo - formatos de adjunto permitidos (emisionreclamo/formatos-adjuntos-permitidos)', () => {
  test('adjuntar un archivo de un formato permitido (.xlsx) se acepta y aparece en la grilla', async ({ page }) => {
    instalarMocks(page);
    await abrirEmisionReclamo(page);

    const grilla = page.locator('[data-nombre_control="SELGRID - #CONTROL_FORM_1704263"]');
    await expect(grilla).toBeHidden();

    await page.setInputFiles('#CONTROL_FORM_1704259', {
      name: 'planilla.xlsx',
      mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      buffer: Buffer.from('contenido de prueba .xlsx'),
    });

    await expect(grilla).toBeVisible();
  });

  test('adjuntar un archivo de un formato no permitido (.mp4) se rechaza y no aparece en la grilla', async ({ page }) => {
    instalarMocks(page);
    await abrirEmisionReclamo(page);

    const grilla = page.locator('[data-nombre_control="SELGRID - #CONTROL_FORM_1704263"]');
    await expect(grilla).toBeHidden();

    await page.setInputFiles('#CONTROL_FORM_1704259', {
      name: 'video.mp4',
      mimeType: 'video/mp4',
      buffer: Buffer.from('contenido de prueba .mp4'),
    });

    await expect(grilla).toBeHidden();
  });

  // Bug encontrado en verificación manual (ver conversación de implementación): subirArchivoBase64AServidor
  // no pasaba el callback `error` de WebapiJKMT.llamada -- si el backend (recibirarchivobase64) rechazaba
  // el archivo (p.ej. por una whitelist propia distinta de extensionesPermitidas del cliente, confirmado
  // en vivo con .xls/.csv), la promesa quedaba colgada para siempre: el reclamo ya se había creado
  // (PROC_INSERT_MENSAJE_RECLAMO_JK3 corre antes de intentar subir el adjunto) pero sin redirect ni aviso
  // de error. Se reordena: ahora la subida al servidor ocurre ANTES de crear el reclamo, y un error ahí
  // se avisa y NO crea el ticket.
  test('si el backend rechaza la subida del adjunto, se avisa el error y no se crea el reclamo', async ({ page }) => {
    let llamadasInsertReclamo = 0;
    await page.route('**/*', async (route) => {
      const request = route.request();
      const postData = request.postData() || '';

      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_GET_CONFIG_GENERAL_X_MACRO')) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ VALOR_ENTERO: '100' }] }) });
        return;
      }
      if (request.method() === 'POST' && postData.includes('_nombreMetodo_=PROC_INSERT_MENSAJE_RECLAMO_JK3')) {
        llamadasInsertReclamo++;
        await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 0, tipo: 'storedProcedure', resultado: [{ COD_MENSAJE_CLIENTE: 555, COD_RECLAMO_RES: 999 }] }) });
        return;
      }
      if (request.url().includes('recibirarchivobase64')) {
        // Respuesta de error siguiendo el contrato codError/error que ya interpreta WebapiJKMT.llamada
        // (cWebapiJKMT.js): codError !== 0 dispara el callback `error`, nunca `completado`.
        await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ codError: 1, error: 'Formato de archivo no soportado por el servidor', resultado: null }) });
        return;
      }

      await route.continue();
    });
    await abrirEmisionReclamo(page);
    await completarCamposObligatorios(page);
    await page.setInputFiles('#CONTROL_FORM_1704259', {
      name: 'planilla.xls',
      mimeType: 'application/vnd.ms-excel',
      buffer: Buffer.from('contenido de prueba .xls'),
    });

    await page.locator('#CONTROL_FORM_1704266').click();

    // El botón se re-habilita (finally de guardarProcesoTicketCliente) en vez de quedar colgado.
    await expect(page.locator('#CONTROL_FORM_1704266')).toBeEnabled();
    expect(llamadasInsertReclamo).toBe(0);
  });
});
