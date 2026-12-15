# fecha-compromiso-detalle Specification

## Purpose

Hace que el detalle de una tarea muestre la fecha de compromiso real cargada para esa tarea, en
vez de la fecha de creación, para que el usuario no confunda cuándo se creó la tarea con cuándo
se comprometió su entrega.

## Requirements

### Requirement: Detalle muestra la fecha de compromiso real

El campo "Compromiso" del detalle de una tarea (`verDetalleTarea`, control
`#compromiso-ticket`) SHALL mostrar `tarea.FECHA_COMPROMISO` (fecha de compromiso real de la
tarea, expuesta por `GET_ASIGNACION_DESARROLLADORES` una vez aplicado el script del change
`ba-fecha-compromiso-tareas`), nunca `tarea.FECHA_HORA_CREA` (fecha de creación).

#### Scenario: Tarea con fecha de compromiso cargada

- **WHEN** el usuario abre el detalle de una tarea que tiene `FECHA_COMPROMISO` cargada
- **THEN** el campo "Compromiso" muestra esa fecha de compromiso, formateada igual que el resto
  de las fechas del detalle

#### Scenario: Tarea sin fecha de compromiso cargada

- **WHEN** el usuario abre el detalle de una tarea cuya `FECHA_COMPROMISO` es nula
- **THEN** el campo "Compromiso" muestra un valor vacío o "-", nunca `FECHA_HORA_CREA`
