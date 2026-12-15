## ADDED Requirements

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
