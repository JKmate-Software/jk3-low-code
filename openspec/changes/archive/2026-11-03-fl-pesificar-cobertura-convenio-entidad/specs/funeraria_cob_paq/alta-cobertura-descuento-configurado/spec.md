## ADDED Requirements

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
