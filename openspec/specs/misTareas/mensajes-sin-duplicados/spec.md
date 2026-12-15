# mensajes-sin-duplicados Specification

## Purpose

Garantizar que el hilo de mensajes de una asignación/tarea de `abm/misTareas` muestre cada mensaje
una única vez, sin importar cuántos registros de `USUARIOS` estén vinculados al mismo
`COD_DESARROLLADOR` autor del mensaje.

## Requirements

### Requirement: Sin mensajes duplicados por desarrollador con múltiples usuarios vinculados
`PROC_GET_MENSAJES_ASIGNACION` SHALL devolver una única fila por mensaje de
`MENSAJES_ASIGNACION`, independientemente de cuántos registros de `USUARIOS` compartan el mismo
`COD_DESARROLLADOR` que el mensaje.

#### Scenario: Desarrollador con dos usuarios vinculados
- **WHEN** se invoca `PROC_GET_MENSAJES_ASIGNACION` con un `COD_ASIGNACION_JK3` que tiene un
  mensaje cuyo `COD_DESARROLLADOR` tiene dos filas asociadas en `USUARIOS` (por ejemplo, un
  usuario de soporte y un usuario de desarrollo con el mismo `COD_DESARROLLADOR`)
- **THEN** el resultado contiene ese mensaje una sola vez

#### Scenario: Mensajes legítimos no se pierden
- **WHEN** una asignación tiene varios mensajes con distinto `MENSAJE`, `FECHA_HORA_CREO` o
  `COD_USUARIO`
- **THEN** el resultado de `PROC_GET_MENSAJES_ASIGNACION` incluye cada uno de esos mensajes, sin
  omitir ninguno
