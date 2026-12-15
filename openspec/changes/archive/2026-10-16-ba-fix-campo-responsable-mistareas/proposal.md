**Tarea JKmate:** #6342 -- Corregir lógica y nombrado del campo "responsable" en ABM/misTareas

## Why

El detalle de tarea de `abm/misTareas` muestra hoy el desarrollador **actual** en el campo
"Responsable" (`$('#responsable-ticket').text(tarea.DESARROLLADOR_ACTUAL)`), cuando el dato de
negocio real para ese rol es el desarrollador **responsable** (`COD_DESARROLLADOR_RESP`). Esto ya
fue confirmado en vivo por el desarrollador con un caso real (tarea #6043): el valor correcto a
mostrar es `COD_DESARROLLADOR_RESP`, no `COD_DESARROLLADOR_ACTUAL`. Además, el campo de salida que
trae ese nombre en el backend está mal escrito (`NOMBRE_PESPONDABLE`), rompiendo la convención de
naming de los demás campos de nombre del mismo SP/webservice.

## What Changes

- Corregir `pintarDetalleTarea` (`170421183-FORM_SCRIPTS.js`) para que `#responsable-ticket` muestre
  el nombre asociado a `COD_DESARROLLADOR_RESP`, no `DESARROLLADOR_ACTUAL`.
- Corregir la precarga del modal de editar tarea (líneas ~509-510 del mismo archivo): el select
  `#selDesResAEA` ("Responsable \*") hoy precarga `tarea.COD_DESARROLLADOR_ACTUAL`/
  `tarea.DESARROLLADOR_ACTUAL` en vez de `tarea.COD_DESARROLLADOR_RESP`/el campo de nombre
  renombrado -- mismo bug que el detalle, encontrado al revisar el código (no estaba en la
  descripción original de la tarea #6342).
- Renombrar el campo de salida `NOMBRE_PESPONDABLE` del stored procedure que alimenta el detalle/modal
  de tarea, siguiendo el formato ya usado por `DESARROLLADOR_MOD`/`DESARROLLADOR_CREA`/
  `DESARROLLADOR_ACTUAL` (ej. `DESARROLLADOR_RESP`). **BREAKING** para cualquier otro consumidor del
  mismo SP/webservice que dependa del nombre viejo (a dimensionar con `JKMT_DONDE_SE_USA`).
  El cambio de SP se entrega como script en `db-scripts/`, no se ejecuta directo.
- Actualizar el webservice JK3 correspondiente para reflejar el nuevo nombre de campo.
- Documentar formalmente, como requirement de spec, que el filtro "Desarrollador responsable" ya
  filtra de forma consistente por `COD_DESARROLLADOR_RESP` tanto en el Kanban principal (todas las
  columnas) como en el panel "En curso" -- pedido explícito del desarrollador para este change,
  verificado contra el código y los specs ya archivados (`misTareas/panel-en-curso-filtro-responsable`);
  no se encontró inconsistencia real, así que no se requiere ningún fix adicional de filtrado, solo
  dejarlo cubierto por spec para evitar otra regresión como la de `responsable-consistente-tarea`.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/responsable-consistente-tarea`: el requirement actual quedó invertido por el change
  previo `ba-fix-mistareas-responsable-invertido` (dice que el campo correcto es
  `DESARROLLADOR_ACTUAL`/`COD_DESARROLLADOR_ACTUAL`) -- se corrige para reflejar que el campo
  correcto es `COD_DESARROLLADOR_RESP` (y su campo de nombre renombrado), tanto en el detalle como en
  el select `selDesResAEA` del modal.
- `misTareas/filtro-desarrollador-admin`: se agrega un requirement nuevo que documenta explícitamente
  que el filtro "Desarrollador responsable" (`CONTROL_FORM_17042369` / `codDesarrolladorRespFiltro`)
  debe mostrar, en el Kanban principal (todas las columnas, vía `GET_ASIGNACION_DESARROLLADORES` /
  `IN_COD_DESARROLLADOR_RESP`), únicamente las tareas cuyo `COD_DESARROLLADOR_RESP` coincide con el
  filtro -- con el mismo criterio que ya aplica el panel "En curso" (`panel-en-curso-filtro-responsable`).

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  (función `pintarDetalleTarea`, línea `$('#responsable-ticket').text(...)`); el modal de
  edición/creación de tarea (control `selDesResAEA` / precarga de "Responsable *").
- **Tools MCP para el cambio estructural**: ninguna tool de estructura (`crear_control`/
  `modificar_control`/etc.) -- el fix de display es edición directa de un evento `.js` ya existente
  (permitido sin tool MCP); el webservice se actualiza con `modificar_webservice`/
  `modificar_parametro_webservice` según corresponda tras identificar el SP real.
- **Cambios de BD**: sí -- renombrar el campo de salida `NOMBRE_PESPONDABLE` en el stored procedure que
  alimenta el detalle/modal de tarea. Se entrega como script en
  `db-scripts/misTareas/pendientes/<nombre>.sql`, pendiente de confirmación del desarrollador antes de
  ejecutarse.
- **Dependencias nuevas a declarar en dependencias.json**: ninguna -- el webservice/SP ya está
  linkeado al formulario, solo cambia el nombre de un campo de salida existente.
- **Consumidores existentes** (se corrió `JKMT_DONDE_SE_USA('GET_ASIGNACION_DESARROLLADORES', NULL, NULL, NULL)`,
  SP/webservice mismo nombre, usado desde `abm/control_horarios_desarrolladores`,
  `abm/detalleTicketInterno` y `abm/misTareas`):
  - `abm/control_horarios_desarrolladores` (riesgo **ALTO**): `1600113926-FORM_SCRIPTS.js:597` lee
    `ItemEditar.NOMBRE_PESPONDABLE` directo (`cboDesarrolladorResEA`) -- se rompe si no se actualiza
    al nuevo nombre de campo en el mismo cambio.
  - `abm/detalleTicketInterno` (riesgo **BAJO**): consume el mismo SP pero solo lee
    `COD_DESARROLLADOR_RESP` (el código), no `NOMBRE_PESPONDABLE` -- no requiere cambios de código,
    pero queda documentado por usar el mismo webservice.
  - `abm/misTareas` (riesgo **ALTO**, es el alcance principal de este change): `FORM_ONLOAD`/
    `FORM_SCRIPTS` leen `NOMBRE_PESPONDABLE` para el modal y el detalle de tarea.
