**Tarea JKmate:** #7224 -- Corregir conteo de backlog en PROC_GET_BACKLOG_DASH_X_DES para incluir asignaciones con COD_DESARROLLADOR_RESP nulo

## Why

`PROC_GET_BACKLOG_DASH_X_DES` (usado por `abm/dashboardDetallexDesarrollador`, panel "Sus tareas del
backlog") cuenta las asignaciones activas (`POR INICIAR` / `INICIADA` / `REABIERTO`) de un
desarrollador filtrando `ASIGNACION_JK3.COD_DESARROLLADOR_RESP = :P_COD_DESARROLLADOR`. En
DESARROLLO hay asignaciones activas donde `COD_DESARROLLADOR_RESP` quedó `NULL` aunque
`COD_DESARROLLADOR` (el desarrollador actual/asignado) sí tiene cargado al desarrollador: el SP las
ignora y el dashboard subcuenta el backlog real.

## What Changes

- `PROC_GET_BACKLOG_DASH_X_DES`: cambiar el filtro de la consulta principal (que alimenta
  `PENDIENTE_POR_INICIAR`, `INICIADO`, `REABIERTA` y por lo tanto `TOTAL_TAREAS`) de
  `A.COD_DESARROLLADOR_RESP = :P_COD_DESARROLLADOR` a `A.COD_DESARROLLADOR = :P_COD_DESARROLLADOR`,
  alineándolo con el criterio que ya usan `GET_ASIGNACION_DESARROLLADORES` y
  `GET_ACTUAL_HORARIOS_DES` (ambos filtran por `COD_DESARROLLADOR`, el actual — verificado con
  `extract_ddl` sobre los 3 procedures). El cálculo de `EN_CURSO` no cambia: ya filtraba
  `HORARIOS_DESARROLLADORES` por `H.COD_DESARROLLADOR`, no por `RESP`.
- Sin cambios de firma del procedure (mismos parámetros de entrada y mismo `RETURNS`): se verifica
  que el webservice autogenerado (`COD_METODO_WEBSERVICE` 17077109) sigue funcionando sin tocarlo.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: el requisito del panel "Sus tareas
  del backlog" describe el conteo como "asignaciones del desarrollador seleccionado **como
  responsable**" — ese criterio era el bug. Pasa a describir el conteo por el desarrollador
  **actual/asignado** (`COD_DESARROLLADOR`), sin depender de que `COD_DESARROLLADOR_RESP` esté
  seteado.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/` (sin
  cambios de estructura ni de eventos — el fix es 100% en el SP; no hace falta tocar controles,
  `form.json` ni JS del formulario).
- **Tools MCP para el cambio estructural**: ninguna (no es un cambio de estructura de formulario).
  El cambio es un `ALTER PROCEDURE` que se aplica como script SQL (ver abajo), no con tools de
  formulario.
- **Cambios de BD**: sí — `ALTER` de `PROC_GET_BACKLOG_DASH_X_DES` (script completo en
  `db-scripts/dashboard_detallex_desarrollador/pendientes/`, con su rollback correspondiente en
  `db-scripts/dashboard_detallex_desarrollador/rollback/`).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — el webservice
  `COD_METODO_WEBSERVICE` 17077109 ya está linkeado y no cambia de firma.
- **Consumidores de `PROC_GET_BACKLOG_DASH_X_DES`** (`JKMT_DONDE_SE_USA`): único consumidor es
  `abm/dashboardDetallexDesarrollador` (vía su webservice), sin otros formularios/eventos
  detectados. Riesgo **MEDIO** (cambia solo lógica interna, misma firma). Sin consumidores Delphi
  (`DELPHI_SRC_PATH` no está configurada en `.env`).

## Nota: consulta de migraciones pendientes

Se consultó `ClienteFlutterMigraciones --pendientes` (conexión `CREAR_DEV`) sin filtros antes de
escribir esta propuesta: devolvió error de transporte (`TimeoutException after 0:00:30.000000`,
código de salida 1). No es bloqueante; no se reintentó. Repetir la consulta manualmente antes de
aplicar los scripts de este change si se quiere descartar que haya una migración pendiente sobre
`PROC_GET_BACKLOG_DASH_X_DES` u otro objeto de `ASIGNACION_JK3`.
