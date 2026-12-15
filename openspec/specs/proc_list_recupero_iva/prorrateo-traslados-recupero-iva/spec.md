# proc_list_recupero_iva/prorrateo-traslados-recupero-iva Specification

## Purpose

Define cómo `PROC_LIST_RECUPERO_IVA` reparte un traslado de anticipo entre los grupos (crédito y factura
hija) cuyas cuotas salda, para que el reporte de recupero de IVA no cuente el traslado más de una vez.

## Requirements

### Requirement: Parte del traslado por grupo
En las secciones CREDITOS y CTA CTE CONTADO de `PROC_LIST_RECUPERO_IVA`, una fila cuyas cuotas vienen de un
traslado (`CUOTAS.COD_MOVIMIENTO_TRAS_ANT`) SHALL prorratear el total del traslado multiplicado por lo
imputado al grupo (`SUM(MONTO - DESCUENTO)` de sus cuotas) y dividido por lo imputado a todo el traslado
(cuotas no anuladas del mismo `COD_MOVIMIENTO_TRAS_ANT` con `MONTO` o `DESCUENTO` mayor a cero).

#### Scenario: Traslado que salda cuotas de dos facturas hijas
- **WHEN** se ejecuta `PROC_LIST_RECUPERO_IVA('2026-09-01', '2026-09-30')` en tepic-prod y el traslado T-AC00-00016853 (movimiento 677711, 636) salda la cuota 10 (48,50, H-0009-00074299) y la cuota 11 (587,50, H-0009-00077054) del crédito 139854
- **THEN** la suma de `TOTAL` de las filas de ese traslado es 636 (48,50 y 587,50 por factura hija) y no 1.272

#### Scenario: Traslado con un solo grupo
- **WHEN** un traslado salda cuotas de un único crédito y una única factura hija
- **THEN** la fila prorratea el total del traslado, igual que antes del cambio

#### Scenario: Traslado sin cuotas imputadas
- **WHEN** la suma imputada al traslado es cero o nula
- **THEN** la fila prorratea el total del traslado

### Requirement: Resto del reporte sin cambios
El cambio SHALL afectar solo las filas de traslados que saldan más de un grupo. Las filas sin traslado y las
secciones PUNITORIOS, COMPROBANTES CONTADO y MANTENIMIENTO de `PROC_LIST_RECUPERO_IVA` mantienen sus importes.

#### Scenario: Totales de septiembre por sección
- **WHEN** se compara `PROC_LIST_RECUPERO_IVA('2026-09-01', '2026-09-30')` antes y después del cambio, por `TIPO`
- **THEN** cantidad de filas y `SUM(TOTAL)` coinciden en todas las secciones, salvo CREDITOS, que baja 636 en `TOTAL` y 87,72 en `IVA`
