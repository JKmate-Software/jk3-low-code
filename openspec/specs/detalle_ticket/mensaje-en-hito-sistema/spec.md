# detalle_ticket/mensaje-en-hito-sistema Specification

## Purpose

Define cómo el timeline de hitos del detalle de ticket (vista cliente, formulario `abm/detalleTicket`)
debe mostrar, además del hito de sistema, el mensaje original que lo originó.

## Requirements

### Requirement: Mensaje visible junto al hito de sistema
Cuando el webservice `PROC_GET_HITOS_TICKET_PORTAL` devuelve una fila con `ES_HITO_SISTEMA = 1`, el
evento `FORM_SCRIPTS` que renderiza el timeline de hitos del detalle de ticket SHALL mostrar el hito
de sistema (`TEXTO_HITO`, comportamiento sin cambios) y, además, el mensaje original de esa fila
(`MENSAJE_EDITADO` si no está vacío, si no `MENSAJE`) cuando ese campo tenga contenido no vacío.

#### Scenario: Hito de asignación con mensaje de cliente asociado
- **WHEN** `PROC_GET_HITOS_TICKET_PORTAL` devuelve una fila con `TIPO_HITO = "ASIGNACION"`,
  `ES_HITO_SISTEMA = 1` y `MENSAJE` con contenido no vacío (ej. el reclamo inicial del cliente)
- **THEN** el timeline renderizado por `FORM_SCRIPTS` de `abm/detalleTicket` muestra ambos elementos
  para esa fila: el hito "Ticket asignado a \<usuario\>" y el mensaje original

#### Scenario: Hito de sistema sin mensaje asociado
- **WHEN** `PROC_GET_HITOS_TICKET_PORTAL` devuelve una fila con `ES_HITO_SISTEMA = 1` y `MENSAJE`
  vacío o nulo (ej. un cambio de estado disparado sin texto de cliente en esa fila)
- **THEN** el timeline muestra únicamente el hito de sistema, sin agregar un bloque de mensaje vacío

#### Scenario: Mensaje editado tiene prioridad sobre el original
- **WHEN** la fila con `ES_HITO_SISTEMA = 1` trae `MENSAJE_EDITADO` con contenido no vacío
- **THEN** el bloque de mensaje mostrado junto al hito usa `MENSAJE_EDITADO`, no `MENSAJE`
