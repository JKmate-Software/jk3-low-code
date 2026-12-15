# notificacion-no-bloqueante-actualizacion-evento Specification

## Purpose

Define el feedback de éxito que recibe el usuario al guardar un evento (alta o actualización) en el
ABM de `agendaEventoTickets`, de forma que no interrumpa el flujo con un modal bloqueante.

## Requirements

### Requirement: Notificación no bloqueante al guardar un evento
Al guardar exitosamente un evento desde el modal `#modalNuevoEvento` (handler
`$('#btnGuardarEvento').on('click', ...)` en `170421186-FORM_SCRIPTS.js`), tanto en el alta de un
evento nuevo como en la actualización de uno existente, el sistema SHALL mostrar el mensaje de éxito
correspondiente mediante `BSNotify()` en lugar de `BSAlert()`.

#### Scenario: Actualización exitosa de un evento existente
- **WHEN** el usuario edita un evento ya existente (`_cod_evento_editar` con valor) y guarda
  exitosamente los cambios (evento, agendas y asistentes)
- **THEN** se muestra una notificación no bloqueante (`BSNotify`) con el texto "Evento actualizado
  exitosamente", sin requerir que el usuario la cierre manualmente

#### Scenario: Alta exitosa de un evento nuevo
- **WHEN** el usuario crea un evento nuevo (`_cod_evento_editar` es `null`) y lo guarda exitosamente
- **THEN** se muestra una notificación no bloqueante (`BSNotify`) con el texto "Evento guardado
  exitosamente", sin requerir que el usuario la cierre manualmente
