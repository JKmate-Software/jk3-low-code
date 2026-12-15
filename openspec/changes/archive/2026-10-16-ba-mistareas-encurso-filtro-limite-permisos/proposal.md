**Tarea JKmate:** #6142 -- misTareas: EN_CURSO ignora el filtro de desarrollador admin, limite de 4 mal aplicado en vista "todos" y falta validar dueno al iniciar/detener/mover

## Why

En el tablero Kanban de `abm/misTareas`, la vista de admin con el filtro de desarrollador
(`misTareas/filtro-desarrollador-admin`) ya cambia las columnas normales al presionar "Buscar", pero
la columna `EN_CURSO` sigue trayendo siempre las tareas en curso del propio admin logueado -- nunca
las del desarrollador seleccionado, ni las de todos. Además, el límite de tareas en curso
(`cantidadTareasEnCursoPermitidas`, hoy 4) está pensado como límite por-desarrollador pero se evalúa
contra el total combinado de la vista, y ningún control (JS ni procedure) impide que un admin
inicie, detenga o mueva una tarea que no es suya una vez que puede verla en el tablero de otro
desarrollador.

## What Changes

- `recargarTareaEnCurso()` pasa a usar el desarrollador vigente según el modo de vista del admin
  (`codDesarrolladorFiltro`, incluyendo "todos" quedando vacío) en vez del desarrollador logueado
  fijo, para poblar la columna `EN_CURSO`.
- `GET_ACTUAL_HORARIOS_DES` acepta `COD_DESARROLLADOR` opcional (NULL/undefined = todos) en vez de
  obligatorio, para poder alimentar la vista combinada de EN_CURSO, y agrega `COD_DESARROLLADOR`
  como columna de salida (hoy no la devuelve), necesaria para que el JS pueda aplicar el límite por
  desarrollador dueño en esa vista combinada (ver design.md - Decisión 2).
- El límite de tareas en curso (`cantidadTareasEnCursoPermitidas`) se evalúa por desarrollador dueño
  de cada tarea, no contra el total combinado de la vista "todos" -- afecta
  `evaluarVisibilidadPanelReemplazo()` y el CASO 2 del `onEnd` de Sortable (arrastre hacia
  `EN_CURSO`).
- `CAMBIAR_ESTADO_ASIGNACION` y `SET_ORDEN_KANBAN_ASIGNACION` validan que `P_COD_DESARROLLADOR`
  coincida con el `COD_DESARROLLADOR` real dueño de la fila en `ASIGNACION_JK3` antes de aplicar el
  cambio, devolviendo error en el contrato `RESULTADO`/`MENSAJE_ERROR` si no coincide. **BREAKING**
  para cualquier consumidor que hoy dependa de que estos procedures no validen el dueño de la tarea
  (ver Impact).
- El JS de `misTareas` (iniciar/detener/mover) muestra un `BSNotify` de error y no aplica ningún
  cambio visual cuando el procedure rechaza la operación por no-dueño.

## Capabilities

### New Capabilities
- `misTareas/limite-tareas-en-curso-por-desarrollador`: el límite configurable de tareas en curso
  simultáneas se aplica por desarrollador dueño, no contra el total combinado de una vista con
  varios desarrolladores.
- `misTareas/validacion-dueno-tarea`: iniciar, detener y mover (drag and drop, incluido reordenar)
  una tarea sólo lo puede hacer el desarrollador dueño de esa tarea.

### Modified Capabilities
- `misTareas/filtro-desarrollador-admin`: al presionar "Buscar" con un desarrollador seleccionado (o
  con el filtro vacío para "todos"), la columna `EN_CURSO` también debe reflejar esa selección --
  hoy el requirement "Búsqueda de tareas por desarrollador seleccionado" sólo cubre las demás
  columnas.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  (`recargarTareaEnCurso()` línea ~651, `evaluarVisibilidadPanelReemplazo()` línea ~637,
  `cambiarEstadoTarea()` línea ~676, CASO 2 del `onEnd` de Sortable línea ~1089-1120, casos 1 y 3 del
  mismo `onEnd` en cuanto a manejo del error de no-dueño).
- **Tools MCP para el cambio estructural**: ninguna -- este change no agrega/modifica controles ni
  columnas de grilla, sólo lógica de eventos (`eventos/*.js`, editable directo por ser eventos ya
  existentes) y procedures.
- **Cambios de BD**: sí --
  - `GET_ACTUAL_HORARIOS_DES`: `COD_DESARROLLADOR` pasa de obligatorio a opcional (NULL = todos) y
    se agrega `COD_DESARROLLADOR` como columna de salida.
  - `CAMBIAR_ESTADO_ASIGNACION`: agrega validación de `P_COD_DESARROLLADOR` contra el dueño real de
    `ASIGNACION_JK3`.
  - `SET_ORDEN_KANBAN_ASIGNACION`: agrega la misma validación de dueño.
  - Los tres son modificaciones a stored procedures ya existentes -- el script correspondiente se
    escribe en `db-scripts/misTareas/pendientes/<nombre>.sql`, nunca se ejecuta directo (ver
    `CLAUDE.md`, sección "Seguridad de datos").
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna -- los tres procedures ya están
  linkeados en `dependencias/dependencias.json`.
- **Consumidores existentes de los procedures modificados** (medido con `JKMT_DONDE_SE_USA`, texto
  sobre la última versión de cada evento, no dependencia estructural garantizada):
  - `GET_ACTUAL_HORARIOS_DES` (riesgo ALTO): además de `abm/misTareas`, lo usa
    `abm/control_horarios_desarrolladores` (`FORM_SCRIPTS`). Pasar `COD_DESARROLLADOR` de
    obligatorio a opcional (NULL = todos) cambia el dominio del parámetro -- si esa lógica interna
    del procedure hoy no contempla una rama sin filtro, un valor NULL ahí podría devolver un
    resultado no esperado por ese formulario en vez de fallar. `control_horarios_desarrolladores`
    sigue enviando siempre un `COD_DESARROLLADOR` real (no se lo toca en este change), pero conviene
    confirmar con el desarrollador antes de implementar que el nuevo branch NULL no afecta ese
    formulario.
  - `CAMBIAR_ESTADO_ASIGNACION` (riesgo MEDIO): sin consumidores fuera de `abm/misTareas`. Se agrega
    validación de dueño sin tocar la firma (mismos parámetros y campos de salida) -- cambio de
    lógica interna únicamente.
  - `SET_ORDEN_KANBAN_ASIGNACION` (riesgo MEDIO): sin consumidores fuera de `abm/misTareas`. Misma
    situación que `CAMBIAR_ESTADO_ASIGNACION` -- validación de dueño agregada sin cambiar la firma.
