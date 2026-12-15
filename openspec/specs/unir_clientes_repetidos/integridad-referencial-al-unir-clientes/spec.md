# Integridad Referencial al Unir Clientes Specification

## Purpose

Garantiza que al unir dos clientes duplicados con `UNIR_CLIENTE_REPETIDO`, todas las filas del cliente eliminado en `CONTRATOS_FIRMAS` e `HIST_CAMBIOS_CLIENTE` queden reasignadas o descartadas sin conflicto antes del `DELETE FROM CLIENTES`, para que la operación no falle por violación de foreign key.

## Requirements

### Requirement: Reasignación de CONTRATOS_FIRMAS sin violar la PK compuesta
Al ejecutar `UNIR_CLIENTE_REPETIDO(COD_CLIENTE_ELIMINA, COD_CLIENTE_QUEDA)`, el sistema SHALL reasignar a `COD_CLIENTE_QUEDA` toda fila de `CONTRATOS_FIRMAS` que pertenezca a `COD_CLIENTE_ELIMINA` para la cual no exista ya una fila con el mismo `COD_CONTRATO` para `COD_CLIENTE_QUEDA`, y SHALL descartar (sin actualizar) cualquier fila remanente de `COD_CLIENTE_ELIMINA` cuyo `COD_CONTRATO` ya esté cubierto por `COD_CLIENTE_QUEDA`, de forma que ninguna fila de `COD_CLIENTE_ELIMINA` quede sin resolver en `CONTRATOS_FIRMAS` antes del `DELETE FROM CLIENTES`.

#### Scenario: El cliente eliminado tiene un contrato que el cliente que queda no tiene
- **WHEN** se ejecuta `UNIR_CLIENTE_REPETIDO(40745, 45895)` y `CONTRATOS_FIRMAS` tiene una fila `(COD_CONTRATO=19562, COD_CLIENTE=40745)` sin fila equivalente para `COD_CLIENTE=45895`
- **THEN** la fila queda reasignada a `(COD_CONTRATO=19562, COD_CLIENTE=45895)` y no se produce violación de `FK_CONTRATOS_FIRMAS1` ni de la PK compuesta `(COD_CONTRATO, COD_CLIENTE)`

#### Scenario: Ambos clientes comparten el mismo contrato en CONTRATOS_FIRMAS
- **WHEN** se ejecuta `UNIR_CLIENTE_REPETIDO(COD_CLIENTE_ELIMINA, COD_CLIENTE_QUEDA)` y `CONTRATOS_FIRMAS` ya tiene una fila para `(COD_CONTRATO, COD_CLIENTE_QUEDA)` además de la fila `(COD_CONTRATO, COD_CLIENTE_ELIMINA)`
- **THEN** la fila de `COD_CLIENTE_ELIMINA` para ese `COD_CONTRATO` se elimina en lugar de actualizarse, y no se produce violación de la PK compuesta `(COD_CONTRATO, COD_CLIENTE)`

### Requirement: Reasignación de HIST_CAMBIOS_CLIENTE
Al ejecutar `UNIR_CLIENTE_REPETIDO(COD_CLIENTE_ELIMINA, COD_CLIENTE_QUEDA)`, el sistema SHALL reasignar a `COD_CLIENTE_QUEDA` toda fila de `HIST_CAMBIOS_CLIENTE` que pertenezca a `COD_CLIENTE_ELIMINA` antes de eliminar el cliente, de forma que ese historial no se pierda por el `ON DELETE CASCADE` de `FK_HIST_CAMBIOS_CLIENTE`.

#### Scenario: El cliente eliminado tiene historial de cambios
- **WHEN** se ejecuta `UNIR_CLIENTE_REPETIDO(40745, 45895)` y `HIST_CAMBIOS_CLIENTE` tiene filas con `COD_CLIENTE=40745`
- **THEN** esas filas quedan con `COD_CLIENTE=45895` (no se pierden por la cascada de `FK_HIST_CAMBIOS_CLIENTE` al borrar el cliente 40745)

### Requirement: Eliminación del cliente duplicado sin referencias huérfanas
Al finalizar `UNIR_CLIENTE_REPETIDO(COD_CLIENTE_ELIMINA, COD_CLIENTE_QUEDA)`, el sistema SHALL eliminar `COD_CLIENTE_ELIMINA` de `CLIENTES` sin que queden filas remanentes en `CONTRATOS_FIRMAS` ni `HIST_CAMBIOS_CLIENTE` que referencien a `COD_CLIENTE_ELIMINA`.

#### Scenario: Unión completa sin errores de FK
- **WHEN** se ejecuta `UNIR_CLIENTE_REPETIDO(40745, 45895)` con datos en `CONTRATOS_FIRMAS` e `HIST_CAMBIOS_CLIENTE` para el cliente 40745
- **THEN** el `DELETE FROM CLIENTES` de `COD_CLIENTE_ELIMINA=40745` se completa sin violación de ninguna foreign key
