# Spec Delta

## ADDED Requirements

### Requirement: Folio fiscal por artículo del contrato
En los contratos de ventas migradas (anteriores al 01/01/2026), `PROC_CONSULTA_ISR_TEPIC` SHALL
informar en `FACTURA_CFDI` el UUID (`MIG_CFD`, módulo VTAS) de la venta 'Financiamiento' de
`MIG_VENTA` cuyo `VVICSFCONTRATODARTICULO` es el artículo del contrato. El artículo sale de
`DET_COMPROBANTES` del comprobante del contrato. El artículo ATAU-5000 de JakeMate SHALL buscarse
como ATAU-4820, que es su código en Intelisis.

#### Scenario: Propuesta con varios productos
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` y una propuesta migrada tiene varios contratos
- **THEN** cada contrato informa en `FACTURA_CFDI` el folio de la venta de su propio artículo, y no el mismo folio para todos

#### Scenario: Contrato ATAU-5000
- **WHEN** el artículo del contrato en `DET_COMPROBANTES` es ATAU-5000
- **THEN** `FACTURA_CFDI` es el folio de la venta 'Financiamiento' con `VVICSFCONTRATODARTICULO` = 'ATAU-4820'

#### Scenario: Igual al Excel de Intelisis
- **WHEN** se carga la salida de `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` y se compara contra `TMP_ISR_V2_EXCEL` (sin las 5 filas con `EXCLUIR` = 1)
- **THEN** las 21.363 filas tienen un renglón del Excel con el mismo `MOVID`, el mismo artículo y el mismo folio

#### Scenario: Sin cambios en el resto del reporte
- **WHEN** se compara la salida del SP corregido contra la anterior para `('2025-12-31', '2024-12-31')`
- **THEN** la cantidad de filas (21.363) y la suma de cada columna de importe son las mismas; solo cambia `FACTURA_CFDI`
