**Tarea JKmate:** #6769 -- Filtrar PROC_GET_PROCESOS_DASHD y PROC_GET_DOC_PROCESOS_DASHD por JKMTWEB3=1 y quitar prefijo Escritorio

## Why

`PROC_GET_PROCESOS_DASHD` y `PROC_GET_DOC_PROCESOS_DASHD` recorren `PROCESOS_SISTEMAS` sin filtrar
por tipo de proceso, por lo que ambas grillas del formulario `dashboardDocumentacionProcesos` hoy
muestran también procesos de escritorio (no web), anteponiéndoles el prefijo "Escritorio: " al
nombre de ruta. El dashboard de documentación es exclusivamente para procesos web (`JKMTWEB3 = 1`);
mostrar procesos de escritorio no aporta valor al objetivo de priorizar documentación y el prefijo
"Escritorio: " es ruido visual que debe desaparecer junto con esos procesos.

## What Changes

- `PROC_GET_PROCESOS_DASHD`: agregar `WHERE JKMTWEB3 = 1` (o equivalente en el cursor/SELECT
  principal sobre `PROCESOS_SISTEMAS`) para devolver solo procesos web.
- `PROC_GET_DOC_PROCESOS_DASHD`: mismo filtro `JKMTWEB3 = 1` sobre `PROCESOS_SISTEMAS`.
- En ambos procedures, eliminar el bloque `IF (COALESCE(V_ES_PROCESO_WEB, 0) <> 1) THEN RUTA_PROCESO
  = 'Escritorio: ' || RUTA_PROCESO` y la variable `V_ES_PROCESO_WEB` (y su selección), que quedan sin
  uso porque todas las filas devueltas van a ser siempre web.
- No se toca el JS de ninguna grilla: ambos eventos `ONPINTARCELDA` solo pintan `RUTA_PROCESO` tal
  cual, el prefijo nace en los procs.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `dashboardDocumentacionProcesos/grilla-prioridad-tickets`: el requirement "Origen de datos real de
  la grilla" pasa a devolver solo procesos con `JKMTWEB3 = 1` (antes incluía procesos de escritorio
  sin filtrar).
- `dashboardDocumentacionProcesos/grilla-consultar-documentacion-datos-reales`: el requirement
  "Origen de datos real de la grilla" ("devuelve una fila por cada proceso de `PROCESOS_SISTEMAS`,
  tenga o no tickets recientes") pasa a acotarse a procesos con `JKMTWEB3 = 1`, dejando de incluir
  procesos de escritorio.

## Impact

- **Código/formulario afectado**: ninguno (no se edita JS de formulario; los eventos
  `GRID_PRIORIDAD_DOC_PROC_ONPINTARCELDA` y el equivalente de `GRID_CONSULTAR_DOC_PROC` no generan el
  prefijo y no requieren cambios).
- **Tools MCP para el cambio estructural**: ninguna (no hay cambio de controles/columnas de grilla,
  solo lógica interna de los dos stored procedures).
- **Cambios de BD**: sí -- se modifica el cuerpo de `PROC_GET_PROCESOS_DASHD` y
  `PROC_GET_DOC_PROCESOS_DASHD` (agregar filtro `JKMTWEB3 = 1`, quitar lógica de prefijo
  "Escritorio: " y la variable `V_ES_PROCESO_WEB`). Firma de ambos procs sin cambios (mismos
  parámetros de entrada, mismas columnas de salida) -- riesgo MEDIO (cambia solo lógica interna,
  misma firma). Confirmado con `JKMT_DONDE_SE_USA`: el único consumidor de ambos procs es
  `abm/dashboardDocumentacionProcesos` (evento `FORM_onLoad`), ya contemplado arriba -- no aparecen
  otros webservices/browsers/reportes que los usen.
- **Dependencias nuevas**: ninguna (ambos procs ya están linkeados como webservices del
  formulario `dashboardDocumentacionProcesos`, ver `dependencias/dependencias.json`).
