**Tarea JKmate:** #6055 -- Excluir servicios con tipo servicio 25 o 31 en salidasFunerariaInstalacion

## Why

El cliente pidió que los servicios con tipo de servicio 25 o 31 queden fuera del listado de
`abm/salidasFunerariaInstalacion` por una particularidad puntual de su operatoria — no es una regla
de negocio general, es una exclusión ad-hoc.

## What Changes

- `PROC_GET_SALIDAS_FUN_DIA_INST` deja de incluir en su resultado los `SERVICIO_SEPELIO` cuyo
  `COD_TIPO_SERVICIO` sea 25 o 31, en ambas ramas del listado (Instalación y Sin coordinación).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `salidas_funeraria_instalacion/listado-salidas-por-instalacion`: agrega la exclusión de servicios
  con `COD_TIPO_SERVICIO` 25 o 31 al listado que ya arma `PROC_GET_SALIDAS_FUN_DIA_INST`.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion/` (formulario
  `abm/salidasFunerariaInstalacion`), sin cambios de controles ni eventos — el cambio es íntegro al
  procedure.
- **Tools MCP**: ninguna (no hay cambio de estructura de formulario).
- **Cambios de BD**: sí — `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA_INST` agregando
  `AND S.COD_TIPO_SERVICIO NOT IN (25, 31)` a la condición `WHERE` de cada una de las dos ramas
  (`UNION ALL`) del procedure. Mismos parámetros de entrada (`PFECHA`) y mismos campos de salida que
  hoy — solo cambia la lógica interna del filtro.
- **Dependencias nuevas**: ninguna.
- **Consumidores existentes** (`JKMT_DONDE_SE_USA('PROC_GET_SALIDAS_FUN_DIA_INST', NULL, NULL, NULL)`):
  el único consumidor es el propio formulario `abm/salidasFunerariaInstalacion` (evento `FORM_SCRIPTS`
  y una referencia adicional sin función asociada) — riesgo MEDIO (cambia solo lógica interna, misma
  firma de parámetros y campos de resultado), sin impacto en otros formularios/webservices/reportes.
