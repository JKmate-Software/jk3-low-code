# forzar-descanso-al-finalizar-unica-tarea Specification

## Purpose

Garantiza que un desarrollador nunca quede sin ninguna tarea activa en el tablero de
`170421183-misTareas`: cuando arrastra su única tarea en `EN_CURSO` fuera de esa columna, el sistema
lo obliga a elegir una tarea de descanso que quede activa en su lugar.

## Requirements

### Requirement: Selector de tarea de descanso obligatorio al sacar la única tarea en curso
Cuando el desarrollador arrastra fuera de `EN_CURSO` una tarea y esa era su única tarea activa en esa
columna, el modal `modal-detener` SHALL mostrar el selector "Motivo de pausa"
(`CONTROL_FORM_17042416` / grilla `grillaselectasig`) y SHALL exigir una selección en
`#txtcodasignacionjk3` antes de permitir confirmar "Detener" (`CONTROL_FORM_17042411`).

#### Scenario: Arrastrar la única tarea en curso hacia "Finaliza desarrollo"
- **WHEN** el desarrollador tiene una sola tarea en `EN_CURSO` y la arrastra a la columna "Finaliza
  desarrollo"
- **THEN** el modal `modal-detener` muestra el selector "Motivo de pausa" y el botón "Detener" queda
  bloqueado hasta que se elija una tarea en `grillaselectasig`

#### Scenario: Intentar confirmar sin elegir tarea de descanso
- **WHEN** el desarrollador hace click en "Detener" con el selector "Motivo de pausa" visible pero sin
  ninguna tarea elegida en `#txtcodasignacionjk3`
- **THEN** el sistema muestra un aviso (`BSNotify`) y no invoca `SET_DESCANSO_HORARIOS_DESA`

### Requirement: El selector no se exige cuando ya queda otra tarea activa
Si el desarrollador tiene más de una tarea activa (otra tarea en `EN_CURSO`, o una tarea de descanso
ya abierta) al momento de sacar una tarea de `EN_CURSO`, el sistema SHALL mantener el comportamiento
actual: el selector "Motivo de pausa" permanece oculto y no bloquea la confirmación.

#### Scenario: Hay más de una tarea activa al mover una de EN_CURSO
- **WHEN** el desarrollador tiene dos o más tareas en `EN_CURSO` y arrastra una de ellas fuera de esa
  columna
- **THEN** el modal `modal-detener` no muestra el selector "Motivo de pausa" y "Detener" no lo exige

### Requirement: La tarea de descanso elegida queda activa en la base
Cuando se confirma "Detener" con una tarea de descanso seleccionada, el sistema SHALL enviar esa
selección como `COD_ASIGNACION_JK3_PAUSA` al invocar `SET_DESCANSO_HORARIOS_DESA`, de modo que el
procedure la deje registrada como la tarea activa del desarrollador.

#### Scenario: Confirmar Detener con una tarea de descanso elegida
- **WHEN** el desarrollador selecciona una tarea en `grillaselectasig` y hace click en "Detener"
- **THEN** `SET_DESCANSO_HORARIOS_DESA` se invoca con `COD_ASIGNACION_JK3_PAUSA` igual al
  `COD_ASIGNACION_JK3` elegido, y esa tarea queda como la tarea activa del desarrollador
