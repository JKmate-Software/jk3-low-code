# misTicketsInterno/badges-estado-multiseleccion Specification

## Purpose

Permite marcar y desmarcar simultáneamente varios badges de estado del listado "Mis Tickets
Interno", filtrando la grilla por la unión de todos los estados activos en vez de un único estado
excluyente como hoy.

## Requirements

### Requirement: Eliminación del badge "Todos"
El formulario `abm/misTicketsInterno` SHALL dejar de renderizar `badge-todos` (`17042210`) en el
contenedor de badges `CONTROL_FORM_17042223`.

#### Scenario: El badge "Todos" no existe en la UI
- **WHEN** el usuario carga `abm/misTicketsInterno`
- **THEN** no se renderiza ningún badge con el texto "Todos" ni con el id `badge-todos`

### Requirement: Selección múltiple acumulativa de badges de estado
Los 8 badges de estado restantes (`badge-tramite` `17042209`, `badge-iniciados` `17042211`,
`badge-iniciados-tramite` `17042212`, `badge-cancelados` `17042213`, `badge-pendientes` `17042262`,
`badge-agendados` `17042261`, `badge-presupuesto-aprobados` `17042263`, `badge-finalizados`
`17042325`) SHALL comportarse como selección múltiple: un click en cualquiera de ellos alterna
(toggle) únicamente su propio estado activo/inactivo, sin modificar el estado de los demás badges.

#### Scenario: Marcar un badge adicional no desmarca los demás
- **WHEN** el usuario tiene uno o más badges de estado activos y hace click en un badge de estado
  inactivo
- **THEN** ese badge pasa a estar activo y los badges que ya estaban activos permanecen activos

#### Scenario: Desmarcar un badge activo no afecta a los demás
- **WHEN** el usuario hace click en un badge de estado que está activo
- **THEN** ese badge pasa a estar inactivo y los demás badges activos permanecen sin cambios

### Requirement: Filtrado del listado por unión de los estados activos
La grilla `GRID_MISTICKETS` SHALL mostrar únicamente los tickets cuyo estado coincide con AL MENOS
UNO de los badges de estado actualmente activos (unión), no la intersección ni solo el último
badge clickeado.

#### Scenario: Múltiples badges activos muestran la unión de sus estados
- **WHEN** hay N badges de estado activos (N > 1)
- **THEN** el listado incluye los tickets que están en cualquiera de esos N estados, y excluye los
  tickets cuyo estado no corresponde a ninguno de los badges activos

### Requirement: Estado por defecto de los badges de estado al cargar el formulario
Al cargar `abm/misTicketsInterno` sin ningún filtro de estado presente en la URL, el sistema SHALL
marcar como activos todos los badges de estado excepto `badge-cancelados` ("Cancelado") y
`badge-finalizados` ("Finalizados"), que SHALL quedar desmarcados.

#### Scenario: Carga inicial sin filtro de estado en la URL
- **WHEN** el usuario carga `abm/misTicketsInterno` sin parámetro de estado en la querystring
- **THEN** quedan activos `badge-tramite`, `badge-iniciados`, `badge-iniciados-tramite`,
  `badge-pendientes`, `badge-agendados` y `badge-presupuesto-aprobados`, y quedan inactivos
  `badge-cancelados` y `badge-finalizados`

### Requirement: Comportamiento del listado con cero badges de estado activos
Si el usuario desmarca todos los badges de estado, el sistema SHALL mostrar la grilla vacía (sin
ningún ticket), consistente con que la unión de un conjunto vacío de estados no incluye ningún
ticket.

#### Scenario: Ningún badge de estado activo
- **WHEN** el usuario desmarca el último badge de estado que quedaba activo
- **THEN** la grilla `GRID_MISTICKETS` queda vacía, sin ningún ticket, y sin generar ningún error
