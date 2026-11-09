# Spec Delta

## ADDED Requirements

### Requirement: Cada sentencia aplicada queda etiquetada con su change

Al aplicar un script de `db-scripts/` (incluido un rollback) con `firebird-desarrollo`, `jkmate-apply`
SHALL enviar el nombre del change en el parámetro `change` de cada llamada a `execute-query`, para que
la auditoría de DESARROLLO registre a qué change pertenece cada DDL. Las consultas que no aplican
scripts SHALL NOT llevar el parámetro.

#### Scenario: Aplicación de un procedure del change

- **WHEN** `jkmate-apply` ejecuta el `CREATE OR ALTER PROCEDURE PROC_X` confirmado del change `ap-ejemplo`
- **THEN** la llamada a `mcp__firebird-desarrollo__execute-query` lleva `change: "ap-ejemplo"` y la fila de auditoría de `PROC_X` queda con ese change

#### Scenario: SELECT de verificación

- **WHEN** después de aplicar, `jkmate-apply` corre un `SELECT` para verificar el procedure
- **THEN** esa llamada no lleva el parámetro `change`

### Requirement: Server sin soporte del parámetro change

Si el `execute-query` de `firebird-desarrollo` disponible en la sesión no declara el parámetro `change`,
`jkmate-apply` SHALL aplicar igual sin él, SHALL avisar una vez por sesión que esas filas quedan sin
change, y SHALL indicar que se podrán adoptar al archivar. SHALL NOT bloquear la aplicación por esto.

#### Scenario: Fork desactualizado

- **WHEN** el schema de `execute-query` no incluye `change` y el programador confirmó el grupo de scripts
- **THEN** `jkmate-apply` aplica el grupo sin el parámetro y avisa que las filas quedaron sin change y se adoptan en `jkmate-archive`
