# Spec Delta

## ADDED Requirements

### Requirement: Importe del lado que no corresponde en cero
`PROC_IMPORT_CARTOLA` SHALL grabar en `CARTOLAS_BANCOS` y `SEMI_CARTOLAS_BANCOS` el valor 0 (no NULL)
en `DEBE` o `HABER` cuando la línea no tiene importe de ese lado.

#### Scenario: Abono con la celda de cargo vacía
- **WHEN** se importa una línea con abono 150.000 y la celda de cargo vacía
- **THEN** la línea queda con `DEBE = 150000` y `HABER = 0`

#### Scenario: Cargo con la celda de abono vacía
- **WHEN** se importa una línea con cargo 50.000 y la celda de abono vacía
- **THEN** la línea queda con `DEBE = 0` y `HABER = 50000`
