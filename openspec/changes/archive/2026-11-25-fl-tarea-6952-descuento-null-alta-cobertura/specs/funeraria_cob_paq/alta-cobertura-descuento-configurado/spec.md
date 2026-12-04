# Spec Delta

## ADDED Requirements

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
