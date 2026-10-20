**Tarea JKmate:** #6088 -- Mostrar lugar de inhumación concatenado al destino en Salidas Funeraria

## Why

En el dashboard de salidas del día de `abm/salidasFuneraria`, la columna DESTINO solo muestra el
nombre de la entidad de destino final (`ENTIDADES.NOMBRE`), sin indicar el lugar de inhumación
específico dentro de esa entidad. El operador que arma el traslado necesita esa información puntual
(`SERVICIO_SEPELIO.COD_LUGAR_INHUMACION` → `LUGARES_INHUMACIONES.DESCRIPCION`) y hoy tiene que
abrir el servicio de sepelio para verla.

## What Changes

- `PROC_GET_SALIDAS_FUN_DIA` concatena a la columna `DESTINO` (branch `'Cierre'`) la descripción del
  lugar de inhumación del servicio, con el formato `"<destino> [<lugar inhumación>]"`, resuelta vía
  `SERVICIO_SEPELIO.COD_LUGAR_INHUMACION` → `LUGARES_INHUMACIONES.DESCRIPCION`.
- Si el servicio no tiene `COD_LUGAR_INHUMACION` cargado, `DESTINO` se mantiene exactamente como hoy
  (sin corchetes vacíos ni espacio residual).
- El branch `'Sin coordinación'` no se toca: sigue devolviendo `DESTINO` nulo, tal como hoy.
- `PROC_GET_SALIDAS_FUN_DIA_INST` **no** se modifica: se evaluó y se descarta (ver Impact) porque su
  columna `DESTINO` no representa el destino final del servicio, sino la sala de origen del traslado
  a instalación -- concatenar el lugar de inhumación ahí sería semánticamente incorrecto.

## Capabilities

### New Capabilities
- `salidas_funeraria/lugar-inhumacion-destino-listado-dia`: define cómo `PROC_GET_SALIDAS_FUN_DIA`
  compone la columna `DESTINO` del listado de salidas del día agregando el lugar de inhumación del
  servicio, cuando está cargado.

### Modified Capabilities
(ninguna -- no cambia el comportamiento de ninguna capability ya documentada; las specs existentes
sobre `DESTINO`/`TIPO_SALIDA` en `salidas_funeraria/` no describen el lugar de inhumación)

## Impact

- **Código/formulario afectado**: `PROC_GET_SALIDAS_FUN_DIA` (procedure de Firebird), consumido por
  `abm/salidasFuneraria` (`1125813951-salidasFuneraria`) vía la grilla/listado del dashboard TV
  (`#salidasFunTV`). No se toca ningún control, evento ni columna de grilla del formulario -- el
  cambio es enteramente en la columna `DESTINO` que ya devuelve el procedure.
- **Tools MCP**: ninguna -- este change no crea ni modifica controles/eventos/columnas de grilla, solo
  el procedure. La compilación (`compilar_y_previsualizar`) no aplica porque no hay cambio de
  estructura de formulario.
- **Cambios de BD**: sí -- `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` (agrega `LEFT JOIN
  LUGARES_INHUMACIONES` y concatena su `DESCRIPCION` a `DESTINO` en el branch `'Cierre'`). Sin
  cambios de esquema (no se crea/altera tabla, vista, trigger ni índice).
- **Dependencias nuevas**: ninguna -- `LUGARES_INHUMACIONES` ya es una tabla existente, no requiere
  declarar nada en `dependencias.json` (esto no es un webservice/browser/reporte).
- **Consumidores existentes** (`JKMT_DONDE_SE_USA('PROC_GET_SALIDAS_FUN_DIA', NULL, NULL, NULL)`):
  `abm/salidasFuneraria` (`FORM_SCRIPTS`, `1125813951-salidasFuneraria`) -- **riesgo MEDIO**: cambia
  solo lógica interna (contenido de `DESTINO`), misma firma (parámetros y columnas de salida
  iguales). La herramienta también listó `abm/salidasFunerariaInstalacion` como consumidor de
  `PROC_GET_SALIDAS_FUN_DIA`, pero es un falso positivo de la búsqueda `CONTAINING`: ese formulario
  invoca `PROC_GET_SALIDAS_FUN_DIA_INST` (que no se modifica en este change), cuyo nombre contiene
  como substring a `PROC_GET_SALIDAS_FUN_DIA` -- confirmado leyendo el DDL de ambos procedures.
- **`PROC_GET_SALIDAS_FUN_DIA_INST`** (usado por `abm/salidasFunerariaInstalacion`,
  `1125813954-salidasFunerariaInstalacion`): evaluado y **descartado** del alcance de este change.
  Su columna `DESTINO` se resuelve contra `SALAS_SEPELIO`/`LOCALIDADES` (la sala de origen del
  traslado a instalación), no contra `ENTIDADES` como en `PROC_GET_SALIDAS_FUN_DIA` -- no es el
  mismo concepto de "destino final" y agregarle el lugar de inhumación ahí no tendría sentido para el
  operador. Se documenta acá para que quede trazable la decisión, sin tarea asociada.
