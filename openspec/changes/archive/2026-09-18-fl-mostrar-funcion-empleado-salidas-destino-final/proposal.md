**Tarea JKmate:** #6050 -- Mostrar función del empleado en salidas de destino final (salidasFuneraria)

## Why

En el listado de salidas de destino final del formulario `salidasFuneraria` se muestra el vehículo y
el empleado asignados a cada traslado, pero no la función que cumple ese empleado (chofer,
acompañante, etc.). La tabla `SERVICIOS_SEPELIOS_OPERADORES` ya guarda esa función
(`COD_FUNCION_OPERACION_SERV_SEP`), pero `PROC_GET_SALIDAS_FUN_DIA` no la incluye en la columna
`VEHICULO_EMPLEADO`, así que el operador no la ve en pantalla.

## What Changes

- `PROC_GET_SALIDAS_FUN_DIA` incluye la función del operador (`FUNCIONES_OPERACIONES_SERV_SEP.DESCRIPCION`
  vía `SERVICIOS_SEPELIOS_OPERADORES.COD_FUNCION_OPERACION_SERV_SEP`) en cada par vehículo/empleado de la
  columna `VEHICULO_EMPLEADO`, con el formato `<vehículo> | <empleado> [<función>]`.
- Un operador sin `COD_FUNCION_OPERACION_SERV_SEP` cargado se muestra igual que hoy, sin el sufijo
  `[<función>]`.
- No cambia el filtro por `OPERACION = 'Traslado Destino Final'` ni el resto de columnas
  (`ORIGEN`, `DESTINO`, `OBSERVACIONES_DEST_FINAL`) — ya cubiertas por otras capabilities.
- El JS de `salidasFuneraria` no requiere cambios: `sfPares`/`sfArmarFilaVehiculos`
  (`1125813951-FORM_SCRIPTS.js`) separan cada par por `" | "` en `auto`/`empleado`; el sufijo de
  función queda dentro del segmento `empleado` y se muestra sin tocar el parseo.

## Capabilities

### Modified Capabilities
- `salidas_funeraria/vehiculo-empleado-filtrado-por-operacion-destino-final`: la columna
  `VEHICULO_EMPLEADO` ahora incluye la función del operador junto a vehículo y empleado (nuevo
  requisito, no cambia el requisito de filtrado por operación ya existente).

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1125813951-salidasFuneraria` (sin cambios de
  código — solo cambia el dato que devuelve el procedure ya consumido por
  `1125813951-FORM_SCRIPTS.js`).
- **Tools MCP**: ninguna (no hay cambio de estructura de formulario/eventos/controles).
- **Cambios de BD**: `ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` (agrega un `LEFT JOIN` a
  `FUNCIONES_OPERACIONES_SERV_SEP` en la subquery de `VEHICULO_EMPLEADO`). Sin cambios de esquema
  (no se crean/alteran tablas).
- **Dependencias nuevas**: ninguna — `PROC_GET_SALIDAS_FUN_DIA` ya está declarado en
  `dependencias/dependencias.json` de `salidasFuneraria`.
- **Consumidores existentes de `PROC_GET_SALIDAS_FUN_DIA`** (verificado con `JKMT_DONDE_SE_USA`):
  - `abm/salidasFuneraria` (riesgo BAJO): es el formulario objetivo de este change; el cambio es
    aditivo dentro del mismo campo `VARCHAR(1000)` y su JS ya soporta el nuevo formato sin cambios
    (ver "What Changes").
  - `abm/salidasFunerariaInstalacion` (sin riesgo real): la coincidencia de `JKMT_DONDE_SE_USA` es
    un falso positivo por búsqueda de texto — ese formulario consume
    `PROC_GET_SALIDAS_FUN_DIA_INST` (un procedure distinto cuyo nombre contiene
    `PROC_GET_SALIDAS_FUN_DIA` como substring), no el procedure que este change modifica. No se
    encontraron otros consumidores.
