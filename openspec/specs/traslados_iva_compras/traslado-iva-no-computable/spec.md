# traslado-iva-no-computable Specification

## Purpose

Deja fuera del traslado de IVA de pendiente a pagado a los comprobantes de proveedores de tipos con
`IVA_NO_COMPUTABLE` = 1, cuya contabilidad está neteada y no tiene IVA que trasladar.

## Requirements

### Requirement: Listado sin comprobantes de IVA no computable
`PROC_GEN_SEMI_MOVIMIENTOS_TRAS` SHALL omitir de `SEMI_MOVIMIENTOS_TRAS`, tanto con `PENDIENTES` = 1
como con 0, las cuotas de los comprobantes de proveedores cuyo tipo
(`COMPROBANTES_PROVEEDORES.COD_TIPO_COMPROBANTE`) tiene `TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE` = 1,
aunque tengan `IVA` > 0. Los demás comprobantes se listan igual que antes.

#### Scenario: Factura de construcción pagada en el período
- **WHEN** en tepic-prod se lista en `abm/traslados_iva_compras` del 2026-10-01 al 2026-10-31 con "Pendientes", después de corregir 0-0000-00002488 (tipo 'FCON', `IVA` > 0, pagado el 2026-10-05 con el movimiento 696222)
- **THEN** la grilla `GRILLA_SEMI_MOVIMIENTOS` no tiene filas de 0-0000-00002488 ni de los otros 5 comprobantes de prueba

#### Scenario: Sin regresión en tipos sin la marca
- **WHEN** se ejecuta `PROC_GEN_SEMI_MOVIMIENTOS_TRAS('2026-10-01', '2026-10-31', NULL, 1)` y después con `PENDIENTES` = 0, antes y después del change, sin tipos con `IVA_NO_COMPUTABLE` = 1
- **THEN** `SEMI_MOVIMIENTOS_TRAS` tiene las mismas filas (pago, comprobante, monto) para ambos filtros

### Requirement: Importe del traslado sin IVA no computable
`PROC_GET_CUENTAS_A_TRASLADAR` SHALL omitir el IVA de los comprobantes de tipos con `IVA_NO_COMPUTABLE`
= 1 al calcular los importes por cuenta de traslado de un pago. Si el pago cancela también otras
facturas, el traslado incluye solo el IVA de esas otras facturas.

#### Scenario: Pago con una factura de construcción y otra común
- **WHEN** un mismo movimiento de pago cancela en la misma fecha una cuota de una factura del tipo 'FCON' y otra de "Factura Compras", ambas con IVA
- **THEN** `PROC_GET_CUENTAS_A_TRASLADAR(<movimiento>, <fecha>)` devuelve solo los importes de la factura de "Factura Compras"

### Requirement: Cuotas no marcadas como trasladadas
`PROC_GEN_MOVI_FONDOS_IVA_TRAS` SHALL dejar `CUOTAS_PROVEEDORES.COD_MOVIMIENTO_TRAS_IVA` en nulo en las
cuotas de comprobantes de tipos con `IVA_NO_COMPUTABLE` = 1 al generar el traslado del pago, y marcar
como siempre las demás cuotas del pago.

#### Scenario: Generar el traslado de un pago mixto
- **WHEN** se genera desde `abm/traslados_iva_compras` el traslado del pago del escenario anterior
- **THEN** la cuota de "Factura Compras" queda con `COD_MOVIMIENTO_TRAS_IVA` = el movimiento nuevo y la de 'FCON' queda en nulo
