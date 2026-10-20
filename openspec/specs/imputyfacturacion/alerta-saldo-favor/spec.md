# imputyfacturacion/alerta-saldo-favor Specification

## Purpose

Avisar al operador de Imputación y Facturación de Cuotas JK3 (`abm/imputyfacturacion`) cuánto saldo a favor (pagos a cuenta) tiene en total el cliente al
cargarlo, para que pueda asignarlo.

## Requirements

### Requirement: Aviso del total de saldo a favor del cliente
Cuando se carga un cliente en `getCliente()` (`PROC_GET_CLIENTE_X_COD_JK3` devuelve el cliente), `validarSaldoFavorCliente(codCliente)` SHALL consultar
`PROC_GET_SALDOS_A_FAVOR_PARAM` (`COD_CLIENTE_ENTRA`) y mostrar un único aviso con la suma de
`SALDO` de todas las filas devueltas, formateada vía `formatearNumeroVisual()` con
`D_CANT_DECIMALES` decimales (configuración de formato de la instalación), sin símbolo `"$"`
hardcodeado en el JS del formulario. El aviso SHALL usar `BSAlert` en Bootstrap 4 y
`BSNotify(..., "info")` en el resto de versiones, según `detectarBootstrapVersion()`.

#### Scenario: Cliente con un solo saldo a favor
- **WHEN** `PROC_GET_SALDOS_A_FAVOR_PARAM` devuelve una sola fila con `SALDO` mayor a cero
- **THEN** se muestra el aviso "El cliente tiene un saldo a favor de: " con ese `SALDO` formateado
  vía `formatearNumeroVisual()` con `D_CANT_DECIMALES` decimales

#### Scenario: Cliente con varios saldos a favor
- **WHEN** `PROC_GET_SALDOS_A_FAVOR_PARAM` devuelve dos o más filas (ej.: `SALDO` 100 y 250)
- **THEN** se muestra un único aviso con la suma de todos los `SALDO` (350), formateada igual

#### Scenario: Cliente sin saldo a favor
- **WHEN** `PROC_GET_SALDOS_A_FAVOR_PARAM` no devuelve filas, o las filas suman cero o menos
- **THEN** no se muestra el aviso y no se produce ningún error en consola (no se indexa
  `resultados[0]` sin validar longitud)

### Requirement: El aviso no altera la validación del saldo a favor seleccionado
El total mostrado por `validarSaldoFavorCliente()` SHALL ser solo informativo: la selección de un
saldo a favor puntual (`COD_SALDO_A_FAVOR`/`SALDO_A_FAVOR`) y la validación "El monto a pagar es
superior al monto del saldo a favor seleccionado" SHALL seguir trabajando con el saldo seleccionado,
no con el total.

#### Scenario: Pago con un saldo a favor seleccionado
- **WHEN** el cliente tiene saldos a favor de 100 y 250 (aviso: 350) y el operador selecciona el
  saldo de 100 e intenta pagar 200 con él
- **THEN** se muestra "El monto a pagar es superior al monto del saldo a favor seleccionado", igual
  que antes del cambio
