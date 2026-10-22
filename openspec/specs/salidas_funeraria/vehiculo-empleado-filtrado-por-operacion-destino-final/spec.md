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

### Requirement: Función del operador visible junto a vehículo/empleado
En la subquery que arma `VEHICULO_EMPLEADO` dentro del branch `'Cierre'` de
`PROC_GET_SALIDAS_FUN_DIA`, cada par vehículo/empleado SHALL incluir la función del operador
(`FUNCIONES_OPERACIONES_SERV_SEP.DESCRIPCION`, vía `SERVICIOS_SEPELIOS_OPERADORES.COD_FUNCION_OPERACION_SERV_SEP`)
como sufijo del empleado, con el formato `<vehículo> | <empleado> [<función>]`.

El nombre del empleado dentro de ese par SHALL construirse tomando únicamente la primera palabra de
`EMPLEADOS.APELLIDO` seguida de la primera palabra de `EMPLEADOS.NOMBRE` (ej. apellido "DELGADO
GONZALEZ" y nombre "CRISTHIAN NICOLAS" se muestran como "DELGADO CRISTHIAN"), en lugar del campo
completo `EMPLEADOS.APELLIDO_NOMBRE`. Si el operador no tiene empleado asociado, SHALL mostrarse
`'Sin empleado'`.

#### Scenario: Operador con función cargada
- **WHEN** una fila de `SERVICIOS_SEPELIOS_OPERADORES` con `OPERACION = 'Traslado Destino Final'`
  tiene `COD_FUNCION_OPERACION_SERV_SEP` cargado (por ejemplo, la función `'Chofer'`)
- **THEN** el par correspondiente en `VEHICULO_EMPLEADO` muestra el empleado seguido de la función
  entre corchetes (ej. `"Combi 01 | Delgado Cristhian [Chofer]"`)

#### Scenario: Operador sin función cargada
- **WHEN** una fila de `SERVICIOS_SEPELIOS_OPERADORES` con `OPERACION = 'Traslado Destino Final'`
  tiene `COD_FUNCION_OPERACION_SERV_SEP` en `NULL`
- **THEN** el par correspondiente en `VEHICULO_EMPLEADO` muestra vehículo y empleado sin sufijo de
  función (igual que antes de este change), sin provocar error en el `LIST()`

#### Scenario: Servicio con múltiples operadores, algunos con función y otros sin
- **WHEN** un `SERVICIO_SEPELIO` tiene más de un operador con `OPERACION = 'Traslado Destino Final'`,
  y solo algunos tienen `COD_FUNCION_OPERACION_SERV_SEP` cargado
- **THEN** `VEHICULO_EMPLEADO` lista todos los pares separados por `" ; "` como hoy, y solo los
  operadores con función cargada muestran el sufijo `[<función>]`

#### Scenario: Empleado con apellido y nombre compuestos
- **WHEN** un operador incluido en la fila tiene un empleado con `APELLIDO = 'DELGADO GONZALEZ'` y
  `NOMBRE = 'CRISTHIAN NICOLAS'`
- **THEN** el par correspondiente en `VEHICULO_EMPLEADO` muestra el nombre del empleado como
  "Delgado Cristhian"

#### Scenario: Empleado con apellido y nombre de una sola palabra
- **WHEN** un operador incluido en la fila tiene un empleado con `APELLIDO` y `NOMBRE` de una sola
  palabra cada uno
- **THEN** el nombre del empleado se muestra igual que antes, sin truncar nada

#### Scenario: Operador sin empleado asociado
- **WHEN** una fila de `SERVICIOS_SEPELIOS_OPERADORES` con `OPERACION = 'Traslado Destino Final'` no
  tiene empleado asociado (`SSO.COD_EMPLEADO` sin resolver a un `EMPLEADOS` válido)
- **THEN** el par correspondiente en `VEHICULO_EMPLEADO` muestra `'Sin empleado'` en lugar de un
  nombre, igual que antes de este change
