# Spec Delta

## ADDED Requirements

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
