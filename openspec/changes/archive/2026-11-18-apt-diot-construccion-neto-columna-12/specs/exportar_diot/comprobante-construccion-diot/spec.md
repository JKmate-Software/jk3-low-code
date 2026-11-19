# Spec Delta

## MODIFIED Requirements

### Requirement: Columnas 16 y 38 de la DIOT
Por proveedor, `PROC_EXPORTAR_DIOT` SHALL sumar la `IMPORTE_BASE` de los renglones del borrador con
`ES_CONSTRUCCION_DIOT` = 1 e `IMPORTE_IVA` <> 0 en `VALOR_TOTAL_ACTOS_16`, junto con la de los demás
renglones con IVA, truncando el total a entero. `P_COL_16` SHALL valer 0. La suma de su `IMPORTE_IVA`
va a `P_COL_38`, redondeada a 2 decimales, sin `P_FACTOR` y fuera de `IVA_ACREDITABLE_16`, `P_COL_23` y
`P_COL_36`.

#### Scenario: Proveedor con facturas de construcción en octubre
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` en tepic-prod con los 6 comprobantes de prueba corregidos del proveedor 10352 (RFC MLC890417H47)
- **THEN** su renglón tiene `VALOR_TOTAL_ACTOS_16` = 1928264 (377131.73 de otras compras + 1551132.78 de construcción, truncado), `P_COL_16` = 0 y `P_COL_38` = 248181.26, para cualquier factor

#### Scenario: Proveedor solo con construcción
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` en tepic-prod para el proveedor 10436 (RFC SIO020814TB0), que solo tiene renglones con IVA de construcción
- **THEN** su renglón tiene `VALOR_TOTAL_ACTOS_16` = 3644, `P_COL_16` = 0, `P_COL_38` = 583.09 e `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36` en 0

#### Scenario: Construcción fuera de las columnas del 16%
- **WHEN** se compara `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` del proveedor 10352 antes y después del change apt-diot-construccion-neto-columna-12
- **THEN** `IVA_ACREDITABLE_16`, `P_COL_23`, `P_COL_36` y `P_COL_50` no cambian, y solo cambian `VALOR_TOTAL_ACTOS_16` (sube en la base de construcción) y `P_COL_16` (pasa a 0)

#### Scenario: Proveedor sin comprobantes marcados
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` para un proveedor sin comprobantes de tipos con `ES_CONSTRUCCION_DIOT` = 1
- **THEN** `P_COL_16` = 0, `P_COL_38` = 0 y las demás columnas dan lo mismo que antes del change

#### Scenario: Tipo de la columna 38
- **WHEN** se consulta `RDB$PROCEDURE_PARAMETERS` de `PROC_EXPORTAR_DIOT`
- **THEN** `P_COL_38` es `NUMERIC(18,2)`, y las 3 entradas y las demás 53 salidas conservan nombre, orden y tipo
