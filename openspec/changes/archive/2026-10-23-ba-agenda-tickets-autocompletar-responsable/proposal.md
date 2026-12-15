**Tarea JKmate:** #6432 -- Agenda de eventos: autocompletar descripcion y preseleccionar responsable/desarrollador segun origen

## Why

Al agendar un evento desde un ticket o una tarea en `abm/agendaEventoTickets`, el usuario tiene que
completar a mano datos que el sistema ya conoce (el pedido del ticket, quién es el responsable del
ticket o el desarrollador de la tarea), lo que genera trabajo manual repetido y el riesgo de agendar
el evento con el responsable equivocado.

## What Changes

- Al agendar un evento asociado a un ticket, el campo Descripción del modal de nuevo evento se
  autocompleta con el pedido del ticket (`PEDIDO_NORMALIZADO` de `PROC_GET_INFO_TICKET_PORTAL`, ya
  linkeado), editable antes de grabar.
- Al abrir la agenda desde un ticket, la agenda principal del evento (`#ddlAgendaPrincipal`) se
  preselecciona con la agenda del usuario responsable de ese ticket (`COD_USUARIO_ASIGNADO` de
  `PROC_GET_INFO_TICKET_PORTAL`), si existe una agenda vinculada a ese usuario. Si el ticket no tiene
  responsable asignado, se mantiene el comportamiento actual (agenda propia del usuario logueado).
- Al abrir la agenda desde una tarea, la agenda principal se preselecciona con la agenda del
  desarrollador de esa tarea (`COD_DESARROLLADOR` de `GET_ASIGNACION_DESARROLLADORES`, ya linkeado).
- **Modifica** `GET_ASIGNACION_DESARROLLADORES`: agrega el campo de salida `COD_USUARIO` (nuevo JOIN a
  `USUARIOS` por `USUARIOS.COD_DESARROLLADOR = ASIGNACION_JK3.COD_DESARROLLADOR`) porque
  `COD_DESARROLLADOR` (tabla `DESARROLLADORES`) y `COD_USUARIO` (tabla `USUARIOS`, el dominio que usan
  las agendas) son dos IDs distintos sin relación 1:1 por valor -- confirmado en BD: BAUTISTAR es
  `COD_DESARROLLADOR=170421` pero `COD_USUARIO=34`. Es el único vínculo existente entre ambas tablas
  (`USUARIOS.COD_DESARROLLADOR`, nullable); no todo desarrollador tiene necesariamente un usuario
  asociado.
- La preselección (en ambos casos) sigue siendo editable por el usuario antes de grabar el evento.

## Capabilities

### New Capabilities
- `agendaEventoTickets/precarga-automatica-segun-origen`: al agendar un evento desde un ticket o una
  tarea, precargar la Descripción (caso ticket) y preseleccionar la agenda/responsable del evento
  según el origen (responsable del ticket, desarrollador de la tarea, o el fallback existente al
  usuario logueado).

### Modified Capabilities
(ninguna -- `agendaEventoTickets/soporte-eventos-tarea`, la capability existente más cercana, ya
cubre cómo llega el identificador de tarea por querystring y la precarga del asunto/nombre del
evento; sus requirements no cambian. Este change agrega comportamiento nuevo -- Descripción y
responsable -- que esa capability no contempla.)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`
  (función `iniciarAgendaEventoTickets`: los callbacks de `PROC_GET_INFO_TICKET_PORTAL` y
  `GET_ASIGNACION_DESARROLLADORES` ya existentes, y `abrirModalNuevoEvento`/`mostrarOrigenEvento`).
  Es un evento de formulario ya existente (`FORM_SCRIPTS`) -- se edita el `.js` directo, sin tocar
  controles ni columnas de grilla.
- **Tools MCP para el cambio estructural**: ninguna -- no se agregan/modifican controles ni columnas
  de grilla, solo el JS de un evento ya existente.
- **Cambios de BD**: modificación de `GET_ASIGNACION_DESARROLLADORES` (agrega el campo de salida
  `COD_USUARIO`). Sin cambios de esquema de tablas (no agrega columnas, índices ni constraints).
- **Dependencias nuevas**: ninguna -- `PROC_GET_INFO_TICKET_PORTAL` y `GET_ASIGNACION_DESARROLLADORES`
  ya están linkeados en `dependencias/dependencias.json` de este formulario.
- **Consumidores existentes de `GET_ASIGNACION_DESARROLLADORES`** (relevados con `JKMT_DONDE_SE_USA`,
  riesgo BAJO -- agregar un campo de salida nuevo no rompe lectura posicional ni por nombre de los
  campos ya existentes): además de `abm/agendaEventoTickets` (este mismo formulario), consumen este
  webservice `abm/control_horarios_desarrolladores`, `abm/detalleTicketInterno` y `abm/misTareas`.
