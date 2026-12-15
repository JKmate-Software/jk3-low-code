**Tarea JKmate:** #7090 -- Notificaciones: asignacion de ticket a desarrollador y agendamiento por otro usuario

## Why

Un desarrollador hoy no recibe ningún aviso automático cuando se le asigna un ticket o cuando otro
usuario le agenda un evento de ticket a su nombre: se entera recién al revisar manualmente sus
tareas o su agenda, lo que genera demoras en la atención. La plataforma ya tiene un mecanismo de
notificaciones dirigidas (tabla `NOTIF_MENSAJE_TICKET`, catálogo `TIPO_NOTIF_TICKET`, proc
`PROC_INS_NOTIF_MSJ_TICKET`, campanita de `portal_de_tickets` y grilla de `abm/notificaciones`) que
ya soporta destino a usuario interno (`COD_USUARIO_DESTINO`), así que corresponde extenderlo con dos
tipos de notificación nuevos en vez de construir un canal aparte.

## What Changes

- Agregar dos catálogos nuevos en `TIPO_NOTIF_TICKET` (vía script de datos, no DDL de estructura):
  "Ticket asignado" y "Evento de ticket agendado".
- Extender `PROC_INS_MEN_TICKET_PORTAL` (mecanismo real de asignación -- trackea el responsable
  actual de un ticket en `DET_RECLAMOS_CLIENTES.COD_USUARIO_DESTINO`, última fila por
  `FECHA_ORDEN`/`COD_MENSAJE_CLIENTE`) en sus dos puntos de alta de asignación:
  - La rama ya existente de "hito de asignación" (`P_ES_COTIZACION_INTERNA = 0`, destino nuevo
    distinto del anterior, usada desde el modal "editar ticket") -- agregarle el disparo de
    `PROC_INS_NOTIF_MSJ_TICKET` con el tipo "Ticket asignado".
  - Una rama nueva equivalente para el envío de cotización interna (`P_ES_COTIZACION_INTERNA = 1`
    con `P_COD_USUARIO_DESTINO` informado), que hoy no genera ningún hito ni notificación de
    asignación.
  En ambos casos, sin notificar si `P_COD_USUARIO_DESTINO = P_COD_USUARIO` (autoasignación).
- Extender `PROC_GRABAR_EVT_TICKETS` (agenda un evento de ticket desde `abm/agendaEventoTickets`,
  hoy ya dispara `PROC_INS_NOTIF_MSJ_TICKET` para el tipo "cambio de estado") para que, además,
  dispare el nuevo tipo "Evento de ticket agendado" dirigido al usuario dueño de la agenda
  (`COD_AGENDA` / `AGENDAS_USUARIOS`) cuando ese usuario sea distinto de quien agenda
  (`COD_USUARIO_CREADOR`).
- El texto de ambas notificaciones nuevas ("Ticket asignado", "Evento de ticket agendado") se guarda
  personalizado (ej. "Bautista Rodríguez te agendó el ticket #123", usando `NOMBRE` o `ALIAS` como
  fallback) en `NOTIF_MENSAJE_TICKET.ESTADO_NUEVO`. A diferencia del resto de tipos nuevos, estos
  dos SÍ requieren tocar el JS de `notificaciones/grilla-notificaciones-agrupadas` y
  `portal_de_tickets/campana-notificaciones` para que usen ese texto en vez del genérico de catálogo
  (`DESCRIPCION_TIPO_NOTIF` + "en el ticket").
- No se toca ningún control/estructura de formulario Low-Code -- el único cambio de frontend es en
  el JS de evento ya existente de `notificaciones/grilla-notificaciones-agrupadas` y
  `portal_de_tickets/campana-notificaciones` (agregar un caso para los 2 tipos nuevos en la lógica
  que arma el texto de cada fila/dropdown).

## Capabilities

### New Capabilities
- `detalle_ticket_interno/notificacion-ticket-asignado-desarrollador`: define cuándo se dispara la
  notificación de "ticket asignado" hacia el desarrollador/usuario asignado.
- `agendaEventoTickets/notificacion-agendamiento-desarrollador`: define cuándo se dispara la
  notificación de "evento de ticket agendado" hacia el desarrollador/usuario dueño de la agenda.

### Modified Capabilities
- `notificaciones/grilla-notificaciones-agrupadas`: el texto de fila para "Ticket asignado" y
  "Evento de ticket agendado" usa el mensaje personalizado (`ESTADO_NUEVO`) en vez del genérico de
  catálogo.
- `portal_de_tickets/campana-notificaciones`: mismo caso para el dropdown de la campanita.

## Impact

- **Código/formulario afectado**:
  - Stored procedures Firebird (sin tocar controles/estructura de ningún formulario):
    - `PROC_INS_MEN_TICKET_PORTAL` (alta de hito/mensaje en `DET_RECLAMOS_CLIENTES`/
      `MENSAJES_CLIENTES`, mecanismo real de asignación de ticket a usuario/desarrollador).
    - `PROC_GRABAR_EVT_TICKETS` (usado por `abm/agendaEventoTickets`, `eventos/.../FORM_SCRIPTS.js`).
  - JS de evento ya existente (sin tocar `form.json`/controles) en:
    - `notificaciones/grilla-notificaciones-agrupadas` (armado del texto de fila).
    - `portal_de_tickets/campana-notificaciones` (armado del texto del dropdown).
- **Tools MCP para el cambio estructural**: ninguna — no hay control/columna de grilla que crear o
  modificar en ningún formulario; los cambios de JS son edición directa de evento ya existente.
- **Cambios de BD**:
  - `ALTER PROCEDURE PROC_INS_MEN_TICKET_PORTAL` (agrega el disparo de notificación en la rama de
    asignación existente y una rama nueva para cotización interna).
  - `ALTER PROCEDURE PROC_GRABAR_EVT_TICKETS` (agrega el disparo de notificación).
  - `INSERT` de dos filas nuevas en `TIPO_NOTIF_TICKET` (catálogo de tipos de notificación).
  - Firma y campos de salida de `PROC_INS_MEN_TICKET_PORTAL` sin cambios — solo lógica interna.
  - **[Corrección post-implementación]** `PROC_GRABAR_EVT_TICKETS` SÍ suma un parámetro nuevo,
    `P_COD_USUARIO_ACTOR` (el usuario logueado real) — `EVENTOS.COD_USUARIO_CREADOR`, tal como lo
    manda el único caller real, resultó ser el dueño de la agenda principal seleccionada, no el
    usuario que ejecuta la acción, por lo que no servía para detectar autoagendamiento. Ver
    `design.md` - Decisions para el detalle. El único caller
    (`agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`) se actualiza en el mismo change.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna (no se linkea ningún
  webservice/browser/reporte nuevo a un formulario).
- **Consumidores existentes** (ver `design.md` para el detalle del riesgo):
  - `PROC_GRABAR_EVT_TICKETS`: un único consumidor, `abm/agendaEventoTickets`
    (`eventos/.../FORM_SCRIPTS.js`) — riesgo MEDIO (misma firma, solo lógica interna agregada).
  - `PROC_INS_MEN_TICKET_PORTAL`: invocado por al menos dos contextos de UI distintos (modal
    "editar ticket" y modal "enviar cotización interna", según los parámetros relevados con el
    desarrollador) — riesgo MEDIO/ALTO por tener más de un llamador con distintas combinaciones de
    parámetros; mitigación: agregar la notificación como ramas adicionales sin tocar la firma ni el
    comportamiento de las ramas existentes para ningún llamador.
