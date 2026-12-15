# tareas-asociadas-sin-duplicados Specification

## Purpose

Garantizar que el listado de tareas asociadas a un ticket en `detalleTicketInterno` muestre cada
tarea una única vez, sin importar cuántos registros de `USUARIOS` compartan el mismo
`COD_DESARROLLADOR` responsable.

## Requirements

### Requirement: Tareas asociadas sin duplicados
`PROC_GET_TAREAS_ASOCIADAS` SHALL devolver una única fila por `COD_ASIGNACION_JK3`,
independientemente de cuántos registros de `USUARIOS` compartan el mismo `COD_DESARROLLADOR` que el
responsable de la tarea.

#### Scenario: Responsable con múltiples registros de usuario
- **WHEN** se invoca `PROC_GET_TAREAS_ASOCIADAS` para un ticket cuyas tareas asociadas tienen un
  responsable con más de un registro en `USUARIOS` vinculado al mismo `COD_DESARROLLADOR`
- **THEN** el resultado contiene una única fila por `COD_ASIGNACION_JK3`, sin filas repetidas que
  solo varíen en el campo `RESPONSABLE`

#### Scenario: Listado en detalleTicketInterno
- **WHEN** el formulario `abm/detalleTicketInterno` consulta las tareas asociadas al ticket actual
- **THEN** la grilla de tareas asociadas muestra cada `COD_ASIGNACION_JK3` una única vez
