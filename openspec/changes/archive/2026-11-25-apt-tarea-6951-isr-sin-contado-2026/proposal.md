**Tarea JKmate:** #6951 -- Analizar diferencias en el reporte de ISR de enero 2026 - Tepic
**Ticket JKmate:** #72215 -- Reportes Fiscales

# Proposal

## Why

El reporte de ISR de enero de 2026 (`PROC_CONSULTA_ISR_TEPIC('2026-01-31', '2025-12-31')`) informa 20
contratos que no deberían salir (`workspace/isr/ISR Enero 2026.xlsx`). Son ventas de contado
de enero de 2026: condición de venta 68 "CONTADO CTTO", sin cuotas, pagadas al firmar. El SP ya excluye
el contado (regla b: PLAZO 0 y 3 cuotas o menos), pero solo en las ventas migradas, anteriores al
01/01/2026. Las ventas que se cargaron directamente en JakeMate quedaron afuera de esa regla.

## What Changes

- `PROC_CONSULTA_ISR_TEPIC` (cambio p): la regla b vale para todas las ventas. Con el mismo criterio
  (`PLAZO` 0 y crédito con 3 cuotas activas o menos), un contrato de contado no entra al reporte,
  sea cual sea su fecha.
- El reporte de 2025 (`'2025-12-31', '2024-12-31'`) no cambia: para las ventas migradas la regla
  es la misma.
- La excepción del cambio n se mantiene: los 4 contratos de $1 sin crédito siguen saliendo.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `proc_consulta_isr_tepic/consulta-isr`: requirement nuevo, "Ventas de contado fuera del reporte".

## Impact

- **Formularios:** ninguno de `JK3-ADA/Forms/`.
- **BD (tepic-prod, excepción de la memoria `trabajo-en-tepic-prod`):** `CREATE OR ALTER PROCEDURE
  PROC_CONSULTA_ISR_TEPIC`, con la misma firma y las mismas columnas. Script en
  `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-6951-isr-sin-contado-2026.sql`, con su
  rollback previo.
- **Alcance en datos (tepic-prod, 2026-11-25):**
  - enero de 2026: salen exactamente los 20 contratos del Excel. Son todos los de `PLAZO` 0 del mes y
    ninguno tiene cuotas mayores a 0. El resto de las ventas de enero tiene plazo de 12 meses o más;
  - todo 2026: 165 contratos de contado (159 de la condición 68 y 6 de la condición 77 "Contado"),
    todos con 1 cuota o menos. Dejan de salir en los reportes de los meses siguientes.
- **Consumidores de `PROC_CONSULTA_ISR_TEPIC`:** `JKMT_DONDE_SE_USA('PROC_CONSULTA_ISR_TEPIC', NULL,
  NULL, NULL)` en tepic-prod (2026-11-25) no devuelve ninguno. Pero esa función no detecta el panel
  913 "ISR" ni su webservice 111741876, que sí usan el SP (ver `apt-proc-consulta-isr-tepic`).
  - Panel 913 "ISR" / webservice 111741876 (riesgo MEDIO): la firma no cambia, solo la lógica
    interna. El panel deja de mostrar los contratos de contado de 2026.
