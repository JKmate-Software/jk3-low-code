# imputyfacturacion/formato-importes-cuotas Specification

## Purpose

Define cómo `imputyfacturacion` muestra, edita y suma los importes de las cuotas a cobrar (`GRILLACUOTAS`) y sus
totales, respetando la configuración numérica de la instalación (`PROC_GET_FORMATO__MONEDA`).

## Requirements

### Requirement: Formato de importes por clase según la configuración de la instalación
Las columnas de importes de `GRILLACUOTAS` (`TOTAL`, `CANCELA`, `DESCUENTO`, `PUNITORIO`, `CALC_GASTOS` y
`MONTO_MONEDA_ORIGINAL`) SHALL llevar la clase `jk_Numero`. Los totales `lblTotal`, `lblcancelar`,
`lblPunitorios`, `lblValorGastoGral`, `lblValorDescuentoGral` y `txtPagoCuenta` SHALL llevar `jk_Moneda`. El
separador decimal, el de miles y la cantidad de decimales SHALL salir de `PROC_GET_FORMATO__MONEDA`, nunca de un
formato fijo en el código del formulario.

#### Scenario: Instalación con coma decimal
- **WHEN** `PROC_GET_FORMATO__MONEDA` devuelve `SEPARADOR_DECIMAL` `,`, `SEPARADOR_MILES` `.` y `CANT_DECIMALES` 2,
  y una cuota tiene `PUNITORIO` 1234.5
- **THEN** la columna Moratorio (`CONTROL_GRID_11096_12`) muestra `1.234,50`, y `lblPunitorios` muestra el mismo
  importe precedido por el `PREFIJO` de la moneda

#### Scenario: Instalación con punto decimal
- **WHEN** `PROC_GET_FORMATO__MONEDA` devuelve `SEPARADOR_DECIMAL` `.` y `SEPARADOR_MILES` `,`, y una cuota tiene
  `CANCELA` 1234.5
- **THEN** la columna Cancela (`CONTROL_GRID_11096_16`) muestra `1,234.50` y el valor no cambia al volver a
  pintar la grilla

### Requirement: El importe a cancelar es estable al cambiar la selección
Al seleccionar una cuota de `GRILLACUOTAS`, su `CANCELA` SHALL ser la suma numérica
`CAPITAL + INTERES + CALC_GASTOS + PUNITORIO - DESCUENTO` de esa cuota. Deseleccionarla y volver a seleccionarla
cualquier cantidad de veces SHALL dar siempre el mismo importe, y nunca `NaN`.

#### Scenario: Deseleccionar y volver a seleccionar una cuota con moratorio
- **WHEN** una cuota con `CAPITAL` 5000, `INTERES` 12.34, `CALC_GASTOS` 0, `PUNITORIO` 150.75 y `DESCUENTO` 0 se
  selecciona, se deselecciona y se vuelve a seleccionar tres veces
- **THEN** su `CANCELA` vale 5163.09 cada vez que queda seleccionada, y `lblTotal` muestra ese importe

#### Scenario: Interés prorrateado en PRJ_TEPIC
- **WHEN** el precompilador `PRJ_TEPIC` está activo y se alterna la selección de varias cuotas con moratorio
- **THEN** ningún importe de la grilla ni de los totales muestra `NaN` ni cambia entre una selección y la siguiente

### Requirement: La edición de un importe conserva su valor
Un importe tipeado en las columnas editables `CANCELA`, `DESCUENTO`, `PUNITORIO` o `CALC_GASTOS` SHALL guardarse
en la fila con el mismo valor numérico que ingresó el usuario, según el separador decimal de la instalación, y
SHALL recalcular `CANCELA` y los totales con ese valor.

#### Scenario: Editar el moratorio con decimales
- **WHEN** en una instalación con coma decimal el usuario tipea `150,75` en la columna Moratorio y confirma con
  Enter
- **THEN** la fila queda con `PUNITORIO` 150.75 (no 15075), y `CANCELA` y `lblPunitorios` se recalculan con
  ese valor

### Requirement: Los importes de las cuotas llegan redondeados a los decimales de la moneda
`PROC_CONSULTA_DEUDA_AGRUP_SEMI` SHALL devolver `MONTO`, `CAPITAL`, `INTERES`, `PUNITORIO`, `GASTOS`,
`DESCUENTO`, `TOTAL`, `CALC_PUNITORIO` y `CALC_GASTOS` redondeados (no truncados) a `CANT_DECIMALES` de
`PROC_GET_FORMATO__MONEDA` para la moneda corriente.

#### Scenario: Moratorio con más decimales que la moneda
- **WHEN** `CANT_DECIMALES` es 2 y una cuota tiene `PUNITORIO + CALC_PUNITORIO` = 10.12567
- **THEN** el SP devuelve `PUNITORIO` 10.13

#### Scenario: Moneda sin decimales
- **WHEN** `CANT_DECIMALES` es 0 y una cuota tiene `CALC_GASTOS` 99.6
- **THEN** el SP devuelve `CALC_GASTOS` 100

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
