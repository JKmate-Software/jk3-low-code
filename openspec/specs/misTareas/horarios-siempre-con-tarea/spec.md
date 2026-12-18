# misTareas/horarios-siempre-con-tarea Specification

## Purpose

Garantiza que detener o finalizar una tarea nunca deje en `HORARIOS_DESARROLLADORES` un registro de
horas sin tarea (`COD_ASIGNACION_JK3` en `NULL`). Conserva la regla de que el desarrollador siempre
tiene una tarea o un descanso activo.

## Requirements

### Requirement: Con otra tarea en curso, detener no crea ningún horario
Cuando `SET_DESCANSO_HORARIOS_DESA` cierra el horario indicado en `COD_HORARIOS_DESARROLLADORES` y al
desarrollador (`IN_COD_DESARROLLADOR`) le queda otro horario abierto con tarea (de trabajo o de
descanso), el procedure SHALL cerrar solo ese horario y SHALL NOT insertar ningún registro en
`HORARIOS_DESARROLLADORES`, aunque reciba `COD_ASIGNACION_JK3_PAUSA`.

#### Scenario: Dos tareas en curso, se detiene una desde misTareas
- **WHEN** el desarrollador tiene las tareas A y B en `EN_CURSO` y confirma "Detener" sobre A en
  `modal-detener` (`CONTROL_FORM_17042411`)
- **THEN** el horario de A queda con `HORARIO_FIN`, el de B sigue abierto, no aparece ningún registro
  nuevo en `HORARIOS_DESARROLLADORES` y el procedure devuelve `RESULTADO = 1`

#### Scenario: Otra tarea en curso y motivo de pausa informado
- **WHEN** `SET_DESCANSO_HORARIOS_DESA` se invoca con `COD_ASIGNACION_JK3_PAUSA` y al desarrollador le
  queda otra tarea de trabajo abierta después del cierre
- **THEN** no se inserta el horario de pausa y la otra tarea sigue siendo la activa

#### Scenario: Ya hay un descanso abierto
- **WHEN** al desarrollador le queda abierto un horario de una tarea con `ES_DESCANSO = 1` después del
  cierre
- **THEN** no se inserta otro descanso: el abierto queda igual, con el mismo `HORARIO_INICIO`

### Requirement: Detener la única tarea en curso deja el descanso elegido
Cuando, después del cierre, al desarrollador no le queda ningún horario abierto con tarea y
`COD_ASIGNACION_JK3_PAUSA` viene informado, `SET_DESCANSO_HORARIOS_DESA` SHALL insertar un horario
abierto para esa tarea de descanso y SHALL devolver `RESULTADO = 1` con `MENSAJE` vacío.

#### Scenario: Detener la única tarea con motivo de pausa
- **WHEN** el desarrollador tiene una sola tarea en `EN_CURSO`, elige un motivo en `grillaselectasig` y
  confirma "Detener"
- **THEN** el horario de la tarea se cierra y queda abierto un horario con `COD_ASIGNACION_JK3` igual
  al motivo elegido

### Requirement: Sin tarea activa ni motivo de pausa, el pedido se rechaza sin grabar
Cuando al desarrollador no le quedaría ningún horario abierto con tarea y `COD_ASIGNACION_JK3_PAUSA`
llega en `NULL`, `SET_DESCANSO_HORARIOS_DESA` SHALL devolver `RESULTADO = 0` con un `MENSAJE` que lo
explique y SHALL NOT modificar `HORARIOS_DESARROLLADORES` ni `ASIGNACION_JK3`.

#### Scenario: Tablero desactualizado sin otra tarea en curso
- **WHEN** `SET_DESCANSO_HORARIOS_DESA` se invoca sin `COD_ASIGNACION_JK3_PAUSA` y el horario que se
  cierra es el único abierto con tarea del desarrollador
- **THEN** devuelve `RESULTADO = 0` y un `MENSAJE`, y el horario sigue abierto y la tarea mantiene su
  `ESTADO_ASIGNACION`

### Requirement: El rechazo del procedure se muestra en misTareas
Cuando `SET_DESCANSO_HORARIOS_DESA` responde con `RESULTADO` distinto de 1, el evento
`CONTROL_FORM_17042411_CLICK` de `170421183-misTareas` SHALL mostrar `MENSAJE` con `BSAlert` y
recargar el tablero (`recargarTareas`), en vez de cerrar `modal-detener` en silencio.

#### Scenario: El procedure rechaza la detención
- **WHEN** el desarrollador confirma "Detener" y `SET_DESCANSO_HORARIOS_DESA` responde con
  `RESULTADO = 0` y un `MENSAJE`
- **THEN** se muestra ese `MENSAJE` con `BSAlert` y el tablero se recarga con el estado real

#### Scenario: El procedure responde OK
- **WHEN** `SET_DESCANSO_HORARIOS_DESA` responde con `RESULTADO = 1`
- **THEN** `modal-detener` se cierra y el tablero se recarga, igual que hoy, sin ningún aviso
