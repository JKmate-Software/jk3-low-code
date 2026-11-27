# Spec Delta

## Purpose

Reporte de ISR por contrato de Tepic (`PROC_CONSULTA_ISR_TEPIC`), que coincide con lo informado por
Intelisis para las ventas migradas, y las tablas permanentes que lo alimentan (`ISR_AJUSTES`,
`ISR_ABONOS_MIG`).

## ADDED Requirements

### Requirement: Ajustes del ejercicio por contrato
La base SHALL tener la tabla `ISR_AJUSTES` (`COD_CONTRATO`, `EJERCICIO`, `CONCEPTO`, `IMPORTE`,
`OBSERVACIONES`, `FECHA_ALTA`), con PK (`COD_CONTRATO`, `EJERCICIO`, `CONCEPTO`). `CONCEPTO` es el
nombre de una columna de salida de `PROC_CONSULTA_ISR_TEPIC`, e `IMPORTE` es lo que el SP le resta a
esa columna en el ejercicio de `FECHA_HASTA`.

#### Scenario: Carga inicial del ejercicio 2025
- **WHEN** se consulta `ISR_AJUSTES` después de la carga
- **THEN** tiene 3.444 filas con `EJERCICIO` 2025, iguales en contrato, concepto e importe a `TMP_ISR_AJUSTES`

### Requirement: Movimientos de cobro migrados de Intelisis
La base SHALL tener la tabla `ISR_ABONOS_MIG` con los movimientos `CONCLUIDO` de Intelisis que aplican
los documentos de cada propuesta. Cada fila trae su fecha, su tipo (`MOV`), el tipo del documento
aplicado (`MOV_DOC`), el importe en pesos y el crédito JK (`COD_CREDITO`). Hay una fila por renglón de
`MIG_CXCD`, sin repetir.

#### Scenario: Copia de la fuente del cruce
- **WHEN** se consulta `ISR_ABONOS_MIG` después de la carga
- **THEN** tiene 1.252.761 filas, con los mismos `COUNT(*)` y `SUM(IMPORTE)` por `MOV` y `ORIGEN_CRED` que `TMP_ABONOS_MIG_MOV`, y ningún (`ID_MOV`, `RENGLON`, `RENGLONSUB`) repetido

### Requirement: Reporte de ISR por contrato
`PROC_CONSULTA_ISR_TEPIC(FECHA_HASTA, FECHA_CORTE)` SHALL devolver una fila por contrato con crédito,
con las mismas columnas y reglas que `TMP_PROC_COBROS_ACT` v10. En ventas migradas (< 01/01/2026), lee
los abonos y las bonificaciones de `ISR_ABONOS_MIG` y resta los ajustes de `ISR_AJUSTES` del ejercicio
de `FECHA_HASTA`.

#### Scenario: Igual a la copia validada contra Intelisis
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` y `TMP_PROC_COBROS_ACT('2025-12-31', '2024-12-31')`
- **THEN** los dos devuelven 21.363 filas, y la suma de cada columna de importe coincide (diferencia menor a 0,01)

#### Scenario: Casos testigo
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`
- **THEN** el crédito 114951 (BR2013) informa `ABONOS_TOTAL_ANT` 6.412,93 y `ABONOS_TOTAL_ANIO_ACT` 112,07; el contrato de CEN6475 (134037) `ABONOS_TOTAL_ANIO_ACT` 9.397,72 y `BONIFICACIONES_ANIO_ACT` 352,34; y MA9946 mantiene `SALDO_TOTAL` 108.612,00

#### Scenario: Independiente de los objetos TMP_
- **WHEN** se consulta `RDB$DEPENDENCIES` de `PROC_CONSULTA_ISR_TEPIC`
- **THEN** no figura ningún objeto con prefijo `TMP_`
