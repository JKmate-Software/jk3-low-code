# misTicketsInterno/filtros-siempre-visibles Specification

## Purpose

Define el layout fijo de filtros del listado "Mis Tickets Interno": sin panel flotante ni botón
"Filtros", con todos los filtros secundarios siempre visibles debajo de la fila de badges de
estado, y "Limpiar filtros" ubicado junto al buscador con un contador de filtros activos.

## Requirements

### Requirement: Filtros secundarios siempre visibles sin panel flotante
El formulario `abm/misTicketsInterno` SHALL mostrar siempre visibles, debajo de la fila de badges
de estado, los controles `select-responsable` (`17042219`), `select-prioridad` (`17042220`),
`select-cliente` (`17042265`), `select-tipo` (`17042271`), `input-nro-ticket` (`17042320`),
`filtro-fecha-desde` (`17042218`), `filtro-fecha-hasta` (`17042266`), `filtro-fecha-agenda`
(`170772553`), `select_agendado_a` (`170772554`) y "Ordenar por" (`CONTROL_FORM_1704278`), sin que
ninguno de ellos viva dentro de un panel colapsable u oculto por defecto.

#### Scenario: Filtros visibles sin interacción previa
- **WHEN** el usuario carga `abm/misTicketsInterno` sin haber hecho click en ningún control
- **THEN** todos los filtros secundarios listados están visibles en la pantalla, debajo de la fila
  de badges de estado

### Requirement: Botón "Filtros" sin función
El sistema SHALL dejar de renderizar `BTN_FILTROS` (`17042358`), o si se deja presente por algún
motivo, un click sobre él SHALL NOT abrir, cerrar ni afectar la visibilidad de ningún panel o
sección de filtros.

#### Scenario: El botón "Filtros" no aparece en la UI
- **WHEN** el usuario carga `abm/misTicketsInterno`
- **THEN** no se renderiza ningún control con el id `BTN_FILTROS` en la pantalla

### Requirement: Ubicación de "Limpiar filtros" junto al buscador
`BTN_LIMPIAR` (`17042224`) SHALL ubicarse junto a `barraBusqueda` (`17042214`), fuera de la zona de
badges de estado y de la zona de filtros secundarios.

#### Scenario: Limpiar filtros visible junto al buscador
- **WHEN** el usuario carga `abm/misTicketsInterno`
- **THEN** `BTN_LIMPIAR` se muestra inmediatamente al lado de `barraBusqueda`

### Requirement: Contador de filtros activos en "Limpiar filtros"
`BTN_LIMPIAR` SHALL mostrar un contador numérico con la cantidad de filtros actualmente activos,
donde cuenta como filtro activo: (a) cada badge de estado cuyo estado difiere del estado por
defecto (ver `misTicketsInterno/badges-estado-multiseleccion`), y (b) cualquier otro filtro
secundario (`select-responsable`, `select-prioridad`, `select-cliente`, `select-tipo`,
`input-nro-ticket`, `filtro-fecha-desde`, `filtro-fecha-hasta`, `filtro-fecha-agenda`,
`select_agendado_a`) que tenga un valor cargado. El contador SHALL ocultarse cuando la cantidad de
filtros activos es cero.

#### Scenario: Contador refleja badges distintos del default más otros filtros
- **WHEN** el usuario desmarca un badge de estado que venía activo por defecto y además carga un
  valor en `select-responsable`
- **THEN** el contador de `BTN_LIMPIAR` muestra 2

#### Scenario: Sin filtros activos el contador se oculta
- **WHEN** los badges de estado están en su estado por defecto y ningún otro filtro tiene valor
  cargado
- **THEN** el contador de `BTN_LIMPIAR` no se muestra

### Requirement: Resultado de "Limpiar filtros"
Al presionar `BTN_LIMPIAR`, el sistema SHALL restablecer los badges de estado a su estado por
defecto (ver `misTicketsInterno/badges-estado-multiseleccion`) y vaciar el resto de los filtros
secundarios, recargando el listado en consecuencia.

#### Scenario: Limpiar filtros restablece badges y filtros secundarios
- **WHEN** el usuario tiene badges de estado distintos del default y filtros secundarios con
  valores cargados, y presiona `BTN_LIMPIAR`
- **THEN** los badges de estado vuelven a su estado por defecto, los filtros secundarios quedan
  vacíos, y el listado se recarga reflejando ese estado
