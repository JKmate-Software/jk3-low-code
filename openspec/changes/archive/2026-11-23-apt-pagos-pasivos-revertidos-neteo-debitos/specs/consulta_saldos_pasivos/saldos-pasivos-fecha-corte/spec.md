# Spec Delta

## MODIFIED Requirements

### Requirement: Cálculo del saldo al corte
Para cada pasivo listado, Monto original SHALL ser `DET_MOVIMIENTOS_FONDOS.HABER` menos los `DEBE` del mismo
movimiento, misma cuenta y mismo tercero, aplicados sobre los renglones al haber de ese tercero en orden de
`ITEM` sin superar el haber de cada uno (mismo neteo que Pagos Pasivos Financieros). Pagado al corte SHALL ser
la suma de `PAGOS_PASIVOS.MONTO_PAGADO` de los pagos de esa línea (misma `COD_MOVIMIENTO_FONDO`, `COD_CUENTA`,
`ITEM` y `COD_USUARIO`) cuyo movimiento de pago (`COD_MOVIMIENTO_FONDO_PAGO`) tiene fecha ≤ `FECHA_CORTE` (día
completo) y `COD_MOVIMIENTO_REVERTIDO` nulo. Saldo al corte SHALL ser Monto original − Pagado al corte.

#### Scenario: Pagaré con pagos antes y después del corte
- **WHEN** en Plenitud se consulta con `FECHA_DESDE` 01/01/2026, `FECHA_HASTA` 30/06/2026 y `FECHA_CORTE`
  30/06/2026
- **THEN** el pagaré E-1023-00001613 (`COD_MOVIMIENTO_FONDO` 1336943, cuenta 13702 PAGARES) muestra Monto
  original 300.000.000, Pagado al corte 100.000.000 y Saldo al corte 200.000.000

#### Scenario: Mismo pagaré con corte posterior
- **WHEN** se consulta con el mismo rango y `FECHA_CORTE` 01/09/2026
- **THEN** el pagaré E-1023-00001613 muestra Pagado al corte 150.000.000 y Saldo al corte 150.000.000

#### Scenario: Corte en la fecha del día
- **WHEN** `FECHA_CORTE` es la fecha del día y los demás filtros son los mismos que en Pagos Pasivos
  Financieros (111741393)
- **THEN** el Saldo al corte de cada pasivo coincide con su columna Monto (`MONTO_PASIVO`) en Pagos Pasivos
  Financieros

#### Scenario: Dividendo con retención en el mismo movimiento
- **WHEN** en Plenitud se consulta la cuenta 13718 (DIVIDENDOS) con `FECHA_CORTE` igual o posterior al
  31/03/2026 y el movimiento 1658839 tiene para el proveedor 12535 renglones con `HABER` 39.638.737 y `DEBE`
  7.927.747
- **THEN** la suma de Monto original de ese proveedor en ese movimiento es 31.710.990

#### Scenario: Renglón cancelado en su propio movimiento
- **WHEN** el movimiento 1091964 tiene un renglón de la cuenta 13718 con `DEBE` = `HABER` = 139.677
- **THEN** el renglón no aparece en `GRILLA_SALDOS` (Monto original 0, saldo no mayor que 0)
