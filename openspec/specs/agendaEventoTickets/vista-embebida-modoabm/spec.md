# agendaEventoTickets/vista-embebida-modoabm Specification

## Purpose

Permite embeber `abm/agendaEventoTickets` como iframe en otra aplicación, mostrando únicamente la
funcionalidad de agendar (calendario + agendas), sin los elementos de navegación del sitio.

## Requirements

### Requirement: Vista reducida al abrir el formulario embebido
Cuando `abm/agendaEventoTickets` se carga con el parámetro de URL `modoabm` presente y con un valor
distinto de `"0"` (leído con `RequestJKMT.Query.get("modoabm")`), el formulario SHALL ocultar la
topbar y el sidebar del sitio, el breadcrumb (seteado en `FORM_ONLOAD` vía `setBreadcrumb(...)`) y el
control Título JK3 "Mi agenda", dejando visibles únicamente `#panelCalendarioAgenda` y
`#panelAgendas`.

#### Scenario: Formulario abierto con modoabm activo
- **WHEN** se carga `abm/agendaEventoTickets` con `?modoabm=1` (o cualquier valor distinto de `"0"`)
  en la URL
- **THEN** no se ven la topbar ni el sidebar del sitio, ni el breadcrumb, ni el título "Mi agenda";
  únicamente son visibles `#panelCalendarioAgenda` y `#panelAgendas`

### Requirement: Uso normal sin modoabm no cambia
Cuando `abm/agendaEventoTickets` se carga sin el parámetro `modoabm`, o con `modoabm=0`, el
formulario SHALL mostrar topbar, sidebar, breadcrumb y el título "Mi agenda" igual que antes de este
cambio.

#### Scenario: Formulario abierto sin el parámetro modoabm
- **WHEN** se carga `abm/agendaEventoTickets` sin `modoabm` en la URL
- **THEN** se ven la topbar, el sidebar, el breadcrumb y el título "Mi agenda" como en el
  comportamiento previo a este cambio

#### Scenario: Formulario abierto con modoabm=0
- **WHEN** se carga `abm/agendaEventoTickets` con `?modoabm=0` en la URL
- **THEN** se ven la topbar, el sidebar, el breadcrumb y el título "Mi agenda" como en el
  comportamiento previo a este cambio
