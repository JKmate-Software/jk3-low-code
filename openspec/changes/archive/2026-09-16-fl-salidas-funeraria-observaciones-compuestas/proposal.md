**Tarea JKmate:** #6024 -- Componer campo Observaciones en salidasFuneraria (Coronas/Minibus/Obs)

## Why

En el listado TV `abm/salidasFuneraria` (`#salidasFunTV`), la fila de observaciones que aparece
debajo de cada servicio muestra únicamente `SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL`. Quien opera
el destino final necesita también saber, de un vistazo, la cantidad de coronas y si el servicio usa
minibus, sin tener que abrir el registro del servicio en otra pantalla.

## What Changes

- `PROC_GET_SALIDAS_FUN_DIA` cambia el `SELECT` de su columna de salida `OBSERVACIONES_DEST_FINAL`
  (en ambos branches del `UNION ALL`, Cierre y Sin coordinación) para que devuelva el texto ya
  compuesto `"Coronas: xx | Utiliza minibus: Si/No | Obs: <texto>"`, armado a partir de
  `SERVICIO_SEPELIO.CANTIDAD_CORONAS` (`xx`, 0 si es nulo), `SERVICIO_SEPELIO.UTILIZA_MINIBUS`
  (`Si/No`, No si es nulo) y `SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL` (`<texto>`, puede quedar
  vacío). No se agregan columnas de salida nuevas al procedure.
- El JS del formulario (`sfArmarFilaObservaciones`, evento `eventos/1125813951-FORM_SCRIPTS.js`) no
  cambia: sigue envolviendo tal cual el valor de `OBSERVACIONES_DEST_FINAL` que le llega en el div
  `sf-observaciones`.
- La fila compuesta se muestra siempre (antes solo aparecía si había observación de texto), porque
  `OBSERVACIONES_DEST_FINAL` ahora siempre viene con contenido.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `salidas_funeraria/observaciones-destino-final-listado-dia`: la fila adicional de observaciones ya
  no muestra solo el texto libre de `OBSERVACIONES_DEST_FINAL` — ahora el procedure devuelve ese
  mismo campo ya compuesto con cantidad de coronas, uso de minibus y la observación de destino final
  en un único texto, y la fila aparece siempre (no solo cuando hay observación cargada).

## Impact

- **Código/formulario afectado**: ninguno — el control HTMLBOX `#salidasFunTV`
  (COD_PROCESO_SISTEMA_CONTROL `11258207`) y el evento `FORM_SCRIPTS`
  (`eventos/1125813951-FORM_SCRIPTS.js`) del formulario `abm/salidasFuneraria` no se modifican.
- **Tools MCP**: ninguna.
- **Cambios de BD**: sí — `PROC_GET_SALIDAS_FUN_DIA` (procedure existente) cambia el `SELECT` de su
  columna de salida `OBSERVACIONES_DEST_FINAL` (mismo nombre y tipo, `BLOB SUB_TYPE TEXT`) para
  devolver el texto ya compuesto, usando `SERVICIO_SEPELIO.CANTIDAD_CORONAS` y
  `SERVICIO_SEPELIO.UTILIZA_MINIBUS` (ambas ya existentes en la tabla) como datos internos del
  `SELECT` — no se agrega ninguna columna nueva al `RETURNS` del procedure.
- **Dependencias nuevas a declarar**: ninguna (el webservice `PROC_GET_SALIDAS_FUN_DIA` ya está
  linkeado al formulario).
- **Consumidores existentes de `PROC_GET_SALIDAS_FUN_DIA`**: `abm/salidasFunerariaInstalacion` NO es
  consumidor de este procedure — llama a `PROC_GET_SALIDAS_FUN_DIA_INST` (procedure distinto,
  confirmado en `eventos/1125813954-FORM_SCRIPTS.js:123`). El match inicial de `JKMT_DONDE_SE_USA`
  para ese formulario era un falso positivo (`CONTAINING` sobre el substring
  `PROC_GET_SALIDAS_FUN_DIA` dentro de `PROC_GET_SALIDAS_FUN_DIA_INST`). No se identificó ningún otro
  consumidor de `PROC_GET_SALIDAS_FUN_DIA` fuera de `abm/salidasFuneraria`.
