# reclasificacion-saldo-favor-proveedor Specification

## Purpose

Permite pasar los anticipos (saldos a favor) cargados al proveedor no identificado al proveedor real,
dejando un comprobante contable de reclasificación por cada anticipo y un anticipo nuevo para el
proveedor real.

## Requirements

### Requirement: Proveedor no identificado configurable por macro
El proveedor no identificado MUST ser el `COD_PROVEEDOR` cargado en `VALOR_ENTERO` de la macro
`PROVNOIDEN` de `CONFIGURACION_GENERAL`. Si la macro no tiene valor, el formulario
`cambio_proveedor_no_identificado` y `PROC_INS_RECLASIF_SALDO_PROV` MUST avisar que falta configurarla.

#### Scenario: Macro sin configurar
- **WHEN** `PROVNOIDEN` no tiene `VALOR_ENTERO` y el usuario abre el formulario
- **THEN** se muestra "Falta configurar el proveedor no identificado (macro PROVNOIDEN)" y la grilla de
  saldos queda vacía

### Requirement: Listado de saldos del proveedor no identificado
El formulario SHALL mostrar en una grilla con selección múltiple los `SALDOS_A_FAVOR_PROV` del proveedor
no identificado con `SALDO > 0`, sin `COD_MOVIMIENTO_FONDO_DEV` y originados en un movimiento de fondos
no revertido, con fecha, comprobante, concepto, monto y saldo (webservice `PROC_LIST_SALDOS_PROV_NO_IDENT`).

#### Scenario: Saldos disponibles
- **WHEN** el proveedor no identificado tiene dos pagos con saldo y uno ya reclasificado
- **THEN** la grilla muestra solo los dos pagos con saldo

### Requirement: Datos de la reclasificación
Para reclasificar, el usuario MUST elegir al menos un saldo, un proveedor real distinto del no
identificado (browser `PROC_GET_PROVEEDORES_X_NOM_JK3`) y una fecha fuera de período cerrado para la
empresa del tipo de comprobante de cada pago original. El formulario no pide tipo de comprobante ni
talonario. Si falta alguno de los datos, se avisa y no se graba nada.

#### Scenario: Proveedor real igual al no identificado
- **WHEN** el usuario elige como proveedor real al mismo proveedor no identificado y presiona Reclasificar
- **THEN** se muestra "El proveedor real no puede ser el proveedor no identificado" y no se graba nada

#### Scenario: Sin talonario
- **WHEN** el usuario abre el formulario `cambio_proveedor_no_identificado`, elige saldo, proveedor real y
  fecha, y presiona `BTN_RECLASIFICAR`
- **THEN** no se muestran los controles `ddlTipCom` ni `ddlTal`, no se pide talonario y se llama a
  `PROC_INS_RECLASIF_SALDO_PROV` sin `P_COD_TIPO_COMPROBANTE` ni `P_COD_TALONARIO`

#### Scenario: Fecha en período cerrado
- **WHEN** la fecha elegida está en un período cerrado de `MOD_COMPRA` para la empresa del tipo de
  comprobante de alguno de los pagos elegidos
- **THEN** se muestra "La fecha está en un periodo cerrado" y no se graba nada

### Requirement: Un movimiento de reclasificación por cada saldo
Por cada saldo elegido, `PROC_INS_RECLASIF_SALDO_PROV` MUST crear un movimiento en `MOVIMIENTOS_FONDOS`
con el mismo `COD_TIPO_COMPROBANTE` y `COD_TALONARIO` que el movimiento del pago original y un número de
comprobante nuevo de ese talonario, `COD_PROVEEDOR` igual al proveedor real, `TOTAL` igual al saldo y
`COD_MOVIMIENTO_FONDO_REF` igual al movimiento del pago original. Si el pago original no tiene tipo y
talonario válidos, no se graba nada.

#### Scenario: Reclasificar tres saldos
- **WHEN** el usuario elige tres saldos y reclasifica
- **THEN** se crean tres movimientos, cada uno con el tipo de comprobante y el talonario de su pago
  original, con su número de comprobante nuevo de ese talonario y vinculado a su pago original por
  `COD_MOVIMIENTO_FONDO_REF`

#### Scenario: Pago original de Anticipo a Proveedores
- **WHEN** se reclasifica el saldo del pago `X-0000-00000508` (tipo 10692 `Anticipo a Proveedores`,
  talonario 10535)
- **THEN** el movimiento nuevo tiene `COD_TIPO_COMPROBANTE` 10692, `COD_TALONARIO` 10535 y el siguiente
  número libre de ese talonario, distinto de `X-0000-00000508`

#### Scenario: Pago original sin talonario
- **WHEN** uno de los saldos elegidos viene de un movimiento sin `COD_TALONARIO`, o cuyo talonario no
  corresponde a su tipo de comprobante en `TALONARIOS_TIPOS_COMPROBANTES`
- **THEN** se muestra "El pago <comprobante> no tiene un tipo de comprobante y talonario válidos para
  generar la reclasificación" y no se crea ningún movimiento

### Requirement: Asiento con la misma cuenta de anticipo
Cada movimiento de reclasificación MUST tener en `DET_MOVIMIENTOS_FONDOS`, por cada cuenta del DEBE del
pago original, un renglón DEBE con `COD_PROVEEDOR` del proveedor real y uno HABER con `COD_PROVEEDOR`
del no identificado, ambos en esa cuenta y por el saldo prorrateado como el pago original.

#### Scenario: Pago original con una cuenta de anticipo
- **WHEN** el pago original tiene un solo renglón DEBE en la cuenta 4284 y saldo 28.042
- **THEN** el movimiento de reclasificación tiene DEBE 4284 por 28.042 (proveedor real) y HABER 4284 por
  28.042 (proveedor no identificado), y el movimiento cuadra

### Requirement: Traspaso del saldo al proveedor real
Al reclasificar un saldo, el saldo del proveedor no identificado MUST quedar con `SALDO = 0` y
`COD_MOVIMIENTO_FONDO_DEV` igual al movimiento de reclasificación, y MUST crearse un `SALDOS_A_FAVOR_PROV`
del proveedor real con `MONTO` y `SALDO` iguales al saldo reclasificado y `COD_MOVIMIENTO_FONDO` igual a
ese movimiento.

#### Scenario: El anticipo queda disponible para el proveedor real
- **WHEN** se reclasifica un saldo de 34.940 al proveedor real
- **THEN** `PROC_GET_SALDOS_A_FAVOR_PROV` del proveedor real devuelve un saldo de 34.940 y el del proveedor
  no identificado ya no lo devuelve

### Requirement: Reclasificación reversible por la caja que la generó
Cada movimiento de reclasificación MUST quedar registrado con el usuario de caja de quien reclasifica
(`MOVIMIENTOS_FONDOS.COD_USUARIO`), de modo que esa misma caja pueda revertirlo desde
`RevertirMovimientosFondos`.

#### Scenario: Revertir una reclasificación sin aplicar
- **WHEN** la caja que reclasificó un saldo revierte ese movimiento antes de imputar el anticipo
- **THEN** el saldo del proveedor no identificado vuelve a su importe original y el anticipo del proveedor
  real desaparece

### Requirement: Reclasificación atómica
`PROC_INS_RECLASIF_SALDO_PROV` MUST grabar todos los saldos elegidos o ninguno: si un saldo deja de estar
disponible (ya reclasificado, devuelto o sin saldo) devuelve `RESULTADO` 0 con el comprobante en el
mensaje y no graba nada.

#### Scenario: Saldo reclasificado por otro usuario
- **WHEN** entre la consulta y la grabación otro usuario reclasificó uno de los saldos elegidos
- **THEN** se muestra que ese saldo ya no está disponible, no se crea ningún movimiento y la grilla se
  vuelve a consultar

### Requirement: Confirmación y resultado
El formulario SHALL pedir confirmación antes de grabar, mostrar con `BSAlert` cualquier error
(`MENSAJE_ERROR` o falla del webservice) y, si sale bien, informar cuántos comprobantes se generaron y
volver a consultar la grilla.

#### Scenario: Reclasificación exitosa
- **WHEN** el usuario confirma la reclasificación de dos saldos y el SP devuelve `RESULTADO` 1
- **THEN** se informa "Se generaron 2 comprobantes de reclasificación" y la grilla ya no muestra esos saldos
