Tarea JKmate #7204

## Why

Hoy, cuando cambia el `ESTADO` (categoría gruesa) o la "Accion" (`RESULTADO_RECLAMO`) de un ticket,
solo se notifica al cliente dueño del ticket (`TIPO_NOTIF = 2`, ver
`detalleTicketInterno/notificacion-cambio-estado-ticket`). El usuario interno asignado
(`COD_USUARIO_ASIGNADO`) no se entera cuando otra persona (otro operador o el propio cliente) mueve
su ticket — tiene que ir a buscarlo. Hace falta avisarle, con el mismo mecanismo de notificación
dirigida y agrupamiento que ya existe para "mensaje nuevo" y "ticket asignado".

## What Changes

- Nuevo tipo de notificación dirigida al usuario asignado (`TIPO_NOTIF_TICKET` = 7), cubriendo tres
  variantes de texto según lo que cambió en la misma operación: solo `ESTADO`, solo "Accion", o
  ambos unificados en una sola notificación.
- Se dispara desde cualquier acción que haga ese cambio y cuyo actor sea distinto del asignado:
  guardar la edición del ticket (`BTN_GUARDAR_INFO_CLICK`), finalizarlo
  (`PROC_CERRAR_TICKET_PORTAL`), asociar una factura (`PROC_ASOCIAR_FACTURA_TICKET`), asociar un
  presupuesto nuevo (vía el iframe de `emisioncomprobantev2`) y agendar un evento
  (`PROC_GRABAR_EVT_TICKETS`). La detección de "solo Accion" (sin cruce de categoría de `ESTADO`)
  solo aplica al guardado de edición, único punto donde un operador elige una Accion independiente.
- Si el propio asignado es quien hace el cambio, no se autonotifica (la notificación al cliente
  sigue igual que hoy, sin tocarse).
- La notificación al cliente (`TIPO_NOTIF = 2`) no cambia en absoluto: mismo texto, mismo disparo,
  sin exponer el concepto de "Accion"/"próxima acción".
- El dropdown de la campana, su toast en vivo y la grilla `abm/notificaciones` agrupan varias
  notificaciones de este tipo nuevo del mismo ticket en una sola fila, con el mismo criterio que ya
  usa "mensaje nuevo" (hoy exclusivo de `TIPO_NOTIF = 1`).
- **BREAKING**: ninguno (tipo de notificación aditivo; no se renombra ni se quita nada existente).

## Capabilities

### New Capabilities
- `detalleTicketInterno/notificacion-cambio-estado-accion-asignado`: cuándo y a quién (usuario
  asignado) se notifica un cambio de `ESTADO` y/o "Accion" de un ticket, con las 3 variantes de
  texto, la regla de "no autonotificarse" y la unificación en una sola notificación cuando ambos
  cambian juntos.

### Modified Capabilities
- `portal_de_tickets/campana-notificaciones`: el dropdown agrupa por ticket las notificaciones del
  nuevo tipo (igual criterio que "mensaje nuevo"), con su propio texto por variante.
- `portal_de_tickets/toast-notificacion-recibida`: nueva variante de texto para el tipo nuevo (sin
  avatar, mismo criterio que "cambio de estado").
- `notificaciones/grilla-notificaciones-agrupadas`: misma agrupación y criterio de texto que la
  campana, replicado en la grilla `abm/notificaciones`.

## Impact

- **Código/formularios afectados**:
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` (función
    `cargarInformacionTicket`/`notificarCambioEstadoACliente` y el flag
    `estadoActual.estadoAnteriorParaNotifCliente`): generalizar para además evaluar y notificar al
    asignado (estado y, solo en el guardado de edición, Accion), snapshot de la Accion vigente antes
    de `BTN_GUARDAR_INFO_CLICK`, sin tocar el camino existente al cliente.
  - `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`: leer los nuevos
    flags de salida de `PROC_GRABAR_EVT_TICKETS` y emitir el socket al asignado, análogo al patrón ya
    usado para `HUBO_NOTIF_AGENDA`/`COD_USUARIO_NOTIF_AGENDA`.
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`: generalizar el agrupamiento por ticket
    (hoy `agruparNotifMensajeNuevoPorTicket`, exclusivo de tipo 1) para el nuevo tipo, y sumar su
    variante de texto en `cargarListadoDropdownCampana`/`textoToastNotif`.
  - Formulario `abm/notificaciones` (grilla): mismo agrupamiento/texto, ubicación exacta a confirmar
    en la exploración de aplicación (`PROC_LIST_NOTIF_MSJ_TICKET` ya se consume ahí).
- **Tools MCP para el cambio estructural**: ninguna prevista (no hay controles nuevos; si la
  exploración de aplicación encuentra que la grilla de `abm/notificaciones` necesita una columna
  nueva, se evalúa ahí).
- **Cambios de BD** (scripts completos en `db-scripts/`, ver tasks.md):
  - `TIPO_NOTIF_TICKET`: nueva fila (`COD_TIPO_NOTIF = 7`).
  - `NOTIF_MENSAJE_TICKET`: nueva columna nullable `ACCION_NUEVA VARCHAR(50)`.
  - `PROC_INS_NOTIF_MSJ_TICKET`: nuevo parámetro opcional `P_ACCION_NUEVA`; la validación pasa de
    exigir exactamente un destino con tipo fijo a admitir, para tipo 7, al menos uno de
    `P_ESTADO_NUEVO`/`P_ACCION_NUEVA` con `P_COD_USUARIO_DESTINO` obligatorio.
  - `PROC_GRABAR_EVT_TICKETS`: nuevos parámetros de salida `HUBO_NOTIF_ASIGNADO`/
    `COD_USUARIO_NOTIF_ASIGNADO`, análogos a los ya existentes para cliente.
  - `PROC_LIST_NOTIF_MSJ_TICKET`: sumar `ACCION_NUEVA` a la proyección.
  - Impacto de modificar estos objetos existentes (`JKMT_DONDE_SE_USA`): ver design.md.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna prevista — los webservices que
  se tocan (`WS-PROC_INS_NOTIF_MSJ_TICKET`/`PROC_GRABAR_EVT_TICKETS`/`PROC_LIST_NOTIF_MSJ_TICKET`,
  sin prefijo real, ver convención) ya están declarados en los formularios que los usan.
