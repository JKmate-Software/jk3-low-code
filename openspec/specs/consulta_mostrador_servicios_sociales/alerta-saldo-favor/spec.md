# consulta_mostrador_servicios_sociales/alerta-saldo-favor Specification

## Purpose

Avisar al operador de Consulta Mostrador Servicios Sociales (`abm/ConsultaMostradorServiciosSociales`) cuánto saldo a favor (pagos a cuenta) tiene en total el cliente al
cargarlo, para que pueda asignarlo.

## Requirements

### Requirement: Aviso del total de saldo a favor del cliente
Cuando se elige un cliente en el browser `CONSULTA_CO_TITULAR_FILTRO` y se invoca `validarSaldoFavorCliente(fila.COD_CLIENTE)`, `validarSaldoFavorCliente(codCliente)` SHALL consultar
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
