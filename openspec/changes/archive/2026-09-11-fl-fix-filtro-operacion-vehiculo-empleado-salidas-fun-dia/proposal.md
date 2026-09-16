**Tarea JKmate:** #5981 -- Corregir filtro de operacion en busqueda de operadores - salidasFuneraria

## Why

En el tablero `abm/salidasFuneraria` ("Salidas Funeraria"), la columna "Vehículo / Empleado" de
cada salida muestra los operadores (vehículo + empleado) asignados al servicio en
`SERVICIOS_SEPELIOS_OPERADORES`, pero la subquery que arma ese dato dentro de
`PROC_GET_SALIDAS_FUN_DIA` no filtra por `OPERACION`: si un servicio tiene operadores cargados para
más de una operación (p. ej. "Traslado Terrestre" y "Traslado Destino Final"), el tablero mezcla
vehículos/empleados de operaciones que no son la que corresponde mostrar en esta pantalla,
confundiendo al usuario sobre qué vehículo/chofer efectivamente hace el traslado a destino final.

## What Changes

- La subquery de `VEHICULO_EMPLEADO` dentro de `PROC_GET_SALIDAS_FUN_DIA` -- en el branch `'Cierre'`
  del `UNION ALL` (el branch `'Sin coordinación'` ya devuelve `VEHICULO_EMPLEADO` como `NULL`, no
  aplica) -- agrega `AND SSO.OPERACION = 'Traslado Destino Final'` a su `WHERE`, además del filtro
  ya existente por `SSO.COD_SERVICIO_SEPELIO`.
- Mismos parámetros de entrada (`PFECHA`) y mismas columnas de salida del procedure -- solo cambia
  qué filas entran en el `LIST(...)` de vehículo/empleado.

## Capabilities

### New Capabilities
- `salidas_funeraria/vehiculo-empleado-filtrado-por-operacion-destino-final`: define que la columna
  vehículo/empleado del tablero de salidas solo debe incluir operadores asignados a la operación
  "Traslado Destino Final".

### Modified Capabilities
(ninguna -- las specs existentes de `salidas_funeraria` cubren otro campo, `TIPO_SALIDA`, no
`VEHICULO_EMPLEADO`)

## Impact

- **Código/formulario afectado**: formulario `abm/salidasFuneraria` (`COD_PROCESO_SISTEMA =
  1125813951`), ya checkeado en disco (`JK3-ADA/Forms/1125813951-salidasFuneraria/`). No se toca
  ningún control ni evento del formulario -- el fix es 100% en el stored procedure
  `PROC_GET_SALIDAS_FUN_DIA` que ya está linkeado como webservice del formulario.
- **Tools MCP para el cambio estructural**: ninguna -- no hay controles/columnas de grilla que
  crear o modificar.
- **Cambios de BD**: SÍ -- `ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` es DDL. El script se escribe
  en `db-scripts/salidas_funeraria/pendientes/<nombre>.sql` y requiere confirmación explícita del
  desarrollador antes de aplicarse (no se ejecuta directo).
- **Dependencias nuevas a declarar**: ninguna -- se modifica un procedure ya linkeado
  (`PROC_GET_SALIDAS_FUN_DIA`), no se agrega ningún webservice/browser/reporte nuevo.
- **Impacto en consumidores existentes** (`JKMT_DONDE_SE_USA('PROC_GET_SALIDAS_FUN_DIA', NULL, NULL,
  NULL)`): el único consumidor es el propio formulario `abm/salidasFuneraria` (evento
  `FORM_SCRIPTS`). No hay otros formularios, webservices, browsers ni reportes que dependan de este
  procedure. Riesgo: **MEDIO** (cambia solo lógica interna del `WHERE` de una subquery, misma firma
  de parámetros y columnas de salida).
