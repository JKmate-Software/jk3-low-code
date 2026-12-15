# pasivos-pendientes-pago Specification

## Purpose

Define qué renglones de cuentas pasivas (`CUENTAS_FONDOS.GENERA_PAGO_PASIVO = 1`) lista `PROC_LLENAR_SEMI_PAGOS_PASIVO` como pendientes de pago en `abm/pagoserviciosfinancieros`, y por qué importe, para que el total coincida con el saldo contable de la cuenta.

## Requirements

### Requirement: Excluir movimientos revertidos del pendiente
`PROC_LLENAR_SEMI_PAGOS_PASIVO` SHALL NOT devolver renglones de un movimiento cuyo `MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO` no es nulo (movimiento original revertido), ni renglones de comprobantes de tipo 'Reversión de fondos'.

#### Scenario: Movimiento varios revertido
- **WHEN** el movimiento 1394437 tiene renglones al haber en la cuenta 13718 y `COD_MOVIMIENTO_REVERTIDO = 1658832`
- **THEN** `SELECT * FROM PROC_LLENAR_SEMI_PAGOS_PASIVO` no devuelve filas con `COD_MOVIMIENTO_FONTO = 1394437`

#### Scenario: Movimiento no revertido
- **WHEN** un movimiento con renglón al haber en una cuenta pasiva tiene `COD_MOVIMIENTO_REVERTIDO` nulo y saldo sin pagar
- **THEN** el renglón se devuelve como hasta ahora

### Requirement: Netear débitos del mismo movimiento y tercero
El `MONTO_PASIVO` de cada renglón al haber SHALL ser su `HABER`, menos lo pagado en `PAGOS_PASIVOS` por pagos no revertidos, menos el neteo: los `DEBE` del mismo movimiento, cuenta y tercero (cliente, proveedor o empleado, tomando cliente y proveedor del encabezado si el renglón no lo tiene), aplicados sobre los renglones al haber de ese tercero en orden de `ITEM`, sin superar el `HABER` de cada uno.

#### Scenario: Dividendo con retención en el mismo movimiento
- **WHEN** el movimiento 1658839 tiene para el proveedor 12535 renglones en la cuenta 13718 con `HABER` 39.638.737 y `DEBE` 7.927.747
- **THEN** la suma de `MONTO_PASIVO` devuelta para ese proveedor en ese movimiento es 39.638.737 menos 7.927.747 menos lo pagado por pagos no revertidos (antes no descontaba los 7.927.747)

#### Scenario: Débito de otro tercero
- **WHEN** en el mismo movimiento y cuenta hay un `DEBE` del proveedor A y un `HABER` del proveedor B
- **THEN** el `DEBE` de A no reduce el pendiente de B

#### Scenario: Movimiento registrado como pago
- **WHEN** el movimiento figura como `COD_MOVIMIENTO_FONDO_PAGO` en `PAGOS_PASIVOS`
- **THEN** sus débitos no se netean contra sus propios renglones al haber

### Requirement: No devolver renglones sin saldo
`PROC_LLENAR_SEMI_PAGOS_PASIVO` SHALL devolver un renglón solo si su `MONTO_PASIVO`, calculado con pagos y neteo, es mayor que cero. Sus columnas de salida SHALL NOT cambiar.

#### Scenario: Renglón con debe y haber iguales
- **WHEN** el movimiento 1091964 tiene un renglón de la cuenta 13718 con `DEBE` = `HABER` = 139.677
- **THEN** el renglón no se devuelve

#### Scenario: Total de la cuenta contra la contabilidad
- **WHEN** en plenitud-prod se suman las filas con `COD_CUENTA = 13718`
- **THEN** la suma de `MONTO_PASIVO` es 124.249.168,67, igual al saldo contable de la 23600501 (122.850.382,67) más el Pago 1302205 sin aplicar (341.712) y el sobrepago del 1091959 (1.057.074)
