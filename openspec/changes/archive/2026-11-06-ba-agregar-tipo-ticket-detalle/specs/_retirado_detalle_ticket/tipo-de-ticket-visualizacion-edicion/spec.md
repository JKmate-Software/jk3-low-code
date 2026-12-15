## Purpose

Permite ver, de forma solo lectura, el "Tipo de Ticket" del catálogo `TIPOS_TICKET` en el detalle
de ticket que ve el cliente, como concepto independiente del "Tipo Sistema" ya existente. La
edición de este campo está fuera de alcance en esta pantalla (ver
`detalle_ticket_interno/tipo-de-ticket-visualizacion-edicion`).

## ADDED Requirements

### Requirement: Visualización del Tipo de Ticket en la información del ticket
El panel "Información" de `abm/detalleTicket` SHALL mostrar el "Tipo de Ticket" del ticket
actual, obtenido del parámetro de salida `TIPO_TICKET` de `PROC_GET_INFO_TICKET_PORTAL`, junto al
"Tipo sistema" ya existente (`span#tipo-ticket`, que hoy muestra `TIPO_SISTEMA`).

#### Scenario: Ticket con Tipo de Ticket cargado
- **WHEN** `FORM_ONLOAD` ejecuta `PROC_GET_INFO_TICKET_PORTAL` y la respuesta trae
  `TIPO_TICKET` con un valor no nulo (ej. `"ERROR"`)
- **THEN** el panel "Información" muestra una fila "Tipo Ticket" con ese valor

#### Scenario: Ticket sin Tipo de Ticket cargado (dato histórico)
- **WHEN** `FORM_ONLOAD` ejecuta `PROC_GET_INFO_TICKET_PORTAL` y la respuesta trae `TIPO_TICKET`
  nulo
- **THEN** el panel "Información" muestra la fila "Tipo Ticket" con el texto "Sin tipo", igual que
  el patrón ya usado para `TIPO_SISTEMA` (`datos.TIPO_SISTEMA ?? "Sin tipo"`)

### Requirement: Sin edición del Tipo de Ticket en detalleTicket
`abm/detalleTicket` SHALL mostrar el "Tipo de Ticket" únicamente como texto de solo lectura y NO
SHALL ofrecer ningún combo ni control editable para modificarlo.

#### Scenario: El Tipo de Ticket no es editable
- **WHEN** el cliente visualiza el detalle del ticket
- **THEN** el "Tipo de Ticket" se muestra como texto, sin combo ni botón asociado para cambiarlo

### Requirement: El campo Tipo Sistema sigue funcionando igual
La incorporación de "Tipo Ticket" SHALL convivir con "Tipo Sistema" sin alterar su comportamiento
actual de visualización ni de edición.

#### Scenario: Edición de Tipo Sistema no afectada
- **WHEN** el usuario edita únicamente el combo "Tipo Sistema" (`#select-tipo`) y confirma
- **THEN** el ticket actualiza `TIPO_SISTEMA` exactamente como antes de este cambio, sin requerir
  ni afectar al nuevo campo "Tipo Ticket" salvo por su propia validación de obligatoriedad
