# misTickets/boton-nuevo-ticket-mismo-destino-sidebar Specification

## Purpose

Garantiza que el botón "Abrir nuevo ticket" de `abm/misTickets` lleve al usuario al mismo lugar que
el link "Nuevo ticket" del sidebar de la plantilla Portal de Tickets, evitando dos caminos distintos
para la misma acción de negocio (iniciar la carga de un ticket nuevo).

## Requirements

### Requirement: Navegación del botón "Abrir nuevo ticket"
El botón "Abrir nuevo ticket" del formulario `abm/misTickets` SHALL navegar a
`/abm/emisionreclamo?codCatMensaje=1003` -- el mismo destino (misma ruta y mismo querystring) al que
ya navega el link "Nuevo ticket" del sidebar de la plantilla "Portal de Tickets"
(`COD_PLANTILLA_JK3` 170424).

#### Scenario: Click en "Abrir nuevo ticket" desde abm/misTickets
- **WHEN** el usuario hace click en el botón "Abrir nuevo ticket" en `abm/misTickets`
- **THEN** el navegador abre `/abm/emisionreclamo?codCatMensaje=1003`

### Requirement: El sidebar no cambia
El link "Nuevo ticket" del sidebar de la plantilla "Portal de Tickets" SHALL seguir navegando a
`/abm/emisionreclamo?codCatMensaje=1003` sin modificaciones.

#### Scenario: Click en "Nuevo ticket" del sidebar
- **WHEN** el usuario hace click en el link "Nuevo ticket" del sidebar de la plantilla Portal de
  Tickets
- **THEN** el navegador abre `/abm/emisionreclamo?codCatMensaje=1003`, igual que antes de este change
