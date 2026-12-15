## Context

Ver `proposal.md` - Why. `PROC_GET_BACKLOG_DASH_X_DES` ya sigue las convenciones de
`firebird-conventions` (prefijo `PROC_GET_`, contrato `RESULTADO`/`MENSAJE_ERROR`, sin
`WHEN ... DO` ni transacción autónoma) y no las necesita revisar: el único cambio es la condición
del `WHERE` de la consulta principal.

## Goals / Non-Goals

**Goals:**
- Que `PROC_GET_BACKLOG_DASH_X_DES` cuente las asignaciones activas del desarrollador con el mismo
  criterio que `GET_ASIGNACION_DESARROLLADORES`/`GET_ACTUAL_HORARIOS_DES` (filtro por
  `ASIGNACION_JK3.COD_DESARROLLADOR`, el desarrollador actual/asignado).

**Non-Goals:**
- No se toca `GET_ASIGNACION_DESARROLLADORES` ni `GET_ACTUAL_HORARIOS_DES` (son la referencia).
- No se agrega lógica de fallback entre `COD_DESARROLLADOR` y `COD_DESARROLLADOR_RESP`: los dos
  procedures de referencia filtran únicamente por `COD_DESARROLLADOR`, sin fallback, así que
  `PROC_GET_BACKLOG_DASH_X_DES` adopta el mismo criterio simple.
- No se modifica el cálculo de `EN_CURSO` (ya filtraba correctamente por `COD_DESARROLLADOR` contra
  `HORARIOS_DESARROLLADORES`).
- No se modifica el webservice (`COD_METODO_WEBSERVICE` 17077109): el procedure no cambia de firma.

## Decisions

**Cambiar el filtro de `COD_DESARROLLADOR_RESP` a `COD_DESARROLLADOR`, sin fallback entre ambos.**

Evidencia (DDL extraído con `extract_ddl` de los 3 procedures):
- `GET_ASIGNACION_DESARROLLADORES` filtra `(:IN_COD_DESARROLLADOR IS NULL OR A.COD_DESARROLLADOR =
  :IN_COD_DESARROLLADOR)` — `COD_DESARROLLADOR_RESP` es un parámetro de filtro aparte
  (`IN_COD_DESARROLLADOR_RESP`), no un fallback.
- `GET_ACTUAL_HORARIOS_DES` filtra `(:COD_DESARROLLADOR IS NULL OR H.COD_DESARROLLADOR =
  :COD_DESARROLLADOR)` sobre `HORARIOS_DESARROLLADORES`.

Ambos procedures de referencia (citados explícitamente en la tarea #7224 como la fuente de verdad
del criterio correcto) usan `COD_DESARROLLADOR` sin excepción. No hay ambigüedad real sobre qué
columna usar ni sobre si hace falta un `OR`/`COALESCE` entre las dos columnas: un filtro simple por
`COD_DESARROLLADOR` reproduce exactamente el comportamiento de la referencia.

**Alternativa descartada**: filtrar por `COD_DESARROLLADOR_RESP` con fallback a `COD_DESARROLLADOR`
cuando `RESP` es `NULL` (`WHERE COALESCE(A.COD_DESARROLLADOR_RESP, A.COD_DESARROLLADOR) =
:P_COD_DESARROLLADOR`). Se descarta porque ninguno de los dos procedures de referencia usa `RESP`
como criterio primario, y mantenerlo como criterio preferente reintroduciría una divergencia con la
referencia (ej. una asignación con `COD_DESARROLLADOR_RESP` seteado a un desarrollador distinto del
`COD_DESARROLLADOR` actual seguiría contando para el `RESP`, cuando el resto del sistema ya no la
considera "de" ese desarrollador).

## Risks / Trade-offs

- **El conteo puede cambiar para desarrolladores que ya tenían `COD_DESARROLLADOR_RESP` seteado
  correctamente** si en algún caso difiere de `COD_DESARROLLADOR` (reasignación de una tarea donde
  `RESP` no se actualizó) → Mitigación: es el comportamiento buscado (alinear con
  `GET_ASIGNACION_DESARROLLADORES`/`GET_ACTUAL_HORARIOS_DES`, que ya es lo que ve el desarrollador en
  el tablero de tareas); se documenta en el criterio de aceptación de la tarea y en el requirement
  modificado del spec.
- **Riesgo de impacto en otros consumidores de `PROC_GET_BACKLOG_DASH_X_DES`** → Mitigación: se debe
  correr `JKMT_DONDE_SE_USA` antes de aplicar, para confirmar que el único consumidor es el panel
  "Sus tareas del backlog" de `abm/dashboardDetallexDesarrollador` vía el webservice
  `COD_METODO_WEBSERVICE` 17077109 (ver tasks.md e Impact de `proposal.md`).

## Migration Plan

- Script `ALTER` idempotente (`CREATE OR ALTER`) en
  `db-scripts/dashboard_detallex_desarrollador/pendientes/`, precedido por una task de rollback que
  extrae el DDL actual (ya obtenido con `extract_ddl`) a
  `db-scripts/dashboard_detallex_desarrollador/rollback/`.
- Rollback: re-aplicar el `CREATE OR ALTER` con el DDL original guardado en `rollback/` (vuelve a
  filtrar por `COD_DESARROLLADOR_RESP`).
- Sin migración de datos: no se tocan filas existentes, solo la lógica de lectura del SP.
