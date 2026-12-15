**Tarea JKmate:** #6401 -- Chat de tickets: mensajes largos rompen el layout, tooltip queda tapado y "Responder" falla en el primer mensaje

## Why

En el chat de mensajes de tickets (interno y de cliente) un mensaje largo tapa el menú de
acciones (Responder/Editar/Eliminar) por falta de `z-index`, y el botón "Responder" no funciona
en mensajes cuyo texto contiene comillas o HTML porque ese texto se interpola sin escapar dentro
de un atributo `onclick`. El primer mensaje del ticket (el que lo crea) suele ser el más largo y
el más propenso a tener esos caracteres, por eso es donde más se nota, pero el bug de escaping
afecta a cualquier mensaje con esos caracteres.

## What Changes

- El menú de acciones del chat (`.dropdown-menu`/`.controles-mensaje`) se muestra siempre por
  encima de la burbuja del mensaje (`.burbuja-chat`), sin importar el tamaño de esta.
- Los handlers `responderMensaje`, `abrirModalControlesMsj` y `scrollearAMensaje` dejan de
  recibir el texto del mensaje interpolado dentro de un atributo `onclick` inline; pasan a leerse
  vía atributos `data-*` + delegación de eventos, para que comillas, saltos de línea o HTML en el
  mensaje no corten el atributo ni rompan el handler.
- Se aplica en ambos formularios que comparten este patrón de chat: `170421176-detalleTicketInterno`
  (lado interno) y `170421168-detalleTicket` (lado cliente).

## Capabilities

### New Capabilities
- `detalle_ticket_interno/chat-acciones-mensaje-largo`: el menú de acciones del chat queda por
  encima de la burbuja y Responder/Editar/Eliminar funcionan con cualquier contenido de mensaje,
  en `abm/detalleTicketInterno`.
- `detalle_ticket/chat-acciones-mensaje-largo`: mismo comportamiento, en `abm/detalleTicket`
  (lado cliente).

### Modified Capabilities
(ninguna — no cambia el comportamiento de `markdown-en-chat-hitos` ni de `mensaje-en-hito-sistema`,
aunque tocan la misma función `construirMensaje`)

## Impact

- Código/formulario afectado:
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`
    (función `construirMensaje` y los handlers `responderMensaje`/`abrirModalControlesMsj`/
    `scrollearAMensaje`).
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` (mismo patrón
    duplicado del lado cliente).
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (CSS compartido por ambos formularios vía
    la plantilla "Portal de Tickets" - ahí vive el `.controles-mensaje`/`.dropdown-menu`/
    `.icon-corner-down-left` real, no dentro de cada form; ver addendums de Decisión 1 en
    design.md).
- Tools MCP para el cambio estructural: ninguna — es edición de JS de un evento ya existente
  (`FORM_SCRIPTS` ya existe en ambos formularios), permitido editar el `.js` directo según
  `CLAUDE.md`. Igual requiere `compilar_y_previsualizar` después de cada tanda de cambios.
- Cambios de BD: sin cambios de esquema.
- Dependencias nuevas a declarar en `dependencias.json`: ninguna.
