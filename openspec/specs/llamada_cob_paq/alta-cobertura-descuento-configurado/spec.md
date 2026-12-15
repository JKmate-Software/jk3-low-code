# alta-cobertura-descuento-configurado Specification

## Purpose

Al agregar una cobertura de entidad a una llamada de call center, el monto que la entidad cubre
debe respetar el descuento configurado por artículo en `COBERTURAS_ARTICULOS_FACTURAR`, igual que
en el servicio de sepelio ya facturado.

## Requirements

### Requirement: Registro del descuento configurado en el campo DESCUENTO
El procedure `PROC_INS_COB_LLAMADA_COMPL` (invocado por el webservice del mismo nombre desde el
evento `CONTROL_FORM_10038943_CLICK` de `abm/llamada_cob_paq`) SHALL calcular e insertar, cuando la
cobertura corresponde a una entidad (`COD_ENTIDAD IS NOT NULL`), en el campo `DESCUENTO` de
`CALL_CENTER_COBERTURAS` (columna nueva agregada a esta tabla por este change, dominio `T_MONEDA`)
la suma de `COBERTURAS_ARTICULOS_FACTURAR.DESCUENTO` de los artículos asociados a la cobertura,
**sin alterar** el cálculo de `MONTO_CUBRE` (que sigue siendo la suma de `MONTO`, sin descontar).

#### Scenario: Alta de cobertura de entidad con artículos que tienen descuento configurado
- **WHEN** se agrega una cobertura de entidad cuyos artículos en `COBERTURAS_ARTICULOS_FACTURAR`
  tienen `DESCUENTO` mayor a 0
- **THEN** el campo `DESCUENTO` insertado en `CALL_CENTER_COBERTURAS` es la suma de `DESCUENTO` de
  esos artículos, y `MONTO_CUBRE` sigue siendo la suma de `MONTO` sin descontar (sin cambios)

#### Scenario: Alta de cobertura de entidad con artículos sin descuento configurado
- **WHEN** se agrega una cobertura de entidad cuyos artículos en `COBERTURAS_ARTICULOS_FACTURAR`
  tienen `DESCUENTO` igual a 0
- **THEN** el campo `DESCUENTO` insertado es 0 y `MONTO_CUBRE` no cambia

#### Scenario: Descuento registrado sin visualización en la grilla
- **WHEN** se agrega una cobertura de entidad con descuento configurado
- **THEN** el valor queda registrado en `CALL_CENTER_COBERTURAS.DESCUENTO`, aunque la grilla de
  `abm/llamada_cob_paq` no lo muestre en pantalla (fuera de alcance de este change, ver `design.md`)

#### Scenario: Alta de cobertura sin entidad (proporcional a artículos)
- **WHEN** se agrega una cobertura sin entidad asociada (`COD_ENTIDAD IS NULL`)
- **THEN** el cálculo de `MONTO_CUBRE` a partir de la diferencia entre artículos y coberturas ya
  cargadas no se modifica por este change

### Requirement: Propagación del descuento al convertir la llamada en servicio de sepelio
El procedure `PROC_LLAMADA_A_SERVICIO_SEP` (invocado por el webservice `Insertar_Llamada_a_Ser_Sep`
al convertir una llamada en servicio de sepelio) SHALL propagar el valor de
`CALL_CENTER_COBERTURAS.DESCUENTO` al campo `DESCUENTO` de `SERVICIO_SEPELIO_ENTIDADES` para cada
cobertura copiada, en vez de insertar el literal `0`.

#### Scenario: Conversión de llamada con descuento configurado
- **WHEN** se convierte en servicio de sepelio una llamada que tiene una cobertura de entidad con
  `DESCUENTO` registrado en `CALL_CENTER_COBERTURAS`
- **THEN** la fila creada en `SERVICIO_SEPELIO_ENTIDADES` para esa cobertura tiene el mismo valor de
  `DESCUENTO`, no `0`

#### Scenario: Conversión de llamada sin descuento
- **WHEN** se convierte en servicio de sepelio una llamada cuya cobertura tiene `DESCUENTO` igual a
  0 en `CALL_CENTER_COBERTURAS`
- **THEN** la fila creada en `SERVICIO_SEPELIO_ENTIDADES` tiene `DESCUENTO` igual a 0 (sin cambios
  de comportamiento para este caso)

### Requirement: Visualización del descuento en la grilla de coberturas
La grilla de coberturas de `abm/llamada_cob_paq` SHALL mostrar el campo `DESCUENTO` de
`CALL_CENTER_COBERTURAS` para cada cobertura, como texto de solo lectura (no editable, a diferencia
del monto).

#### Scenario: Cobertura con descuento configurado
- **WHEN** se muestra la grilla de coberturas de una llamada que tiene una cobertura con `DESCUENTO`
  mayor a 0
- **THEN** la fila correspondiente muestra ese valor de `DESCUENTO` en pantalla, además del monto ya
  visible hoy

#### Scenario: Cobertura sin descuento configurado
- **WHEN** se muestra la grilla de coberturas de una llamada cuya cobertura tiene `DESCUENTO` igual
  a 0
- **THEN** la fila muestra `DESCUENTO` en 0, sin romper la visualización del monto existente

### Requirement: Pesificación del monto cubierto para coberturas de entidad en moneda extranjera
`PROC_INS_COB_LLAMADA_COMPL` SHALL, al calcular `MONTO_CUBRE` como
`SUM(COBERTURAS_ARTICULOS_FACTURAR.MONTO)` de los artículos asociados a la cobertura (rama
`COD_ENTIDAD IS NOT NULL`), pesificar ese total invocando `PROC_COTIZAR_MONEDA` cuando
`COBERTURA.COD_MONEDA` no es `NULL` y es distinto de la moneda corriente del sistema (`MONEDA_COR`),
guardando `COD_MONEDA` y `COTIZACION` junto con el monto ya pesificado en la fila nueva de
`CALL_CENTER_COBERTURAS`. Cuando `COBERTURA.COD_MONEDA` es `NULL` o coincide con `MONEDA_COR`,
`COD_MONEDA` y `COTIZACION` quedan `NULL` y `MONTO_CUBRE` no sufre ninguna conversión (comportamiento
actual, sin cambios). El campo `DESCUENTO` no se pesifica en ningún caso. La rama sin entidad
(`COD_ENTIDAD IS NULL`, `MONTO_CUBRE` calculado como la diferencia entre artículos y coberturas ya
cargadas) no se modifica por este change. Para los proyectos `PRJ_VALLE_UNIDOS` y
`PRJ_IVAN_MARTINEZ`, el monto pesificado SHALL quedar redondeado (`ROUND`); para cualquier otro
proyecto, sin redondeo adicional más allá del que ya impone el tipo de dato de la columna.

#### Scenario: Alta de cobertura de entidad cuya moneda configurada es distinta de la local
- **WHEN** se agrega una cobertura de entidad (`COD_ENTIDAD IS NOT NULL`) cuya `COBERTURA.COD_MONEDA`
  es distinto de `MONEDA_COR`
- **THEN** `CALL_CENTER_COBERTURAS` guarda ese `COD_MONEDA`, la `COTIZACION` vigente a la fecha de
  alta, y `MONTO_CUBRE` igual a `SUM(COBERTURAS_ARTICULOS_FACTURAR.MONTO)` multiplicado por esa
  cotización

#### Scenario: Alta de cobertura de entidad en la moneda local o sin moneda configurada
- **WHEN** se agrega una cobertura de entidad cuya `COBERTURA.COD_MONEDA` es `NULL` o coincide con
  `MONEDA_COR`
- **THEN** `CALL_CENTER_COBERTURAS` guarda `COD_MONEDA = NULL`, `COTIZACION = NULL`, y `MONTO_CUBRE`
  sin ninguna diferencia respecto al comportamiento anterior a este change

#### Scenario: Alta en moneda distinta de la local para PRJ_VALLE_UNIDOS o PRJ_IVAN_MARTINEZ
- **WHEN** se agrega una cobertura de entidad en una moneda distinta de `MONEDA_COR`, y el
  precompilador activo es `PRJ_VALLE_UNIDOS` o `PRJ_IVAN_MARTINEZ`
- **THEN** el `MONTO_CUBRE` pesificado queda redondeado (`ROUND`) antes de guardarse

#### Scenario: Alta de cobertura sin entidad no se ve afectada
- **WHEN** se agrega una cobertura sin entidad asociada (`COD_ENTIDAD IS NULL`)
- **THEN** el cálculo de `MONTO_CUBRE` a partir de la diferencia entre artículos y coberturas ya
  cargadas no cambia, y `COD_MONEDA`/`COTIZACION` quedan `NULL`

### Requirement: Alta de cobertura de entidad sin artículos a facturar
`PROC_INS_COB_LLAMADA_COMPL` SHALL insertar la cobertura de entidad (`COD_ENTIDAD IS NOT NULL`) sin
error aunque no tenga filas en `COBERTURAS_ARTICULOS_FACTURAR` o todos sus `DESCUENTO`/`MONTO` sean
`NULL`. En ese caso, la fila de `CALL_CENTER_COBERTURAS` queda con `DESCUENTO = 0` y
`MONTO_CUBRE = 0`, y el SP devuelve `RESULTADO = 1` con el `ORDEN_COBERTURA` asignado.

#### Scenario: Cobertura de entidad sin artículos a facturar
- **WHEN** se agrega desde `abm/llamada_cob_paq` (webservice `PROC_INS_COB_LLAMADA_COMPL`) una
  cobertura de entidad que no tiene filas en `COBERTURAS_ARTICULOS_FACTURAR`
- **THEN** no se produce `validation error for variable V_DESCUENTO`, se inserta la fila en
  `CALL_CENTER_COBERTURAS` con `DESCUENTO = 0` y `MONTO_CUBRE = 0`, y el SP devuelve `RESULTADO = 1`

#### Scenario: Cobertura de entidad con artículos cuyo DESCUENTO es NULL
- **WHEN** se agrega una cobertura de entidad cuyos artículos en `COBERTURAS_ARTICULOS_FACTURAR`
  tienen todos `DESCUENTO` en `NULL`
- **THEN** la fila de `CALL_CENTER_COBERTURAS` queda con `DESCUENTO = 0` y `MONTO_CUBRE` igual a
  la suma de `MONTO` (pesificada si corresponde), sin error

#### Scenario: Cobertura de entidad con artículos y descuento configurado no cambia
- **WHEN** se agrega una cobertura de entidad con artículos en `COBERTURAS_ARTICULOS_FACTURAR` con
  `MONTO` y `DESCUENTO` cargados
- **THEN** `MONTO_CUBRE`, `DESCUENTO`, `COD_MONEDA` y `COTIZACION` se calculan igual que antes de
  este change
