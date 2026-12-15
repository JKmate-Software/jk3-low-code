**Tarea JKmate:** #6760 -- abm/misTareas: confirmación al eliminar etiqueta + filtro por etiquetas

## Why

Hoy, eliminar una etiqueta personal desde `#modal-etiquetas` en `abm/misTareas` es una acción
destructiva sin confirmación y sin limpieza de consecuencias: se ejecuta directo contra
`PROC_DEL_ETIQUETA_PERSONAL`, el tablero de tareas no se refresca, y las tareas que tenían esa
etiqueta asignada (`ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES`) quedan con una referencia huérfana a un
registro ya borrado — la única forma de limpiarlas es entrando una por una al modal de edición.
Además, el panel de filtros no permite acotar el listado por etiqueta, pese a que la funcionalidad de
etiquetas personales ya existe (tarea 6752).

## What Changes

- Agregar un modal de confirmación (patrón estándar ya usado en el sistema) antes de ejecutar la baja
  de una etiqueta desde `#modal-etiquetas`; si el usuario cancela, no se invoca
  `PROC_DEL_ETIQUETA_PERSONAL`.
- Modificar `PROC_DEL_ETIQUETA_PERSONAL` (o sumar un update en la misma operación) para que, al dar de
  baja una etiqueta, deje `COD_ETIQUETAS_PERSONALES` en `NULL` en todas las tareas (`ASIGNACION_JK3`)
  que la tenían asignada — **BREAKING** para cualquier consumidor que hoy asuma que ese FK solo se
  escribe desde el modal de edición de tarea.
- Tras confirmarse la eliminación, recargar automáticamente el listado/kanban de tareas
  (`recargarTareas()`, ya usada por el refresco manual y el polling de
  `misTareas/actualizacion-automatica-listado`).
- Agregar al modal de filtros (`COLLAPSE_FILTROS`) un control de selección múltiple de etiquetas
  personales (mismo origen de datos que `PROC_LIST_ETIQUETAS_PERSONALES`) y aplicar ese filtro al
  listado de tareas junto con los filtros ya existentes.

## Capabilities

### New Capabilities
- `misTareas/filtro-etiquetas-listado`: selección múltiple de etiquetas personales en el panel de
  filtros y su aplicación al listado/kanban de tareas.

### Modified Capabilities
- `misTareas/etiquetas-personales-usuario`: el flujo de baja de una etiqueta desde `#modal-etiquetas`
  pasa a exigir confirmación explícita, a limpiar la asociación de la etiqueta eliminada en todas las
  tareas que la tenían (`COD_ETIQUETAS_PERSONALES` -> `NULL`), y a disparar la recarga automática del
  listado tras confirmarse.

## Impact

- **Formulario/código afectado**: `abm/misTareas` (`170421183-misTareas`) — modal `#modal-etiquetas`
  (eliminación de etiqueta), modal de filtros `COLLAPSE_FILTROS`, listado/kanban de tareas
  (`recargarTareas()`).
- **Tools MCP para el cambio estructural**: `crear_control`/`modificar_control` para el nuevo control
  de selección múltiple de etiquetas en el panel de filtros y para el modal de confirmación;
  `crear_evento_control`/edición directa de `.js` en `eventos/` para la lógica de confirmación, limpieza
  post-baja y aplicación del filtro; `compilar_y_previsualizar` obligatorio después de los cambios de
  estructura.
- **Cambios de BD**: sí — modificación de `PROC_DEL_ETIQUETA_PERSONAL` (o SP/update adicional) para
  limpiar `ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES` de las tareas afectadas al eliminar una etiqueta.
  Mismo criterio del repo: el script va a `db-scripts/misTareas/pendientes/` y requiere confirmación
  explícita del desarrollador antes de ejecutarse.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — reutiliza
  `PROC_DEL_ETIQUETA_PERSONAL` y `PROC_LIST_ETIQUETAS_PERSONALES`, ya linkeados por la tarea 6752.
