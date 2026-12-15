## Purpose

Evita que una tarea `EN_CURSO` acumule horas sin límite cuando el desarrollador se olvida de
pausarla, mediante un aviso periódico que le pregunta si sigue trabajando en ella y, si no, la pausa
reutilizando el flujo existente de motivo de descanso.

## ADDED Requirements

### Requirement: Alerta de confirmación sobre una tarea en curso sin pausar

El formulario `170421183-misTareas` SHALL disparar un `BSConfirm` cuando una tarea `EN_CURSO` (con
`ES_DESCANSO = 0`) acumula, sin pasar por `HORARIO_FIN`, un tiempo transcurrido desde
`HORARIO_INICIO` mayor al umbral configurado, preguntando si el desarrollador sigue trabajando en
ella. El timer SHALL iniciarse en `onLoad` y detenerse (`clearInterval`) en `onUnload`, siguiendo el
mismo patrón que el polling de `misTareas/actualizacion-automatica-listado`.

#### Scenario: Tarea en curso supera el umbral sin pausarse

- **WHEN** una tarea `EN_CURSO` del desarrollador autenticado lleva, desde su `HORARIO_INICIO`
  vigente, más tiempo que el umbral configurado sin que se haya registrado `HORARIO_FIN`
- **THEN** se muestra un `BSConfirm` preguntando si el desarrollador sigue trabajando en esa tarea,
  identificándola por `COD_ASIGNACION_JK3` y `NOMBRE_ASIGNACION`

#### Scenario: El timer se detiene al salir de la vista

- **WHEN** el desarrollador navega fuera de `170421183-misTareas` (`onUnload`)
- **THEN** el intervalo de verificación de inactividad se detiene (`clearInterval`) y no dispara más
  alertas en segundo plano

### Requirement: Responder "Sí" no modifica la tarea

Si el desarrollador confirma que sigue trabajando, el sistema SHALL cerrar el `BSConfirm` sin alterar
`ESTADO_ASIGNACION` ni el registro vigente de `HORARIOS_DESARROLLADORES`, y la tarea continúa
corriendo con el mismo `HORARIO_INICIO`.

#### Scenario: Confirmar que se sigue trabajando

- **WHEN** el desarrollador responde "Sí" en el `BSConfirm` de inactividad
- **THEN** la alerta se cierra, no se invoca ningún webservice de pausa, y la tarea permanece
  `EN_CURSO` con el mismo registro de horario abierto

### Requirement: Responder "No" pausa la tarea reutilizando el flujo de motivo de descanso

Si el desarrollador responde que no sigue trabajando, el sistema SHALL pausar la tarea (equivalente a
invocar `SET_TAREA_HORARIOS_DESA`/`SET_DESCANSO_HORARIOS_DESA` con `ESTADO_ASIGNACION = 'INICIADA'`
para esa tarea) y SHALL evaluar si, tras la pausa, el desarrollador queda sin ninguna otra tarea
`EN_CURSO`:
- Si queda sin ninguna otra tarea activa, SHALL mostrar el selector "Motivo de pausa"
  (`modal-detener`/`grillaselectasig`/`#txtcodasignacionjk3`) ya usado por
  `misTareas/forzar-descanso-al-finalizar-unica-tarea`, exigiendo una selección antes de confirmar.
- Si el desarrollador tiene otra(s) tarea(s) `EN_CURSO` además de la pausada, NO SHALL mostrar ese
  selector -- la pausa se confirma directamente.

#### Scenario: Responder "No" siendo la única tarea en curso

- **WHEN** el desarrollador responde "No" en el `BSConfirm` de inactividad y esa era su única tarea
  `EN_CURSO`
- **THEN** la tarea pasa a `ESTADO_ASIGNACION = 'INICIADA'` y se muestra el selector "Motivo de
  pausa" de `modal-detener`, bloqueando la confirmación hasta elegir una tarea en `grillaselectasig`

#### Scenario: Responder "No" teniendo otras tareas en curso

- **WHEN** el desarrollador responde "No" en el `BSConfirm` de inactividad y tiene otra(s) tarea(s)
  `EN_CURSO` además de la alertada
- **THEN** la tarea pasa a `ESTADO_ASIGNACION = 'INICIADA'` directamente, sin mostrar el selector
  "Motivo de pausa"
