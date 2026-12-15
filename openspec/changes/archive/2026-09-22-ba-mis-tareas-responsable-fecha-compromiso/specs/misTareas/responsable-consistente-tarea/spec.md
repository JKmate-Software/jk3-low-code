## Purpose

Garantiza que el "Responsable" mostrado en el detalle y en la card de una tarea sea siempre el
mismo desarrollador que precarga el select "Responsable *" del modal de agregar/editar, evitando
que un mismo dato de negocio se muestre de forma inconsistente en distintas partes del formulario.

## ADDED Requirements

### Requirement: Responsable consistente en detalle y card

El "Responsable" mostrado en el detalle de una tarea (`verDetalleTarea`, control
`#responsable-ticket`) y en el avatar de la card del tablero (`construirTarea`) SHALL usar el
mismo campo (`DESARROLLADOR_ACTUAL`/`COD_DESARROLLADOR_ACTUAL`) que precarga el select
"Responsable *" (`selDesResAEA`) del modal de agregar/editar tarea, para la misma tarea.

#### Scenario: Detalle coincide con el select de editar

- **WHEN** el usuario abre el detalle de una tarea cuyo select "Responsable *" precarga a un
  desarrollador puntual en el modal de editar
- **THEN** el campo "Responsable" del detalle (`#responsable-ticket`) muestra el nombre de ese
  mismo desarrollador

#### Scenario: Card coincide con el detalle

- **WHEN** el usuario ve la card de una tarea en el tablero kanban
- **THEN** el avatar/iniciales de responsable de la card corresponde al mismo desarrollador que
  se muestra en el campo "Responsable" del detalle de esa misma tarea

#### Scenario: Responsable cargado nunca se muestra vacío

- **WHEN** una tarea tiene un desarrollador cargado en `DESARROLLADOR_ACTUAL`/
  `COD_DESARROLLADOR_ACTUAL` (el mismo que precarga el select "Responsable *" al editar)
- **THEN** el detalle de esa tarea nunca muestra "Responsable: -"
