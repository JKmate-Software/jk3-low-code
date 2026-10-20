# recalculo-financiamiento-cuotas Specification

## Purpose

Mantener el financiamiento del contrato (precio, valor de cuota, saldo a financiar, moneda y fecha
de primer pago) consistente cada vez que el usuario edita manualmente la cantidad de cuotas en una
forma de pago que lo permite, de la misma forma en que ya se recalcula al elegir la forma de pago o
al editar el anticipo.

## Requirements

### Requirement: Recotización al editar Nro. de pagos
Cuando el control `NRO_DE_PAGOS` del formulario `ingreso_contratos` pierde el foco (evento `BLUR`)
con la forma de pago (`FORMA_DE_PAGO`) seleccionada y configurada como paramétrica
(`CANT_CUOTAS_POR_PARAMETRO = 1` en `CONDICIONES_VENTAS`), el sistema SHALL invocar
`PROC_CALC_FINANCIAMIENTO_IV` enviando la misma cantidad de contratos (`CANTIDAD_CONTRATOS`) que el
resto de los eventos de recotización del formulario, y SHALL actualizar `PRECIO_DE_LISTA`,
`PRECIO_PAQUETE`, `VALOR_DE_CUOTA`, `NRO_DE_PAGOS`, `SALDO_A_FINANCIAR`, `COMBO_MONEDA`,
`COD_MONEDA`, `PRECIO_TOTAL_FINANCIADO` y, si corresponde, `FECHA_PRIMER_PAGO` con los valores que
devuelve el SP. Si el SP devuelve `MENSAJE_ERROR` no nulo ni vacío, el sistema SHALL además mostrar
ese mensaje con `BSAlert()`.

#### Scenario: Edición válida de cantidad de cuotas con forma de pago paramétrica
- **WHEN** el usuario, con `FORMA_DE_PAGO = CUENTA CORRIENTE` (u otra condición de venta con
  `CANT_CUOTAS_POR_PARAMETRO = 1`) ya seleccionada, edita `NRO_DE_PAGOS` a un valor entero válido y
  saca el foco del control (`blur`)
- **THEN** `PROC_CALC_FINANCIAMIENTO_IV` se ejecuta con `CANTIDAD_CONTRATOS` igual al valor actual
  del control `CANTIDAD_CONTRATOS` del formulario (no `NULL`/`undefined`), y `PRECIO_DE_LISTA`,
  `PRECIO_PAQUETE`, `VALOR_DE_CUOTA`, `SALDO_A_FINANCIAR` y `PRECIO_TOTAL_FINANCIADO` quedan con los
  valores devueltos por el SP (no vacíos ni sin cambios)

#### Scenario: Edición con valor inválido de cantidad de cuotas
- **WHEN** el usuario edita `NRO_DE_PAGOS` a un valor no numérico o inválido y saca el foco del
  control, con `FORMA_DE_PAGO` ya seleccionada
- **THEN** el sistema muestra el aviso de valor inválido, resetea `NRO_DE_PAGOS`, y aun así ejecuta
  `PROC_CALC_FINANCIAMIENTO_IV` con `CANTIDAD_CONTRATOS` igual al valor actual del control
  `CANTIDAD_CONTRATOS` del formulario, actualizando los mismos controles que en el escenario anterior

#### Scenario: El SP devuelve un error de negocio al recotizar
- **WHEN** el usuario edita `NRO_DE_PAGOS` y pierde el foco, y `PROC_CALC_FINANCIAMIENTO_IV` devuelve
  `MENSAJE_ERROR` no nulo ni vacío (ej. "La cantidad de cuotas no está permitida por la condición de
  venta")
- **THEN** el sistema muestra ese mensaje con `BSAlert()`, y de todos modos aplica a los controles
  del formulario los valores que haya devuelto el SP en esa respuesta
