## Purpose

Garantiza que, al facturar un servicio de sepelio, el monto facturado por cada artículo refleje la
cotización vigente al momento de facturar y no la cotización guardada al momento en que el artículo
fue cargado.

## ADDED Requirements

### Requirement: Recotización del monto a facturar
El cálculo del monto a facturar por artículo de `SERVICIO_SEPELIO_ARTICULOS` (hoy resuelto por
`LIST_COBERTURA_ART_A_FACTURAR` a partir del `TOTAL` ya pesificado del artículo) SHALL, para artículos
cuyo `COD_MONEDA` no sea `NULL`, recalcular el monto usando la cotización vigente a la fecha de
facturación (obtenida con `PROC_COTIZAR_MONEDA`) en lugar de la `COTIZACION` guardada al momento de la
carga del artículo. Para artículos con `COD_MONEDA NULL` (moneda corriente del sistema, incluidos todos
los artículos cargados antes de este change), el monto a facturar no se recalcula.

#### Scenario: La cotización cambió entre la carga y la facturación
- **WHEN** se factura un servicio de sepelio que tiene un artículo con `COD_MONEDA` no `NULL`, y la
  cotización vigente a la fecha de facturación difiere de la `COTIZACION` guardada al cargar ese
  artículo
- **THEN** el monto facturado para ese artículo usa la cotización vigente a la fecha de facturación, no
  la guardada al cargarlo

#### Scenario: Artículo en la moneda corriente del sistema no cambia su comportamiento
- **WHEN** se factura un servicio de sepelio con artículos cuyo `COD_MONEDA` es `NULL`
- **THEN** el monto facturado no cambia respecto al comportamiento anterior a este change

#### Scenario: Trazabilidad del monto original en moneda extranjera
- **WHEN** se consulta un artículo ya facturado cuyo `COD_MONEDA` no es `NULL`
- **THEN** es posible reconstruir el monto original en su moneda dividiendo el `MONTO` guardado al
  cargarlo por la `COTIZACION` guardada en ese mismo momento, independientemente del monto finalmente
  facturado
