# contador-dinamico-columna-kanban Specification

## Purpose

Mantiene el contador numérico de cada columna del tablero kanban de `abm/misTareas` fiel a lo que el
desarrollador ve en pantalla cuando filtra con la barra de búsqueda, en vez de seguir mostrando
siempre el total original de la columna.

## Requirements

### Requirement: Contador de columna refleja las tarjetas visibles tras el filtro
Al tipear en `#barraBusquedaMisTareas`, cada contador de columna del tablero kanban de
`abm/misTareas` (`170421183-misTareas`), identificado por la clase `badge-count-circular`, SHALL
actualizarse para mostrar la cantidad de tarjetas visibles en esa columna luego de aplicar el filtro,
en vez del total original de tareas de la columna. Esta recalculación usa el mismo resultado de
filtrado ya aplicado sobre `window.tareasMap` por `misTareas/busqueda-tiempo-real-tareas`, sin
modificar qué tareas matchean.

#### Scenario: Filtro deja una sola tarjeta visible en una columna
- **WHEN** el desarrollador escribe en `#barraBusquedaMisTareas` un texto que deja visible una sola
  tarjeta en una columna que originalmente tenía varias
- **THEN** el `badge-count-circular` de esa columna muestra `1`

#### Scenario: Filtro no deja ninguna tarjeta visible en una columna
- **WHEN** el filtro de `#barraBusquedaMisTareas` no deja ninguna tarjeta visible en una columna
- **THEN** el `badge-count-circular` de esa columna muestra `0`

### Requirement: Contador de columna vuelve al total real al limpiar el filtro
Al borrar el texto de `#barraBusquedaMisTareas` (dejarlo vacío), cada `badge-count-circular` SHALL
volver a mostrar el total real de tareas de su columna, sin ningún filtro aplicado.

#### Scenario: Desarrollador borra el texto de búsqueda
- **WHEN** el desarrollador borra el contenido de `#barraBusquedaMisTareas` quedando el campo vacío
- **THEN** cada `badge-count-circular` vuelve a mostrar el total real de tareas de su columna
