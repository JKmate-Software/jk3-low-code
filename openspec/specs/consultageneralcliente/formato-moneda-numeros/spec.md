# consultageneralcliente/formato-moneda-numeros Specification

## Purpose

Garantizar que todo importe visible en `abm/consultageneralcliente` (alert de saldo a favor,
campo de cabecera `#SALDO` y las columnas monetarias de sus grillas) se muestre con el símbolo de
moneda y los separadores configurados para la instalación, en vez de formato hardcodeado o ausente.

## Requirements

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

### Requirement: Campo de cabecera Saldo a favor formateado
El control `#SALDO` SHALL mostrar el importe cargado por `cargarSaldoCliente()` con formato de
moneda de la instalación, como control de texto de solo lectura (`INPUT TEXT` con clase
`jk_Moneda` y `readonly`, no `input type="number"`, que no admite separadores).

#### Scenario: Carga de saldo del cliente
- **WHEN** `cargarSaldoCliente()` recibe `resultados[0].SUM` de `getSaldosXcodcliente2`
- **THEN** el control `#SALDO` muestra ese valor formateado con separador de miles,
  `D_CANT_DECIMALES` decimales y símbolo de moneda de la instalación

### Requirement: Columnas monetarias de grilla con formato de moneda
Las columnas monetarias de las grillas GRILLA4 (`SALDO`, `IMPORTE`, `IMPORTE_CONTRATO`),
GrillaContado (`TOTAL`), GrillaPagos (`TOTAL_MOVIMIENTO`, `TOTAL`), GRILLA_PAGOS_CLI (`TOTAL`),
GRILLACUOTAS (`MONTO`), Cremaciones/`CONTROL_FORM_100841875` (`TOTAL_FACTURADO`) y
GRID_SALDO_FAVOR (`SALDO`) SHALL mostrar el importe formateado (separador de miles, símbolo de
moneda y, si el valor tiene parte decimal, separador decimal) y alineado a la derecha, usando el
mecanismo estándar del framework (clase `jk_Moneda` de la columna, aplicada por
`cFuncionesGrillas.js`) en vez de un formato armado a mano en el JS de carga de cada grilla. Un
importe entero se muestra sin decimales (comportamiento estándar de `jk_Moneda`).

#### Scenario: Importe positivo en cualquiera de las 7 grillas
- **WHEN** una de las funciones de carga (`cargarCredCuoperPar()`, `cargarCremacionesPropuesta()`,
  `cargarGRILLACUOTAS()`, `cargarPagosClientes()`, `cargarIngresosConceptos()`,
  `cargarCompContadoTrabajo()`, `cargarSaldosFavor()`) llena su grilla con un valor numérico mayor
  a cero en una de las columnas listadas
- **THEN** la columna muestra el valor formateado (por ejemplo `$ 60.500` con la configuración de
  DESARROLLO) y alineado a la derecha, sin que la función de carga arme el formato a mano

#### Scenario: Importe en cero
- **WHEN** el valor recibido para una columna monetaria es `0`
- **THEN** la columna muestra el valor formateado (por ejemplo `$ 0`), no una celda vacía ni el
  texto `null`

#### Scenario: Importe negativo
- **WHEN** el valor recibido para una columna monetaria es negativo
- **THEN** la columna lo muestra según la configuración de la instalación (signo menos o
  paréntesis, según `D_NEGATIVO_ENTRE_PARENTESIS`)

#### Scenario: Orden numérico de columna monetaria
- **WHEN** el usuario ordena por una de las columnas monetarias formateadas
- **THEN** el orden resultante es numérico (por ejemplo, `9` antes que `15.000`), no alfabético
  sobre el texto formateado

### Requirement: Columnas de cantidad sin formato de moneda
Las columnas de cantidad (`CANTIDAD` en `GRILLA_DET_ARTICULOS` y en las grillas de
reservas/artículos) SHALL seguir mostrándose como enteros, sin decimales ni símbolo de moneda —
no se les aplica la clase `jk_Moneda`.

#### Scenario: Columna CANTIDAD no afectada
- **WHEN** se carga cualquiera de las grillas con columnas `CANTIDAD`
- **THEN** el valor se muestra como entero simple, sin separador de miles, sin decimales y sin
  símbolo de moneda

### Requirement: Buscadores de grilla siguen funcionando tras el cambio de formato
Los buscadores/filtros ya activados sobre las grillas afectadas (por ejemplo
`activarBuscador` sobre `GRILLA_PAGOS_CLI` en `FORM_ONLOAD`) SHALL seguir funcionando después de
aplicar formato de moneda a sus columnas.

#### Scenario: Buscador sobre columna formateada
- **WHEN** el usuario escribe en el buscador de una grilla cuya columna monetaria ahora tiene
  formato de moneda
- **THEN** el buscador sigue filtrando filas correctamente, igual que antes del cambio de formato
