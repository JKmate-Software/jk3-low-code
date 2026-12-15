## Purpose

Permite corregir el tiempo TOTAL acumulado de una tarea (ajustando el registro de
`HORARIOS_DESARROLLADORES` más reciente) cuando quedó distorsionado (ej. por una tarea olvidada sin
pausar), exigiendo siempre un motivo que justifique la corrección. Solo disponible para tareas que no
están `EN_CURSO`.

## ADDED Requirements

### Requirement: Acción de edición manual del tiempo total, con dos disparadores equivalentes

El sistema SHALL ofrecer dos disparadores que abren el mismo modal de edición manual de horas para
una tarea:
- Un ícono de lápiz que aparece al hacer hover sobre el bloque de reloj/tiempo de la card de esa
  tarea en el tablero kanban.
- Un botón en el panel "Control de horarios" (`visorHistorial()`/`#contenedor-historial`) del
  detalle de la tarea, equivalente al botón de edición ya existente en el panel "Descripción".

Ambos disparadores SHALL estar disponibles únicamente cuando la tarea no está `EN_CURSO` **y** tiene
al menos un registro de `HORARIOS_DESARROLLADORES` (sin registros no hay "registro más reciente"
sobre el cual aplicar el ajuste).

#### Scenario: Hover sobre el tiempo de una tarea pausada/finalizada en el kanban

- **WHEN** el desarrollador pasa el mouse sobre el bloque de reloj/tiempo de una card cuya tarea no
  está `EN_CURSO`
- **THEN** el contenido de ese bloque baja de opacidad y aparece un ícono de lápiz centrado arriba

#### Scenario: Click en el ícono de lápiz del kanban abre el modal

- **WHEN** el desarrollador hace click en el ícono de lápiz
- **THEN** se abre el modal de edición manual de horas para esa tarea

#### Scenario: Botón en el panel Control de horarios abre el mismo modal

- **WHEN** el desarrollador hace click en el botón de edición del panel "Control de horarios" del
  detalle de una tarea que no está `EN_CURSO`
- **THEN** se abre el mismo modal de edición manual de horas para esa tarea

#### Scenario: Disparadores ausentes para una tarea EN_CURSO

- **WHEN** la tarea está `EN_CURSO`
- **THEN** ni el ícono de lápiz del kanban ni el botón del panel "Control de horarios" están
  disponibles para esa tarea

#### Scenario: Disparadores ausentes para una tarea sin ningún registro de horario

- **WHEN** la tarea no tiene ningún registro de `HORARIOS_DESARROLLADORES` asociado
- **THEN** ni el ícono de lápiz del kanban ni el botón del panel "Control de horarios" están
  disponibles para esa tarea

### Requirement: El modal renderiza la tarea como card con inputs de horas/minutos en el lugar del tiempo

El modal SHALL renderizar la tarea con el mismo formato visual de card que el tablero kanban (en un
tamaño mayor), reemplazando el bloque de tiempo total (no el de horas estimadas) por 2 inputs
numéricos -- horas y minutos -- ubicados en el mismo lugar visual donde se muestra ese tiempo en la
card real, precargados con el valor total actual.

#### Scenario: Abrir el modal precarga el total actual

- **WHEN** se abre el modal de edición manual de una tarea
- **THEN** los inputs de horas y minutos muestran el tiempo total acumulado actual de esa tarea

### Requirement: El motivo de edición es obligatorio

El modal de edición manual SHALL exigir un motivo/justificación no vacío antes de habilitar la
confirmación, y SHALL rechazar el guardado (sin invocar el webservice) si el motivo queda vacío.

#### Scenario: Intentar guardar sin motivo

- **WHEN** el desarrollador modifica horas/minutos y presiona "Guardar" sin completar el campo de
  motivo
- **THEN** el sistema muestra un aviso (`BSNotify`) y no invoca el webservice de edición manual

#### Scenario: Guardar con motivo completo

- **WHEN** el desarrollador modifica horas/minutos, completa el motivo y presiona "Guardar"
- **THEN** el sistema invoca el webservice de edición manual con los nuevos valores y el motivo
  ingresado

### Requirement: La edición ajusta el registro más reciente de la tarea

Al confirmar una edición manual, el sistema SHALL recalcular `HORARIO_INICIO`/`HORARIO_FIN` del
registro de `HORARIOS_DESARROLLADORES` más reciente de esa tarea, de forma que la nueva suma total de
todos los registros de la tarea sea igual al valor de horas/minutos ingresado, y SHALL persistir ese
registro con `ES_EDITADO_MANUAL = 1` y `MOTIVO_EDICION_MANUAL` igual al motivo ingresado, sin alterar
ningún otro registro de esa tarea.

#### Scenario: Confirmar una edición manual

- **WHEN** la edición manual se guarda exitosamente
- **THEN** el registro más reciente de `HORARIOS_DESARROLLADORES` de esa tarea queda con
  `HORARIO_INICIO`/`HORARIO_FIN` ajustados para que el total coincida con lo ingresado,
  `ES_EDITADO_MANUAL = 1` y `MOTIVO_EDICION_MANUAL` igual al texto ingresado por el desarrollador

#### Scenario: El panel refleja la edición al refrescar

- **WHEN** el panel "Control de horarios" vuelve a consultar `GET_HORARIOS_ASIGNACION` tras guardar
  una edición manual
- **THEN** el registro editado aparece con los valores corregidos, y la card de la tarea en el
  kanban muestra el nuevo tiempo total
