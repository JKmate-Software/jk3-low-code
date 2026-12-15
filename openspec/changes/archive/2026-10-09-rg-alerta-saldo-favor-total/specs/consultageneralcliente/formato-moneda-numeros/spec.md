## MODIFIED Requirements

### Requirement: Alert y notify de saldo a favor con formato de moneda
Al seleccionar un cliente con saldo a favor, `validarSaldoFavorCliente()` SHALL mostrar la suma de
`SALDO` de todas las filas que devuelve `PROC_GET_SALDOS_A_FAVOR_PARAM` para el cliente (no solo la
primera fila), formateada según la configuración global de la instalación (`D_PREFIJO`/`D_SUFIJO`/
`D_SEPARADOR_MILES`/`D_SEPARADOR_DECIMAL`/`D_CANT_DECIMALES`, cargadas por
`PROC_GET_FORMATO__MONEDA`), sin símbolo `"$"` hardcodeado en el JS del formulario, tanto en
`BSAlert` (Bootstrap 4, según `detectarBootstrapVersion()`) como en `BSNotify` (resto de versiones).

#### Scenario: Cliente con saldo a favor en Honduras
- **WHEN** se selecciona en `MostrarTablas()` un cliente para el que `PROC_GET_SALDOS_A_FAVOR_PARAM`
  devuelve una sola fila con `SALDO` mayor a cero
- **THEN** `validarSaldoFavorCliente()` muestra el aviso (`BSAlert` o `BSNotify`, según
  `detectarBootstrapVersion()`) con ese `SALDO` formateado vía `formatearNumeroVisual()` con
  `D_CANT_DECIMALES` decimales (separador de miles, decimales y símbolo de moneda de la
  instalación), sin el prefijo `"$"` fijo

#### Scenario: Cliente con varios saldos a favor
- **WHEN** `PROC_GET_SALDOS_A_FAVOR_PARAM` devuelve dos o más filas para el cliente seleccionado
  (ej.: `SALDO` 100 y 250)
- **THEN** `validarSaldoFavorCliente()` muestra un único aviso con la suma de todos los `SALDO`
  (350), con el mismo formato de `formatearNumeroVisual()` y `D_CANT_DECIMALES`

#### Scenario: Webservice sin filas
- **WHEN** `PROC_GET_SALDOS_A_FAVOR_PARAM` no devuelve ninguna fila para el cliente seleccionado
- **THEN** `validarSaldoFavorCliente()` no muestra el aviso de saldo a favor y no produce ningún
  error en consola (no se indexa `resultados[0]` sin validar longitud)

#### Scenario: Suma de saldos nula
- **WHEN** las filas devueltas por `PROC_GET_SALDOS_A_FAVOR_PARAM` suman cero o menos
- **THEN** `validarSaldoFavorCliente()` no muestra el aviso de saldo a favor
