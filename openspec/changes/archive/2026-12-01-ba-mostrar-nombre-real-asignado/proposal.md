**Tarea JKmate:** #7035 -- Mostrar NOMBRE real (no ALIAS/username) en el asignado a de tickets y tareas

## Why

En `detalleTicket`/`detalleTicketInterno` y en `misTareas`, el "asignado a"/"responsable"/
"desarrollador actual"/"creador"/"modifica" de un ticket o tarea muestra el ALIAS/username de la
persona en vez de su nombre real, porque los procedures de origen (`PROC_GET_INFO_TICKET_PORTAL` y
`GET_ASIGNACION_DESARROLLADORES`) arman esos campos con `ALIAS`/`DESARROLLADORES.NOMBRE` (este
último, pese al nombre de columna, guarda en la práctica un username y no el nombre real de la
persona) en vez de priorizar el nombre real cargado en `USUARIOS.NOMBRE`.

## What Changes

- `PROC_GET_INFO_TICKET_PORTAL` (COD_METODO_WEBSERVICE 170426): el campo `ASIGNADO_A` pasa de
  `UD.ALIAS` a `COALESCE(UD.NOMBRE, UD.ALIAS)`, join 1 a 1 ya existente por
  `UD.COD_USUARIO = D.COD_USUARIO_DESTINO`.
- `GET_ASIGNACION_DESARROLLADORES`: los 4 campos `DESARROLLADOR_RESP`, `DESARROLLADOR_ACTUAL`,
  `DESARROLLADOR_CREA` y `DESARROLLADOR_MOD` pasan de `COALESCE(DESARROLLADORES.NOMBRE, DESARROLLADORES.ALIAS)`
  a priorizar el nombre real desde `USUARIOS.NOMBRE` (vía subconsulta escalar por
  `COD_DESARROLLADOR`, igual patrón que el ya usado para resolver `COD_USUARIO` en el mismo proc),
  cayendo a `DESARROLLADORES.NOMBRE`/`DESARROLLADORES.ALIAS` solo si no hay ninguna fila en
  `USUARIOS` asociada a ese `COD_DESARROLLADOR`.
- No hay cambios de front-end: los campos ya llegan armados desde los procedures a
  `detalleTicket`, `detalleTicketInterno` y `misTareas` (kanban, filtro "para todos", panel de
  detalle de tarea).

## Capabilities

### New Capabilities
- `detalle_ticket/nombre-real-asignado-a`: `ASIGNADO_A` de `PROC_GET_INFO_TICKET_PORTAL`
  prioriza el nombre real (`USUARIOS.NOMBRE`) sobre el alias, en el formulario `detalleTicket`.
- `detalle_ticket_interno/nombre-real-asignado-a`: mismo requirement que el anterior, aplicado al
  formulario `detalleTicketInterno` (mismo procedure compartido).

### Modified Capabilities
- `misTareas/nombre-alias-planificacion-detalle`: extiende el mismo criterio ya establecido para
  Planificación/chat/"Otras tareas del ticket"/Agenda (`COALESCE(USUARIOS.NOMBRE, USUARIOS.ALIAS)`
  vía `COD_DESARROLLADOR`, con fallback a `DESARROLLADORES.NOMBRE`/`ALIAS`) a los 4 campos de
  `GET_ASIGNACION_DESARROLLADORES` (`DESARROLLADOR_RESP`, `DESARROLLADOR_ACTUAL`,
  `DESARROLLADOR_CREA`, `DESARROLLADOR_MOD`) que alimentan el kanban, el filtro "para todos" y el
  panel de detalle de tarea -- hoy fuera del alcance de esa capability, que solo cubría los
  paneles del modal de detalle.

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421168-detalleTicket/` (consume `PROC_GET_INFO_TICKET_PORTAL` vía
    `COD_METODO_WEBSERVICE 170426`; sin cambios de archivo, solo efecto del cambio de proc).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/` (mismo webservice/proc).
  - `JK3-ADA/Forms/170421183-misTareas/` (consume `GET_ASIGNACION_DESARROLLADORES`; sin cambios de
    archivo, solo efecto del cambio de proc).
  - `abm/control_horarios_desarrolladores` (`1600113926-FORM_SCRIPTS.js:597`) también consume
    `GET_ASIGNACION_DESARROLLADORES` y lee `DESARROLLADOR_RESP` -- riesgo MEDIO (cambia solo la
    lógica interna del valor, misma firma/mismo nombre de campo).

  Consumidores adicionales detectados con `JKMT_DONDE_SE_USA` (búsqueda de texto sobre el código
  guardado, no dependencia estructural garantizada -- se listan igual por trazabilidad, todos con
  riesgo MEDIO ya que el cambio en ambos procs es solo de lógica interna, sin agregar/quitar/
  renombrar parámetros ni columnas de salida):
  - `PROC_GET_INFO_TICKET_PORTAL`: también referenciado en `abm/agendaEvento`,
    `abm/agendaEventoTickets`, `abm/agendaEventoTicketsErr`, `abm/emisioncomprobantev2` y
    `abm/pruebaAdjuntos` (`FORM_ONLOAD`/`FORM_SCRIPTS`).
  - `GET_ASIGNACION_DESARROLLADORES`: también referenciado en `abm/agendaEventoTickets` y
    `abm/detalleTicketInterno` (`FORM_ONLOAD`).
- **Tools MCP**: ninguna (no hay cambio de controles/eventos de formulario).
- **Cambios de BD**: sí -- `CREATE OR ALTER PROCEDURE` de `PROC_GET_INFO_TICKET_PORTAL` y
  `GET_ASIGNACION_DESARROLLADORES`. Van como script en `db-scripts/` (ver tasks.md), no se ejecutan
  directo.
- **Dependencias nuevas**: ninguna.
