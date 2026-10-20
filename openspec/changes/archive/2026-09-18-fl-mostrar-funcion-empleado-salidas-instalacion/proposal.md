**Tarea JKmate:** #6051 -- Mostrar función del empleado en salidas de instalación (salidasFunerariaInstalacion)

## Why

En el listado de salidas de instalación (`abm/salidasFunerariaInstalacion`) la columna
vehículo/empleado no muestra qué función cumple cada empleado (chofer, acompañante, etc.), aunque
ese dato ya está cargado en `SERVICIOS_SEPELIOS_OPERADORES.COD_FUNCION_OPERACION_SERV_SEP`. El
mismo problema ya se resolvió para el listado de destino final (`abm/salidasFuneraria`,
`PROC_GET_SALIDAS_FUN_DIA`); falta aplicar el mismo patrón a este otro procedure.

## What Changes

- `PROC_GET_SALIDAS_FUN_DIA_INST` incluye la función del empleado
  (`FUNCIONES_OPERACIONES_SERV_SEP.DESCRIPCION` vía `COD_FUNCION_OPERACION_SERV_SEP`) en la columna
  `VEHICULO_EMPLEADO` que ya concatena vehículo y empleado por cada operador de
  `SERVICIOS_SEPELIOS_OPERADORES` con `OPERACION = 'Traslado Instalacion'`.
- Un operador sin función cargada (`COD_FUNCION_OPERACION_SERV_SEP` NULL) no agrega la función a la
  concatenación ni rompe el listado.
- No cambia ninguna otra columna del listado (`DESTINO`, `OBSERVACIONES_DEST_FINAL`,
  `NOMBRE_COBERTURA`, `NOMBRE_TIPO_SERVICIO`), ni el filtro por `OPERACION = 'Traslado Instalacion'`.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `salidas_funeraria_instalacion/listado-salidas-por-instalacion`: el requirement "Listado de
  salidas del día con instalación como destino" agrega que la función del empleado
  (`FUNCIONES_OPERACIONES_SERV_SEP.DESCRIPCION`) se incluye en la columna vehículo/empleado.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion/` — sin
  cambios de estructura del formulario (misma grilla, misma columna `VEHICULO_EMPLEADO`); el cambio
  es enteramente en el procedure.
- **Tools MCP**: ninguna (no se toca ningún control/columna de grilla, no hace falta
  `crear_control`/`modificar_control`/`*_columna_grilla`).
- **Cambios de BD**: modificación de `PROC_GET_SALIDAS_FUN_DIA_INST` (stored procedure existente)
  para agregar `FUNCIONES_OPERACIONES_SERV_SEP.DESCRIPCION` a la concatenación de
  `VEHICULO_EMPLEADO`. Script a redactar en
  `db-scripts/salidasFunerariaInstalacion/pendientes/` (carpeta ya existente para este mismo
  procedure), pendiente de confirmación explícita del desarrollador antes de ejecutarse.
- **Dependencias nuevas**: ninguna — el webservice `PROC_GET_SALIDAS_FUN_DIA_INST` ya está linkeado
  al formulario, no cambia su firma (mismos parámetros, mismas columnas de salida).
- **Impacto en consumidores existentes** (`JKMT_DONDE_SE_USA('PROC_GET_SALIDAS_FUN_DIA_INST', NULL,
  NULL, NULL)`): un solo consumidor detectado, el propio evento `FORM_SCRIPTS` de
  `abm/salidasFunerariaInstalacion` (el mismo formulario que se está modificando). Riesgo **MEDIO**
  (cambia solo lógica interna del procedure, misma firma: mismos parámetros y mismas columnas de
  salida, solo cambia el contenido de `VEHICULO_EMPLEADO`).
