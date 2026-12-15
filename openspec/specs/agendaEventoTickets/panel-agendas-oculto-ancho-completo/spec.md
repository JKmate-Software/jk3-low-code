# agendaEventoTickets/panel-agendas-oculto-ancho-completo Specification

## Purpose

Define cuándo `abm/agendaEventoTickets` oculta `#panelAgendas` y expande `#panelCalendarioAgenda` a
ancho completo, y cómo se preselecciona `GRIDAGENDAS` para un operador interno que no es el "propio"
caso de agenda.

## Requirements

### Requirement: Panel de agendas oculto y calendario a ancho completo para cliente

Cuando `_usuario.DE_CREAR == 0` (cliente), `abm/agendaEventoTickets` SHALL ocultar
`data-nombre_control="PANEL - #panelAgendas"` y aplicar la clase responsive `col-12` a
`data-nombre_control="PANEL - #panelCalendarioAgenda"`.

#### Scenario: Cliente abre el formulario
- **WHEN** un usuario con `_usuario.DE_CREAR == 0` carga `abm/agendaEventoTickets`
- **THEN** `PANEL - #panelAgendas` no es visible y `PANEL - #panelCalendarioAgenda` queda con la
  clase `col-12`, ocupando el ancho completo sin dejar un hueco vacío donde estaba `#panelAgendas`

### Requirement: Panel de agendas oculto y calendario a ancho completo para operador no-propio

Cuando `_usuario.DE_CREAR == 1 && _usuario.PROPIO == 0` (operador interno que no es el "propio" caso
de agenda, ej. un coordinador viendo agendas ajenas), `abm/agendaEventoTickets` SHALL ocultar
`data-nombre_control="PANEL - #panelAgendas"` y aplicar la clase responsive `col-12` a
`data-nombre_control="PANEL - #panelCalendarioAgenda"`, con el mismo mecanismo que el caso cliente.

#### Scenario: Operador interno no-propio abre el formulario
- **WHEN** un usuario con `_usuario.DE_CREAR == 1` y `_usuario.PROPIO == 0` carga
  `abm/agendaEventoTickets`
- **THEN** `PANEL - #panelAgendas` no es visible y `PANEL - #panelCalendarioAgenda` queda con la
  clase `col-12`, ocupando el ancho completo

### Requirement: GRIDAGENDAS preseleccionado con el usuario actual para operador no-propio

Cuando `_usuario.DE_CREAR == 1 && _usuario.PROPIO == 0`, la grilla `GRIDAGENDAS` SHALL quedar
preseleccionada internamente con la fila correspondiente al usuario actual (`_usuario.COD_USUARIO`),
usando el mismo mecanismo que ya usa `intentarAplicarAgendaInicial` para responsable de
ticket/desarrollador de tarea (`agendaPorCodUsuario` + `seleccionarFilaPorCampo("GRIDAGENDAS",
"COD_AGENDA_EVENTO", ...)`), aunque el panel que contiene esa grilla no sea visible.

#### Scenario: Preselección interna aunque el panel esté oculto
- **WHEN** un usuario con `_usuario.DE_CREAR == 1` y `_usuario.PROPIO == 0` carga
  `abm/agendaEventoTickets`
- **THEN** la fila de `GRIDAGENDAS` correspondiente a `_usuario.COD_USUARIO` queda seleccionada
  internamente, y el calendario principal muestra los eventos de esa agenda

### Requirement: Operador "propio" sin cambios

Cuando `_usuario.DE_CREAR == 1 && _usuario.PROPIO == 1` (desarrollador viendo su propia agenda, caso
ya existente), `abm/agendaEventoTickets` SHALL mantener `PANEL - #panelAgendas` visible y
seleccionable manualmente por el usuario, sin ocultamiento ni preselección forzada distinta a la
actual.

#### Scenario: Operador propio abre el formulario
- **WHEN** un usuario con `_usuario.DE_CREAR == 1` y `_usuario.PROPIO == 1` carga
  `abm/agendaEventoTickets`
- **THEN** `PANEL - #panelAgendas` sigue visible y el usuario puede seleccionar manualmente la fila
  de `GRIDAGENDAS` que quiera, sin ningún cambio respecto al comportamiento previo a este change
