# comprobante-importe-presupuesto Specification

## Purpose

Muestra el número de comprobante y el importe de cada presupuesto en la tarjeta de presupuesto de
`abm/detalleTicket`, para que el cliente vea ese dato sin depender del estado del presupuesto.

## Requirements

### Requirement: Comprobante e importe visibles en la tarjeta de presupuesto
En `abm/detalleTicket`, cada tarjeta de presupuesto renderizada por `cargarPresupuesto()` en el
control `contenedor-presupuesto` SHALL incluir el número de comprobante (`NRO_COMPROBANTE`) y el
importe (`IMPORTE`) devueltos por `PROC_GET_PRES_TICKET_PORTAL`, independientemente del
`ESTADO_PRESUPUESTO` del presupuesto (Pendiente de aprobacion, Aprobado o Rechazado).

#### Scenario: Presupuesto Pendiente de aprobación
- **WHEN** `cargarPresupuesto()` renderiza un presupuesto con `ESTADO_PRESUPUESTO === "Pendiente de aprobacion"`
- **THEN** la tarjeta muestra `NRO_COMPROBANTE` e `IMPORTE` junto al resto del detalle del presupuesto

#### Scenario: Presupuesto Aprobado o Rechazado
- **WHEN** `cargarPresupuesto()` renderiza un presupuesto con `ESTADO_PRESUPUESTO` igual a "Aprobado" o "Rechazado"
- **THEN** la tarjeta muestra `NRO_COMPROBANTE` e `IMPORTE` igual que en el caso Pendiente de aprobación

### Requirement: Texto de confirmación no afectado
En `abm/detalleTicket`, el texto "Por favor, revise y confirme para continuar." SHALL seguir
mostrándose únicamente cuando `ESTADO_PRESUPUESTO === "Pendiente de aprobacion"`, sin cambios
respecto del comportamiento actual.

#### Scenario: Presupuesto ya resuelto no muestra el texto de confirmación
- **WHEN** `cargarPresupuesto()` renderiza un presupuesto con `ESTADO_PRESUPUESTO` igual a "Aprobado" o "Rechazado"
- **THEN** la tarjeta no muestra el texto "Por favor, revise y confirme para continuar."
