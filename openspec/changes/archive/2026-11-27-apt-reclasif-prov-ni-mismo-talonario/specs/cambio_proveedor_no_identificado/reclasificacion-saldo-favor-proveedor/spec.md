# Spec Delta

## MODIFIED Requirements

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
