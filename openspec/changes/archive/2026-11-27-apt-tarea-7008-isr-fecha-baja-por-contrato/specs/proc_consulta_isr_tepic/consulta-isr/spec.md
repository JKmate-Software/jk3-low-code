# Spec Delta

## ADDED Requirements

### Requirement: Fecha de baja por contrato en ventas migradas
En ventas migradas (< 01/01/2026), `PROC_CONSULTA_ISR_TEPIC` SHALL informar en `FECHA_BAJA` y
`FECHACANCELACION` la última fecha de las ventas 'Cancelacion Contrato' / 'Cancela Contrato SS' de
`MIG_VENTA` en estatus `CONCLUIDO` del artículo del contrato. Si no hay del artículo exacto, usa las
del mismo prefijo de 5 caracteres que ningún otro contrato de la propuesta tenga como artículo. Sin
ninguna, informa la `FECHA_BAJA` de `CONTRATOS`.

#### Scenario: Propuesta con un solo contrato cancelado
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`
- **AND** la propuesta 98128 tiene cancelado solo el contrato 119848 (ATAU-4200), con la cancelación 718251 del 11/04/2022
- **THEN** 119848 sale con `FECHA_BAJA` y `FECHACANCELACION` 11/04/2022
- **AND** los vigentes 119846 (LOCAL-0061) y 119847 (SERV-0018) salen con `FECHA_BAJA` y `FECHACANCELACION` nulas

#### Scenario: Cancelación anulada en Intelisis
- **WHEN** la única cancelación del artículo de un contrato en `MIG_VENTA` tiene `ESTATUS` 'CANCELADO' (por ejemplo los contratos vigentes de la propuesta 82019)
- **THEN** el reporte no la usa, y el contrato sale con la `FECHA_BAJA` de `CONTRATOS`

#### Scenario: Prefijo compartido con un artículo propio
- **WHEN** la propuesta 7146 tiene la cancelación de ATAU-4200, que es el artículo de su contrato cancelado, y el contrato 13170 (ATAU-5000) sigue vigente
- **THEN** 13170 no toma esa fecha por el prefijo `ATAU-`

#### Scenario: Varias cancelaciones del mismo artículo
- **WHEN** el contrato 103699 (SERV-0010) tiene cancelaciones `CONCLUIDO` del 14/03, 16/03 y 29/03/2022
- **THEN** sale con `FECHA_BAJA` y `FECHACANCELACION` 29/03/2022

#### Scenario: Sin cambios en importes ni en cantidad de filas
- **WHEN** se compara la salida de `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` contra la anterior al cambio
- **THEN** devuelve 21.367 filas y la suma de cada columna de importe es la misma
- **AND** ningún contrato con estado VIGENTE en `CONTRATOS` sale con `FECHA_BAJA`, salvo los que tienen una cancelación `CONCLUIDO` de su artículo en `MIG_VENTA` (91575, 107103, 133820), si entran al reporte
