# bloqueo-mover-descanso-activo Specification

## Purpose

Evita que el desarrollador saque su tarea de descanso activa de `EN_CURSO` en el tablero de
`170421183-misTareas` como si fuera una tarea de trabajo, ya que un descanso solo puede terminarse
iniciando una tarea de trabajo real, nunca moviéndolo a otra columna.

## Requirements

### Requirement: Bloquear el movimiento de una tarea de descanso activa fuera de EN_CURSO
Cuando el desarrollador arrastra fuera de `EN_CURSO` una tarea con `ES_DESCANSO` verdadero (via
`window.tareasMap[idTareaArrastrada].ES_DESCANSO`), el handler `onEnd` del Sortable SHALL bloquear el
movimiento antes de abrir `modal-detener`: la tarjeta SHALL volver a `EN_CURSO` y el sistema SHALL
mostrar un `BSNotify` de advertencia indicando que siempre debe haber una tarea activa y que hay que
iniciar otra tarea antes de salir del descanso.

#### Scenario: Arrastrar la única tarea de descanso activa a otra columna
- **WHEN** el desarrollador tiene una tarea de descanso (`ES_DESCANSO` verdadero) como única tarea en
  `EN_CURSO` y la arrastra a cualquier otra columna
- **THEN** el movimiento se bloquea, la tarjeta vuelve a `EN_CURSO`, y aparece un `BSNotify` de
  advertencia con un mensaje del estilo "Siempre debe haber una tarea activa. Inicia otra tarea antes
  de salir del descanso."

#### Scenario: No se abre modal-detener para una tarea de descanso
- **WHEN** el desarrollador arrastra fuera de `EN_CURSO` una tarea con `ES_DESCANSO` verdadero
- **THEN** el modal `modal-detener` no se abre y el selector "Motivo de pausa"
  (`CONTROL_FORM_17042416` / grilla `grillaselectasig`) no se muestra

### Requirement: No se invoca ningún webservice de cambio de estado en el intento bloqueado
Cuando el movimiento de una tarea de descanso activa se bloquea, el sistema SHALL NOT invocar
`SET_DESCANSO_HORARIOS_DESA` ni ningún otro webservice que persista un cambio de estado de la tarea.

#### Scenario: Intento bloqueado no persiste ningún cambio
- **WHEN** el sistema bloquea el movimiento de una tarea de descanso activa fuera de `EN_CURSO`
- **THEN** no se invoca `SET_DESCANSO_HORARIOS_DESA` ni ningún otro webservice de cambio de estado, y
  el estado de la tarea en la base no cambia

### Requirement: Sacar una tarea de trabajo de EN_CURSO no cambia
El comportamiento de sacar una tarea de TRABAJO (`ES_DESCANSO` falso) de `EN_CURSO`, sea la única
tarea activa o no, SHALL seguir gobernado sin cambios por la capability
`forzar-descanso-al-finalizar-unica-tarea`.

#### Scenario: Sacar la única tarea de trabajo en curso sigue exigiendo el selector de descanso
- **WHEN** el desarrollador tiene una tarea de TRABAJO como única tarea en `EN_CURSO` y la arrastra a
  otra columna
- **THEN** se abre `modal-detener` con el selector "Motivo de pausa" obligatorio, igual que antes de
  este change
