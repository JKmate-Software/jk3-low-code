## ADDED Requirements

### Requirement: Función del operador visible junto a vehículo/empleado
En la subquery que arma `VEHICULO_EMPLEADO` dentro del branch `'Cierre'` de
`PROC_GET_SALIDAS_FUN_DIA`, cada par vehículo/empleado SHALL incluir la función del operador
(`FUNCIONES_OPERACIONES_SERV_SEP.DESCRIPCION`, vía `SERVICIOS_SEPELIOS_OPERADORES.COD_FUNCION_OPERACION_SERV_SEP`)
como sufijo del empleado, con el formato `<vehículo> | <empleado> [<función>]`.

#### Scenario: Operador con función cargada
- **WHEN** una fila de `SERVICIOS_SEPELIOS_OPERADORES` con `OPERACION = 'Traslado Destino Final'`
  tiene `COD_FUNCION_OPERACION_SERV_SEP` cargado (por ejemplo, la función `'Chofer'`)
- **THEN** el par correspondiente en `VEHICULO_EMPLEADO` muestra el empleado seguido de la función
  entre corchetes (ej. `"Combi 01 | Juan Perez [Chofer]"`)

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
