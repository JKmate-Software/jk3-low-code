# anio-fecha-inline-hito-chat Specification

## Purpose

Evita la ambigüedad de fecha en el chat de `abm/detalleTicketInterno` mostrando el año
directamente en la fecha inline de cada hito cuando ese hito pertenece a un año distinto al
actual, sin depender de un elemento flotante aparte.

## Requirements

### Requirement: Año visible en la fecha inline del hito cuando es de un año distinto al actual
En `abm/detalleTicketInterno`, la fecha inline que se pinta en cada hito del chat (atributo
`data-fecha-hito="${hito.FECHA_HORA}"`, texto generado a partir de `hito.FECHA_HORA`) SHALL incluir
el año antes de la hora cuando ese hito pertenezca a un año distinto al año en curso, reusando el
mismo criterio de `formatearFechaConAnioSiCorresponde(fecha)` usado en el panel de agenda, y SHALL
mantener el formato actual sin año cuando el año coincide con el actual.

#### Scenario: Hito del año en curso
- **WHEN** se pinta un hito del chat cuya `FECHA_HORA` pertenece al año en curso
- **THEN** la fecha inline del hito se muestra sin el año (ej: "18 nov 11:34")

#### Scenario: Hito de un año distinto al actual
- **WHEN** se pinta un hito del chat cuya `FECHA_HORA` pertenece a un año distinto al año en curso
- **THEN** la fecha inline del hito incluye el año antes de la hora (ej: "18 nov 2020 11:34")
