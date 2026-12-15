**Tarea JKmate:** #6246 — Fix carga de adjuntos en chat y comentarios internos en detalleTicket/detalleTicketInterno

## Why

El chat de `abm/detalleTicket` y `abm/detalleTicketInterno` tiene una condición de carrera entre
los mensajes (hitos) y sus adjuntos: según el formulario, el render de mensajes espera (y por lo
tanto se ve más lento de lo necesario) o corre en paralelo con la carga de adjuntos (y por lo tanto
a veces un adjunto no aparece hasta hacer F5). Además, los comentarios internos quedan
deshabilitados al finalizar/cancelar un ticket cuando deberían seguir habilitados, el ícono de
usuario del header no muestra iniciales, y el chat renderiza todos los mensajes de una sola vez sin
ningún mecanismo de carga progresiva, lo que lo vuelve pesado en tickets con muchos adjuntos.

## What Changes

- En `abm/detalleTicket` y `abm/detalleTicketInterno`: desacoplar la carga de mensajes
  (`PROC_GET_HITOS_TICKET_PORTAL`) de la carga de adjuntos (`PROC_GET_ADJUNTOS_TICKET_PORTAL`) —
  los mensajes se muestran apenas llegan, sin esperar a los adjuntos; mientras el adjunto de un
  mensaje puntual todavía no llegó, ese mensaje muestra el componente de "dots" de carga ya
  existente en la plantilla hasta que el adjunto esté disponible, actualizando ese bloque en el DOM
  sin re-renderizar todo el chat.
- En `abm/detalleTicketInterno`: sacar `#textarea-comentario-interno` y `#BUTTON_ENVIAR_INTERNO`
  del bloque que deshabilita controles al pasar el ticket a `FINALIZADO`/`CANCELADO`
  (`170421176-FORM_SCRIPTS.js`), para que los comentarios internos sigan habilitados después del
  cierre (comportamiento confirmado con el desarrollador).
- En la Plantilla `Portal de Tickets` (usada por `abm/detalleTicket`): el ícono genérico del header
  (`.contenedor-perfil`, `plantilla.html`/`plantilla.js`) pasa a mostrar las iniciales del usuario
  logueado sobre un fondo de color, con el mismo estilo que ya usa el avatar de los mensajes del
  chat (`obtenerIniciales` + `COLOR_PERFIL_JK`). El header de `abm/detalleTicketInterno` queda
  **fuera de alcance de este change** — no se identificó en qué capa vive (no está en su Plantilla
  "Sistema de Tickets" ni en su `form.html` compilado); queda como primera tarea de investigación
  antes de implementar ese punto, y si la ubicación real resulta ser una capa compartida con otros
  formularios más allá de estos dos, se vuelve a consultar alcance antes de tocarla.
- En `abm/detalleTicket` y `abm/detalleTicketInterno`: carga progresiva del chat por lotes,
  replicando el patrón ya usado en `abm/misTareas` para el tablero Kanban
  (`window.kanbanPaginacion` + `IntersectionObserver` + lote fijo) — en vez de volcar todos los
  hitos recibidos en una sola pasada de `render`, se renderiza un lote inicial (los mensajes más
  recientes) y, al hacer scroll hacia arriba, se van agregando lotes anteriores ya recibidos en la
  respuesta original (no son llamadas adicionales al webservice, es paginación de render sobre el
  array ya traído).

## Capabilities

### New Capabilities
- `detalle_ticket/carga-asincrona-adjuntos-mensajes`: los mensajes del chat de `abm/detalleTicket`
  se muestran sin esperar a sus adjuntos, con estado de carga por mensaje hasta que el adjunto esté
  disponible.
- `detalle_ticket_interno/carga-asincrona-adjuntos-mensajes`: mismo comportamiento para
  `abm/detalleTicketInterno`.
- `detalle_ticket_interno/comentario-interno-habilitado-tras-cierre`: el campo de comentarios
  internos y su botón de envío quedan habilitados en `abm/detalleTicketInterno` aun cuando el
  ticket está `FINALIZADO`/`CANCELADO`.
- `portal_de_tickets/avatar-iniciales-header`: el ícono de usuario del header de la Plantilla
  `Portal de Tickets` muestra las iniciales del usuario logueado con fondo de color, en vez del
  ícono genérico actual.
- `detalle_ticket/carga-progresiva-mensajes-chat`: el chat de `abm/detalleTicket` renderiza los
  mensajes por lotes (más recientes primero) en vez de todos de una vez, cargando lotes anteriores
  al hacer scroll hacia arriba.
- `detalle_ticket_interno/carga-progresiva-mensajes-chat`: mismo comportamiento para
  `abm/detalleTicketInterno`.

### Modified Capabilities
(ninguna — no se identificó ningún requirement ya documentado en
`detalle_ticket/*`/`detalle_ticket_interno/*` cuyo comportamiento cambie; `acciones-adjuntos-pdf-docx`
y `mensaje-en-hito-sistema` tocan otras partes de `construirMensaje` sin solaparse con este change)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` (`recargarMensajes`,
    `construirMensaje`) y `170421168-FORM_ONLOAD.js` (orden de llamadas de carga inicial).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`
    (`recargarMensajes`, `construirMensaje`, bloque de deshabilitado en estado final, línea ~76) y
    `170421176-FORM_ONLOAD.js` si el reordenamiento de carga lo requiere.
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.html` y `plantilla.js` (y `plantilla.css` si
    hace falta estilo adicional para el círculo de iniciales).
- **Tools MCP para el cambio estructural**: ninguna — todo el trabajo de `detalleTicket`/
  `detalleTicketInterno` es edición directa de código de eventos **ya existentes** (no se crean
  controles ni eventos nuevos), seguida de `compilar_y_previsualizar` obligatorio en ambos
  formularios antes de dar la tarea por terminada. La modificación de la Plantilla `Portal de
  Tickets` no pasa por las tools MCP de formularios — su mecanismo de edición se confirma al
  empezar esa tarea puntual (no hay `AGENTS.md` de Plantillas leído todavía en este repo).
- **Cambios de BD**: sin cambios de esquema — no se crea ni modifica ningún SP/tabla/vista/trigger;
  se siguen usando los webservices ya existentes (`PROC_GET_HITOS_TICKET_PORTAL`,
  `PROC_GET_ADJUNTOS_TICKET_PORTAL`).
- **Dependencias nuevas**: ninguna — ambos webservices ya están declarados en
  `dependencias/dependencias.json` de los dos formularios.
