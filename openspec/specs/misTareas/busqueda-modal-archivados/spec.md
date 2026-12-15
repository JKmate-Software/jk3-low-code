# busqueda-modal-archivados Specification

## Purpose

Garantiza que el input "Buscar" (`CONTROL_FORM_170422488`) de `#modal-archivados` en
`abm/misTareas` filtre realmente las filas de `GRID_ARCHIVADOS`, hoy roto (no produce ningún efecto
sobre la grilla).

## Requirements

### Requirement: Búsqueda funcional en modal-archivados
El input "Buscar" (`CONTROL_FORM_170422488`) de `#modal-archivados` SHALL filtrar las filas
visibles de `GRID_ARCHIVADOS` según el texto ingresado, de modo consistente con el filtrado que ya
funciona correctamente en el input "Buscar" de `#modal-tareas-columna`
(`misTareas/busqueda-orden-modal-tareas-columna`).

#### Scenario: Filtrar archivados por texto
- **WHEN** el usuario, con `#modal-archivados` abierto, escribe un término que coincide con el
  nombre de una o más tareas archivadas
- **THEN** `GRID_ARCHIVADOS` muestra únicamente las filas cuyos campos visibles coinciden con ese
  término.

#### Scenario: Término sin coincidencias
- **WHEN** el usuario escribe en el input "Buscar" de `#modal-archivados` un término que no
  coincide con ninguna tarea archivada
- **THEN** `GRID_ARCHIVADOS` no muestra ninguna fila.

#### Scenario: Vaciar el buscador de archivados
- **WHEN** el usuario borra el contenido del input "Buscar" de `#modal-archivados`
- **THEN** `GRID_ARCHIVADOS` vuelve a mostrar todas las tareas archivadas, en el orden vigente del
  select "Ordenar por" (`CONTROL_FORM_170422489`).

#### Scenario: Búsqueda no rompe el orden vigente
- **WHEN** el usuario tiene seleccionado "Mas antiguos" en `CONTROL_FORM_170422489` y escribe un
  término en el input "Buscar"
- **THEN** las filas filtradas de `GRID_ARCHIVADOS` se muestran respetando ese orden.
