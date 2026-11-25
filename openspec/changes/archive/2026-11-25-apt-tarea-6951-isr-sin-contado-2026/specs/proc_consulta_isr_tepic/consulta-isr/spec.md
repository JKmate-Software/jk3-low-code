## ADDED Requirements

### Requirement: Ventas de contado fuera del reporte

`PROC_CONSULTA_ISR_TEPIC` SHALL omitir los contratos de contado de cualquier fecha de venta. Un
contrato es de contado si su crédito cumple las dos condiciones:

- la condición de venta tiene plazo 0 meses;
- tiene 3 cuotas activas (no anuladas, número de cuota mayor a 0) o menos.

Los 4 contratos sin crédito del requirement "Contratos de contado de $1 informados por Intelisis"
SHALL seguir saliendo.

#### Scenario: Venta de contado de 2026
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2026-01-31', '2025-12-31')`
- **AND** un contrato de enero de 2026 tiene la condición de venta 68 "CONTADO CTTO" sin cuotas, por ejemplo 142314 o 144982
- **THEN** el contrato no aparece en el resultado

#### Scenario: Los 20 contratos de enero de 2026
- **WHEN** se compara la salida de `PROC_CONSULTA_ISR_TEPIC('2026-01-31', '2025-12-31')` contra la anterior (21.621 filas)
- **THEN** devuelve 21.601 filas
- **AND** las 20 que faltan son los contratos de `workspace/isr/ISR Enero 2026.xlsx`
- **AND** ninguna fila con fecha de venta desde el 01/01/2026 tiene `PLAZO` 0

#### Scenario: Venta financiada de 2026
- **WHEN** un contrato de 2026 tiene una condición de venta con plazo mayor a 0
- **THEN** sigue apareciendo en el resultado, igual que antes

#### Scenario: Ventas migradas sin cambios
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`
- **THEN** devuelve 21.367 filas
- **AND** la suma de cada columna de importe es la misma que antes del cambio
