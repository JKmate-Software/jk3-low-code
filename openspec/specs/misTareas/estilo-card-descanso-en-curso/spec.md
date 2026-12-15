# estilo-card-descanso-en-curso Specification

## Purpose

Diferencia visualmente, en el tablero Kanban de `170421183-misTareas`, las tarjetas de descanso que
están en curso de las tarjetas de tareas normales en curso, quitando elementos de la tarjeta que no
aportan información útil para un descanso (color de prioridad y línea divisoria bajo el timer).

## Requirements

### Requirement: Borde izquierdo gris en tarjeta de descanso en curso
En el tablero kanban de `170421183-misTareas`, cuando `tarea.ESTADO_ASIGNACION` sea `EN_CURSO` y
`tarea.ES_DESCANSO` sea verdadero (`1`/`true`), la función que arma el HTML de cada card
(`construirTarea(tarea)`, evento `FORM_SCRIPTS`, `eventos/170421183-FORM_SCRIPTS.js`) SHALL
renderizar el `card-body` de esa tarjeta con `border-left` de color `#888888`, en vez del color de
prioridad (`prio.color`).

#### Scenario: Tarjeta de descanso en curso
- **WHEN** se renderiza en el tablero una card con `ESTADO_ASIGNACION = 'EN_CURSO'` y
  `tarea.ES_DESCANSO` en `1` (o `true`)
- **THEN** el `card-body` de esa card tiene `border-left: 3px solid #888888`, no el color de
  `prio.color`

### Requirement: Badge de prioridad oculto en tarjeta de descanso en curso
En las mismas condiciones (tarjeta `EN_CURSO` con `ES_DESCANSO` verdadero), `construirTarea(tarea)`
SHALL omitir el badge de prioridad (`<span class="badge ${prio.badge}">${prio.nombre}</span>`) de
la tarjeta.

#### Scenario: Badge de prioridad ausente en descanso en curso
- **WHEN** se renderiza en el tablero una card con `ESTADO_ASIGNACION = 'EN_CURSO'` y
  `tarea.ES_DESCANSO` en `1` (o `true`)
- **THEN** la card no contiene el `<span>` de badge de prioridad

### Requirement: Contenedor del timer sin borde inferior en tarjeta de descanso en curso
En las mismas condiciones, el contenedor central que se muestra mientras la tarjeta está activa
(`contenedorCentro`, visible cuando `estaActiva` es verdadero por `ESTADO_ASIGNACION === 'EN_CURSO'`)
SHALL perder la clase `border-bottom`, conservando `border-top`.

#### Scenario: Timer sin línea divisoria inferior en descanso en curso
- **WHEN** se renderiza en el tablero una card con `ESTADO_ASIGNACION = 'EN_CURSO'` y
  `tarea.ES_DESCANSO` en `1` (o `true`)
- **THEN** el contenedor del timer de esa card tiene la clase `border-top` pero no tiene la clase
  `border-bottom`

### Requirement: Tarjetas normales y descansos no activos sin cambios
Fuera de la combinación `ESTADO_ASIGNACION = 'EN_CURSO'` + `ES_DESCANSO` verdadero,
`construirTarea(tarea)` SHALL mantener el comportamiento actual: tarjetas de tareas normales
(`ES_DESCANSO` falso) y tarjetas de descanso que no estén `EN_CURSO` (pendientes o finalizadas)
siguen mostrando el borde izquierdo con el color de prioridad, el badge de prioridad y, cuando
corresponda mostrar el contenedor del timer, ambos bordes (`border-top` y `border-bottom`).

#### Scenario: Tarjeta de tarea normal en curso
- **WHEN** se renderiza en el tablero una card con `ESTADO_ASIGNACION = 'EN_CURSO'` y
  `tarea.ES_DESCANSO` en `0` (o `false`)
- **THEN** el `card-body` mantiene `border-left` con el color de `prio.color`, el badge de
  prioridad sigue visible y el contenedor del timer conserva `border-top` y `border-bottom`

#### Scenario: Tarjeta de descanso pendiente o finalizada
- **WHEN** se renderiza en el tablero una card con `tarea.ES_DESCANSO` en `1` (o `true`) y
  `ESTADO_ASIGNACION` distinto de `EN_CURSO` (pendiente o finalizada)
- **THEN** la card mantiene el borde izquierdo con el color de `prio.color` y el badge de
  prioridad visible, igual que antes de este cambio
