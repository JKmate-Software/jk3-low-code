const { test, expect } = require('@playwright/test');
const { abrirFormulario, loadConfig } = require('../helpers/login');

// Change: ba-mostrar-mensaje-en-hitos-sistema-detalle-ticket (ver openspec/changes/
// ba-mostrar-mensaje-en-hitos-sistema-detalle-ticket). Cubre la capability
// detalle_ticket/mensaje-en-hito-sistema sobre 170421168-detalleTicket: cuando una fila del
// timeline trae ES_HITO_SISTEMA = 1, se muestra tanto el hito de sistema (TEXTO_HITO) como el
// mensaje original de esa fila (MENSAJE_EDITADO si no está vacío, si no MENSAJE), cuando ese campo
// tiene contenido no vacío.
//
// PROC_GET_ADJUNTOS_TICKET_PORTAL y PROC_GET_HITOS_TICKET_PORTAL se mockean (page.route sobre
// **/webservice/wsmetodo, mismo patrón que dashboardTicketsCliente.spec.js) para controlar de
// forma determinística el contenido de MENSAJE/MENSAJE_EDITADO de la fila bajo prueba, en vez de
// depender de los mensajes reales que tenga el ticket #74783 (referenciado en proposal.md como
// caso real reportado en la tarea JKmate #6193) al momento de correr el test.
const INSTANCIA = 'CREAR';
const FORMULARIO = '170421168-detalleTicket';
const NRO_TICKET = 74783;

function bodyIncluyeMetodo(postData, nombreMetodo) {
  return !!postData && postData.includes(`_nombreMetodo_=${nombreMetodo}`);
}

function mockearWebservice(page, nombreMetodo, table) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, nombreMetodo)) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: table }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    // route.fallback() (no route.continue()) - Playwright invoca las rutas que matchean una URL en
    // orden LIFO; con continue() esta rama manda la request directo a la red real y saltea
    // cualquier otro mockearWebservice() registrado ANTES para un nombreMetodo distinto sobre el
    // mismo patrón **/webservice/wsmetodo (mismo bug ya confirmado y corregido en
    // detalleTicketInterno.spec.js - ver ba-vincular-tareas-detalle-ticket-interno). fallback() cede
    // correctamente al siguiente handler registrado que matchee.
    await route.fallback();
  });
}

async function mockearHitos(page, hitos) {
  await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', []);
  await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', hitos);
}

async function abrirDetalleTicket(page, nroTicket = NRO_TICKET) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  const config = loadConfig(INSTANCIA);
  const baseUrl = (config.credenciales.porFormulario[FORMULARIO] || {}).baseUrl || config.baseUrl;
  // 'domcontentloaded', no 'networkidle' (ba-notificaciones-mensaje-ticket): FORM_ONLOAD ahora abre
  // una conexión SignalR persistente (ControlesChat.ConectarServidor(), necesaria para notificar al
  // enviar un mensaje) -- con 'networkidle' el goto queda colgado esperando que esa conexión
  // "termine" (nunca lo hace), mismo problema ya documentado en pruebaAdjuntos.spec.js.
  await page.goto(`${baseUrl}/abm/detalleTicket?nroTicket=${nroTicket}`, { waitUntil: 'domcontentloaded' });
}

// Campos comunes que trae siempre la fila real de PROC_GET_HITOS_TICKET_PORTAL y que
// construirMensaje() necesita para renderizar la burbuja de chat correctamente (si faltan,
// ej. ELIMINADO undefined, construirMensaje los trata como "no viene" y renderiza el estado
// "Mensaje eliminado" en vez del contenido real).
function filaHitoSistema(overrides) {
  return Object.assign({
    ES_MENSAJE_CLIENTE: 1,
    COD_USUARIO: 555,
    USUARIO: 'Juan Perez',
    ENTIDAD: 'Cliente Prueba',
    ADJUNTOS: 0,
    LEIDO: 1,
    ELIMINADO: 0,
    COD_MENSAJE_RESPUESTA: null,
    USUARIO_RESPUESTA: null,
    TEXTO_RESPUESTA: null,
    COLOR_PERFIL_JK: '#3B82F6',
  }, overrides);
}

test('hito de asignación con mensaje de cliente asociado muestra el hito y el mensaje original en formato de chat', async ({ page }) => {
  await mockearHitos(page, [filaHitoSistema({
    TIPO_HITO: 'ASIGNACION',
    ES_HITO_SISTEMA: 1,
    TEXTO_HITO: 'Ticket asignado a Juan Perez',
    MENSAJE: 'Se rompió la impresora fiscal, necesito que revisen urgente',
    MENSAJE_EDITADO: null,
    FECHA_HORA: '2026-09-24T10:00:00',
    COD_MENSAJE_CLIENTE: 1,
  })]);

  await abrirDetalleTicket(page);

  const contenedor = page.locator('#contenedor-mensajes');
  await expect(contenedor).toContainText('Ticket asignado a Juan Perez');
  // El mensaje se renderiza reutilizando construirMensaje() (misma burbuja de chat que un
  // mensaje normal, con #mensaje-<COD_MENSAJE_CLIENTE> y su clase contenedor-texto-mensaje).
  await expect(contenedor.locator('#mensaje-1 .contenedor-texto-mensaje')).toContainText('Se rompió la impresora fiscal, necesito que revisen urgente');
});

test('hito de sistema sin mensaje asociado no agrega una burbuja de mensaje vacía', async ({ page }) => {
  await mockearHitos(page, [filaHitoSistema({
    TIPO_HITO: 'CAMBIO_ESTADO',
    ES_HITO_SISTEMA: 1,
    TEXTO_HITO: 'Estado cambiado de Abierto a En progreso',
    MENSAJE: null,
    MENSAJE_EDITADO: null,
    FECHA_HORA: '2026-09-24T11:00:00',
    COD_MENSAJE_CLIENTE: 2,
  })]);

  await abrirDetalleTicket(page);

  const contenedor = page.locator('#contenedor-mensajes');
  await expect(contenedor).toContainText('Estado cambiado de Abierto a En progreso');
  await expect(contenedor.locator('#mensaje-2')).toHaveCount(0);
});

test('mensaje editado tiene prioridad sobre el mensaje original', async ({ page }) => {
  await mockearHitos(page, [filaHitoSistema({
    TIPO_HITO: 'ASIGNACION',
    ES_HITO_SISTEMA: 1,
    TEXTO_HITO: 'Ticket asignado a Juan Perez',
    MENSAJE: 'texto original sin editar',
    MENSAJE_EDITADO: 'texto ya editado por el cliente',
    FECHA_HORA: '2026-09-24T10:00:00',
    COD_MENSAJE_CLIENTE: 1,
  })]);

  await abrirDetalleTicket(page);

  const bloqueMensaje = page.locator('#mensaje-1 .contenedor-texto-mensaje');
  await expect(bloqueMensaje).toContainText('texto ya editado por el cliente');
  await expect(bloqueMensaje).not.toContainText('texto original sin editar');
});

// Change: ba-adjuntos-descargar-pdf-docx (ver openspec/changes/ba-adjuntos-descargar-pdf-docx).
// Cubre la capability detalle_ticket/acciones-adjuntos-pdf-docx sobre 170421168-detalleTicket.
// Comportamiento final (revisado durante la implementación, ver design.md):
// - PDF: Vista previa + Abrir + Descargar. Descargar ya NO es un <a download> (el host de adjuntos
//   es cross-origin real -- confirmado -- y los navegadores ignoran el atributo en ese caso): ahora
//   es descargarArchivo(), que trae el archivo con fetch (el servidor de adjuntos manda
//   Access-Control-Allow-Origin: *, confirmado) y fuerza la descarga vía Blob. Se mockea la URL del
//   adjunto con page.route para que el fetch tenga algo que traer.
// - DOC/DOCX: se simplificó a ofrecer ÚNICAMENTE Descargar (se sacaron Vista previa y Abrir) --
//   Office Online Viewer requiere HTTPS en el origen y el host de adjuntos de esta instancia no lo
//   tiene (confirmado), así que la vista previa vía visor externo no es viable acá; y sin visor
//   nativo del navegador para .docx, "Abrir" tampoco mostraba nada útil.
test.describe('acciones de adjuntos PDF y DOCX (Descargar real; DOCX solo Descargar)', () => {
  const RUTA_PDF = 'adjuntos/1700000000002_documento.pdf';
  const RUTA_DOCX = 'adjuntos/1700000000003_documento.docx';

  function hitoConAdjunto(codMensaje, textoHito) {
    return filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: textoHito,
      FECHA_HORA: '2026-09-24T10:00:00',
      COD_MENSAJE_CLIENTE: codMensaje,
      ADJUNTOS: 1,
    });
  }

  function adjuntoDocumento(ruta, overrides) {
    return Object.assign({
      RUTA: ruta,
      OBSERVACION: ruta.split('/').pop(),
      VISIBLE_CLIENTE: 1,
      ELIMINADO: 0,
    }, overrides);
  }

  async function mockearArchivoDescargable(page, ruta, contentType) {
    await page.route(`**/${ruta}`, (route) => route.fulfill({
      status: 200,
      contentType,
      body: Buffer.from('contenido de prueba'),
    }));
  }

  test('un mensaje con adjunto DOCX muestra el mismo formato de miniatura que PDF, pero con ícono azul', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [adjuntoDocumento(RUTA_DOCX, { COD_MENSAJE_CLIENTE: 25 })]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [hitoConAdjunto(25, 'Les envío el documento')]);

    await abrirDetalleTicket(page);

    const bloqueAdjunto = page.locator('#mensaje-25 [onclick*="abrirModalAdjuntos"]');
    const icono = bloqueAdjunto.locator('.icon-file-text');
    await expect(icono).toHaveClass(/text-primary/);
    await expect(icono).not.toHaveClass(/text-danger/);
    await expect(bloqueAdjunto.locator('img')).toHaveCount(0);
  });

  // Bug encontrado en verificación manual (ba-ampliar-formatos-adjuntos-permitidos): construirBloqueAdjunto
  // (la miniatura inline del chat, separada del carrusel de "todos los adjuntos" que sí se había
  // cubierto) solo contemplaba pdf/docx/doc/txt -- cualquier otra extensión caía al <img> genérico,
  // mostrando un ícono de imagen rota para .pptx/.xlsx/etc. en vez del bloque de ícono + nombre.
  test('un mensaje con adjunto PPTX muestra el mismo formato de miniatura que DOCX, sin intentar renderizarlo como imagen', async ({ page }) => {
    const RUTA_PPTX = 'adjuntos/1700000000004_presentacion.pptx';
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [adjuntoDocumento(RUTA_PPTX, { COD_MENSAJE_CLIENTE: 26 })]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [hitoConAdjunto(26, 'Les envío la presentación')]);

    await abrirDetalleTicket(page);

    const bloqueAdjunto = page.locator('#mensaje-26 [onclick*="abrirModalAdjuntos"]');
    await expect(bloqueAdjunto.locator('.icon-file-text')).toHaveCount(1);
    await expect(bloqueAdjunto.locator('img')).toHaveCount(0);
  });

  test('un PDF en el modal por mensaje ofrece Vista previa y Abrir, y Descargar dispara una descarga real', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [adjuntoDocumento(RUTA_PDF, { COD_MENSAJE_CLIENTE: 20 })]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [hitoConAdjunto(20, 'Les envío el comprobante')]);
    await mockearArchivoDescargable(page, RUTA_PDF, 'application/pdf');

    await abrirDetalleTicket(page);
    await page.locator('#mensaje-20 [onclick*="abrirModalAdjuntos"]').click();

    const item = page.locator('#carousel-adjuntos-inner .carousel-item.active');
    await expect(page.locator('#modal-adjuntos')).toBeVisible();

    const iframe = item.locator('iframe.iframe-vista-previa');
    await expect(iframe).toHaveClass(/d-none/);
    await expect(iframe).toHaveAttribute('src', `${RUTA_PDF}#toolbar=0&navpanes=0&scrollbar=0&view=FitH`);

    await item.getByRole('button', { name: 'Vista previa' }).click();
    await expect(iframe).not.toHaveClass(/d-none/);
    await expect(item.locator('.texto-vista')).toHaveText('Ocultar vista previa');

    await expect(item.getByRole('link', { name: 'Abrir' })).toHaveAttribute('href', RUTA_PDF);

    const [download] = await Promise.all([
      page.waitForEvent('download'),
      item.getByRole('button', { name: 'Descargar' }).click(),
    ]);
    expect(download.suggestedFilename()).toBe(RUTA_PDF.split('/').pop());
  });

  test('un DOCX en el modal por mensaje ofrece únicamente Descargar (sin Vista previa ni Abrir)', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [adjuntoDocumento(RUTA_DOCX, { COD_MENSAJE_CLIENTE: 21 })]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [hitoConAdjunto(21, 'Les envío el contrato')]);

    await abrirDetalleTicket(page);
    await page.locator('#mensaje-21 [onclick*="abrirModalAdjuntos"]').click();

    const item = page.locator('#carousel-adjuntos-inner .carousel-item.active');
    await expect(page.locator('#modal-adjuntos')).toBeVisible();

    await expect(item.getByRole('button', { name: 'Vista previa' })).toHaveCount(0);
    await expect(item.getByRole('link', { name: 'Abrir' })).toHaveCount(0);
    await expect(item.locator('iframe')).toHaveCount(0);

    const descargar = item.getByRole('link', { name: 'Descargar' });
    await expect(descargar).toHaveAttribute('href', RUTA_DOCX);
    await expect(descargar).toHaveAttribute('download', '');
  });

  test('un PDF y un DOCX en el carrusel de todos los adjuntos: PDF con Vista previa/Abrir/Descargar real, DOCX solo Descargar', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [
      adjuntoDocumento(RUTA_PDF, { COD_MENSAJE_CLIENTE: 22 }),
      adjuntoDocumento(RUTA_DOCX, { COD_MENSAJE_CLIENTE: 23 }),
    ]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', []);
    await mockearArchivoDescargable(page, RUTA_PDF, 'application/pdf');

    await abrirDetalleTicket(page);
    await page.locator('#ver-todos-adjuntos').click();
    await expect(page.locator('#modal-todos-adjuntos')).toBeVisible();

    await page.locator('#contenedor-todos-adjuntos [onclick*="abrirCarouselTodosAdjuntos(0)"]').click();
    await expect(page.locator('#modal-todos-adjuntos-carousel').first()).toBeVisible();

    const itemPdf = page.locator('#carousel-todos-adjuntos-inner .carousel-item.active');
    await expect(itemPdf.getByRole('button', { name: 'Vista previa' })).toBeVisible();
    await expect(itemPdf.getByRole('link', { name: 'Abrir' })).toHaveAttribute('href', RUTA_PDF);

    const [download] = await Promise.all([
      page.waitForEvent('download'),
      itemPdf.getByRole('button', { name: 'Descargar' }).click(),
    ]);
    expect(download.suggestedFilename()).toBe(RUTA_PDF.split('/').pop());

    // Dos adjuntos -> la navegación del carrusel sigue habilitada.
    const controlSiguiente = page.locator('#modal-todos-adjuntos-carousel .carousel-control-next');
    await expect(controlSiguiente).not.toHaveClass(/d-none/);
    await controlSiguiente.click();

    const itemDocx = page.locator('#carousel-todos-adjuntos-inner .carousel-item.active');
    await expect(itemDocx.getByRole('button', { name: 'Vista previa' })).toHaveCount(0);
    await expect(itemDocx.getByRole('link', { name: 'Abrir' })).toHaveCount(0);
    const descargarDocx = itemDocx.getByRole('link', { name: 'Descargar' });
    await expect(descargarDocx).toHaveAttribute('href', RUTA_DOCX);
    await expect(descargarDocx).toHaveAttribute('download', '');
  });
});

// Change: ba-soporte-adjuntos-txt (tarea JKmate #6807). Cubre detalle_ticket/acciones-adjuntos-txt
// sobre 170421168-detalleTicket: carga de .txt habilitada (antes rechazado por extensión) y vista
// previa de texto plano en pantalla (fetch + .text(), mismo mecanismo que mockearArchivoDescargable
// ya usa para PDF/DOCX), tanto en el modal por mensaje como en el carrusel de "todos los adjuntos",
// manteniendo "Descargar" disponible.
test.describe('acciones de adjuntos .txt (ba-soporte-adjuntos-txt)', () => {
  const RUTA_PDF = 'adjuntos/1700000000002_documento.pdf';
  const RUTA_TXT = 'adjuntos/1700000000004_notas.txt';
  const CONTENIDO_TXT = 'Primera línea de la nota.\nSegunda línea con más detalle.';

  function hitoConAdjunto(codMensaje, textoHito) {
    return filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: textoHito,
      FECHA_HORA: '2026-09-24T10:00:00',
      COD_MENSAJE_CLIENTE: codMensaje,
      ADJUNTOS: 1,
    });
  }

  function adjuntoDocumento(ruta, overrides) {
    return Object.assign({
      RUTA: ruta,
      OBSERVACION: ruta.split('/').pop(),
      VISIBLE_CLIENTE: 1,
      ELIMINADO: 0,
    }, overrides);
  }

  async function mockearArchivoTexto(page, ruta, contenido) {
    await page.route(`**/${ruta}`, (route) => route.fulfill({
      status: 200,
      contentType: 'text/plain',
      body: contenido,
    }));
  }

  async function mockearArchivoDescargable(page, ruta, contentType) {
    await page.route(`**/${ruta}`, (route) => route.fulfill({
      status: 200,
      contentType,
      body: Buffer.from('contenido de prueba'),
    }));
  }

  test('adjuntar un archivo .txt en el composer ya no dispara el error de formato no permitido', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    await expect(page.locator('#modal-adjuntar-archivos')).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTO', {
      name: 'notas.txt',
      mimeType: 'text/plain',
      buffer: Buffer.from(CONTENIDO_TXT),
    });

    await expect(page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(1);
  });

  test('un .txt en el modal por mensaje muestra el contenido como texto plano y mantiene Descargar', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [adjuntoDocumento(RUTA_TXT, { COD_MENSAJE_CLIENTE: 30 })]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [hitoConAdjunto(30, 'Les envío las notas')]);
    await mockearArchivoTexto(page, RUTA_TXT, CONTENIDO_TXT);

    await abrirDetalleTicket(page);
    await page.locator('#mensaje-30 [onclick*="abrirModalAdjuntos"]').click();

    const item = page.locator('#carousel-adjuntos-inner .carousel-item.active');
    await expect(page.locator('#modal-adjuntos')).toBeVisible();

    const bloqueTexto = item.locator('pre');
    await expect(bloqueTexto).toContainText('Segunda línea con más detalle.');

    const [download] = await Promise.all([
      page.waitForEvent('download'),
      item.getByRole('button', { name: 'Descargar' }).click(),
    ]);
    expect(download.suggestedFilename()).toBe(RUTA_TXT.split('/').pop());
  });

  test('un .txt en el carrusel de todos los adjuntos muestra el contenido sin perder la posición del carrusel', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [
      adjuntoDocumento(RUTA_PDF, { COD_MENSAJE_CLIENTE: 31 }),
      adjuntoDocumento(RUTA_TXT, { COD_MENSAJE_CLIENTE: 32 }),
    ]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', []);
    await mockearArchivoDescargable(page, RUTA_PDF, 'application/pdf');
    await mockearArchivoTexto(page, RUTA_TXT, CONTENIDO_TXT);

    await abrirDetalleTicket(page);
    await page.locator('#ver-todos-adjuntos').click();
    await expect(page.locator('#modal-todos-adjuntos')).toBeVisible();

    // Abre directo en el segundo item (el .txt) para confirmar que indexInicial no se pierde.
    await page.locator('#contenedor-todos-adjuntos [onclick*="abrirCarouselTodosAdjuntos(1)"]').click();
    await expect(page.locator('#modal-todos-adjuntos-carousel').first()).toBeVisible();

    const inner = page.locator('#carousel-todos-adjuntos-inner');
    await expect(inner.locator('.carousel-item').nth(1)).toHaveClass(/active/);

    const itemTxt = inner.locator('.carousel-item.active');
    await expect(itemTxt.locator('pre')).toContainText('Segunda línea con más detalle.');
    await expect(itemTxt.getByRole('button', { name: 'Descargar' })).toBeVisible();
  });

  test('un mensaje con adjunto .txt muestra la miniatura de ícono+nombre, no un <img>', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [adjuntoDocumento(RUTA_TXT, { COD_MENSAJE_CLIENTE: 33 })]);
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [hitoConAdjunto(33, 'Les envío las notas')]);

    await abrirDetalleTicket(page);

    const bloqueAdjunto = page.locator('#mensaje-33 [onclick*="abrirModalAdjuntos"]');
    await expect(bloqueAdjunto.locator('.icon-file-text')).toHaveCount(1);
    await expect(bloqueAdjunto.locator('img')).toHaveCount(0);
  });
});

// Change: ba-fix-boton-ver-adjuntos (tarea JKmate #6639). Cubre detalle_ticket/
// boton-ver-adjunto-precargado: el botón "Ver" de la grilla de adjuntos precargados (staging,
// previo al envío/guardado) abría una URI data: con window.open, bloqueada por la navegación de
// top-frame de los navegadores Chromium -- se migró a Blob + URL.createObjectURL. "Borrar" no se
// tocó. Se espía window.open (en vez de dejarlo abrir una pestaña real) para verificar que la URL
// pasada es blob: y no data:.
test.describe('grilla de adjuntos precargados: "Ver" y "Borrar" (ba-fix-boton-ver-adjuntos)', () => {
  async function agregarAdjuntoStaging(page) {
    // El modal #modal-adjuntar-archivos arranca oculto (display none vía la clase Bootstrap
    // "modal") -- #BTN_AGREGAR_AD vivía adentro, así que ya hacía falta abrirlo antes para poder
    // clickearlo; ahora que el disparador es el change del input, sigue haciendo falta abrirlo
    // para que la grilla de adjuntos ya subidos (#CONTROL_FORM_1704290, también dentro del modal)
    // quede visible y sus botones Ver/Borrar sean clickeables.
    if (!(await page.locator('#modal-adjuntar-archivos').isVisible())) {
      await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
      await expect(page.locator('#modal-adjuntar-archivos')).toBeVisible();
    }
    const cantidadAntes = await page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]').count();
    await page.setInputFiles('#SUBIR_ADJUNTO', {
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect(page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(cantidadAntes + 1);
  }

  test('"Ver" abre una blob: URL con window.open, no data:', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);
    await page.evaluate(() => {
      window.__openCalls = [];
      window.open = (url) => { window.__openCalls.push(url); return null; };
    });

    await agregarAdjuntoStaging(page);
    await page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]').first().click();

    await expect.poll(() => page.evaluate(() => window.__openCalls.length)).toBe(1);
    const urlAbierta = await page.evaluate(() => window.__openCalls[0]);
    expect(urlAbierta.startsWith('blob:')).toBe(true);
    expect(urlAbierta.startsWith('data:')).toBe(false);
  });

  test('"Borrar" elimina la fila correspondiente sin afectar las demás', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await agregarAdjuntoStaging(page);
    await agregarAdjuntoStaging(page);
    await expect(page.locator('#CONTROL_FORM_1704290 [onclick^="borrarAdjuntoEnGrilla"]')).toHaveCount(2);

    await page.locator('#CONTROL_FORM_1704290 [onclick^="borrarAdjuntoEnGrilla"]').first().click();

    await expect(page.locator('#CONTROL_FORM_1704290 [onclick^="borrarAdjuntoEnGrilla"]')).toHaveCount(1);
  });
});

// Change: ba-centralizar-colores-badges-stat-cards (ver openspec/changes/
// ba-centralizar-colores-badges-stat-cards). Cubre la capability
// shared/centralizacion-estilos-badges-stat-cards sobre 170421168-detalleTicket: los badges de
// estado/prioridad (#estado-ticket-badge/#prioridad-ticket-badge) siguen resolviendo su color vía
// aplicarBadgeEstado/aplicarBadgePrioridad (mecanismo centralizado de la Plantilla "Portal de
// Tickets"), sin mapa de color propio en este formulario -- no se migró código porque ya usaba el
// helper centralizado antes de este change (ver tasks.md, 4.3).
const CLASE_PALETA_BADGE = /badge-(azul|verde|rojo|amarillo|morado|ambar|critica)/;

function filaInfoTicket(overrides) {
  return Object.assign({
    TITULO_TICKET: 'Ticket de prueba',
    ESTADO: 'FINALIZADO',
    PRIORIDAD: 'ALTA',
    TIPO_SISTEMA: 'GAS',
    ASIGNADO_A: 'Responsable Prueba',
    FECHA_CREACION: '2026-09-24T10:00:00',
    FECHA_ULTIMO_CAMBIO: '2026-09-24T10:00:00',
    PEDIDO_NORMALIZADO: null,
  }, overrides);
}

test('el badge de estado y el de prioridad resuelven a una clase de color del esquema centralizado', async ({ page }) => {
  await mockearHitos(page, []);
  await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket()]);

  await abrirDetalleTicket(page);

  await expect(page.locator('#estado-ticket-badge')).toHaveClass(CLASE_PALETA_BADGE);
  await expect(page.locator('#prioridad-ticket-badge')).toHaveClass(CLASE_PALETA_BADGE);
});

// Prueba cruzada: detalleTicketInterno (170421176) comparte exactamente el mismo mecanismo
// (aplicarBadgeEstado/aplicarBadgePrioridad) y el mismo webservice PROC_GET_INFO_TICKET_PORTAL
// (ver detalleTicketInterno.spec.js) -- para el mismo ESTADO, ambos formularios deben resolver la
// misma clase de color, lo que confirma que la fuente de verdad es única (Requirement "Fuente
// única de color para badges y stat-cards" de specs/shared/centralizacion-estilos-badges-stat-cards).
test('el color del badge de estado es el mismo en detalleTicket y detalleTicketInterno para el mismo estado', async ({ page }) => {
  const ESTADO_COMPARTIDO = 'FINALIZADO';

  await mockearHitos(page, []);
  await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ ESTADO: ESTADO_COMPARTIDO })]);
  await abrirDetalleTicket(page);
  const claseEnDetalleTicket = await page.locator('#estado-ticket-badge')
    .evaluate((el) => [...el.classList].find((c) => c.startsWith('badge-')));
  expect(claseEnDetalleTicket).toBeTruthy();

  const FORMULARIO_INTERNO = '170421176-detalleTicketInterno';
  await page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, 'PROC_GET_INFO_TICKET_PORTAL')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [filaInfoTicket({ ESTADO: ESTADO_COMPARTIDO })] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    if (bodyIncluyeMetodo(postData, 'PROC_GET_ADJUNTOS_TICKET_PORTAL') || bodyIncluyeMetodo(postData, 'PROC_GET_HITOS_TICKET_PORTAL')) {
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.fallback();
  });
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO_INTERNO });
  const config = loadConfig(INSTANCIA);
  const baseUrl = (config.credenciales.porFormulario[FORMULARIO_INTERNO] || {}).baseUrl || config.baseUrl;
  // 'domcontentloaded' (ba-notificaciones-mensaje-ticket): ver abrirDetalleTicket() más arriba.
  await page.goto(`${baseUrl}/abm/detalleTicketInterno?nroTicket=${NRO_TICKET}`, { waitUntil: 'domcontentloaded' });
  const claseEnDetalleTicketInterno = await page.locator('#estado-ticket-badge')
    .evaluate((el) => [...el.classList].find((c) => c.startsWith('badge-')));

  expect(claseEnDetalleTicketInterno).toBe(claseEnDetalleTicket);
});

// Change: ba-fix-adjuntos-chat-comentarios-detalle-ticket (ver openspec/changes/
// ba-fix-adjuntos-chat-comentarios-detalle-ticket). Cubre detalle_ticket/
// carga-asincrona-adjuntos-mensajes y detalle_ticket/carga-progresiva-mensajes-chat sobre
// 170421168-detalleTicket. mockearWebserviceConDelay() demora una respuesta puntual para forzar
// de forma determinística cuál de las dos llamadas (hitos/adjuntos) gana la carrera, en vez de
// depender del orden real de red.
function mockearWebserviceConDelay(page, nombreMetodo, table, delayMs) {
  return page.route('**/webservice/wsmetodo', async (route) => {
    const postData = route.request().postData();
    if (bodyIncluyeMetodo(postData, nombreMetodo)) {
      if (delayMs) await new Promise((resolve) => setTimeout(resolve, delayMs));
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        body: JSON.stringify({ resultado: { Table: table }, codError: 0, error: '', tipo: 'dataset' }),
      });
      return;
    }
    await route.fallback();
  });
}

// abrirFormulario() ya hace un goto interno a /abm/detalleTicket (sin nroTicket) esperando
// 'networkidle' antes de que abrirDetalleTicket hagas el goto con el nroTicket real -- con
// 'networkidle' en esa segunda navegación, Playwright espera a que termine TODO el tráfico de
// red (incluida la respuesta demorada del mock) antes de devolver el control, así que el test
// nunca llega a ver el estado transitorio de carga. Para los dos tests de condición de carrera de
// abajo se navega con 'domcontentloaded' en el paso final, igual que
// abrirMisTareasConClockFalso() en misTareas.spec.js evita abrirFormulario() cuando necesita
// control fino sobre el timing.
async function abrirDetalleTicketSinEsperarRed(page, nroTicket = NRO_TICKET) {
  await abrirFormulario({ page, instancia: INSTANCIA, formulario: FORMULARIO });
  const config = loadConfig(INSTANCIA);
  const baseUrl = (config.credenciales.porFormulario[FORMULARIO] || {}).baseUrl || config.baseUrl;
  await page.goto(`${baseUrl}/abm/detalleTicket?nroTicket=${nroTicket}`, { waitUntil: 'domcontentloaded' });
}

test.describe('carga asíncrona de mensajes y adjuntos (sin condición de carrera)', () => {
  const RUTA_ADJUNTO_DEMORADO = 'adjuntos/1700000000004_foto.png';

  test('los mensajes aparecen sin esperar a PROC_GET_ADJUNTOS_TICKET_PORTAL, mostrando el loader de carga hasta que el adjunto llega (sin F5)', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_HITOS_TICKET_PORTAL', [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Les envío la foto',
      FECHA_HORA: '2026-09-24T10:00:00',
      COD_MENSAJE_CLIENTE: 30,
      ADJUNTOS: 1,
    })]);
    await mockearWebserviceConDelay(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [
      { RUTA: RUTA_ADJUNTO_DEMORADO, OBSERVACION: 'foto.png', VISIBLE_CLIENTE: 1, ELIMINADO: 0, COD_MENSAJE_CLIENTE: 30 },
    ], 1500);

    await abrirDetalleTicketSinEsperarRed(page);

    // El mensaje aparece sin esperar los 1500ms del adjunto demorado.
    await expect(page.locator('#mensaje-30 .contenedor-texto-mensaje')).toContainText('Les envío la foto', { timeout: 5000 });
    await expect(page.locator('#mensaje-30 .bloque-adjunto-mensaje .loader-carga-primary')).toBeVisible();

    // Cuando el adjunto demorado resuelve, se parchea in-place sin F5.
    await expect(page.locator('#mensaje-30 .bloque-adjunto-mensaje img')).toHaveAttribute('src', RUTA_ADJUNTO_DEMORADO, { timeout: 3000 });
  });

  test('si PROC_GET_ADJUNTOS_TICKET_PORTAL resuelve antes que los hitos, el adjunto igual se muestra ya cargado (sin depender del orden de llegada)', async ({ page }) => {
    await mockearWebservice(page, 'PROC_GET_ADJUNTOS_TICKET_PORTAL', [
      { RUTA: RUTA_ADJUNTO_DEMORADO, OBSERVACION: 'foto.png', VISIBLE_CLIENTE: 1, ELIMINADO: 0, COD_MENSAJE_CLIENTE: 31 },
    ]);
    await mockearWebserviceConDelay(page, 'PROC_GET_HITOS_TICKET_PORTAL', [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Les envío la otra foto',
      FECHA_HORA: '2026-09-24T10:05:00',
      COD_MENSAJE_CLIENTE: 31,
      ADJUNTOS: 1,
    })], 800);

    await abrirDetalleTicket(page);

    await expect(page.locator('#mensaje-31 .bloque-adjunto-mensaje img')).toHaveAttribute('src', RUTA_ADJUNTO_DEMORADO, { timeout: 3000 });
  });
});

test.describe('carga progresiva (paginación de render) del chat', () => {
  // Debe coincidir con TAMANO_LOTE_CHAT de 170421168-FORM_SCRIPTS.js (mismo criterio que
  // TAMANO_LOTE_KANBAN hardcodeado en misTareas.spec.js en vez de leerlo del evento).
  const TAMANO_LOTE_CHAT = 30;

  function hitoChat(cod, index) {
    return filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: `Mensaje número ${index}`,
      FECHA_HORA: `2026-09-24T10:${String(index).padStart(2, '0')}:00`,
      COD_MENSAJE_CLIENTE: cod,
      ADJUNTOS: 0,
    });
  }

  // abrirFormulario() navega dos veces a /abm/detalleTicket (la propia + la de
  // abrirDetalleTicket con el nroTicket real), así que FORM_ONLOAD -> recargarMensajes() corre
  // dos veces. Contar llamadas de red a PROC_GET_HITOS_TICKET_PORTAL sería contar ese detalle de
  // la navegación del test, no el comportamiento de paginación -- en vez de eso se lee
  // window.chatPaginacion (fuente de verdad del estado real de paginación), mismo criterio que
  // columnaConLotesPendientes() en misTareas.spec.js usa window.kanbanPaginacion.
  test('el chat arranca mostrando solo el último lote y carga lotes anteriores al scrollear hacia arriba', async ({ page }) => {
    const TOTAL_MENSAJES = 45; // > TAMANO_LOTE_CHAT
    const hitos = Array.from({ length: TOTAL_MENSAJES }, (_, i) => hitoChat(100 + i, i));
    await mockearHitos(page, hitos);

    await abrirDetalleTicket(page);

    // Render inicial: solo el último lote (30 más recientes) - el primero (índice 0) todavía no está.
    await expect(page.locator('#mensaje-100')).toHaveCount(0);
    await expect(page.locator('#mensaje-144')).toBeVisible();
    await expect.poll(() => page.evaluate(() => window.chatPaginacion?.renderizados)).toBe(TAMANO_LOTE_CHAT);

    // Scrollear hasta el centinela superior dispara el IntersectionObserver y carga el resto
    // (paginación de RENDER sobre el array ya recibido, no una llamada de red nueva).
    await page.locator('.chat-scroll-sentinel').scrollIntoViewIfNeeded();
    await expect(page.locator('#mensaje-100')).toBeVisible({ timeout: 3000 });
    await expect.poll(() => page.evaluate(() => window.chatPaginacion?.renderizados)).toBe(TOTAL_MENSAJES);
  });
});

// Change: ba-detalle-ticket-titulo-empresa-badges (ver openspec/changes/
// ba-detalle-ticket-titulo-empresa-badges). Cubre la capability
// detalle_ticket/encabezado-numero-y-sin-badges sobre 170421168-detalleTicket: el título pasa a
// mostrar "#T-<nro_ticket> - <asunto>" y se eliminan los controles de badge de número/estado/
// prioridad debajo del título (nro-ticket-badge, estado-ticket-badge, prioridad-ticket-badge).
test.describe('encabezado: título con número de ticket y sin badges', () => {
  test('el título muestra "#T-<numero> - <asunto>"', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ TITULO_TICKET: 'Error al emitir factura' })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('[data-nombre_control="Titulo JK3 - #titulo-detalle-ticket"] > div'))
      .toHaveText(`#T-${NRO_TICKET} - Error al emitir factura`);
  });

  test('ya no existen los controles de badge de número/estado/prioridad debajo del título', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket()]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#nro-ticket-badge')).toHaveCount(0);
    await expect(page.locator('#estado-ticket-badge')).toHaveCount(0);
    await expect(page.locator('#prioridad-ticket-badge')).toHaveCount(0);
  });

  test('las variantes no-badge de estado y prioridad siguen funcionando', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ ESTADO: 'FINALIZADO', PRIORIDAD: 'ALTA' })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#estado-ticket')).toBeVisible();
    await expect(page.locator('#prioridad-ticket')).toBeVisible();
  });

  test('la vista cliente no muestra la línea de empresa/cliente (solo en detalleTicketInterno)', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ NOMBRE_CLIENTE_TICKET: 'JARDINES DE PAZ S.A.' })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#empresa-ticket-desc')).toHaveCount(0);
  });
});

// Change: ba-agregar-tipo-ticket-detalle (ver openspec/changes/ba-agregar-tipo-ticket-detalle).
// Cubre la capability detalle_ticket/tipo-de-ticket-visualizacion-edicion: decisión final en vivo
// con el desarrollador (ver tasks.md, sección 4) -- el Tipo de Ticket es información interna y NO
// SHALL mostrarse en abm/detalleTicket (vista cliente) de ninguna forma, ni como texto ni como
// combo. Solo se muestra/edita en detalleTicketInterno (ver detalleTicketInterno.spec.js).
test.describe('Tipo Ticket: no se muestra en la vista cliente (información interna)', () => {
  test('no existe ningún control ni texto de Tipo Ticket en el panel "Información"', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ TIPO_TICKET: 'ERROR' })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#tipo-ticket-catalogo')).toHaveCount(0);
    await expect(page.locator('#select-tipo-ticket')).toHaveCount(0);
  });
});

// Change: ba-chat-tickets-menu-tapado-responder-roto (ver openspec/changes/
// ba-chat-tickets-menu-tapado-responder-roto). Cubre la capability
// detalle_ticket/chat-acciones-mensaje-largo: a diferencia de detalleTicketInterno.spec.js, este
// formulario no tiene `.dropdown-menu`/`.controles-mensaje` (no hay Editar/Eliminar del lado
// cliente) -- solo el ícono de "Responder" (flechaRespuesta) como hermano flex de `.burbuja-chat`.
// El desarrollador confirmó que el mismo "tapado" (ícono encogido/invisible) ocurría igual con un
// mensaje largo sin espacios, y que "Responder" se rompía con comillas/HTML interpolados sin
// escapar en el onclick (ver addendum de Decisión 1 y Decisión 2 de design.md).
test.describe('chat: ícono de Responder con mensaje largo y texto problemático', () => {
  const TEXTO_PROBLEMATICO = 'Él dijo "andá a revisar esto" y yo le dije \'dale\' <ahora mismo> '
    + 'palabra-muy-larga-sin-espacios-que-ocupa-todo-el-ancho-disponible-de-la-burbuja-para-reproducir-el-bug-original-de-la-tarea-6401';

  test('el primer mensaje del ticket (largo, con comillas/HTML) no encoge el ícono de Responder y abre el bloque con el texto correcto', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: TEXTO_PROBLEMATICO,
      COD_USUARIO: 999,
      USUARIO: 'Juan Perez',
      FECHA_HORA: '2026-10-01T09:00:00',
      COD_MENSAJE_CLIENTE: 1,
    })]);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ ESTADO: 'ABIERTO' })]);

    await abrirDetalleTicket(page, 74519);

    const globo = page.locator('#mensaje-1');
    await expect(globo).toBeVisible();
    // El ícono está oculto por defecto (opacity/translateX vía CSS de plantilla.css) y solo se
    // revela con hover sobre la fila del mensaje.
    await globo.hover();

    const flecha = globo.locator('.js-responder-mensaje');
    // Antes del fix, el ícono no tenía flex-shrink:0 -- un mensaje sin espacios podía ensanchar la
    // burbuja lo suficiente como para encogerlo a un ancho casi nulo.
    const cajaFlecha = await flecha.boundingBox();
    expect(cajaFlecha.width).toBeGreaterThan(5);

    await flecha.click();
    const bloqueRespuesta = page.locator('#mensaje-respuesta');
    await expect(bloqueRespuesta).toBeVisible();
    await expect(bloqueRespuesta).toContainText('Juan Perez');
    await expect(bloqueRespuesta).toContainText('andá a revisar esto');
  });
});

// Change: ba-unificar-paneles-agenda-mistareas-detalleticket (ver openspec/changes/
// ba-unificar-paneles-agenda-mistareas-detalleticket). Cubre la capability
// detalle_ticket/panel-agenda-planificacion-ticket: el panel "Agenda / planificación" de
// abm/detalleTicket SHALL listar únicamente las agendas del ticket sin COD_ASIGNACION_JK3 (no
// ligadas a ninguna tarea de desarrollo JK3) y, de esas, excluir las marcadas como internas
// (EVENTOS.INTERNO = 1) -- ver PROC_GET_AGENDAS_TICKET_ADMIN, db-scripts/detalleTicketInterno/
// aplicados/20261022-5-alter-proc-get-agendas-ticket-admin-filtro-interno.sql.
// El filtro real (COD_ASIGNACION_JK3/INTERNO) corre en el procedure, no en el cliente -- estos
// tests mockean PROC_GET_AGENDAS_TICKET_ADMIN devolviendo ya el resultado post-filtro (como lo
// haría la base real), para verificar que el JS de abm/detalleTicket renderiza exactamente lo que
// el procedure le entrega, sin filtrar de más ni de menos del lado del cliente.
function filaAgenda(overrides) {
  return Object.assign({
    ESTA_AGENDADO: 1,
    COD_EVENTO: 1,
    COD_AGENDA: 1,
    EVENTO: 'Visita técnica',
    DESCRIPCION: '',
    FECHA_EVENTO: '2026-10-25T10:00:00',
    FECHA_HASTA: '2026-10-25T11:00:00',
    TODO_DIA: 0,
    REALIZADO: 0,
    COD_USUARIO_AGENDA: 34,
    USUARIO_AGENDA: 'Bautista Rodriguez',
    COD_USUARIO_CREADOR: 34,
    USUARIO_CREADOR: 'Bautista Rodriguez',
    COD_MENSAJE_CLIENTE: null,
    FECHA_MENSAJE: null,
    COD_ASIGNACION_JK3: null,
    COLOR_PERFIL_JK: '#3B82F6',
  }, overrides);
}

test.describe('panel "Agenda / planificación": filtrado por ausencia de tarea JK3', () => {
  test('lista las agendas del ticket que trae el procedure (ya filtradas sin COD_ASIGNACION_JK3)', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
      filaAgenda({ COD_EVENTO: 1, USUARIO_AGENDA: 'Bautista Rodriguez' }),
    ]);

    await abrirDetalleTicket(page);

    const lista = page.locator('#agenda-lista');
    await expect(lista).toContainText('Bautista Rodriguez');
    await expect(page.locator('#agenda-contador')).toContainText('1 actual');
  });

  test('sin agendas propias, muestra el estado vacío con contador en 0', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
      filaAgenda({ ESTA_AGENDADO: 0, COD_EVENTO: null, USUARIO_AGENDA: null, FECHA_EVENTO: null, FECHA_HASTA: null }),
    ]);

    await abrirDetalleTicket(page);

    const lista = page.locator('#agenda-lista');
    await expect(lista.locator('> div')).toHaveCount(0);
    // El contador queda oculto en 0 (mismo criterio que detalleTicketInterno) en vez de mostrar "0 actuales".
    await expect(page.locator('#agenda-contador')).toBeHidden();
  });

  test('cada fila muestra avatar con iniciales y color de perfil, no el badge rojo/verde', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
      filaAgenda({ USUARIO_AGENDA: 'Bautista Rodriguez', COLOR_PERFIL_JK: '#FF5722' }),
    ]);

    await abrirDetalleTicket(page);

    const fila = page.locator('#agenda-lista > div').first();
    await expect(fila.locator('.badge-counter, .badge-counter-verde')).toHaveCount(0);
    const avatar = fila.locator('.rounded-circle');
    await expect(avatar).toHaveText('BR');
    await expect(avatar).toHaveCSS('background-color', 'rgb(255, 87, 34)');
  });

  // Change: ba-unificar-avatar-perfil-procs. PROC_GET_AGENDAS_TICKET_ADMIN agrega FOTO_USUARIO --
  // cargarInformacionAgenda() invoca construirAvatarUsuario con FOTO_USUARIO como fondo cuando no
  // es nulo/vacío, cayendo a COLOR_PERFIL_JK + iniciales en caso contrario.
  test('fila con FOTO_USUARIO cargada muestra la imagen en vez del círculo de color + iniciales', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
      filaAgenda({ USUARIO_AGENDA: 'Bautista Rodriguez', COLOR_PERFIL_JK: '#FF5722', FOTO_USUARIO: '/uploads/perfiles/170421-foto.jpg' }),
    ]);

    await abrirDetalleTicket(page);

    const fila = page.locator('#agenda-lista > div').first();
    await expect(fila.locator('img')).toHaveAttribute('src', '/uploads/perfiles/170421-foto.jpg');
    await expect(fila.locator('.rounded-circle')).not.toContainText('BR');
  });
});

// Change: ba-unificar-avatar-perfil-procs. PROC_GET_HITOS_TICKET_PORTAL agrega FOTO_USUARIO -- el
// avatar del chat (construirMensaje) prioriza la foto de perfil del autor sobre color+iniciales.
test.describe('chat de mensajes: avatar con foto de perfil (ba-unificar-avatar-perfil-procs)', () => {
  test('autor del mensaje con FOTO_USUARIO cargada: el avatar muestra la imagen', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Hola, ¿cómo va?',
      COD_USUARIO: 777,
      USUARIO: 'Bautista Rodriguez',
      FOTO_USUARIO: '/uploads/perfiles/170421-foto.jpg',
      FECHA_HORA: '2026-09-24T10:00:00',
      COD_MENSAJE_CLIENTE: 40,
    })]);

    await abrirDetalleTicket(page);

    const mensaje = page.locator('#mensaje-40');
    await expect(mensaje.locator('img')).toHaveAttribute('src', '/uploads/perfiles/170421-foto.jpg');
  });

  test('autor del mensaje sin FOTO_USUARIO: el avatar muestra color + iniciales, igual que antes', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Hola, ¿cómo va?',
      COD_USUARIO: 778,
      USUARIO: 'Bautista Rodriguez',
      FOTO_USUARIO: null,
      FECHA_HORA: '2026-09-24T10:00:00',
      COD_MENSAJE_CLIENTE: 41,
    })]);

    await abrirDetalleTicket(page);

    const mensaje = page.locator('#mensaje-41');
    await expect(mensaje.locator('img')).toHaveCount(0);
    await expect(mensaje.locator('.rounded-circle')).toContainText('BR');
  });
});

// Change: ba-mostrar-anio-agenda-planificacion (ver openspec/changes/
// ba-mostrar-anio-agenda-planificacion). Cubre la capability detalle_ticket/
// mostrar-anio-fecha-agenda-no-actual: cargarInformacionAgenda() SHALL incluir el año en el texto
// de fecha (FECHA_EVENTO/FECHA_HASTA) solo cuando ese año difiere del año actual.
test.describe('panel "Agenda / planificación": año visible solo cuando difiere del actual (ba-mostrar-anio-agenda-planificacion)', () => {
  const anioActual = new Date().getFullYear();
  const anioDistinto = anioActual - 1;

  test('agenda del año actual: el texto de fecha no incluye el año', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
      filaAgenda({
        FECHA_EVENTO: `${anioActual}-10-25T10:00:00`,
        FECHA_HASTA: `${anioActual}-10-26T11:00:00`,
      }),
    ]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#agenda-lista')).not.toContainText(String(anioActual));
  });

  test('agenda de un año distinto al actual: el texto de fecha incluye ese año', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
      filaAgenda({
        FECHA_EVENTO: `${anioDistinto}-10-20T10:00:00`,
        FECHA_HASTA: `${anioDistinto}-10-21T11:00:00`,
      }),
    ]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#agenda-lista')).toContainText(String(anioDistinto));
  });
});

// Change: ba-compactar-paneles-vacios-columna-derecha (ver openspec/changes/
// ba-compactar-paneles-vacios-columna-derecha). Cubre la capability
// detalle_ticket/compactacion-paneles-columna-derecha: `#card-presupuesto` y `#card-agenda` agregan
// un icono fijo al header y, cuando no tienen contenido real (este formulario no muestra botones de
// acción en estos paneles, a diferencia de detalleTicketInterno.spec.js), agregan la clase
// `.panel-sin-borde` al header (`.card-header-columna-derecha`) y muestran el `<span>`
// `.sin-informacion-columna-derecha`. Cubre tasks.md 4.2: presencia/ausencia del borde superior y
// del texto "sin información" por fixture de ticket (sin/con presupuesto, sin/con agenda).
test.describe('compactación de paneles vacíos de columna derecha (icono, borde y mensaje "sin información")', () => {
  test('cada panel de columna derecha muestra su icono fijo en el header', async ({ page }) => {
    await mockearHitos(page, []);

    await abrirDetalleTicket(page);

    await expect(page.locator('#card-presupuesto .card-header-columna-derecha .icon-receipt')).toBeVisible();
    await expect(page.locator('#card-agenda .card-header-columna-derecha .icon-calendar-clock')).toBeVisible();
  });

  test.describe('Presupuesto asociado', () => {
    test('sin presupuesto cargado: header sin borde y muestra "Sin presupuesto"', async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', []);

      await abrirDetalleTicket(page);

      const header = page.locator('#card-presupuesto .card-header-columna-derecha');
      await expect(header).toHaveClass(/panel-sin-borde/);
      const sinInformacion = page.locator('#card-presupuesto .sin-informacion-columna-derecha');
      await expect(sinInformacion).toBeVisible();
      await expect(sinInformacion).toHaveText('Sin presupuesto');
    });

    test('con presupuesto cargado: header mantiene el borde y oculta el mensaje', async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [{
        COD_TALONARIO: 108,
        NRO_COMPROBANTE: '00000048',
        TIPO_COMPROBANTE: 'Presupuesto',
        IMPORTE: '1.000,00',
        ESTADO_PRESUPUESTO: 'Pendiente de aprobacion',
        COD_RESULTADO_PRESUPUESTO: 1,
        RESULTADO_PRESUPUESTO: 'PRESUPUESTO PENDIENTE',
        FECHA_COMPROBANTE: '2026-09-24',
        FECHA_HORA_APROBO: null,
        PUEDE_APROBAR: 1,
        PUEDE_RECHAZAR: 1,
      }]);

      await abrirDetalleTicket(page);

      const header = page.locator('#card-presupuesto .card-header-columna-derecha');
      await expect(header).not.toHaveClass(/panel-sin-borde/);
      await expect(page.locator('#card-presupuesto .sin-informacion-columna-derecha')).toBeHidden();
    });
  });

  test.describe('Agenda / planificación', () => {
    test('sin eventos agendados: header sin borde y muestra "Sin eventos agendados"', async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [
        filaAgenda({ ESTA_AGENDADO: 0, COD_EVENTO: null, USUARIO_AGENDA: null, FECHA_EVENTO: null, FECHA_HASTA: null }),
      ]);

      await abrirDetalleTicket(page);

      const header = page.locator('#card-agenda .card-header-columna-derecha');
      await expect(header).toHaveClass(/panel-sin-borde/);
      const sinInformacion = page.locator('#card-agenda .sin-informacion-columna-derecha');
      await expect(sinInformacion).toBeVisible();
      await expect(sinInformacion).toHaveText('Sin eventos agendados');
    });

    test('con al menos un evento agendado: header mantiene el borde y oculta el mensaje', async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_AGENDAS_TICKET_ADMIN', [filaAgenda({})]);

      await abrirDetalleTicket(page);

      const header = page.locator('#card-agenda .card-header-columna-derecha');
      await expect(header).not.toHaveClass(/panel-sin-borde/);
      await expect(page.locator('#card-agenda .sin-informacion-columna-derecha')).toBeHidden();
    });
  });
});

// Change: ba-notificaciones-mensaje-ticket (ver openspec/changes/ba-notificaciones-mensaje-ticket).
// Cubre la capability detalle_ticket/notificacion-mensaje-nuevo sobre 170421168-detalleTicket: al
// enviar un mensaje con OK===1, si el ticket tiene usuario asignado se llama a
// PROC_INS_NOTIF_MSJ_TICKET y se emite ControlesChat.Send dirigido (nunca broadcast, destino
// "U"+codUsuarioAsignado) al canal "onNotifMsjTicketRecibido_U"+codUsuarioAsignado; si no hay
// asignado, no se dispara nada. ControlesChat.Send se espía (no se mockea el hub real, ver
// pruebaAdjuntos.spec.js) interceptando la asignación de window.ControlesChat antes de que el
// script de la plantilla la defina.
// Change: ba-saltos-linea-mensajes-markdown (ver openspec/changes/ba-saltos-linea-mensajes-markdown).
// Cubre detalle_ticket/markdown-en-chat-hitos: marked.parse(..., { breaks: true }) en el chat de
// hitos y en el preview de pedido (#prev-pedido) traduce un único `\n` del texto Markdown a un
// salto de línea visual (<br>) sin dejar de interpretar el resto del Markdown soportado.
test.describe('saltos de línea simples en Markdown (chat de hitos y preview de pedido)', () => {
  test('un hito con `\\n` simple en TEXTO_HITO se renderiza con <br> en el chat', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Primera línea\nSegunda línea',
      FECHA_HORA: '2026-10-28T10:00:00',
      COD_MENSAJE_CLIENTE: 40,
    })]);

    await abrirDetalleTicket(page);

    const bloqueMensaje = page.locator('#mensaje-40 .contenedor-texto-mensaje');
    await expect(bloqueMensaje.locator('br')).toHaveCount(1);
    await expect(bloqueMensaje).toContainText('Primera línea');
    await expect(bloqueMensaje).toContainText('Segunda línea');
  });

  test('el preview de pedido (#prev-pedido) con `\\n` simple en PEDIDO_NORMALIZADO se renderiza con <br>', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({
      PEDIDO_NORMALIZADO: 'Producto A\nProducto B',
    })]);

    await abrirDetalleTicket(page);

    const preview = page.locator('#prev-pedido');
    await expect(preview.locator('br')).toHaveCount(1);
    await expect(preview).toContainText('Producto A');
    await expect(preview).toContainText('Producto B');
  });
});

// Change: ba-replicar-pegado-imagenes-tickets (tarea JKmate #6661), modificado por
// ba-pegar-imagen-adjunto-sin-modal (tarea JKmate #6918). Cubre la capability
// detalle_ticket/pegar-imagen-portapapeles-comentario: pegar (Ctrl+V) una imagen desde el
// portapapeles en #textarea-comentario precarga la grilla de adjuntos CONTROL_FORM_1704290
// (manejarPasteComentario -> agregarArchivoDesdeAdjunto) SIN abrir #modal-adjuntar-archivos, y pide
// confirmación vía BSConfirm (#bsmsg-confirm) si ya hay un adjunto con el mismo nombre. Mismo
// patrón que misTareas.spec.js (ba-pegar-imagen-adjunto-sin-modal).
async function pegarArchivoEnTextareaComentario(page, { nombre, tipoMime } = {}) {
  await page.locator('#textarea-comentario').evaluate((textarea, { nombre, tipoMime }) => {
    const dataTransfer = new DataTransfer();
    const archivo = new File(['contenido-de-prueba'], nombre, { type: tipoMime });
    dataTransfer.items.add(archivo);
    const evento = new ClipboardEvent('paste', {
      bubbles: true,
      cancelable: true,
      clipboardData: dataTransfer,
    });
    textarea.dispatchEvent(evento);
  }, { nombre, tipoMime });
}

function cantidadFilasGrillaAdjuntosDetalleTicket(page) {
  return page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]').count();
}

test.describe('pegar imagen del portapapeles en el comentario (ba-pegar-imagen-adjunto-sin-modal)', () => {
  test('pegar una imagen agrega el adjunto a la grilla sin abrir el modal de adjuntos', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeHidden();

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });

    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicket(page)).toBe(1);
    await expect(modalAdjuntos).toBeHidden();
  });

  test('pegar texto plano no agrega ningún adjunto ni abre el modal', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await pegarArchivoEnTextareaComentario(page, { nombre: 'notas.txt', tipoMime: 'text/plain' });

    await expect(modalAdjuntos).toBeHidden();
    await expect(page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(0);
  });

  test('pegar una imagen con un nombre ya cargado en la grilla muestra la confirmación de BSConfirm', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicket(page)).toBe(1);

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });

    const confirmacion = page.locator('#bsmsg-confirm');
    await expect(confirmacion).toBeVisible();
    await expect(confirmacion).toContainText('captura.png');
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicket(page)).toBe(1);
  });

  test('confirmar la confirmación de nombre duplicado agrega una segunda fila', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicket(page)).toBe(1);

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });
    const confirmacion = page.locator('#bsmsg-confirm');
    await expect(confirmacion).toBeVisible();
    await confirmacion.getByRole('button', { name: 'Si' }).click();

    await expect(confirmacion).toBeHidden();
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicket(page)).toBe(2);
  });

  test('cancelar la confirmación de nombre duplicado no agrega una segunda fila', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicket(page)).toBe(1);

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });
    const confirmacion = page.locator('#bsmsg-confirm');
    await expect(confirmacion).toBeVisible();
    await confirmacion.getByRole('button', { name: 'No' }).click();

    await expect(confirmacion).toBeHidden();
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicket(page)).toBe(1);
  });

  // ba-animacion-pegado-adjunto-ctrlv (tarea JKmate #6924): pegar una imagen dispara
  // animarPegadoAdjunto (plantilla compartida "Portal de Tickets") -- un elemento temporal
  // .anim-pegado-adjunto que se agrega al DOM y se remueve solo al terminar, y el contador de
  // adjuntos (#BUTTON_ADJ_ARCHIVOS .contador-adjuntos) recién se actualiza en ese momento, no antes.
  test('pegar una imagen anima un rectángulo temporal y el contador se actualiza recién al finalizar', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    const animacion = page.locator('.anim-pegado-adjunto');
    const contador = page.locator('#BUTTON_ADJ_ARCHIVOS .contador-adjuntos');

    await pegarArchivoEnTextareaComentario(page, { nombre: 'captura.png', tipoMime: 'image/png' });

    await expect(animacion).toHaveCount(1);
    // el adjunto ya se precargó en la grilla, pero el contador visual todavía no refleja el cambio
    await expect.poll(() => cantidadFilasGrillaAdjuntosDetalleTicket(page)).toBe(1);
    await expect(contador).not.toHaveText('1');

    await expect(animacion).toHaveCount(0, { timeout: 3000 });
    await expect(contador).toHaveText('1');
  });
});

test.describe('notificación dirigida al usuario asignado al enviar un mensaje (ba-notificaciones-mensaje-ticket)', () => {
  async function instalarEspiaControlesChat(page) {
    await page.addInitScript(() => {
      window.__notifSendCalls = [];
      let valorReal;
      Object.defineProperty(window, 'ControlesChat', {
        configurable: true,
        get() { return valorReal; },
        set(real) {
          valorReal = Object.assign({}, real, {
            Send: function (...args) {
              window.__notifSendCalls.push(args);
              return real.Send.apply(real, args);
            },
          });
        },
      });
    });
  }

  function mockearEnvioMensaje(page, codMensajeCliente) {
    return mockearWebservice(page, 'PROC_INS_MEN_TICKET_PORTAL', [
      { OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: codMensajeCliente, COD_RESULTADO_RECLAMO: 1 },
    ]);
  }

  test('ticket con usuario asignado: PROC_INS_NOTIF_MSJ_TICKET y ControlesChat.Send dirigido a ese usuario', async ({ page }) => {
    await instalarEspiaControlesChat(page);
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ COD_USUARIO_ASIGNADO: 34 })]);
    await mockearEnvioMensaje(page, 555);

    let parametrosNotif = null;
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_INS_NOTIF_MSJ_TICKET')) {
        parametrosNotif = new URLSearchParams(postData);
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [{ RESULTADO: 1, MENSAJE_ERROR: null }] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.fallback();
    });

    await abrirDetalleTicket(page);
    await page.locator('#textarea-comentario').fill('mensaje de prueba notificación');
    await page.locator('#BUTTON_ENVIAR').click();

    await expect.poll(() => page.evaluate(() => window.__notifSendCalls.length)).toBeGreaterThan(0);
    const [destino, , canal] = await page.evaluate(() => window.__notifSendCalls[0]);
    expect(destino).toBe('U34');
    expect(destino).not.toBe(''); // nunca broadcast
    expect(canal).toBe('onNotifMsjTicketRecibido_U34');
    expect(parametrosNotif.get('P_COD_USUARIO_DESTINO')).toBe('34');
    expect(parametrosNotif.get('P_COD_MENSAJE_CLIENTE')).toBe('555');
  });

  test('ticket sin usuario asignado: no llama a PROC_INS_NOTIF_MSJ_TICKET ni emite nada', async ({ page }) => {
    await instalarEspiaControlesChat(page);
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ COD_USUARIO_ASIGNADO: null })]);
    await mockearEnvioMensaje(page, 556);

    let llamoNotif = false;
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_INS_NOTIF_MSJ_TICKET')) llamoNotif = true;
      await route.fallback();
    });

    await abrirDetalleTicket(page);
    await page.locator('#textarea-comentario').fill('mensaje sin asignado');
    await page.locator('#BUTTON_ENVIAR').click();

    await expect(page.locator('#textarea-comentario')).toHaveValue('');
    expect(llamoNotif).toBe(false);
    expect(await page.evaluate(() => window.__notifSendCalls.length)).toBe(0);
  });
});

// Change: ba-cerrar-modal-adjuntos-carga-exitosa (tarea JKmate #6943). Cubre la capability
// detalle_ticket/cierre-automatico-modal-adjuntos: réplica exacta de
// detalle_ticket_interno/cierre-automatico-modal-adjuntos (ver detalleTicketInterno.spec.js) -- al
// agregarse correctamente al menos un archivo a la grilla de staging (agregarArchivoDesdeAdjunto,
// disparado por #SUBIR_ADJUNTO), el modal #modal-adjuntar-archivos se oculta automáticamente -- el
// cierre ocurre ahí, NO al confirmarse el guardado real posterior (guardarAdjuntosReclamo/
// Insertar_Archivo_SAC_Recl, que recién se dispara al enviar el mensaje). También cubre el fix de
// sincronización de la grilla vacía: el panel que envuelve la grilla (PANEL - #CONTROL_FORM_1704294)
// debe quedar oculto al abrir el modal sin adjuntos staged.
test.describe('cierre automático del modal de adjuntos al agregar un archivo a la grilla (ba-cerrar-modal-adjuntos-carga-exitosa)', () => {
  test('abrir el modal sin adjuntos staged mantiene oculto el panel de la grilla', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ ESTADO: 'ABIERTO' })]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    await expect(page.locator('#modal-adjuntar-archivos')).toBeVisible();

    await expect(page.locator('[data-nombre_control="PANEL - #CONTROL_FORM_1704294"]')).toBeHidden();
  });

  test('agregar un adjunto válido a la grilla cierra #modal-adjuntar-archivos automáticamente', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ ESTADO: 'ABIERTO' })]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTO', {
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect(page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(1);

    await expect(modalAdjuntos).toBeHidden();
  });

  test('reabrir el modal con un adjunto ya staged muestra el panel de la grilla', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ ESTADO: 'ABIERTO' })]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await page.setInputFiles('#SUBIR_ADJUNTO', {
      name: 'adjunto-test.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });
    await expect(page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(1);
    await expect(modalAdjuntos).toBeHidden();

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();

    await expect(page.locator('[data-nombre_control="PANEL - #CONTROL_FORM_1704294"]')).toBeVisible();
  });

  test('archivo con extensión no permitida no se agrega a la grilla y mantiene #modal-adjuntar-archivos visible', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ ESTADO: 'ABIERTO' })]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTO', {
      name: 'adjunto-test.exe',
      mimeType: 'application/octet-stream',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    await expect(page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(0);
    await expect(modalAdjuntos).toBeVisible();
  });
});

// Change: ba-ampliar-formatos-adjuntos-permitidos (tarea JKmate #7089, spec: detalle_ticket/
// formatos-adjuntos-permitidos). Unifica extensionesPermitidas con el resto del módulo de
// tickets, sumando formatos de oficina (xlsx/xls/csv/pptx/ppt) y de imagen hoy bloqueados
// (gif/bmp/webp) pese a que el carrousel ya los reconoce como imagen.
test.describe('formatos de adjunto ampliados (ba-ampliar-formatos-adjuntos-permitidos)', () => {
  test('adjuntar un archivo .xlsx se acepta y se agrega a la grilla', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ ESTADO: 'ABIERTO' })]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTO', {
      name: 'planilla.xlsx',
      mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      buffer: Buffer.from('contenido de prueba .xlsx'),
    });

    await expect(page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(1);
  });

  test('adjuntar un archivo .bmp o .webp se acepta y se agrega a la grilla', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ ESTADO: 'ABIERTO' })]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTO', {
      name: 'captura.bmp',
      mimeType: 'image/bmp',
      buffer: Buffer.from('contenido de prueba .bmp'),
    });

    await expect(page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(1);
  });

  test('adjuntar un archivo .mp4 sigue rechazado por formato no permitido', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ ESTADO: 'ABIERTO' })]);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    const modalAdjuntos = page.locator('#modal-adjuntar-archivos');
    await expect(modalAdjuntos).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTO', {
      name: 'video.mp4',
      mimeType: 'video/mp4',
      buffer: Buffer.from('contenido de prueba .mp4'),
    });

    await expect(page.locator('#bsmsg-alert')).toBeVisible();
    await expect(page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(0);
    await expect(modalAdjuntos).toBeVisible();
  });
});

// Change: ba-comprobante-presupuesto-detalle-ticket (ver openspec/changes/
// ba-comprobante-presupuesto-detalle-ticket). Cubre la capability
// detalle_ticket/comprobante-importe-presupuesto sobre 170421168-detalleTicket:
// cargarPresupuesto() muestra NRO_COMPROBANTE e IMPORTE en la tarjeta de presupuesto para
// cualquier ESTADO_PRESUPUESTO, y el texto "Por favor, revise y confirme para continuar." sigue
// condicionado a ESTADO_PRESUPUESTO === "Pendiente de aprobacion" (sin cambios de comportamiento).
test.describe('comprobante e importe en la tarjeta de presupuesto', () => {
  function filaPresupuesto(overrides) {
    return Object.assign({
      COD_TALONARIO: 108,
      NRO_COMPROBANTE: 'P-0001-00000059',
      TIPO_COMPROBANTE: 'Presupuesto',
      IMPORTE: '1.000,00',
      ESTADO_PRESUPUESTO: 'Pendiente de aprobacion',
      COD_RESULTADO_PRESUPUESTO: 1,
      RESULTADO_PRESUPUESTO: 'PRESUPUESTO PENDIENTE',
      FECHA_COMPROBANTE: '2026-09-24',
      FECHA_HORA_APROBO: null,
      PUEDE_APROBAR: 1,
      PUEDE_RECHAZAR: 1,
    }, overrides);
  }

  for (const estado of ['Pendiente de aprobacion', 'Aprobado', 'Rechazado']) {
    test(`presupuesto ${estado}: muestra NRO_COMPROBANTE e IMPORTE`, async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [filaPresupuesto({ ESTADO_PRESUPUESTO: estado })]);

      await abrirDetalleTicket(page);

      const tarjeta = page.locator('#contenedor-presupuesto');
      await expect(tarjeta).toContainText('P-0001-00000059');
      await expect(tarjeta).toContainText('1.000,00');
    });
  }

  test('presupuesto Pendiente de aprobación: muestra el texto de confirmación', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [filaPresupuesto({ ESTADO_PRESUPUESTO: 'Pendiente de aprobacion' })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#contenedor-presupuesto')).toContainText('Por favor, revise y confirme para continuar.');
  });

  for (const estado of ['Aprobado', 'Rechazado']) {
    test(`presupuesto ${estado}: no muestra el texto de confirmación`, async ({ page }) => {
      await mockearHitos(page, []);
      await mockearWebservice(page, 'PROC_GET_PRES_TICKET_PORTAL', [filaPresupuesto({ ESTADO_PRESUPUESTO: estado })]);

      await abrirDetalleTicket(page);

      await expect(page.locator('#contenedor-presupuesto')).not.toContainText('Por favor, revise y confirme para continuar.');
    });
  }
});

// Tarea JKmate #6964 (ver openspec/changes/ba-anio-inline-hito-chat). Reemplaza la cobertura de
// #badge-fecha-chat (change archivado ba-anio-badge-fecha-chat, capability
// detalle_ticket/anio-badge-fecha-chat ahora eliminada): el año se muestra inline en la fecha de
// cada hito del chat (atributo data-fecha-hito, texto armado con formatearFechaConAnioSiCorresponde)
// en vez de un badge flotante aparte. Cubre detalle_ticket/anio-fecha-inline-hito-chat.
test.describe('año inline en la fecha de cada hito del chat (#6964)', () => {
  const anioActual = new Date().getFullYear();
  const anioDistinto = anioActual - 1;

  test('hito del año en curso: la fecha inline no incluye el año', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Mensaje de este año',
      FECHA_HORA: `${anioActual}-09-24T10:00:00`,
      COD_MENSAJE_CLIENTE: 60,
    })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#mensaje-60 [data-fecha-hito]')).not.toContainText(String(anioActual));
  });

  test('hito de un año distinto al actual: la fecha inline incluye ese año antes de la hora', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Mensaje de otro año',
      FECHA_HORA: `${anioDistinto}-09-24T10:00:00`,
      COD_MENSAJE_CLIENTE: 61,
    })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#mensaje-61 [data-fecha-hito]')).toContainText(String(anioDistinto));
  });

  test('#badge-fecha-chat ya no existe en el DOM', async ({ page }) => {
    await mockearHitos(page, [filaHitoSistema({
      TIPO_HITO: 'MENSAJE',
      ES_HITO_SISTEMA: 0,
      TEXTO_HITO: 'Mensaje',
      FECHA_HORA: `${anioActual}-09-24T10:00:00`,
      COD_MENSAJE_CLIENTE: 62,
    })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#badge-fecha-chat')).toHaveCount(0);
  });
});

// Change: ba-unificar-modal-adjuntar-archivo-tickets (ver openspec/changes/
// ba-unificar-modal-adjuntar-archivo-tickets). Cubre la capability
// detalle_ticket/modal-adjuntar-archivo-sin-boton: el modal #modal-adjuntar-archivos pasa a
// modal-md, ya no tiene botón "Agregar" (#BTN_AGREGAR_AD) ni el panel que lo envolvía (#1704293), y
// el input #SUBIR_ADJUNTO sube el archivo automáticamente al seleccionarlo (mismo patrón que
// misTareas).
test.describe('modal de adjuntar archivo sin botón Agregar (detalle_ticket/modal-adjuntar-archivo-sin-boton)', () => {
  test('el modal se renderiza con la clase modal-md', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    const dialog = page.locator('#modal-adjuntar-archivos .modal-dialog');
    await expect(dialog).toHaveClass(/modal-md/);
    await expect(dialog).not.toHaveClass(/modal-lg/);
  });

  test('no se renderiza ningún botón Agregar', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await expect(page.locator('#BTN_AGREGAR_AD')).toHaveCount(0);
  });

  test('seleccionar un archivo en #SUBIR_ADJUNTO lo sube automáticamente sin presionar ningún botón', async ({ page }) => {
    await mockearHitos(page, []);
    await abrirDetalleTicket(page);

    await page.locator('#BUTTON_ADJ_ARCHIVOS').click();
    await expect(page.locator('#modal-adjuntar-archivos')).toBeVisible();

    await page.setInputFiles('#SUBIR_ADJUNTO', {
      name: 'adjunto-automatico.png',
      mimeType: 'image/png',
      buffer: Buffer.from('89504e470d0a1a0a', 'hex'),
    });

    await expect(page.locator('#CONTROL_FORM_1704290 [onclick^="verAdjuntoEnGrilla"]')).toHaveCount(1);
  });
});

// Change: ba-mostrar-nombre-real-asignado (spec: detalle_ticket/nombre-real-asignado-a). El campo
// "asignado a" (#usuario-asignado) SHALL mostrar sin transformación lo que ya trae ASIGNADO_A de
// PROC_GET_INFO_TICKET_PORTAL (el fix -- COALESCE(UD.NOMBRE, UD.ALIAS) -- vive en el proc, no en
// este formulario; ver db-scripts/detalleTicket/aplicados/20261201-fix-asignado-a-nombre-real.sql).
test.describe('campo "asignado a" (detalle_ticket/nombre-real-asignado-a)', () => {
  test('muestra el nombre real tal cual lo trae ASIGNADO_A, sin transformarlo a alias/username', async ({ page }) => {
    await mockearHitos(page, []);
    await mockearWebservice(page, 'PROC_GET_INFO_TICKET_PORTAL', [filaInfoTicket({ ASIGNADO_A: 'Bautista Rodriguez' })]);

    await abrirDetalleTicket(page);

    await expect(page.locator('#usuario-asignado')).toHaveText('Bautista Rodriguez');
  });
});

// Change: ba-optimizar-limpieza-notificaciones-campana (tarea JKmate #7115). Cubre el flujo de
// auto-marcado de notificaciones propias del ticket (FORM_ONLOAD -> autoMarcarNotificacionesPropiasDelTicket()):
// antes hacía 1 llamada a PROC_LIST_NOTIF_MSJ_TICKET (sin filtrar por ticket server-side) + N
// llamadas secuenciales a PROC_MARCAR_VISTA_NOTIF_TICKET (una por notificación); ahora es 1 llamada
// a PROC_LIST_NOTIF_MSJ_TICKET con P_COD_RECLAMO = nroTicket (filtro server-side) + como máximo 1
// llamada en lote a PROC_MARCAR_GRUPO_NOTIF_TICKET (ver design.md, Decisiones D1/D2 revisada/D3).
test.describe('auto-marcado de notificaciones del ticket (ba-optimizar-limpieza-notificaciones-campana)', () => {
  function filaNotif(cod, overrides) {
    return Object.assign({
      COD_NOTIF_MENSAJE_TICKET: cod,
      COD_RECLAMO: NRO_TICKET,
      TITULO_TICKET: 'Ticket de prueba',
      COD_MENSAJE_CLIENTE: cod,
      NOMBRE_REMITENTE: 'Cliente Prueba',
      COLOR_REMITENTE: null,
      TIPO_NOTIF: 1,
      DESCRIPCION_TIPO_NOTIF: 'Mensaje nuevo',
      ESTADO_NUEVO: null,
      FECHA_HORA: '2026-12-04T10:00:00',
      VISTA: 0,
      CANT_GRUPO: 1,
    }, overrides);
  }

  // abrirDetalleTicket() -> abrirFormulario() navega primero a /abm/detalleTicket SIN nroTicket
  // (para resolver login/landing) y RECIÉN DESPUÉS a la URL real con ?nroTicket=... -- FORM_ONLOAD
  // corre en las DOS navegaciones, así que autoMarcarNotificacionesPropiasDelTicket() también se
  // dispara dos veces: la primera con codReclamo vacío (P_COD_RECLAMO no llega a mandarse --
  // WebserviceJKMT descarta claves null, ver memoria project-webservicejkmt-descarta-claves-null),
  // la segunda con el nroTicket real. El mock simula el filtro real del SP (D1): solo devuelve
  // `notifs` cuando P_COD_RECLAMO coincide con el ticket bajo prueba -- la llamada "de la navegación
  // preliminar" (sin ese parámetro) recibe tabla vacía y no se cuenta, igual que haría el SP real
  // contra un ticket que no es el que estamos probando.
  async function mockearFlujoAutoMarcado(page, { nroTicket, notifs, resultadoMarcado }) {
    const estado = { llamadasList: 0, llamadasMarcar: 0, parametrosMarcar: null };
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_LIST_NOTIF_MSJ_TICKET')) {
        const params = new URLSearchParams(postData);
        const esDelTicketBajoPrueba = params.get('P_COD_RECLAMO') === String(nroTicket);
        if (esDelTicketBajoPrueba) estado.llamadasList++;
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: esDelTicketBajoPrueba ? notifs : [] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_MARCAR_GRUPO_NOTIF_TICKET')) {
        estado.llamadasMarcar++;
        estado.parametrosMarcar = new URLSearchParams(postData);
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [resultadoMarcado] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.fallback();
    });
    return estado;
  }

  test('con notificaciones propias no vistas del ticket: 1 sola llamada a PROC_LIST_NOTIF_MSJ_TICKET filtrando por P_COD_RECLAMO, y 1 sola llamada en lote a PROC_MARCAR_GRUPO_NOTIF_TICKET', async ({ page }) => {
    await mockearHitos(page, []);
    const estado = await mockearFlujoAutoMarcado(page, {
      nroTicket: NRO_TICKET,
      notifs: [filaNotif(1001), filaNotif(1002), filaNotif(1003)],
      resultadoMarcado: { RESULTADO: 1, MENSAJE_ERROR: null },
    });

    await abrirDetalleTicket(page);

    await expect.poll(() => estado.llamadasMarcar).toBeGreaterThan(0);
    expect(estado.llamadasList).toBe(1);
    expect(estado.llamadasMarcar).toBe(1);
    // CSV ';'-separado con los 3 códigos, en una única llamada (no N llamadas de a uno).
    expect(estado.parametrosMarcar.get('P_COD_NOTIF_MENSAJE_TICKET')).toBe('1001;1002;1003');
  });

  test('sin notificaciones pendientes del ticket: no llama a PROC_MARCAR_GRUPO_NOTIF_TICKET', async ({ page }) => {
    await mockearHitos(page, []);
    const estado = await mockearFlujoAutoMarcado(page, {
      nroTicket: NRO_TICKET,
      notifs: [],
      resultadoMarcado: { RESULTADO: 1, MENSAJE_ERROR: null },
    });

    await abrirDetalleTicket(page);
    await expect(page.locator('#contenedor-mensajes')).toBeVisible();

    expect(estado.llamadasList).toBeGreaterThan(0);
    expect(estado.llamadasMarcar).toBe(0);
  });

  test('PROC_LIST_NOTIF_MSJ_TICKET se invoca con P_COD_RECLAMO = nroTicket actual (filtro server-side, ya no .filter() client-side)', async ({ page }) => {
    await mockearHitos(page, []);
    let parametrosList = null;
    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_LIST_NOTIF_MSJ_TICKET')) {
        const params = new URLSearchParams(postData);
        // Solo guarda la llamada real (la de la navegación preliminar sin nroTicket no manda
        // P_COD_RECLAMO en absoluto -- ver comentario de mockearFlujoAutoMarcado más arriba).
        if (params.get('P_COD_RECLAMO') === String(NRO_TICKET)) parametrosList = params;
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.fallback();
    });

    await abrirDetalleTicket(page);
    await expect.poll(() => parametrosList).toBeTruthy();

    expect(parametrosList.get('P_COD_RECLAMO')).toBe(String(NRO_TICKET));
  });
});

// Change: ba-estado-en-gestion-respuesta-cliente (tarea JKmate #7132). Cubre la capability
// detalle_ticket/reactivacion-automatica-en-gestion: PROC_INS_MEN_TICKET_PORTAL pasa el ticket de
// "ESPERANDO INFORMACIÓN DEL CLIENTE" a "EN GESTIÓN" cuando el mensaje lo manda un usuario cliente,
// como parte de la misma invocación (sin hito aparte). El SP se mockea devolviendo un
// COD_RESULTADO_RECLAMO distinto en la segunda llamada a PROC_GET_INFO_TICKET_PORTAL (la que
// dispara recargarInfoTicket() agregado al callback de éxito de enviarMensaje -- ver
// 170421168-FORM_SCRIPTS.js) para verificar, de punta a punta, que el badge de estado se actualiza
// sin F5 tras enviar el mensaje.
test.describe('ba-estado-en-gestion-respuesta-cliente: transición automática a EN GESTIÓN al responder el cliente', () => {
  const ESTADO_ESP_INFO_CLIENTE = 'ESPERANDO INFORMACIÓN DEL CLIENTE';
  const ESTADO_EN_GESTION = 'EN GESTIÓN';

  test('el cliente envía un mensaje sobre un ticket en ESPERANDO INFORMACIÓN DEL CLIENTE: el badge de estado pasa a EN GESTIÓN sin F5', async ({ page }) => {
    let estadoActualMock = ESTADO_ESP_INFO_CLIENTE;

    await page.route('**/webservice/wsmetodo', async (route) => {
      const postData = route.request().postData();
      if (bodyIncluyeMetodo(postData, 'PROC_GET_HITOS_TICKET_PORTAL') || bodyIncluyeMetodo(postData, 'PROC_GET_ADJUNTOS_TICKET_PORTAL')) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ resultado: { Table: [] }, codError: 0, error: '', tipo: 'dataset' }) });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_GET_INFO_TICKET_PORTAL')) {
        await route.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify({ resultado: { Table: [filaInfoTicket({ ESTADO: estadoActualMock })] }, codError: 0, error: '', tipo: 'dataset' }) });
        return;
      }
      if (bodyIncluyeMetodo(postData, 'PROC_INS_MEN_TICKET_PORTAL')) {
        // Simula lo que hace el SP real: un mensaje de cliente sobre un ticket en
        // ESPERANDO INFORMACIÓN DEL CLIENTE reactiva el estado a EN GESTIÓN.
        estadoActualMock = ESTADO_EN_GESTION;
        await route.fulfill({
          status: 200,
          contentType: 'application/json',
          body: JSON.stringify({ resultado: { Table: [{ OK: 1, ERROR_MSG: null, COD_MENSAJE_CLIENTE: 999, COD_RESULTADO_RECLAMO: 14 }] }, codError: 0, error: '', tipo: 'dataset' }),
        });
        return;
      }
      await route.fallback();
    });

    await abrirDetalleTicket(page);
    await expect(page.locator('#estado-ticket')).toHaveText(ESTADO_ESP_INFO_CLIENTE);

    await page.locator('#textarea-comentario').fill('Ya te mandé la información que pediste');
    await page.locator('#BUTTON_ENVIAR').click();

    await expect(page.locator('#estado-ticket')).toHaveText(ESTADO_EN_GESTION);
  });
});
