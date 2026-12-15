# factura-proveedor-moneda-extranjera Specification

## Purpose

Cubre la carga de una factura de proveedor en moneda extranjera en el formulario `ordenescompra`
(1002011537): la carga se hace en la moneda del comprobante, el total en moneda local se muestra
durante la carga, y al confirmar los importes se graban en moneda local, convertidos línea por línea.

## Requirements

### Requirement: Cuándo una factura se convierte a moneda local

La conversión SHALL aplicarse solo a un comprobante SEMI que cumpla todas estas condiciones:

- es de tipo `Factura` (`TIPOS_COMPROBANTES.TIPO_COMPROBANTE`);
- `SEMI_COMPROBANTES_PROVEEDORES.COTIZACION` es mayor que 1;
- la cotización vigente de su `COD_MONEDA` a la `FECHA` del comprobante (`DATOS_MONEDA`) es
  distinta de 1, es decir, no es la moneda local.

En cualquier otro caso (nota de crédito, nota de débito, moneda local, cotización vacía o ≤ 1) los
importes MUST grabarse tal como se cargaron, como hasta ahora. La regla vive en
`PRV_GET_COTIZ_SEMI_COMP_PROV`, y la usan tanto el cálculo del total en moneda local como la
conversión.

#### Scenario: Factura en dólares

- **WHEN** se confirma una factura con `COD_MONEDA` 8 (USD, `DATOS_MONEDA` = 7.100) y `COTIZACION`
  7.066,03
- **THEN** la factura se convierte con cotización 7.066,03

#### Scenario: Factura en moneda local

- **WHEN** se confirma una factura con `COD_MONEDA` 7 (Gs, `DATOS_MONEDA` = 1)
- **THEN** no se convierte ningún importe, aunque `COTIZACION` traiga un valor mayor que 1

#### Scenario: Nota de crédito en dólares

- **WHEN** se confirma una nota de crédito con `COD_MONEDA` 8 y `COTIZACION` 7.066,03
- **THEN** no se convierte ningún importe

### Requirement: Total en moneda local durante la carga

Una vez cerrada la carga de una factura que cumple la regla de conversión (botón Cerrar, que pasa
las líneas a las tablas SEMI), el formulario SHALL mostrar en el control de solo lectura
`totalMonedaLocal`, junto a `total`, el total en moneda local que devuelve
`PROC_GET_SEMI_COMP_PROV_TOT_MON`, y actualizarlo al cambiar moneda, cotización o alícuotas. Antes
de Cerrar el control queda oculto, porque la SEMI todavía no tiene las líneas. Ese valor se calcula línea por línea, con el mismo redondeo que se
aplica al grabar. El SP MUST ser de solo lectura: no modifica las tablas SEMI. Si la factura no
cumple la regla, `totalMonedaLocal` MUST quedar oculto.

#### Scenario: Recalcular totales de una factura en USD

- **WHEN** en una factura con `moneda` USD y `cotizacion` 7.066,03, con un artículo que deja
  `total` en 1.100, se toca Cerrar
- **THEN** `totalMonedaLocal` muestra el `TOTAL_LOCAL` que devuelve `PROC_GET_SEMI_COMP_PROV_TOT_MON`
  (7.772.633 para una sola línea de neto 1.000 más IVA 100)
- **AND** la grilla, `neto` y `total` siguen mostrando los importes en USD

#### Scenario: Factura en guaraníes

- **WHEN** la factura tiene `moneda` Gs
- **THEN** `totalMonedaLocal` no se muestra

### Requirement: Conversión línea por línea al confirmar la factura

Al confirmar la factura, `PROC_GUARDAR_SEMI_COMPPROVEEDOR` SHALL convertir el comprobante SEMI a
moneda local antes de copiarlo a `COMPROBANTES_PROVEEDORES`, `DET_COMPROBANTES_PROVEEDORES` y
`DET_COMPROBANTES_PROV_ALICUOTAS`, siempre que cumpla la regla de conversión.

- Cada importe de cada línea de `SEMI_DET_COMPROBANTES_PROV` (`IMPORTE`, `NETO`, `NO_GRAVADO`,
  `EXENTO`, `DESCUENTO*`, `RECARGO*`) y de `SEMI_DET_COMP_PROV_ALICUOTAS` (`IVA_BASE`,
  `BASE_IMPONIBLE`, `MONTO_IVA`, `NO_GRAVADO`) MUST multiplicarse por la cotización y redondearse a
  `DECIM_COMP` decimales, por separado.
- El porcentaje de la alícuota (`SEMI_DET_COMP_PROV_ALICUOTAS.IMPORTE`) MUST quedar igual.
- Los totales de la cabecera MUST salir de sumar esas líneas ya redondeadas
  (`PROC_SET_SEMI_PROV_ACT_TOTALES`). El `AJUSTE_NO_GRAVADO` de la cabecera se convierte con el mismo
  redondeo.
- `COD_MONEDA` y `COTIZACION` MUST quedar grabados como estaban. La línea de detalle MUST guardar en
  su `COTIZACION` la cotización aplicada.
- El total que queda grabado en `COMPROBANTES_PROVEEDORES.TOTAL` MUST ser igual al `TOTAL_LOCAL` que
  devolvió `PROC_GET_SEMI_COMP_PROV_TOT_MON` para el mismo comprobante SEMI.

#### Scenario: Factura de tres líneas en USD

- **WHEN** se confirma una factura a 7.066,03 con tres líneas exentas de 0,33 cada una y
  `DECIM_COMP` = 0
- **THEN** cada línea queda en exento `ROUND(0,33 × 7.066,03, 0)` = 2.332
- **AND** el exento de la cabecera queda en 6.996, la suma de las líneas, y no en 6.995, que daría
  redondear el total `ROUND(0,99 × 7.066,03, 0)`

#### Scenario: Cancelar y volver a grabar no duplica la conversión

- **WHEN** el operador toca Grabar, cancela el modal de cuotas o de movimiento de fondos, y vuelve a
  tocar Grabar
- **THEN** las tablas SEMI siguen en USD, porque la conversión solo corre dentro de
  `PROC_GUARDAR_SEMI_COMPPROVEEDOR`
- **AND** el comprobante grabado queda convertido una sola vez

### Requirement: Cuotas y movimiento de fondos en moneda local

En una factura, el formulario SHALL armar el plan de cuotas (cuenta corriente: `param_Total` →
`cargarPlanCuotas`/`GetPlanCuotas`, `#totalCuota`) y el movimiento de fondos de contado
(`cuentaExterna.Importe`, `movFondo.SALDO_HABER`, `movFondo.Total`) con el `TOTAL_LOCAL` de
`PROC_GET_SEMI_COMP_PROV_TOT_MON`, y no con `$("#total")`. En una factura en moneda local,
`TOTAL_LOCAL` MUST ser igual a `TOTAL`, así que el comportamiento no cambia.

#### Scenario: Factura en USD a cuenta corriente

- **WHEN** se graba una factura de USD 1.100 a 7.066,03 con condición "Cuenta Corriente"
- **THEN** el modal de cuotas arranca con total 7.772.633
- **AND** las cuotas que se graban en `CUOTAS_PROVEEDORES` suman ese importe, el mismo de
  `COMPROBANTES_PROVEEDORES.TOTAL`

#### Scenario: Factura en USD de contado

- **WHEN** se graba una factura de USD 1.100 a 7.066,03 con condición "Contado"
- **THEN** el movimiento de fondos se abre con `Total` y `SALDO_HABER` en 7.772.633

### Requirement: Factura grabada en moneda local

Una factura en moneda extranjera ya grabada SHALL tener todos sus importes en moneda local en
`COMPROBANTES_PROVEEDORES`/`DET_COMPROBANTES_PROVEEDORES`, y conservar `COD_MONEDA` y `COTIZACION`.
Al volver a consultarla, sus importes MUST mostrarse en moneda local, sin volver a convertirlos ni
dividirlos por la cotización.

#### Scenario: Consultar una factura en USD ya grabada

- **WHEN** se consulta la factura grabada de USD 1.100 a 7.066,03
- **THEN** se muestran los importes en Gs (total 7.772.633) y la moneda USD como referencia
