# sidebar-ux Specification

## Purpose

Define el comportamiento visual del sidebar del Portal de Tickets en cuanto a su modo reducido
(tooltips), su ancho expandido (cálculo dinámico) y la transición entre ambos estados, por
encima de qué ítems de menú contiene.

## Requirements

### Requirement: Tooltip por ícono en modo reducido
Cuando el sidebar (`#sidebar-nav`) está en modo reducido (colapsado, solo íconos) en una sesión
de escritorio, cada ítem del menú SHALL mostrar un tooltip con el nombre de la sección
correspondiente al pasar el mouse por encima de su ícono.

#### Scenario: Hover sobre un ícono en modo reducido
- **WHEN** el sidebar está colapsado y el usuario posiciona el mouse sobre el ícono de un ítem
  del menú (ej. "Mis tickets")
- **THEN** aparece un tooltip mostrando el texto "Mis tickets"

#### Scenario: Sin hover no hay tooltip visible
- **WHEN** el sidebar está colapsado y el mouse no está sobre ningún ícono del menú
- **THEN** no se muestra ningún tooltip

### Requirement: Ancho del sidebar expandido calculado dinámicamente
El ancho del sidebar expandido SHALL calcularse en base al ancho del texto más largo entre las
opciones de menú actualmente visibles en `#sidebar-nav`, más un padding adicional prudente, en
vez de usar un valor fijo hardcodeado. Si el conjunto de opciones visibles cambia (por rol de
usuario o por agregarse/quitarse ítems a futuro), el ancho SHALL recalcularse en base al nuevo
conjunto, sin requerir un ajuste manual del valor.

#### Scenario: Ancho calculado en base a la opción más larga
- **WHEN** el sidebar se expande y la opción de menú visible más larga es "Estadísticas de
  equipo"
- **THEN** el ancho del sidebar expandido es el ancho de ese texto más el padding definido, sin
  exceder un valor fijo arbitrario mayor al necesario

#### Scenario: No desperdicia espacio en resoluciones chicas
- **WHEN** el sidebar se expande en una resolución de referencia 1366x768
- **THEN** el ancho del sidebar expandido no ocupa más espacio del necesario para mostrar
  correctamente la opción de menú más larga visible

#### Scenario: El ancho se adapta a un conjunto de opciones distinto
- **WHEN** el conjunto de opciones de menú visibles cambia (por ejemplo, un rol que ve menos
  ítems y cuya opción más larga visible es más corta que "Estadísticas de equipo")
- **THEN** el ancho del sidebar expandido se recalcula en base al texto más largo del nuevo
  conjunto visible, sin quedar atado al valor fijo de una ejecución anterior

### Requirement: Transición animada al colapsar o expandir
Al colapsar o expandir el sidebar, el texto de las opciones del menú SHALL ocultarse o aparecer
mediante una transición animada (fade y/o slide), en vez de desaparecer o aparecer de forma
abrupta.

#### Scenario: Colapsar el sidebar
- **WHEN** el usuario colapsa el sidebar expandido
- **THEN** el texto de las opciones del menú se oculta con una transición animada, no con un
  corte abrupto

#### Scenario: Expandir el sidebar
- **WHEN** el usuario expande el sidebar colapsado
- **THEN** el texto de las opciones del menú aparece con una transición animada, no con un corte
  abrupto

### Requirement: Compatibilidad con el comportamiento existente del sidebar
Los cambios de tooltip, ancho dinámico y transición animada SHALL preservar el comportamiento de
navegación y el estado expandido/reducido del sidebar ya existente (incluyendo los ítems ya
cubiertos por `sidebar-admin-clientes-usuarios`, `sidebar-dashboards-admin` y
`sidebar-mi-agenda`).

#### Scenario: La navegación sigue funcionando igual
- **WHEN** el usuario hace clic en cualquier ítem del sidebar, expandido o reducido
- **THEN** navega a la misma URL que navegaba antes de este cambio
