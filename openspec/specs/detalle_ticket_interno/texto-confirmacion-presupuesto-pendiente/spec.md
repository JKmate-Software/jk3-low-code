# texto-confirmacion-presupuesto-pendiente Specification

## Purpose

Evita que el texto "revisa y confirma para continuar" aparezca en `abm/detalleTicketInterno` para un
presupuesto que ya fue Aprobado o Rechazado, condicionándolo al mismo criterio que ya usa
`abm/detalleTicket`.

## Requirements

### Requirement: Texto de confirmación condicionado al estado Pendiente de aprobación
En `abm/detalleTicketInterno`, el texto "Por favor revisa y confirma para continuar." renderizado
por `cargarPresupuesto()` en el control `contenedor-presupuesto` SHALL mostrarse únicamente cuando
`ESTADO_PRESUPUESTO === "Pendiente de aprobacion"`, independiente de si el bloque de número de
comprobante (`NRO_COMPROBANTE`) e importe (`IMPORTE`) se muestra.

#### Scenario: Presupuesto Pendiente de aprobación
- **WHEN** `cargarPresupuesto()` renderiza un presupuesto con `ESTADO_PRESUPUESTO === "Pendiente de aprobacion"`
- **THEN** la tarjeta muestra el número de comprobante, el importe, y el texto "Por favor revisa y confirma para continuar."

#### Scenario: Presupuesto Aprobado
- **WHEN** `cargarPresupuesto()` renderiza un presupuesto con `ESTADO_PRESUPUESTO === "Aprobado"`
- **THEN** la tarjeta muestra el número de comprobante y el importe, SIN el texto "Por favor revisa y confirma para continuar."

#### Scenario: Presupuesto Rechazado
- **WHEN** `cargarPresupuesto()` renderiza un presupuesto con `ESTADO_PRESUPUESTO === "Rechazado"`
- **THEN** la tarjeta muestra el número de comprobante y el importe, SIN el texto "Por favor revisa y confirma para continuar."
