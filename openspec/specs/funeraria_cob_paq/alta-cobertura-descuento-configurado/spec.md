# alta-cobertura-descuento-configurado Specification

## Purpose

Al agregar una cobertura de una entidad a un servicio de sepelio, el monto que la entidad cubre
debe respetar el descuento configurado por artículo en `COBERTURAS_ARTICULOS_FACTURAR`, y el alta
no debe insertar el registro para luego revertirlo cuando resulta duplicado.

## Requirements

### Requirement: Registro del descuento configurado en el campo DESCUENTO
El procedure `PROC_INSERT_COBERTURA_X_CODIGO` (invocado por el webservice `Insertar_Cob_Sep` desde
el evento `BTNAGREGAR_CLICK` de `abm/funeraria_cob_paq`) SHALL calcular e insertar en el campo
`DESCUENTO` de `SERVICIO_SEPELIO_ENTIDADES` la suma de `COBERTURAS_ARTICULOS_FACTURAR.DESCUENTO` de
los artículos asociados a la cobertura, **sin alterar** el cálculo de `MONTO_CUBRE` (que sigue
siendo la suma de `MONTO`, sin descontar).

#### Scenario: Alta de cobertura con artículos que tienen descuento configurado
- **WHEN** se agrega una cobertura de entidad cuyos artículos en `COBERTURAS_ARTICULOS_FACTURAR`
  tienen `DESCUENTO` mayor a 0
- **THEN** el campo `DESCUENTO` insertado en `SERVICIO_SEPELIO_ENTIDADES` es la suma de `DESCUENTO`
  de esos artículos, y `MONTO_CUBRE` sigue siendo la suma de `MONTO` sin descontar (sin cambios)

#### Scenario: Alta de cobertura con artículos sin descuento configurado
- **WHEN** se agrega una cobertura de entidad cuyos artículos en `COBERTURAS_ARTICULOS_FACTURAR`
  tienen `DESCUENTO` igual a 0
- **THEN** el campo `DESCUENTO` insertado es 0 (hoy queda sin valor porque el insert ni siquiera
  incluye la columna) y `MONTO_CUBRE` no cambia

### Requirement: Validación de duplicado antes de insertar
El evento `BTNAGREGAR_CLICK` de `abm/funeraria_cob_paq` SHALL validar si la cobertura ya está
agregada para la misma entidad y el mismo servicio de sepelio **antes** de invocar
`Insertar_Cob_Sep`, en vez de insertar primero y revertir después con `Elim_Cob_Sep` cuando detecta
el duplicado.

#### Scenario: Cobertura con entidad ya agregada previamente
- **WHEN** el usuario intenta agregar una cobertura que ya está agregada con la misma entidad para
  el mismo servicio de sepelio
- **THEN** el sistema muestra el mensaje "No puede volver a insertar la misma cobertura con
  Entidad" sin llegar a insertar un registro duplicado en `SERVICIO_SEPELIO_ENTIDADES`

#### Scenario: Cobertura nueva sin duplicado
- **WHEN** el usuario agrega una cobertura de entidad que todavía no está agregada para ese
  servicio de sepelio
- **THEN** el sistema la inserta normalmente en `SERVICIO_SEPELIO_ENTIDADES` en un único paso, sin
  pasar por un insert seguido de un delete

### Requirement: Pesificación del monto cubierto para coberturas en moneda extranjera
`PROC_INSERT_COBERTURA_X_CODIGO` SHALL, al calcular `MONTO_CUBRE` como
`SUM(COBERTURAS_ARTICULOS_FACTURAR.MONTO)` de los artículos asociados a la cobertura, pesificar ese
total invocando `PROC_COTIZAR_MONEDA` cuando `COBERTURA.COD_MONEDA` no es `NULL` y es distinto de la
moneda corriente del sistema (`MONEDA_COR`), guardando `COD_MONEDA` y `COTIZACION` junto con el monto
ya pesificado en la fila nueva de `SERVICIO_SEPELIO_ENTIDADES`. Cuando `COBERTURA.COD_MONEDA` es
`NULL` o coincide con `MONEDA_COR`, `COD_MONEDA` y `COTIZACION` quedan `NULL` y `MONTO_CUBRE` no
sufre ninguna conversión (comportamiento actual, sin cambios). El campo `DESCUENTO` no se pesifica en
ningún caso. Para los proyectos `PRJ_VALLE_UNIDOS` y `PRJ_IVAN_MARTINEZ`, el monto pesificado SHALL
quedar redondeado (`ROUND`); para cualquier otro proyecto, sin redondeo adicional más allá del que ya
impone el tipo de dato de la columna.

#### Scenario: Alta de cobertura con entidad cuya moneda configurada es distinta de la local
- **WHEN** se agrega una cobertura con entidad cuya `COBERTURA.COD_MONEDA` es distinto de
  `MONEDA_COR`
- **THEN** `SERVICIO_SEPELIO_ENTIDADES` guarda ese `COD_MONEDA`, la `COTIZACION` vigente a la fecha
  de alta, y `MONTO_CUBRE` igual a `SUM(COBERTURAS_ARTICULOS_FACTURAR.MONTO)` multiplicado por esa
  cotización

#### Scenario: Alta de cobertura con entidad en la moneda local o sin moneda configurada
- **WHEN** se agrega una cobertura con entidad cuya `COBERTURA.COD_MONEDA` es `NULL` o coincide con
  `MONEDA_COR`
- **THEN** `SERVICIO_SEPELIO_ENTIDADES` guarda `COD_MONEDA = NULL`, `COTIZACION = NULL`, y
  `MONTO_CUBRE` sin ninguna diferencia respecto al comportamiento anterior a este change

#### Scenario: Alta en moneda distinta de la local para PRJ_VALLE_UNIDOS o PRJ_IVAN_MARTINEZ
- **WHEN** se agrega una cobertura con entidad en una moneda distinta de `MONEDA_COR`, y el
  precompilador activo es `PRJ_VALLE_UNIDOS` o `PRJ_IVAN_MARTINEZ`
- **THEN** el `MONTO_CUBRE` pesificado queda redondeado (`ROUND`) antes de guardarse

### Requirement: Alta de cobertura sin artículos a facturar
`PROC_INSERT_COBERTURA_X_CODIGO` SHALL insertar la cobertura sin error aunque no tenga filas en
`COBERTURAS_ARTICULOS_FACTURAR` o todos sus `DESCUENTO`/`MONTO` sean `NULL`. En ese caso, la fila de
`SERVICIO_SEPELIO_ENTIDADES` queda con `DESCUENTO = 0` y `MONTO_CUBRE = 0`, y el SP devuelve la
fila de la cobertura con `MONTO = 0`.

#### Scenario: Cobertura sin artículos a facturar
- **WHEN** se agrega desde `abm/funeraria_cob_paq` (webservice `Insertar_Cob_Sep`) una cobertura
  que no tiene filas en `COBERTURAS_ARTICULOS_FACTURAR`
- **THEN** no se produce `validation error for variable V_DESCUENTO`, se inserta la fila en
  `SERVICIO_SEPELIO_ENTIDADES` con `DESCUENTO = 0` y `MONTO_CUBRE = 0`, y el SP devuelve `MONTO = 0`

#### Scenario: Cobertura con artículos cuyo DESCUENTO es NULL
- **WHEN** se agrega una cobertura cuyos artículos en `COBERTURAS_ARTICULOS_FACTURAR` tienen todos
  `DESCUENTO` en `NULL`
- **THEN** la fila de `SERVICIO_SEPELIO_ENTIDADES` queda con `DESCUENTO = 0` y `MONTO_CUBRE` igual
  a la suma de `MONTO` (pesificada si corresponde), sin error

#### Scenario: Cobertura con artículos y descuento configurado no cambia
- **WHEN** se agrega una cobertura con artículos en `COBERTURAS_ARTICULOS_FACTURAR` con `MONTO` y
  `DESCUENTO` cargados
- **THEN** `MONTO_CUBRE`, `DESCUENTO`, `COD_MONEDA` y `COTIZACION` se calculan igual que antes de
  este change
