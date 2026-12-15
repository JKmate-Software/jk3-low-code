# archivar-tarea-sin-restriccion-estado Specification

## Purpose

Permitir archivar una tarea del tablero `170421183-misTareas` sin importar su estado/columna actual,
y garantizar que el botón "Archivar" del modal de detalle solo confirme éxito cuando el procedure
realmente aplicó el cambio de estado.

## Requirements

### Requirement: Archivar una tarea no requiere que esté en estado "Finalizada"
Al invocar `CAMBIAR_ESTADO_ASIGNACION` con `P_NUEVO_ESTADO = 'ARCHIVADO'`, el procedure SHALL aplicar
el cambio de estado sin importar el `ESTADO_ASIGNACION` actual de la tarea (`POR INICIAR`, `INICIADA`,
`FINALIZA DESARROLLO`, `REABIERTO` o `FINALIZADA`), siempre que la validación de dueño (`P_COD_
DESARROLLADOR` coincide con el `COD_DESARROLLADOR` de la fila en `ASIGNACION_JK3`) se cumpla.

#### Scenario: Archivar una tarea en "Finaliza desarrollo"
- **WHEN** el dueño de una tarea con `ESTADO_ASIGNACION = 'FINALIZA DESARROLLO'` invoca
  `CAMBIAR_ESTADO_ASIGNACION` con `P_NUEVO_ESTADO = 'ARCHIVADO'`
- **THEN** el procedure devuelve `OK = 1`, `RESULTADO = 1`, `MENSAJE_ERROR = NULL`, y la fila de
  `ASIGNACION_JK3` queda con `ESTADO_ASIGNACION = 'ARCHIVADO'`

#### Scenario: Archivar una tarea en cualquier otro estado no terminal
- **WHEN** el dueño de una tarea con `ESTADO_ASIGNACION` en `POR INICIAR`, `INICIADA` o `REABIERTO`
  invoca `CAMBIAR_ESTADO_ASIGNACION` con `P_NUEVO_ESTADO = 'ARCHIVADO'`
- **THEN** el procedure devuelve `OK = 1`, `RESULTADO = 1`, `MENSAJE_ERROR = NULL`, y la fila de
  `ASIGNACION_JK3` queda con `ESTADO_ASIGNACION = 'ARCHIVADO'`

#### Scenario: Archivar una tarea ya "Finalizada" sigue funcionando igual que antes
- **WHEN** el dueño de una tarea con `ESTADO_ASIGNACION = 'FINALIZADA'` invoca
  `CAMBIAR_ESTADO_ASIGNACION` con `P_NUEVO_ESTADO = 'ARCHIVADO'`
- **THEN** el procedure devuelve `OK = 1`, `RESULTADO = 1`, `MENSAJE_ERROR = NULL`, igual que antes de
  este cambio

### Requirement: El botón "Archivar" del modal de detalle solo confirma éxito cuando el procedure lo confirma
El handler `CONTROL_FORM_17042395_CLICK.js` (botón "Archivar" del modal de detalle de
`170421183-misTareas`) SHALL verificar el campo `RESULTADO` de la primera fila devuelta por
`CAMBIAR_ESTADO_ASIGNACION` antes de mostrar cualquier mensaje de éxito. SHALL mostrar un `BSNotify`
de éxito, cerrar `#modal-detalle-tarea` y recargar el tablero únicamente cuando `RESULTADO === 1`.
Cuando `RESULTADO === 0`, SHALL mostrar un `BSNotify` de error con el `MENSAJE_ERROR` devuelto, SHALL
dejar el modal abierto y SHALL NOT recargar el tablero como si hubiera tenido éxito.

#### Scenario: El SP confirma el archivado
- **WHEN** el usuario hace click en "Archivar" y `CAMBIAR_ESTADO_ASIGNACION` devuelve
  `RESULTADO = 1`
- **THEN** el sistema muestra `BSNotify("Tarea archivada correctamente.", "success")`, cierra
  `#modal-detalle-tarea` y recarga el tablero

#### Scenario: El SP rechaza el archivado
- **WHEN** el usuario hace click en "Archivar" y `CAMBIAR_ESTADO_ASIGNACION` devuelve
  `RESULTADO = 0` con `MENSAJE_ERROR = 'La tarea no pertenece al desarrollador.'` (u otro motivo de
  rechazo futuro)
- **THEN** el sistema muestra un `BSNotify` de error con ese `MENSAJE_ERROR`, el modal de detalle
  permanece abierto y el tablero no se recarga como si la tarea se hubiera archivado
