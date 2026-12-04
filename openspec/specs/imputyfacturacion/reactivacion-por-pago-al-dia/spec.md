# imputyfacturacion/reactivacion-por-pago-al-dia Specification

## Purpose

Reactivar automáticamente, al cobrar en Imputación y Facturación (`abm/imputyfacturacion`), al titular dado de baja que
queda al día con sus cuotas, cuando su tipo de vencimiento lo permite.

## Requirements

### Requirement: Reactivación del titular que queda al día
Cuando `PROC_PROCESAR_PAGOS_YF` termina una corrida con `RESULTADO = 1`, SHALL evaluar cada `CONFIG_CUOTAS_PERIODICAS`
cobrada en la corrida (filas de `SEMI_PAGOS_MOSTRADOR` con `SELECCION = 1`, la `COD_TRANSACCION` de la corrida y
`TABLA = 'CUOTAS_PERIODICAS'`) y, en la misma transacción, reactivarla si se cumplen las tres condiciones:
1. su `COD_ESTADO_DEUDA` figura en la macro `ESTREACORI`;
2. el `TIPOS_VENCIMIENTOS` de su `CONTRATOS_SS` tiene `REACTIVA_AL_DIA = 1`;
3. no le queda ninguna cuota en `CUOTAS_PERIODICAS` con `FECHA_VENCIMIENTO <= FECHA` (fecha de la corrida),
   `FECHA_PAGO IS NULL`, `FECHA_RENDICION IS NULL` y `ANULADO <> 1`, sin contar las que vencen antes de
   `SUSPENDIDO_HASTA`.

Reactivar SHALL ser, en la misma transacción:
- en `CONFIG_CUOTAS_PERIODICAS`: `COD_ESTADO_DEUDA` = valor de la macro `ESTREACDES`, `FECHA_BAJA = NULL` y
  `COD_USUARIO_BAJA = NULL`;
- en `CONFIG_CUOTA_PER_CLIENTES`, para los integrantes de esa configuración cuya `CAST(FECHA_SALIDA AS DATE)` es igual
  a la `FECHA_BAJA` que tenía la configuración antes de reactivarla: `FECHA_SALIDA = NULL`, `COD_MOTIVO_SALIDA = NULL`,
  `COD_USUARIO_BAJA = NULL` y `FECHA_HORA_BAJA = NULL`.

Los integrantes con otra `FECHA_SALIDA` (o sin ella) SHALL quedar sin cambios. No SHALL modificar `CONTRATOS_SS`, las
cuotas ni `MENSAJES_CLIENTES`, ni registrar la reactivación en `REACTIVACIONES_SOLICITUDES` y sus tablas de detalle.

#### Scenario: Vencimiento 1 que queda al día
- **WHEN** en Plenitud se cobran en Imputación y Facturación las cuotas 10, 11 y 12 de la configuración 476844
  (estado 2008, Vencimiento 1 con `REACTIVA_AL_DIA = 1`) y no le quedan otras cuotas vencidas impagas
- **THEN** la configuración queda con `COD_ESTADO_DEUDA = 1`, `FECHA_BAJA` y `COD_USUARIO_BAJA` en `NULL`, y el cobro
  se graba igual que hoy

#### Scenario: Integrantes que salieron con la baja
- **WHEN** en `plenitud-test` se cobran en Imputación y Facturación todas las cuotas vencidas de la configuración
  681263 (estado 5000, Vencimiento 1, `FECHA_BAJA` 15/09/2026) y sus 4 integrantes tienen `FECHA_SALIDA` 15/09/2026
- **THEN** la configuración queda en estado 1 y los 4 integrantes quedan con `FECHA_SALIDA`, `COD_MOTIVO_SALIDA`,
  `COD_USUARIO_BAJA` y `FECHA_HORA_BAJA` en `NULL`, y la búsqueda por solicitud del browser
  `CONSULTA_CO_TITULAR_FILTRO` con `SOLO_ACTIVO = 1` los devuelve

#### Scenario: Integrante que salió antes de la baja
- **WHEN** se reactiva una configuración y uno de sus integrantes tiene una `FECHA_SALIDA` anterior a la `FECHA_BAJA`
  de la configuración
- **THEN** ese integrante conserva su `FECHA_SALIDA`, `COD_MOTIVO_SALIDA`, `COD_USUARIO_BAJA` y `FECHA_HORA_BAJA`, y
  los integrantes cuya `FECHA_SALIDA` coincide con la `FECHA_BAJA` se reactivan

#### Scenario: Cobro parcial
- **WHEN** se cobra solo una parte de las cuotas vencidas, o una cuota queda con un pago parcial pendiente (por ejemplo,
  sin cubrir gastos o punitorio)
- **THEN** la configuración sigue en su estado de baja y con su `FECHA_BAJA`, y sus integrantes conservan su
  `FECHA_SALIDA`

#### Scenario: Vencimiento sin la marca
- **WHEN** se cobran todas las cuotas vencidas de un titular retirado de Vencimiento 2 o 3 (`REACTIVA_AL_DIA = 0`)
- **THEN** el cobro se graba y la configuración sigue en su estado de baja, con sus integrantes sin cambios

#### Scenario: Estado activo
- **WHEN** se cobra una configuración cuyo estado no figura en `ESTREACORI` (por ejemplo, la 564602 de Plenitud, ya
  reactivada a mano en cabecera)
- **THEN** no se modifican la configuración ni sus integrantes

#### Scenario: Sin cuotas generadas después de la baja
- **WHEN** el titular retirado de Vencimiento 1 o 4 no tiene cuotas generadas posteriores a la baja y se cobran todas las
  vencidas que tenía
- **THEN** se reactiva, junto con los integrantes que salieron con la baja

#### Scenario: Macro de destino sin configurar
- **WHEN** `ESTREACDES` no existe o no apunta a un `ESTADOS_DEUDAS` con `ACTIVA = 1`
- **THEN** no se reactiva ninguna configuración ni integrante y el cobro se graba igual, sin error

#### Scenario: Corrida rechazada
- **WHEN** `PROC_PROCESAR_PAGOS_YF` sale con `RESULTADO = 0` (por ejemplo, por la validación del total del movimiento
  de fondos)
- **THEN** no se reactiva ninguna configuración ni integrante

#### Scenario: Pagos masivos
- **WHEN** las cuotas de un titular retirado se cobran por un proceso que no usa `PROC_PROCESAR_PAGOS_YF`
- **THEN** no se reactiva
