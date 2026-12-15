# remocion-proximas-acciones Specification

## Purpose

Define que el dashboard interno de tickets (`dashboardTicketsInterno`) ya no muestra la sección
"Próximas acciones" (badges de filtro + grilla de tickets), removida tras la evaluación de uso hecha
en la tarea de análisis #5972.

## Requirements

### Requirement: El dashboard interno no muestra la sección "Próximas acciones"
El formulario `170421174-dashboardTicketsInterno` SHALL no renderizar el contenedor
`CONTROL_FORM_17042120` ("Proximas acciones"), ni sus controles hijos `CONTROL_FORM_17042334`
(badges de filtro) ni `GRID_TICKETS` (grilla de tickets), en ningún estado de la pantalla.

#### Scenario: Carga del dashboard interno sin la sección "Próximas acciones"
- **WHEN** un administrador abre `170421174-dashboardTicketsInterno`
- **THEN** el `form.html` resultante no contiene ningún elemento con `id="CONTROL_FORM_17042120"`,
  `id="CONTROL_FORM_17042334"` ni `id="GRID_TICKETS"`

### Requirement: El dashboard interno no ejecuta lógica de filtrado de "Próximas acciones"
El evento `onLoad` del formulario (`170421174-FORM_ONLOAD.js`) SHALL no invocar ninguna función de
carga de la grilla de "Próximas acciones", y el formulario SHALL no reaccionar más al evento
`filtros:changed` que antes disparaba ese filtrado.

#### Scenario: onLoad del dashboard interno sin llamada a cargarTickets
- **WHEN** se ejecuta el evento `onLoad` de `170421174-dashboardTicketsInterno`
- **THEN** no se invoca la función `cargarTickets` (eliminada de `170421174-FORM_SCRIPTS.js`) ni se
  registra el listener `$(document).on("filtros:changed", ...)`
