# badges-filtro-estado Specification

## Purpose

Define cómo `abm/misTickets` arma y mantiene actualizada la fila de badges de filtro por ESTADO de
reclamo, de modo que refleje siempre el catálogo real y activo de `ESTADOS_RECLAMOS` en vez de una
lista fija en el código.

## Requirements

### Requirement: Badges de filtro desde el catálogo real de estados
`abm/misTickets` SHALL armar la fila de badges de filtro por ESTADO en `onLoad` invocando
`PROC_GET_ESTADOS_FILTRO`, mostrando un badge por cada fila devuelta (`COD_ESTADO_RECLAMO`, `ESTADO`)
en el orden recibido, más un badge fijo "Todos" como primera opción. El texto de cada badge SHALL
mostrarse en formato oración (solo la primera letra en mayúscula, ej. "En trámite"), nunca el
`ESTADO` crudo en mayúsculas; el filtrado real (`data-filtro`, parámetro `P_ESTADO`) SHALL seguir
usando el valor exacto de `ESTADO` sin este formateo.

#### Scenario: Carga inicial de la pantalla
- **WHEN** un cliente abre `abm/misTickets`
- **THEN** la fila de badges muestra "Todos" seguido de un badge por cada `ESTADO` que
  `PROC_GET_ESTADOS_FILTRO` devuelve, en ese orden, con su texto en formato oración, sin ningún badge
  adicional hardcodeado

#### Scenario: Un estado nuevo se marca visible en el filtro
- **WHEN** se agrega un `ESTADO` nuevo a `ESTADOS_RECLAMOS` con `VISIBLE_FILTRO = 1`
- **THEN** la próxima vez que se abre `abm/misTickets` aparece un badge para ese estado, sin
  requerir ningún cambio de código

#### Scenario: Un estado deja de ser visible en el filtro
- **WHEN** un `ESTADO` existente pasa a `VISIBLE_FILTRO = 0` en `ESTADOS_RECLAMOS`
- **THEN** `abm/misTickets` deja de mostrar un badge para ese estado

### Requirement: Filtrar por el badge seleccionado usa el ESTADO real
Al hacer click en un badge de ESTADO (distinto de "Todos"), `abm/misTickets` SHALL filtrar los
tickets de la grilla por el valor exacto de `ESTADO` que devolvió `PROC_GET_ESTADOS_FILTRO` para ese
badge, consultado vía `PROC_GET_TICKETS_CLIENTE_PORTAL` (parámetro `P_ESTADO`).

#### Scenario: Filtrar por un estado con resultados
- **WHEN** el cliente hace click en el badge de ESTADO "EN TRÁMITE"
- **THEN** la grilla muestra únicamente los tickets cuyo `ESTADO` es "EN TRÁMITE"

#### Scenario: Volver a "Todos"
- **WHEN** el cliente hace click en el badge "Todos" luego de haber filtrado por otro estado
- **THEN** la grilla vuelve a mostrar todos los tickets del cliente, sin filtro de `P_ESTADO`

### Requirement: Cada ESTADO visible tiene color de badge propio en la grilla
`abm/misTickets` SHALL mostrar cada badge de ESTADO en la columna ESTADO de la grilla con un
color/clase propio para todo `ESTADO` marcado `VISIBLE_FILTRO = 1` en `ESTADOS_RECLAMOS` — ninguno de
esos estados SHALL caer en el estilo `_default` genérico. La fila de badges de filtro (Requirement de
arriba) NO lleva color por estado: todos sus badges comparten el mismo estilo neutro, igual que
"Todos", y solo se distinguen por el estado activo/inactivo (`badge-activo`) — decisión explícita del
desarrollador para mantener la fila de filtros visualmente uniforme.

#### Scenario: Estado real sin color previamente asignado
- **WHEN** la grilla muestra un ticket cuyo `ESTADO` es "RESUELTO", "NUEVO" o
  "ESPERANDO SU RESPUESTA"
- **THEN** su badge usa una clase de color propia definida en `ESTILOS_ESTADO`, no el estilo
  `_default` gris

#### Scenario: Badge de filtro sin color propio
- **WHEN** se renderiza la fila de badges de filtro
- **THEN** ningún badge de estado (activo o inactivo) lleva una clase de color (`badge-azul`,
  `badge-verde`, etc.) — todos usan el mismo estilo neutro `badge`/`badge-pill`/`badge-filtro`
