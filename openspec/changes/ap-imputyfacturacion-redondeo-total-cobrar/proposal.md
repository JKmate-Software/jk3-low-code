# Proposal

## Why

En `1111111704-imputyfacturacion` el "Monto a Cobrar" (`lblTotal`) puede mostrar un importe distinto, por un
centavo, del que llega a la pantalla siguiente (`abm/movimientosfondos`). Caso real en PRJ_TEPIC (tepic-prod,
`SEMI_PAGOS_MOSTRADOR.COD_TRANSACCION` 318364): 11 cuotas seleccionadas cuyos `CANCELA` suman 452,21. `lblTotal`
muestra $ 452,20 y movimientos de fondos muestra 452,21.

`SumaTatal()` suma los `CANCELA`, `PUNITORIO`, `CALC_GASTOS` y `DESCUENTO` de las filas seleccionadas con
aritmética de punto flotante (`452.2099999999999`). `jk_Moneda` trunca ese valor (452,20), mientras
`IMPUTYFACT.TOTAL` viaja crudo como `movFondo.Total` / `movFondo.SALDO_HABER` y `movimientosfondos` lo
redondea (452,21). Lo grabado en `SEMI_PAGOS_MOSTRADOR` es correcto; el error es solo del total en el front.
Quedó visible a partir de `ap-imputyfacturacion-formato-jk-numero`, que dejó de pasar los totales por
`formatearNumeroinicio` y los escribe como número para que los formatee `jk_Moneda`.

## What Changes

- `SumaTatal()` redondea `Total`, `PuniTotal`, `GastosTotal` y `DescuentoTotal` a `D_CANT_DECIMALES` (cantidad
  de decimales de la moneda, cargada desde `PROC_GET_FORMATO__MONEDA`; 2 por defecto) antes de escribir
  `pTotal`, `lblcancelar`, `lblTotal`, `lblPunitorios`, `lblValorGastoGral` y `lblValorDescuentoGral`, y antes
  de asignar `IMPUTYFACT.TOTAL`.
- `movFondo.SALDO_HABER` (total menos descuento de promoción) también se redondea.
- Así lo que se ve en "Monto a Cobrar" es exactamente lo que recibe `movimientosfondos`.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `imputyfacturacion/formato-importes-cuotas`: se agrega el requisito de que los totales de la selección se
  calculen redondeados a los decimales de la moneda y coincidan con el importe enviado a movimientos de fondos.

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/1111111704-imputyfacturacion/eventos/1111111704-FORM_SCRIPTS.js`
  (`SumaTatal()` y `continuaGrabacionDespuesDeValidacionDescuentos()`). Evento existente: se edita el `.js`
  directamente.
- **Tools MCP para cambios estructurales**: ninguna (no hay controles, columnas ni eventos nuevos);
  `compilar_y_previsualizar` al terminar.
- **Base de datos**: sin cambios de esquema ni de SP.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Consumidor indirecto**: `1002011621-movimientosfondos` recibe `movFondo.Total` / `SALDO_HABER` ya
  redondeados; no se modifica.
