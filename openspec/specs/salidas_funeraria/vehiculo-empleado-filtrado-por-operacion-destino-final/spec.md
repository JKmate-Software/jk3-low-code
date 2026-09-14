# vehiculo-empleado-filtrado-por-operacion-destino-final Specification

## Purpose

Define que la columna vehículo/empleado que arma `PROC_GET_SALIDAS_FUN_DIA` para el tablero de
salidas de destino final solo incluya operadores asignados a la operación "Traslado Destino Final",
no operadores de otras operaciones cargadas para el mismo servicio.

## Requirements

### Requirement: Vehículo/empleado filtrado por operación "Traslado Destino Final"
En el branch `'Cierre'` de `PROC_GET_SALIDAS_FUN_DIA`, la subquery que arma `VEHICULO_EMPLEADO`
SHALL incluir únicamente las filas de `SERVICIOS_SEPELIOS_OPERADORES` cuyo `OPERACION` sea
`'Traslado Destino Final'`, además de pertenecer al mismo `COD_SERVICIO_SEPELIO`.

#### Scenario: Servicio con operadores de una sola operación
- **WHEN** un `SERVICIO_SEPELIO` tiene operadores cargados en `SERVICIOS_SEPELIOS_OPERADORES` solo
  con `OPERACION = 'Traslado Destino Final'`
- **THEN** `PROC_GET_SALIDAS_FUN_DIA` devuelve ese servicio con `VEHICULO_EMPLEADO` listando todos
  esos operadores, igual que hoy

#### Scenario: Servicio con operadores de múltiples operaciones
- **WHEN** un `SERVICIO_SEPELIO` tiene operadores cargados tanto con `OPERACION = 'Traslado Destino
  Final'` como con otra `OPERACION` distinta (por ejemplo `'Traslado Terrestre'`)
- **THEN** `VEHICULO_EMPLEADO` en la fila devuelta por `PROC_GET_SALIDAS_FUN_DIA` incluye solo a los
  operadores con `OPERACION = 'Traslado Destino Final'`
- **AND** ningún vehículo/empleado de la otra operación aparece en el resultado

#### Scenario: Servicio sin operadores de "Traslado Destino Final"
- **WHEN** un `SERVICIO_SEPELIO` tiene operadores cargados únicamente con `OPERACION` distinta de
  `'Traslado Destino Final'`
- **THEN** `VEHICULO_EMPLEADO` en la fila devuelta es una lista vacía (equivalente al caso "Sin
  auto"/"Sin empleado" para ningún operador), no los operadores de la otra operación
