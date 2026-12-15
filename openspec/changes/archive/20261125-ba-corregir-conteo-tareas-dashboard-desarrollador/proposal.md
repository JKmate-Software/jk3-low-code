**Tarea JKmate:** #6942 — Corregir conteo y orden de tareas en dashboard de desarrollador (abm/dashboardDetallexDesarrollador)

## Why

En el panel "Sus tareas del backlog" de `abm/dashboardDetallexDesarrollador`, el total mostrado (`N` tareas) no suma correctamente todos los estados del backlog del desarrollador, y el texto auxiliar sigue mostrando "límite de 4 en curso" como valor de ejemplo hardcodeado (así lo dejó explícitamente fuera de alcance el capability `dashboard_detallex_desarrollador/vista-detalle-desarrollador`). Hay que reemplazar ese texto de límite por la cantidad real de tareas "en curso" del desarrollador, y hacer que el total sume correctamente las 4 categorías.

## What Changes

- Modificar `PROC_GET_BACKLOG_DASH_X_DES` para que además de "Pendiente por iniciar", "Iniciado" y "Reabierta" (ya existentes), devuelva también la cantidad de tareas "En curso" del desarrollador (columna nueva `EN_CURSO`), contando las asignaciones con un registro abierto en `HORARIOS_DESARROLLADORES` (`HORARIO_FIN IS NULL`) para ese desarrollador — mismo criterio que ya usan `GET_ACTUAL_HORARIOS_DES`/`GET_ASIGNACION_DESARROLLADORES` para marcar una tarea como "actual"/en curso.
- `TOTAL_TAREAS` pasa a ser la suma de las 4 categorías (pendiente por iniciar + iniciado + reabierta + en curso).
- El webservice asociado al procedure se actualiza para exponer la columna nueva `EN_CURSO`.
- En el JS del formulario, el texto auxiliar del panel pasa de "`N` tareas - límite de 4 en curso" (texto de límite hardcodeado) a "`N` tareas - `X` en curso", donde `X` es la cantidad real de tareas en curso del desarrollador — ya no se muestra ningún límite. Las 3 stat-cards existentes ("Pendiente por iniciar", "Iniciado", "Reabierta") no cambian; no se agrega una 4ta stat-card para "en curso".
- **BREAKING**: el webservice de `PROC_GET_BACKLOG_DASH_X_DES` cambia su contrato de salida (columna `EN_CURSO` nueva) — cualquier otro consumidor debe revisarse (ver Impact).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: el requirement del panel "Sus tareas del backlog" cambia — el total (`N`) pasa a sumar también las tareas "en curso", y el texto auxiliar deja de mostrar un límite de ejemplo ("límite de 4 en curso") para mostrar la cantidad real de tareas en curso ("`X` en curso").

## Impact

- **Código/formulario afectado**: `abm/dashboardDetallexDesarrollador` (JS del panel "Sus tareas del backlog" que arma el texto "`N` tareas - límite de X en curso").
- **Tools MCP para el cambio estructural**: no aplica cambio de control/layout — el cambio es de datos (procedure/webservice) y de JS de evento ya existente (se edita directo el `.js`, protocolo de compilación igual aplica tras el cambio).
- **Cambios de BD**: sí — se modifica el stored procedure `PROC_GET_BACKLOG_DASH_X_DES` (agrega columna de salida `EN_CURSO`). Script a escribir en `db-scripts/dashboardDetallexDesarrollador/pendientes/` (ver paso de tasks.md).
- **Dependencias nuevas**: ninguna — el webservice ya existente sobre `PROC_GET_BACKLOG_DASH_X_DES` ya está linkeado al formulario; solo cambian sus columnas de salida, se debe revisar/actualizar la definición de parámetros de salida del webservice en el IDE JK3.
- **Consumidores existentes de `PROC_GET_BACKLOG_DASH_X_DES`** (`JKMT_DONDE_SE_USA`): único consumidor encontrado es `abm/dashboardDetallexDesarrollador` (el propio formulario, `FORM_SCRIPTS`). Riesgo **BAJO** — el cambio solo agrega una columna de salida (`EN_CURSO`), no quita ni renombra las existentes.
