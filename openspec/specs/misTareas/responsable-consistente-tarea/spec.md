# responsable-consistente-tarea Specification

## Purpose

Garantiza que el "Responsable" mostrado en el detalle y en la card de una tarea sea siempre el
mismo desarrollador que precarga el select "Responsable *" del modal de agregar/editar, evitando
que un mismo dato de negocio se muestre de forma inconsistente en distintas partes del formulario.

## Requirements

### Requirement: Responsable consistente en detalle y card

El "Responsable" mostrado en el detalle de una tarea (`verDetalleTarea`, control
`#responsable-ticket`) SHALL usar el mismo campo (`COD_DESARROLLADOR_RESP`/su campo de nombre
asociado, ver requirement de nombrado de campo más abajo) que precarga el select "Responsable *"
(`selDesResAEA`/`selDesResAEA_JKSEARCH`) del modal de agregar/editar tarea, para la misma tarea --
independientemente del desarrollador actual (`COD_DESARROLLADOR_ACTUAL`/`DESARROLLADOR_ACTUAL`) que
efectivamente aparece en el Kanban.

El avatar/iniciales de responsable que se muestra en la card del tablero (`construirTarea`, visible
solo para administradores sin filtro de desarrollador activo) representa al desarrollador actual
asignado en el Kanban -- un concepto distinto de "Responsable" -- y queda fuera del alcance de este
requirement; sigue usando `DESARROLLADOR_ACTUAL`/`COLOR_PERFIL_JK_ACTUAL` sin cambios.

#### Scenario: Detalle coincide con el select de editar

- **WHEN** el usuario abre el detalle de una tarea cuyo select "Responsable *" precarga a un
  desarrollador puntual (`COD_DESARROLLADOR_RESP`) en el modal de editar
- **THEN** el campo "Responsable" del detalle (`#responsable-ticket`) muestra el nombre de ese
  mismo desarrollador responsable, no el del desarrollador actual

#### Scenario: Card coincide con el detalle

- **WHEN** el usuario ve la card de una tarea en el tablero kanban (avatar visible solo para
  administradores sin filtro de desarrollador activo)
- **THEN** el avatar/iniciales de la card SHALL seguir representando al desarrollador actual
  (`DESARROLLADOR_ACTUAL`/`COLOR_PERFIL_JK_ACTUAL`) de esa tarea, sin relación con el campo
  "Responsable" del detalle -- la card NO necesita coincidir con `#responsable-ticket`

#### Scenario: Responsable cargado nunca se muestra vacío

- **WHEN** una tarea tiene un desarrollador cargado en `COD_DESARROLLADOR_RESP` (el mismo que
  precarga el select "Responsable *" al editar)
- **THEN** el detalle de esa tarea nunca muestra "Responsable: -"

### Requirement: Nombre de campo de salida del responsable sigue la convención del SP
El stored procedure `GET_ASIGNACION_DESARROLLADORES` SHALL exponer el nombre del desarrollador
responsable en un campo de salida cuyo nombre siga la misma convención que los demás campos de
nombre ya existentes del mismo procedure (`DESARROLLADOR_CREA`, `DESARROLLADOR_ACTUAL`,
`DESARROLLADOR_MOD`), en lugar del nombre mal escrito `NOMBRE_PESPONDABLE`.

#### Scenario: El campo de salida ya no tiene el typo original
- **WHEN** se consulta `GET_ASIGNACION_DESARROLLADORES`
- **THEN** la fila devuelta SHALL incluir el nombre del responsable en un campo llamado
  `DESARROLLADOR_RESP`, y SHALL NOT incluir ningún campo llamado `NOMBRE_PESPONDABLE`
