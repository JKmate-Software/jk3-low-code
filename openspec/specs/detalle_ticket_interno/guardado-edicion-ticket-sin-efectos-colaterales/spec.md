# guardado-edicion-ticket-sin-efectos-colaterales Specification

## Purpose

Garantiza que el guardado general de edición de un ticket desde `abm/detalleTicketInterno` (botón
"Editar" del panel "Información") solo persista los campos que el usuario efectivamente editó, sin
disparar como efecto colateral el envío de una cotización interna ni la finalización del ticket.

## Requirements

### Requirement: Guardado de edición no marca cotización interna
El evento `BTN_GUARDAR_INFO_CLICK` de `abm/detalleTicketInterno` SHALL invocar
`PROC_INS_MEN_TICKET_PORTAL` sin el parámetro `P_ES_COTIZACION_INTERNA` (o con valor `0`), de modo
que el mensaje insertado por ese guardado nunca quede marcado con `ES_COTIZACION_INTERNA = 1`,
incluso cuando el usuario complete el campo "Comentario" y tenga asignado un usuario destino en
"Asignado a".

#### Scenario: Guardar edición con comentario y usuario asignado
- **WHEN** el usuario completa prioridad, tipo de sistema, usuario asignado, estado y un
  comentario en la modal de edición, y presiona el botón de guardar (`BTN_GUARDAR_INFO_CLICK`)
- **THEN** `PROC_INS_MEN_TICKET_PORTAL` inserta el mensaje correspondiente al comentario con
  `ES_COTIZACION_INTERNA = 0`, y el panel "Cotizaciones internas" no muestra ninguna cotización
  nueva a partir de ese guardado

#### Scenario: El panel de cotizaciones internas no se actualiza por este guardado
- **WHEN** se guarda la edición general de un ticket sin usar el botón "Enviar Cotización Interna"
- **THEN** la lista de hitos marcados `ES_COTIZACION_INTERNA = 1` del ticket no cambia

### Requirement: Guardado de edición no finaliza el ticket
El evento `BTN_GUARDAR_INFO_CLICK` SHALL dejar el estado/resultado del ticket sin cambios salvo que
el usuario modifique explícitamente el select "Estado" a un valor distinto del actual, y SHALL
nunca invocar `PROC_CERRAR_TICKET_PORTAL` (reservado al botón dedicado "Finalizar").

#### Scenario: Guardar edición sin cambiar el estado
- **WHEN** el usuario guarda cambios de prioridad, tipo de sistema, usuario asignado y/o comentario
  desde `BTN_GUARDAR_INFO_CLICK` sin tocar el select "Estado"
- **THEN** el ticket conserva el mismo `COD_RESULTADO_RECLAMO`/estado que tenía antes de guardar, y
  no se finaliza

#### Scenario: Guardar edición cambiando explícitamente el estado
- **WHEN** el usuario selecciona un estado distinto del actual antes de guardar desde
  `BTN_GUARDAR_INFO_CLICK`
- **THEN** el ticket actualiza su resultado al nuevo estado elegido explícitamente por el usuario
  (este flujo ya existente no se modifica por este change)
