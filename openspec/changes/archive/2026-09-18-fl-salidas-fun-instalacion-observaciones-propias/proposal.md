**Tarea JKmate:** #6056 -- Corregir observaciones mostradas en salidasFunerariaInstalacion (usa destino final)

## Why

El listado del formulario `abm/salidasFunerariaInstalacion` muestra, debajo de cada fila, las
observaciones de destino final del servicio (`SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL`) en lugar
de las observaciones propias de la etapa de instalación (`SERVICIO_SEPELIO.OBSERVA_INST_SERV`). El
procedure `PROC_GET_SALIDAS_FUN_DIA_INST` toma la columna equivocada en ambos branches del
`UNION ALL`, por lo que el operador de instalación ve una instrucción que no corresponde a su etapa.

## What Changes

- `PROC_GET_SALIDAS_FUN_DIA_INST` pasa a devolver `SERVICIO_SEPELIO.OBSERVA_INST_SERV` (en vez de
  `OBSERVACIONES_DEST_FINAL`) en ambos branches del `UNION ALL` ("Instalación" y "Sin coordinación").
- No se compone el valor (no se le agrega prefijo de coronas/minibus como hace
  `PROC_GET_SALIDAS_FUN_DIA`): se expone tal cual viene de `OBSERVA_INST_SERV`, igual que hoy se
  expone `OBSERVACIONES_DEST_FINAL` tal cual.
- El resto de las columnas del procedure (hora, extinto, vehículo/empleado, destino, cobertura, tipo
  de servicio) no cambia.

## Capabilities

### New Capabilities
- `salidas_funeraria_instalacion/observaciones-instalacion-listado-dia`: fila de observaciones de
  instalación por servicio en el listado de `abm/salidasFunerariaInstalacion`, análoga a
  `salidas_funeraria/observaciones-destino-final-listado-dia` pero con el campo propio de
  instalación (`OBSERVA_INST_SERV`) en vez del de destino final. Esta fila ya existe en pantalla
  (`sfArmarFilaObservaciones` en `eventos/1125813954-FORM_SCRIPTS.js`) pero nunca quedó documentada
  como capability -- se especifica ahora junto con la corrección del campo fuente.

### Modified Capabilities
(ninguna -- `salidas_funeraria_instalacion/listado-salidas-por-instalacion` no cambia sus
requisitos: sus columnas documentadas -- hora, extinto, vehículo/empleado, destino, cobertura, tipo
de servicio -- no incluyen observaciones y siguen igual.)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion`. No se
  necesita ningún cambio de control/evento en el formulario -- `sfArmarFilaObservaciones` ya maneja
  el valor vacío/nulo sin romper el listado; solo cambia el dato que le llega desde el webservice.
- **Tools MCP para el cambio estructural**: ninguna -- el webservice `PROC_GET_SALIDAS_FUN_DIA_INST`
  ya está creado y linkeado (ver `dependencias/webservices/PROC_GET_SALIDAS_FUN_DIA_INST.md`); no
  cambia su firma (mismos parámetros y columnas de salida, mismo nombre `OBSERVACIONES_DEST_FINAL`
  como alias de columna), solo cambia el origen del dato dentro del procedure.
- **Cambios de BD**: modificación de `PROC_GET_SALIDAS_FUN_DIA_INST` (reemplazar
  `S.OBSERVACIONES_DEST_FINAL` por `S.OBSERVA_INST_SERV` en ambos `SELECT` del `UNION ALL`). Script
  SQL en `db-scripts/salidasFunerariaInstalacion/pendientes/`, no se ejecuta directo -- misma
  carpeta física ya usada por los 7 scripts previos de este mismo procedure (aplicados el
  15/16/17/18 de septiembre 2026).
- **Dependencias nuevas a declarar**: ninguna -- no se agrega ni renombra ningún webservice/browser/
  reporte.
- **Consumidores existentes** (`JKMT_DONDE_SE_USA('PROC_GET_SALIDAS_FUN_DIA_INST', NULL, NULL,
  NULL)`): un único consumidor, `abm/salidasFunerariaInstalacion` (webservice
  `PROC_GET_SALIDAS_FUN_DIA_INST` linkeado al formulario y usado en su evento `FORM_SCRIPTS`).
  Riesgo **MEDIO**: el cambio solo altera lógica interna (origen del dato de una columna existente),
  misma firma -- mismos parámetros de entrada y mismas columnas de salida (nombre, orden y tipo sin
  cambios).
