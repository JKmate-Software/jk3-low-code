# Spec Delta

## ADDED Requirements

### Requirement: Los totales de la selección se redondean a los decimales de la moneda
`SumaTatal()` SHALL redondear (no truncar) la suma de `CANCELA`, `PUNITORIO`, `CALC_GASTOS` y `DESCUENTO` de las
filas seleccionadas de `GRILLACUOTAS` a `CANT_DECIMALES` de `PROC_GET_FORMATO__MONEDA` antes de mostrarla en
`lblTotal`, `lblcancelar`, `pTotal`, `lblPunitorios`, `lblValorGastoGral` y `lblValorDescuentoGral`. El importe
que se envía a `abm/movimientosfondos` como `movFondo.Total` y `movFondo.SALDO_HABER` SHALL ser ese mismo total
redondeado, de modo que "Monto a Cobrar" y el importe de la cuenta a acreditar coincidan.

#### Scenario: Suma con error de punto flotante
- **WHEN** `CANT_DECIMALES` es 2 y se seleccionan cuotas con `CANCELA` 0.7, 5 × 53.28, 4 × 37.16 y 36.47
  (suma exacta 452.21)
- **THEN** `lblTotal` muestra 452,21 y `GRILLA_CUENTAS_ACREDITAR` de `movimientosfondos` recibe `IMPORTE` 452.21

#### Scenario: Moneda sin decimales
- **WHEN** `CANT_DECIMALES` es 0 y la suma de los `CANCELA` seleccionados es 1234.6
- **THEN** `lblTotal` muestra 1.235 y `IMPUTYFACT.TOTAL` vale 1235
