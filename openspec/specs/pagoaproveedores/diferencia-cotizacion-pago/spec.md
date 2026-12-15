# pagoaproveedores/diferencia-cotizacion-pago Specification

## Purpose

Cubre la diferencia de cotización al pagar comprobantes de proveedor en moneda extranjera desde
`pagoaproveedores` (1111210176): cómo se calcula por cuota y en total, a qué cuenta de fondos va, y
cómo se refleja en el movimiento de fondos del pago, para todos los clientes.

## Requirements

### Requirement: Coeficiente de diferencia de cotización

`PROC_PAGOS_PROVEEDORES` SHALL grabar en `SEMI_PAGOS_PROVEEDORES.COEF_DIF_COTIZACION`, por cada
cuota, el cociente entre la cotización de la moneda del comprobante a la fecha de pago
(`DATOS_MONEDA`) y `COMPROBANTES_PROVEEDORES.COTIZACION`. El coeficiente MUST valer 1 cuando la
cotización del comprobante, o la del día del pago, sea nula o ≤ 1.

#### Scenario: Factura en USD con dólar en alza

- **WHEN** se carga la deuda de una factura en USD con `COTIZACION` 7.000 y la cotización del día es
  7.100
- **THEN** `COEF_DIF_COTIZACION` = 7.100 / 7.000

#### Scenario: Factura en Gs con cotización inconsistente

- **WHEN** la factura es en Gs (`DATOS_MONEDA` = 1) pero tiene `COTIZACION` 7.200
- **THEN** `COEF_DIF_COTIZACION` = 1

#### Scenario: Factura en USD con cotización 1

- **WHEN** la factura es en USD con `COTIZACION` 1
- **THEN** `COEF_DIF_COTIZACION` = 1

### Requirement: Diferencia por cuota sobre el monto pagado

`PROC_GET_SEMI_PAGO_X_FILTRO` SHALL devolver en `DIFERENCIA_COTIZACION`, por cada cuota,
`MONTO_PAGADO × (COEF_DIF_COTIZACION − 1)`, redondeado a `DECIM_COMP` decimales. Una cuota no
tildada, con `MONTO_PAGADO` en 0, MUST devolver 0. El formulario MUST mostrar el valor que devuelve
el SP y volver a pedirlo cada vez que cambia el monto pagado de la fila: al tildarla o destildarla
(`SeleccionarGridCredito`) y al editar el monto (`actualizarMontoPagado`). El JS no calcula la
diferencia.

#### Scenario: Pago total de una cuota en USD

- **WHEN** se tilda una cuota de 7.000.000 Gs (USD 1.000 a 7.000) y la cotización del día es 7.100
- **THEN** `DIFERENCIA_COTIZACION` = 100.000

#### Scenario: Pago parcial

- **WHEN** en esa misma cuota el monto pagado se cambia a 3.500.000
- **THEN** `DIFERENCIA_COTIZACION` pasa a 50.000

#### Scenario: Destildar la cuota

- **WHEN** se destilda la cuota
- **THEN** su `DIFERENCIA_COTIZACION` = 0

### Requirement: Diferencia total y cuenta de diferencia al grabar

Al registrar el pago (`ContinuaRegistrarPagoProveedor`), el formulario SHALL pedir a
`PROC_GET_DIF_COTIZ_PAGO_PROV(P_COD_FILTRO, P_COD_EMPRESA)` la suma de la diferencia de las cuotas
pagadas y la cuenta que corresponde:

- si la suma es positiva, la primera `CUENTAS_FONDOS` de la empresa con
  `ES_DIF_COTIZACION_DEBE = 1` (`ES_DEBE = 1`);
- si es negativa, la primera con `ES_DIF_COTIZACION_HABER = 1` (`ES_DEBE = 0`);
- si es 0, no hay línea de diferencia.

Si la suma no es 0 y la empresa no tiene esa cuenta, el SP MUST devolver `RESULTADO = 0` con un
`MENSAJE_ERROR` que nombre el tipo de cuenta que falta, y el formulario MUST mostrarlo con `BSAlert`
sin abrir el movimiento de fondos. La regla vale para todos los clientes, sin depender de
precompiladores.

#### Scenario: Diferencias de signo contrario

- **WHEN** se pagan dos facturas en USD, una con diferencia +100.000 y otra con −30.000
- **THEN** la diferencia total es +70.000 y se usa la cuenta `ES_DIF_COTIZACION_DEBE = 1`
  ("PERDIDA POR DIFERENCIA DE CAMBIO" en FUTURO)

#### Scenario: Falta la cuenta de diferencia

- **WHEN** la diferencia total es −30.000 y la empresa no tiene cuenta con
  `ES_DIF_COTIZACION_HABER = 1`
- **THEN** el pago no continúa y se muestra el mensaje de `PROC_GET_DIF_COTIZ_PAGO_PROV`

#### Scenario: Solo facturas en moneda local

- **WHEN** todas las cuotas pagadas son de facturas en Gs
- **THEN** la diferencia total es 0, no hay línea de diferencia y el pago sigue como hoy

### Requirement: Diferencia en el movimiento de fondos del pago

Con una diferencia total distinta de 0, el movimiento de fondos (`movFondo`) SHALL armarse así:

- **Diferencia positiva:** `movFondo.Total` = total del pago + diferencia, con una cuenta externa de
  solo lectura al debe, en la cuenta de diferencia, por la diferencia.
- **Diferencia negativa:** `movFondo.Total` = total del pago, con una cuenta externa de solo lectura
  al haber, en la cuenta de diferencia, por el valor absoluto.

En ambos casos, la cuenta del proveedor (`PROC_GET_CUENTAS_FONDOS_PROV`) y las retenciones MUST
seguir como hoy, según el precompilador de cada cliente. Con `PRJ_FUTURO`, que no agrega cuentas
externas y usa `SALDO_DEBE`, MUST agregarse solo la cuenta externa de diferencia, y `SALDO_DEBE`
MUST quedar en el total del pago.

#### Scenario: Pago con diferencia positiva sin PRJ_FUTURO

- **WHEN** se paga una factura de 7.000.000 Gs con diferencia +100.000
- **THEN** `movFondo.Total` = 7.100.000
- **AND** la cuenta del proveedor va al debe por 7.000.000
- **AND** la cuenta de diferencia va al debe por 100.000
- **AND** el banco sale por 7.100.000

#### Scenario: Pago con diferencia negativa en FUTURO

- **WHEN** con `PRJ_FUTURO` se paga una factura de 7.000.000 Gs con diferencia −30.000
- **THEN** `movFondo.Total` = 7.000.000 y `SALDO_DEBE` = 7.000.000
- **AND** `cuentasExternas` trae solo la cuenta "GANANCIA POR DIFERENCIA DE CAMBIO" al haber por
  30.000
