**Tarea JKmate:** #7003 -- Adjuntos no se ven en vivo en la otra pestaña de detalleTicket/detalleTicketInterno

## Why

En `detalleTicket`/`detalleTicketInterno`, cuando dos pestañas tienen el mismo ticket abierto ("en
vivo"), si una pestaña envía un mensaje con adjunto(s), la otra pestaña muestra el texto al instante
pero nunca llega a mostrar el/los adjunto(s) -- recién aparecen con un F5. La causa raíz es una
condición de carrera: `enviarMensaje()` emite el broadcast `ControlesChat.Send` del mensaje nuevo
**antes** de que `guardarAdjuntosReclamo()` (función `async`, sube cada adjunto secuencialmente a
`subirArchivoBase64AServidor` + `guardarRegistroAdjuntoEnBd`) termine. La pestaña receptora reacciona
al broadcast llamando a `recargarMensajes()`, que consulta `PROC_GET_ADJUNTOS_TICKET_PORTAL` en ese
mismo instante -- cuando el/los adjunto(s) todavía no existen en la base -- y nunca vuelve a
refrescarse porque no hay un segundo aviso una vez que el adjunto termina de guardarse.

## What Changes

- En `enviarMensaje()` de `170421168-detalleTicket` y `170421176-detalleTicketInterno`, emitir un
  segundo broadcast sobre el mismo canal (`window.chatTicketEventoMensaje`) una vez que
  `guardarAdjuntosReclamo()` termina de subir y guardar todos los adjuntos del mensaje -- solo cuando
  el mensaje efectivamente tenía adjuntos en la grilla de carga.
- El listener ya existente de `ControlesChat.ReSend` (en `FORM_ONLOAD.js` de ambos formularios) no
  necesita cambios de lógica: ya llama a `recargarMensajes()` ante cualquier evento del canal con
  origen ajeno, y `recargarMensajes()` ya dispara en paralelo `PROC_GET_HITOS_TICKET_PORTAL` (texto,
  instantáneo) y `PROC_GET_ADJUNTOS_TICKET_PORTAL` (adjuntos), parcheando cada bloque de adjunto
  pendiente vía `parchearAdjuntosRenderizados()`/`construirBloqueAdjunto()` -- el mismo spinner
  (`loader-carga-primary`) que ya se usa en la carga inicial del chat. Con el segundo broadcast, ese
  mecanismo ya existente se dispara también en la pestaña receptora una vez que el adjunto está
  realmente guardado.
- Sin componente de UI nuevo: se reutiliza el spinner/bloque de adjunto pendiente que
  `construirBloqueAdjunto()` ya renderiza cuando `window.adjuntosPorMensaje` todavía no tiene la
  entrada para ese `COD_MENSAJE_CLIENTE`.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `detalle_ticket/chat-en-vivo-mensajes`: el refresco en vivo al recibir un mensaje con adjuntos debe
  completarse (adjuntos incluidos) sin esperar a un F5, aunque el adjunto todavía no esté guardado en
  el momento del primer broadcast.
- `detalle_ticket_interno/chat-en-vivo-mensajes`: mismo requisito que el anterior, para la vista admin.

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` -- función
    `enviarMensaje()` (agregar el segundo broadcast tras `guardarAdjuntosReclamo()`), función
    `guardarAdjuntosReclamo()` (necesita devolver/permitir encadenar su finalización).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` -- mismo cambio,
    función `enviarMensaje()`.
- **Tools MCP para el cambio estructural**: ninguna -- es edición directa de JS de eventos ya
  existentes (`enviarMensaje()`, `guardarAdjuntosReclamo()` no son eventos nuevos), permitido por
  `CLAUDE.md` sin pasar por `crear_evento_*`. Tras cada tanda de cambios, de todos modos corresponde
  `compilar_y_previsualizar` (ver AGENTS.md de cada formulario).
- **Cambios de BD**: sin cambios de esquema -- no hay tarea de DDL/INSERT en este change.
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`, se reutiliza `ControlesChat` y los webservices ya linkeados
  (`PROC_GET_HITOS_TICKET_PORTAL`, `PROC_GET_ADJUNTOS_TICKET_PORTAL`) sin modificar su firma.
