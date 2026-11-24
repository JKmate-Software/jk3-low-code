# proc_consulta_isr_tepic/consulta-isr Specification

## Purpose

Reporte de ISR por contrato de Tepic (`PROC_CONSULTA_ISR_TEPIC`), que coincide con lo informado por
Intelisis para las ventas migradas, y las tablas permanentes que lo alimentan (`ISR_AJUSTES`,
`ISR_ABONOS_MIG`).

## Requirements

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
- **WHEN** se compara la salida de `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` contra `TMP_ISR_V2_EXCEL` sin la copia CXC de CEN6267
- **THEN** las 21.367 filas tienen un renglón del Excel con el mismo `MOVID`, el mismo artículo y el mismo folio

#### Scenario: Sin cambios en el resto del reporte por el folio
- **WHEN** se compara la salida del SP con el folio por artículo contra la anterior para `('2025-12-31', '2024-12-31')`
- **THEN** la suma de cada columna de importe de los contratos con crédito es la misma; solo cambia `FACTURA_CFDI`

### Requirement: Contratos de contado de $1 informados por Intelisis
`PROC_CONSULTA_ISR_TEPIC` SHALL incluir, aunque no tengan crédito, los contratos de contado 129644
(MA8796), 129819 (MA8824), 134083 (BR4273) y 137194 (BR4737). Son el segundo producto, de $1, de
propuestas financiadas, y Intelisis los informa con su propio folio. Su `SALDO_TOTAL` SHALL ser 0.
Ningún otro contrato sin crédito SHALL entrar al reporte.

#### Scenario: Los 4 contratos aparecen
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`
- **THEN** devuelve 21.367 filas, y los contratos 129644, 129819, 134083 y 137194 salen con el folio de su renglón en el Excel, `TOTAL_DEL_PRODUCTO` 1 y `SALDO_TOTAL` 0

#### Scenario: Otro contrato sin crédito
- **WHEN** un contrato sin crédito no es uno de esos 4
- **THEN** no aparece en el resultado, igual que antes
