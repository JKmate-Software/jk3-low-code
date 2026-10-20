## Purpose

Define las categorías que devuelve `PROC_GET_SALIDAS_FUN_DIA` para el dashboard de salidas de
destino final: el SP deja de traer instalación, la etiqueta pasa a "Cierre", y se agrega "Sin
coordinación" para servicios de hoy/futuros sin ninguna coordinación cargada.

## Requirements

### Requirement: Etiqueta "Cierre" para salidas retiradas desde sala
`PROC_GET_SALIDAS_FUN_DIA`, en el branch de salidas retiradas desde sala (`SE.COD_CREMACION IS
NULL AND SE.COD_INHUMACION IS NULL`), SHALL devolver `TIPO_SALIDA = 'Cierre'` para toda fila de ese
branch, sin ninguna condición sobre el destino de la salida.

#### Scenario: Cualquier salida retirada desde sala
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` procesa una salida retirada desde sala (sin cremación ni
  inhumación asociada)
- **THEN** la fila devuelta tiene `TIPO_SALIDA = 'Cierre'`, sin importar cuál sea la entidad de
  `COD_ENTIDAD_DESTINO`

### Requirement: El SP no devuelve salidas de instalación
`PROC_GET_SALIDAS_FUN_DIA` SHALL dejar de incluir el branch de salidas de instalación (retiros por
`FECHA_HORA_RETIRO_INSTAL`) -- ese universo pasa a una pantalla separada (fuera de este change).

#### Scenario: Existe una salida de instalación para la fecha consultada
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` se ejecuta para una fecha con una salida de instalación
  cargada (`FECHA_HORA_RETIRO_INSTAL` no nulo, igual a la fecha consultada)
- **THEN** esa fila no aparece en el resultado del SP

### Requirement: Categoría "Sin coordinación" para servicios sin sala ni destino
`PROC_GET_SALIDAS_FUN_DIA` SHALL devolver, con `TIPO_SALIDA = 'Sin coordinación'`, toda fila de
`SERVICIO_SEPELIO` cuya `FECHA` sea hoy o futura (`FECHA >= CURRENT_DATE`) y que no tenga `COD_SALA`
ni `COD_ENTIDAD_DESTINO` cargados, sin cremación ni inhumación asociada. Esta categoría no depende
de `:PFECHA` -- se calcula siempre contra la fecha real del día, sin importar qué día se esté
consultando.

#### Scenario: Servicio de hoy sin ninguna coordinación cargada
- **WHEN** existe un `SERVICIO_SEPELIO` con `FECHA` de hoy, `COD_SALA IS NULL` y
  `COD_ENTIDAD_DESTINO IS NULL`, sin cremación ni inhumación asociada
- **THEN** `PROC_GET_SALIDAS_FUN_DIA` devuelve esa fila con `TIPO_SALIDA = 'Sin coordinación'`,
  cualquiera sea el `:PFECHA` consultado

#### Scenario: Servicio con solo una de las dos coordinaciones cargada
- **WHEN** existe un `SERVICIO_SEPELIO` de hoy o futuro con `COD_SALA` cargado pero
  `COD_ENTIDAD_DESTINO IS NULL` (o viceversa)
- **THEN** ese servicio NO entra en la categoría `'Sin coordinación'` -- sigue el comportamiento
  normal de los demás branches del SP

### Requirement: TIPO_SALIDA sin padding de espacios
`PROC_GET_SALIDAS_FUN_DIA` SHALL devolver `TIPO_SALIDA` sin espacios de relleno (padding) al final
del valor, en ninguna de las dos ramas del `UNION ALL` -- el valor recibido por el cliente SHALL ser
exactamente `Cierre` o exactamente `Sin coordinación`, sin caracteres extra, para que una comparación
estricta de string (`=== 'Cierre'`) en el consumidor coincida.

#### Scenario: Rama de salidas retiradas desde sala
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` procesa una salida retirada desde sala (branch `Cierre`)
- **THEN** el `TIPO_SALIDA` devuelto es exactamente `Cierre` (6 caracteres), sin espacios de relleno

#### Scenario: Rama de servicios sin coordinación
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` procesa un servicio de la categoría `Sin coordinación`
- **THEN** el `TIPO_SALIDA` devuelto es exactamente `Sin coordinación` (16 caracteres), sin espacios
  de relleno adicionales
