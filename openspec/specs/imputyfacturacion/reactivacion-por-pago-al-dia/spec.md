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

Reactivar SHALL ser: `COD_ESTADO_DEUDA` = valor de la macro `ESTREACDES`, `FECHA_BAJA = NULL` y
`COD_USUARIO_BAJA = NULL` en `CONFIG_CUOTAS_PERIODICAS`. No SHALL modificar `CONTRATOS_SS`, otras fechas de baja, las
cuotas ni `MENSAJES_CLIENTES`.

#### Scenario: Vencimiento 1 que queda al día
- **WHEN** en Plenitud se cobran en Imputación y Facturación las cuotas 10, 11 y 12 de la configuración 476844
  (estado 2008, Vencimiento 1 con `REACTIVA_AL_DIA = 1`) y no le quedan otras cuotas vencidas impagas
- **THEN** la configuración queda con `COD_ESTADO_DEUDA = 1`, `FECHA_BAJA` y `COD_USUARIO_BAJA` en `NULL`, y el cobro
  se graba igual que hoy

#### Scenario: Cobro parcial
- **WHEN** se cobra solo una parte de las cuotas vencidas, o una cuota queda con un pago parcial pendiente (por ejemplo,
  sin cubrir gastos o punitorio)
- **THEN** la configuración sigue en su estado de baja y con su `FECHA_BAJA`

#### Scenario: Vencimiento sin la marca
- **WHEN** se cobran todas las cuotas vencidas de un titular retirado de Vencimiento 2 o 3 (`REACTIVA_AL_DIA = 0`)
- **THEN** el cobro se graba y la configuración sigue en su estado de baja

#### Scenario: Estado activo
- **WHEN** se cobra una configuración cuyo estado no figura en `ESTREACORI`
- **THEN** no se modifica la configuración

#### Scenario: Sin cuotas generadas después de la baja
- **WHEN** el titular retirado de Vencimiento 1 o 4 no tiene cuotas generadas posteriores a la baja y se cobran todas las
  vencidas que tenía
- **THEN** se reactiva

#### Scenario: Macro de destino sin configurar
- **WHEN** `ESTREACDES` no existe o no apunta a un `ESTADOS_DEUDAS` con `ACTIVA = 1`
- **THEN** no se reactiva ninguna configuración y el cobro se graba igual, sin error

#### Scenario: Corrida rechazada
- **WHEN** `PROC_PROCESAR_PAGOS_YF` sale con `RESULTADO = 0` (por ejemplo, por la validación del total del movimiento
  de fondos)
- **THEN** no se reactiva ninguna configuración

#### Scenario: Pagos masivos
- **WHEN** las cuotas de un titular retirado se cobran por un proceso que no usa `PROC_PROCESAR_PAGOS_YF`
- **THEN** no se reactiva
