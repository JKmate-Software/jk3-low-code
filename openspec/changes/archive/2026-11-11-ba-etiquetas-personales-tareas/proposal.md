**Tarea JKmate:** #6752 -- Agregar selector de etiqueta personal (1 sola) en modal de tarea y exponerla en listados/detalle

## Why

El formulario `abm/misTareas` ya permite a cada desarrollador crear sus propias etiquetas personales
(`misTareas/etiquetas-personales-usuario`), pero no existe forma de asociar esas etiquetas a una
tarea puntual ni de verlas en los listados/kanban ni en el detalle de la tarea. Sin esa asociación,
la función de etiquetar queda incompleta: el desarrollador puede crear etiquetas pero no usarlas
para organizar ni identificar visualmente sus tareas.

## What Changes

- Nueva columna `ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES` (`INTEGER NULL`, FK a
  `ETIQUETAS_PERSONALES`) que modela la asociación 0 o 1 etiqueta por tarea. Se descarta el modelo
  de tabla puente N a N (máx. 3 etiquetas) evaluado inicialmente.
- En el modal de agregar/editar tarea de `abm/misTareas`: nuevo control tipo select con
  autocompletado/ajax (sin modal-sm ni grilla de búsqueda) que lista las etiquetas personales del
  usuario actual (vía `PROC_LIST_ETIQUETAS_PERSONALES`), permitiendo elegir como máximo una o
  ninguna.
- Persistencia de la etiqueta elegida: se modifica el procedure existente de alta/edición de tarea
  agregándole un parámetro nullable `P_COD_ETIQUETAS_PERSONALES` — no se crea un procedure ni
  webservice nuevo de persistencia. Al editar, la nueva selección reemplaza la anterior.
- Recuperación de la etiqueta ya asociada al reabrir el modal de edición.
- **Modificación** de `GET_ACTUAL_HORARIOS_DES` y `GET_ASIGNACION_DESARROLLADORES` (procedures
  existentes) para que devuelvan, por cada tarea, un único par `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR`
  (no columnas repetidas), disponible para pintarlo en los listados/kanban existentes.
  `GET_ASIGNACION_DESARROLLADORES` hace un `LEFT JOIN` contra `GET_ACTUAL_HORARIOS_DES`, por lo que
  ambos RETURNS deben mantenerse consistentes entre sí.
- Nuevo: el modal de detalle de tarea muestra una fila "Etiqueta" con el nombre y el badge/color
  correspondiente, cuando la tarea tiene una etiqueta asociada.

Fuera de alcance: el ABM de etiquetas personales en sí (crear/editar/borrar una etiqueta del
usuario), ya cubierto por `misTareas/etiquetas-personales-usuario` y sin cambios en este change; y
la selección de múltiples etiquetas por tarea (descartado; una tarea tiene 0 o 1 etiqueta).

## Capabilities

### New Capabilities

- `misTareas/asignacion-etiquetas-tarea`: selector de una etiqueta (máx. 1) en el modal de
  agregar/editar tarea, con persistencia de la asociación tarea-etiqueta (alta y edición) vía el
  procedure de guardado de tarea existente.
- `misTareas/etiquetas-en-listados-tarea`: exposición de nombre y color de la etiqueta asociada a
  cada tarea en los datos devueltos por `GET_ACTUAL_HORARIOS_DES` y
  `GET_ASIGNACION_DESARROLLADORES` (para listados/kanban), y en el modal de detalle de tarea.

### Modified Capabilities

(ninguna — `misTareas/etiquetas-personales-usuario` no cambia sus requirements; solo se reutilizan
sus procedures existentes sin modificarlos)

## Impact

- **Código/formulario afectado**: `abm/misTareas` (`170421183-misTareas`) — modal de agregar/editar
  tarea (control select nuevo con autocompletado ajax), modal de detalle de tarea (fila "Etiqueta"
  nueva), y eventos JS asociados (alta/edición de tarea, pintado de etiqueta en kanban/listados y en
  detalle).
- **Tools MCP para el cambio estructural**: `crear_control` (select con autocompletado ajax),
  `crear_control`/`modificar_control` para la fila nueva del modal de detalle,
  `crear_evento_control`/`modificar` de los eventos de guardado y de carga del select,
  `agregar_columna_grilla` si corresponde reflejar la etiqueta en alguna grilla existente,
  `compilar_y_previsualizar` tras la tanda de cambios.
- **Cambios de BD**:
  - `ALTER TABLE ASIGNACION_JK3 ADD COD_ETIQUETAS_PERSONALES INTEGER` + FK a
    `ETIQUETAS_PERSONALES` (DDL vía `db-scripts/misTareas/pendientes/`, requiere confirmación
    explícita antes de aplicar).
  - Modificación del RETURNS de `GET_ACTUAL_HORARIOS_DES` y `GET_ASIGNACION_DESARROLLADORES`
    (agregar columnas `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR`) — ver sección de riesgo de consumidores
    más abajo.
  - Modificación del procedure existente de alta/edición de tarea para aceptar y persistir
    `P_COD_ETIQUETAS_PERSONALES` (vía `db-scripts/misTareas/pendientes/`).
- **Dependencias nuevas a declarar**: ninguna — se reutilizan procedures ya linkeados al formulario
  (`PROC_LIST_ETIQUETAS_PERSONALES`, y el procedure existente de alta/edición de tarea).
- **Consumidores de los procedures modificados** (evaluado con `JKMT_DONDE_SE_USA`). El cambio
  en ambos procedures es solo agregar campos de resultado (misma firma de entrada, mismos campos
  existentes de salida) → riesgo **BAJO** para todos:
  - `GET_ACTUAL_HORARIOS_DES`: usado por `abm/control_horarios_desarrolladores`
    (`FORM_SCRIPTS`) y `abm/misTareas` (`FORM_ONLOAD`, `FORM_SCRIPTS`, control
    `CONTROL_FORM_170422499`).
  - `GET_ASIGNACION_DESARROLLADORES`: usado por `abm/agendaEventoTickets` (`FORM_SCRIPTS`),
    `abm/control_horarios_desarrolladores` (`FORM_SCRIPTS`), `abm/detalleTicketInterno`
    (`FORM_ONLOAD`) y `abm/misTareas` (`FORM_ONLOAD`, `FORM_SCRIPTS`).
