# hover-color-card-tablero Specification

## Purpose

Evita que el hover sobre una card del tablero kanban de `170421183-misTareas` reemplace el color
de borde propio de la tarea (prioridad o gris de descanso) por un azul fijo, perdiendo la
referencia visual del tipo/estado de esa tarea mientras el mouse está encima.

## Requirements

### Requirement: Color de borde propio en hover

En el tablero kanban de `170421183-misTareas`, al pasar el mouse sobre el `.card-body` de una
`.kanban-card` (regla CSS embebida en la propiedad `TEXTO` del control `CONTROL_FORM_17042365`),
el borde completo (4 lados, mismo grosor de 3px que ya aplicaba el hover viejo) SHALL mostrarse en
el color propio de esa tarea (el mismo que ya pinta `construirTarea()` en
`eventos/170421183-FORM_SCRIPTS.js` vía `border-left: 3px solid ${color}`, expuesto también como la
variable CSS `--color-card` en el mismo `style` inline: color de prioridad, o `#888888` cuando es
un descanso activo) en vez de un color fijo distinto al de la tarea. Se mantiene el mismo efecto
visual de "borde completo al pasar el mouse" que ya existía -- lo único que cambia es el color.

#### Scenario: Hover sobre una card de prioridad alta
- **WHEN** el usuario pasa el mouse sobre el `.card-body` de una card cuya tarea tiene un color de
  prioridad propio (ej. rojo)
- **THEN** el borde completo de la card (los 4 lados) se ve en ese mismo color, nunca reemplazado
  por el azul `#7A9EEB` fijo

#### Scenario: Hover sobre una card de descanso activo
- **WHEN** el usuario pasa el mouse sobre el `.card-body` de una card cuya tarea es un descanso
  activo (`ES_DESCANSO` verdadero, color `#888888` según `estilo-card-descanso-en-curso`)
- **THEN** el borde completo de la card se ve en gris (`#888888`), no en azul fijo

#### Scenario: Sin hover, el borde no cambia
- **WHEN** el mouse no está sobre ninguna card
- **THEN** cada card muestra el borde con el color propio de su tarea, sin ningún efecto de hover
  aplicado, igual que antes de este cambio
