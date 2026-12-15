## ADDED Requirements

### Requirement: Tamaño de fuente del contenido del evento
Los bloques `.fc-event-responsable`, `.fc-event-descripcion`, `.fc-event-id` y `.fc-event-fecha`
dentro de cada evento del calendario de `abm/agendaEventoTickets` (pintados por
`pintarContenidoEvento()` en `eventos/170421186-FORM_SCRIPTS.js`) SHALL mostrarse con
`font-size: 0.75rem`, sin alterar la estructura, el orden ni el contenido de texto ya definidos por
`Requirement: Distribución del contenido del evento en el calendario` y
`Requirement: Contenido del bloque de responsable según contexto` de esta misma capability.

#### Scenario: Tamaño de fuente uniforme en los cuatro bloques del evento
- **WHEN** se renderiza cualquier evento en el calendario de `abm/agendaEventoTickets`
- **THEN** los bloques de identificador, fecha, responsable y descripción de ese evento se muestran
  con `font-size: 0.75rem`

#### Scenario: El cambio de tamaño de fuente no altera la jerarquía tipográfica existente
- **WHEN** se compara el identificador contra el resto del contenido del evento (responsable, fecha,
  descripción) luego de aplicar `font-size: 0.75rem` a los cuatro bloques
- **THEN** el identificador sigue distinguiéndose por mayor peso/contraste tipográfico, según
  `Requirement: Jerarquía tipográfica del identificador`
