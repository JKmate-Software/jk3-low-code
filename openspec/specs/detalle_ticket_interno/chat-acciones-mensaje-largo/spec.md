# chat-acciones-mensaje-largo Specification

## Purpose

Garantiza que el menú de acciones de cada mensaje del chat de hitos de `abm/detalleTicketInterno`
sea siempre visible y operable, sin importar el tamaño o el contenido del mensaje.

## Requirements

### Requirement: Menú de acciones del chat por encima de la burbuja
El menú de acciones (Responder/Editar/Eliminar) de cada mensaje del chat de hitos de
`abm/detalleTicketInterno` SHALL mostrarse siempre por encima del contenido de la burbuja del
mensaje (`.burbuja-chat`), sin quedar tapado, sin importar cuántas líneas ocupe el mensaje.

#### Scenario: Mensaje largo no tapa el menú de acciones
- **WHEN** un mensaje del chat de hitos ocupa varias líneas (burbuja grande)
- **THEN** al abrir el menú de acciones de ese mensaje, Responder/Editar/Eliminar se ven completos
  y clickeables, sin quedar detrás de la burbuja

### Requirement: Responder funciona con cualquier contenido de mensaje
La acción "Responder" del chat de hitos de `abm/detalleTicketInterno` SHALL funcionar
correctamente para cualquier mensaje, incluido el primer mensaje del ticket, sin importar que su
texto contenga comillas simples, comillas dobles o caracteres `<`/`>`.

#### Scenario: Responder sobre el primer mensaje del ticket
- **WHEN** el usuario hace click en "Responder" sobre el primer mensaje del ticket (el que lo creó)
- **THEN** se abre el bloque de respuesta con el texto y el usuario del mensaje original correctos

#### Scenario: Mensaje con comillas o HTML no rompe las acciones
- **WHEN** un mensaje del chat contiene comillas simples, comillas dobles o los caracteres `<` o `>`
- **THEN** el layout del mensaje no se rompe y Responder/Editar/Eliminar siguen funcionando
  normalmente para ese mensaje
