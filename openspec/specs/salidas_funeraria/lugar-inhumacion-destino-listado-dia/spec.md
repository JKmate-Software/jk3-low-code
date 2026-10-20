# lugar-inhumacion-destino-listado-dia Specification

## Purpose

Muestra en la columna `DESTINO` del listado de salidas del día (`PROC_GET_SALIDAS_FUN_DIA`) el
lugar de inhumación específico del servicio, cuando está cargado, para que el operador no tenga que
abrir el servicio de sepelio para verlo.

## Requirements

### Requirement: Concatenación del lugar de inhumación en DESTINO

`PROC_GET_SALIDAS_FUN_DIA`, en el branch `TIPO_SALIDA = 'Cierre'`, SHALL concatenar a la columna
`DESTINO` la descripción del lugar de inhumación del servicio (`SERVICIO_SEPELIO.COD_LUGAR_INHUMACION`
→ `LUGARES_INHUMACIONES.DESCRIPCION`) con el formato `"<destino> [<lugar inhumación>]"`, cuando
`COD_LUGAR_INHUMACION` está cargado.

#### Scenario: Servicio con destino y lugar de inhumación cargados
- **WHEN** un `SERVICIO_SEPELIO` retirado desde sala tiene `COD_ENTIDAD_DESTINO` y
  `COD_LUGAR_INHUMACION` cargados
- **THEN** `PROC_GET_SALIDAS_FUN_DIA` devuelve `DESTINO` como
  `"<ENTIDADES.NOMBRE> [<LUGARES_INHUMACIONES.DESCRIPCION>]"`

### Requirement: Sin lugar de inhumación, DESTINO no cambia

`PROC_GET_SALIDAS_FUN_DIA` SHALL devolver `DESTINO` exactamente igual que sin este cambio (sin
corchetes vacíos ni espacio residual) cuando `SERVICIO_SEPELIO.COD_LUGAR_INHUMACION` es nulo,
independientemente de si `COD_ENTIDAD_DESTINO` está cargado.

#### Scenario: Servicio con destino pero sin lugar de inhumación
- **WHEN** un `SERVICIO_SEPELIO` retirado desde sala tiene `COD_ENTIDAD_DESTINO` cargado pero
  `COD_LUGAR_INHUMACION` nulo
- **THEN** `PROC_GET_SALIDAS_FUN_DIA` devuelve `DESTINO` como `"<ENTIDADES.NOMBRE>"`, sin sufijo

#### Scenario: Fila "Sin coordinación" no se ve afectada
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` procesa una fila del branch `TIPO_SALIDA = 'Sin coordinación'`
  (`DESTINO` ya nulo por no tener `COD_SALA`/`COD_ENTIDAD_DESTINO` cargados)
- **THEN** `DESTINO` sigue siendo `NULL`, sin verse afectado por el `COD_LUGAR_INHUMACION` del
  servicio
