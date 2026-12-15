# identificador-card-descanso Specification

## Purpose

Evita mostrar un identificador `#D-<id>` sin utilidad para el usuario en las cards kanban que
representan un descanso, dentro del tablero de `170421183-misTareas`.

## Requirements

### Requirement: Identificador de card de descanso
En el tablero kanban de `170421183-misTareas`, cuando `tarea.ES_DESCANSO` sea verdadero
(`1`/`true`), la card generada por la función que arma el HTML de cada card (evento
`FORM_SCRIPTS`, `eventos/170421183-FORM_SCRIPTS.js`) SHALL mostrar el texto "Descanso" en el
`<span>` donde normalmente se renderiza `#D-${tarea.COD_ASIGNACION_JK3}`.

#### Scenario: Card de una tarea de descanso
- **WHEN** se renderiza en el tablero una card cuya `tarea.ES_DESCANSO` es `1` (o `true`)
- **THEN** el `<span>` del identificador de esa card muestra el texto "Descanso" en vez de
  `#D-<COD_ASIGNACION_JK3>`

### Requirement: Identificador de card de tarea normal sin cambios
En el mismo tablero, cuando `tarea.ES_DESCANSO` sea falso (`0`/`false`), la card SHALL seguir
mostrando `#D-${tarea.COD_ASIGNACION_JK3}` como identificador, igual que antes de este cambio.

#### Scenario: Card de una tarea normal
- **WHEN** se renderiza en el tablero una card cuya `tarea.ES_DESCANSO` es `0` (o `false`)
- **THEN** el `<span>` del identificador de esa card muestra `#D-<COD_ASIGNACION_JK3>`, sin
  cambios respecto del comportamiento previo

### Requirement: Identidad interna de la card sin cambios
El cambio de texto visible SHALL ser puramente de presentación: el `data-id` de la card (basado en
`claveTarea(tarea)`) y el drag & drop (`Sortable`) SHALL seguir funcionando igual que antes,
independientemente del texto mostrado en el `<span>` del identificador.

#### Scenario: Drag and drop no se ve afectado
- **WHEN** el usuario arrastra una card de descanso (con el nuevo texto "Descanso") entre columnas
  del tablero
- **THEN** el `data-id` de la card sigue derivando de `claveTarea(tarea)` y la operación de
  drag & drop se completa igual que con una card de tarea normal
