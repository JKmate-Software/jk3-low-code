# modulo-origen-asiento Specification

## Purpose

Muestra en la grilla de anulación de asientos (`gridasientos`, formulario `abm/anulacionasientos`)
de qué módulo del sistema proviene cada asiento contable, para que el operador pueda identificarlo
sin salir del formulario antes de anularlo.

## Requirements

### Requirement: Columna Modulo en la grilla de anulación
La grilla `gridasientos` (control `100081467`) del formulario `abm/anulacionasientos` SHALL mostrar
una columna `MODULO` con el módulo de origen de cada asiento listado, ubicada después de la columna
`Comprob.` (`NRO_COMPROBANTE`).

#### Scenario: Asiento originado en un movimiento de fondos
- **WHEN** el asiento tiene un registro asociado en `MOVIMIENTOS_FONDOS` (por
  `COD_ASIENTO_CONTABLE`)
- **THEN** la columna `MODULO` de esa fila muestra el valor de `MOVIMIENTOS_FONDOS.MODULO`

#### Scenario: Asiento originado en un comprobante de módulo
- **WHEN** el asiento no tiene registro en `MOVIMIENTOS_FONDOS` pero sí tiene un registro asociado
  en `ASIENTOS_MODULOS` (por `COD_ASIENTO_CONTABLE`)
- **THEN** la columna `MODULO` de esa fila muestra el valor de `ASIENTOS_MODULOS.MODULO`

#### Scenario: Asiento cargado manualmente en contabilidad
- **WHEN** el asiento no tiene registro ni en `MOVIMIENTOS_FONDOS` ni en `ASIENTOS_MODULOS`
- **THEN** la columna `MODULO` de esa fila se muestra vacía y la fila se lista igual que antes de
  este cambio (mismas columnas restantes, misma fila presente en el resultado)

#### Scenario: Asiento de fondos sin número de comprobante propio
- **WHEN** el asiento tiene un registro en `MOVIMIENTOS_FONDOS` cuyo `NRO_COMPROBANTE` es `NULL`
- **THEN** la columna `MODULO` de esa fila muestra el valor de `MOVIMIENTOS_FONDOS.MODULO` (nunca
  el de `ASIENTOS_MODULOS`, aunque el asiento también tuviera un registro allí)

### Requirement: Resultado de la búsqueda de asientos a anular no cambia de cantidad ni de columnas existentes
Exponer el módulo de origen SHALL hacerse sin alterar la cantidad de filas que devuelve la búsqueda
de asientos a anular (`asiento_x_anular` / `PROC_GET_ASIENTOS_X_ANULAR`) ni el valor de ninguna de
sus columnas existentes (`FECHA`, `CODIGO_ASIENTO`, `DESCRIPCION`, `NRO_COMPROBANTE`, `DEBE`,
`HABER`, `TOTAL`), en ninguna de las dos formas de búsqueda del formulario (con o sin número de
comprobante).

#### Scenario: Búsqueda por número de comprobante no duplica filas
- **WHEN** se busca por un número de comprobante (`PNRO_COMPROBANTE` no nulo) y existen registros
  de un mismo asiento en más de una de las tres fuentes que arma la búsqueda (movimientos de
  fondos, comprobantes de proveedores, comprobantes por talonario)
- **THEN** el asiento aparece la misma cantidad de veces en el resultado que antes de agregar la
  columna `MODULO` (no se generan filas adicionales por el campo nuevo)

#### Scenario: Búsqueda general no cambia de comportamiento
- **WHEN** se busca sin número de comprobante (`PNRO_COMPROBANTE` nulo), por rango de fecha y/o de
  código de asiento
- **THEN** la cantidad de asientos devueltos y el valor de sus columnas existentes es idéntico al
  comportamiento previo a este cambio

### Requirement: La anulación de asientos no se ve afectada
El flujo de selección y anulación de asientos del formulario (`Anular_Periodo` ->
`PROC_LLENAR_TABLA_TEMP_FILTRO` -> `PROC_ANULAR_ASIENTOS_JK3`) SHALL seguir funcionando sin cambios
tras agregar la columna `MODULO`.

#### Scenario: Anular asientos seleccionados
- **WHEN** el operador selecciona una o más filas de la grilla (ya con la columna `MODULO` visible)
  y ejecuta la anulación
- **THEN** el resultado de la anulación es el mismo que se obtenía antes de este cambio
