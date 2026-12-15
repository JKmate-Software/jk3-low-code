# estado-vacio-kanban Specification

## Purpose

Define el aspecto liviano (padding reducido, mensaje corto con icono) del estado vacío del tablero
kanban de `abm/misTareas`, tanto cuando el desarrollador no tiene tareas asignadas como cuando un
filtro de búsqueda no encuentra resultados.

## Requirements

### Requirement: Padding reducido del contenedor de estado vacío
El contenedor de estado vacío del tablero kanban de `abm/misTareas` (`170421183-misTareas`),
identificado por la clase `kanban-empty-msg`, SHALL usar la clase de padding `p-3` en lugar de `p-5`.

#### Scenario: Columna del kanban sin tareas
- **WHEN** una columna del tablero kanban no tiene ninguna tarjeta para mostrar
- **THEN** el contenedor `kanban-empty-msg` se renderiza con la clase `p-3` (no `p-5`)

### Requirement: Mensaje corto con icono para "sin tareas asignadas"
Cuando el desarrollador no tiene ninguna tarea asignada (sin filtro de búsqueda activo), el
contenedor `kanban-empty-msg` SHALL mostrar un mensaje en español, más breve que "No hay tareas
asignadas", acompañado de un icono.

#### Scenario: Desarrollador sin tareas
- **WHEN** el desarrollador autenticado no tiene ninguna tarea asignada en el tablero
- **THEN** el estado vacío muestra un mensaje corto en español con un icono, en vez del texto largo
  "No hay tareas asignadas"

### Requirement: Mensaje corto con icono para "sin resultados de búsqueda"
Cuando el filtro de `#barraBusquedaMisTareas` no encuentra ninguna tarea que coincida, el contenedor
`kanban-empty-msg` SHALL mostrar un mensaje en español, más breve que "Sin resultados para la
búsqueda", acompañado de un icono.

#### Scenario: Búsqueda sin coincidencias
- **WHEN** el desarrollador escribe un texto en `#barraBusquedaMisTareas` que no coincide con
  ninguna tarea visible
- **THEN** el estado vacío muestra un mensaje corto en español con un icono, en vez del texto largo
  "Sin resultados para la búsqueda"
