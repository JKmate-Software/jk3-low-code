# detalle_ticket_interno/tipo-de-ticket-visualizacion-edicion Specification

## Purpose

Permite ver, y editar de forma obligatoria desde el modal de edición, el "Tipo de Ticket" del
catálogo `TIPOS_TICKET` en el detalle de ticket interno (uso del equipo de soporte), como concepto
independiente del "Tipo Sistema" ya existente.

## Requirements

### Requirement: Visualización del Tipo de Ticket en la información del ticket
El panel "Información" de `abm/detalleTicketInterno` SHALL mostrar el "Tipo de Ticket" del ticket
actual, obtenido del parámetro de salida `TIPO_TICKET` de `PROC_GET_INFO_TICKET_PORTAL`, junto al
"Tipo sistema" ya existente (`span#tipo-ticket`, que hoy muestra `TIPO_SISTEMA`).

#### Scenario: Ticket con Tipo de Ticket cargado
- **WHEN** `FORM_ONLOAD`/`cargarInformacionTicket` ejecuta `PROC_GET_INFO_TICKET_PORTAL` y la
  respuesta trae `TIPO_TICKET` con un valor no nulo (ej. `"CONSULTA DE USO"`)
- **THEN** el panel "Información" muestra una fila "Tipo Ticket" con ese valor

#### Scenario: Ticket sin Tipo de Ticket cargado (dato histórico)
- **WHEN** `PROC_GET_INFO_TICKET_PORTAL` devuelve `TIPO_TICKET` nulo
- **THEN** el panel "Información" muestra la fila "Tipo Ticket" con el texto "Sin tipo", igual que
  el patrón ya usado para `TIPO_SISTEMA` (`datos.TIPO_SISTEMA ?? "Sin tipo"`)

### Requirement: Edición obligatoria del Tipo de Ticket
`abm/detalleTicketInterno` SHALL ofrecer un combo "Tipo Ticket" (valores de `TIPOS_TICKET` con
`ACTIVO = 1`), análogo al combo `#select-tipo` ya usado para `TIPO_SISTEMA`, y SHALL impedir que
`BTN_GUARDAR_INFO_CLICK` envíe la edición si el campo queda vacío.

#### Scenario: Intento de guardar sin seleccionar Tipo de Ticket
- **WHEN** el usuario hace click en el botón de guardar información (`17042249`,
  `BTN_GUARDAR_INFO_CLICK`) sin haber seleccionado un valor en el combo "Tipo Ticket"
- **THEN** el sistema muestra `BSNotify("Debe seleccionar un tipo de ticket", "warning")`, enfoca
  el combo y no ejecuta el webservice de guardado — mismo patrón que la validación existente de
  `#select-tipo` ("Debe seleccionar un tipo de sistema")

#### Scenario: Guardado exitoso con Tipo de Ticket seleccionado
- **WHEN** el usuario selecciona un valor del combo "Tipo Ticket" junto con el resto de los campos
  obligatorios y hace click en `BTN_GUARDAR_INFO_CLICK`
- **THEN** el sistema envía el `COD_TIPO_TICKET` seleccionado al webservice de guardado de
  información del ticket, junto con `P_NUEVO_TIPO_SISTEMA` y el resto de los parámetros existentes

### Requirement: El campo Tipo Sistema sigue funcionando igual
La incorporación de "Tipo Ticket" SHALL convivir con "Tipo Sistema" sin alterar su comportamiento
actual de visualización ni de edición.

#### Scenario: Edición de Tipo Sistema no afectada
- **WHEN** el usuario edita únicamente el combo "Tipo Sistema" (`#select-tipo`) y confirma con
  `BTN_GUARDAR_INFO_CLICK`
- **THEN** el ticket actualiza `TIPO_SISTEMA` exactamente como antes de este cambio, sin requerir
  ni afectar al nuevo campo "Tipo Ticket" salvo por su propia validación de obligatoriedad
