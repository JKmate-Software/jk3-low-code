# Edicion Mensaje Texto Original Specification

## Purpose

Garantiza que, al editar un mensaje del chat de hitos de `abm/detalleTicketInterno`, el campo
editable siempre cargue el texto original y completo del mensaje, sin elementos del modo de
visualización (truncado, Markdown renderizado o el botón "Ver más").

## Requirements

### Requirement: Textarea de edición precargado con el texto original completo
Al abrir el modal de edición de un mensaje (`abrirModalControlesMsj` con `accion === "editar"`) del
chat de hitos de `abm/detalleTicketInterno`, el campo `#textarea-editar-mensaje` SHALL precargarse
con el texto original completo del mensaje (equivalente a `TEXTO_HITO`), sin truncar y sin incluir
el texto/link "Ver más" del modo colapsado, sin importar si el mensaje estaba colapsado o expandido
al momento de presionar "Editar".

#### Scenario: Editar un mensaje largo colapsado (con "Ver más")
- **WHEN** el usuario presiona "Editar" sobre un mensaje que se muestra colapsado con el botón
  "Ver más" visible
- **THEN** el textarea de edición muestra el texto completo original del mensaje, sin el texto "Ver
  más" ni espacios de relleno agregados por el truncado visual

#### Scenario: Editar un mensaje largo ya expandido (en "Ver menos")
- **WHEN** el usuario expandió un mensaje largo con "Ver más" (quedando en estado "Ver menos") y
  luego presiona "Editar"
- **THEN** el textarea de edición muestra el mismo texto completo original que si lo hubiera editado
  sin expandirlo primero

#### Scenario: Editar un mensaje corto (sin truncado)
- **WHEN** el usuario presiona "Editar" sobre un mensaje corto que nunca mostró el botón "Ver más"
- **THEN** el textarea de edición muestra el texto completo del mensaje, igual que antes de este
  cambio

### Requirement: Guardado de edición sin residuos del modo de visualización
Al guardar la edición de un mensaje del chat de hitos de `abm/detalleTicketInterno`, el contenido
persistido SHALL corresponder exactamente a lo que el usuario escribió en el textarea, sin agregar
el texto "Ver más" ni espacios de relleno que no haya tecleado el usuario.

#### Scenario: Guardar sin modificar el texto precargado de un mensaje largo
- **WHEN** el usuario abre el modo edición de un mensaje largo colapsado y guarda sin modificar el
  texto precargado
- **THEN** el mensaje persistido en base conserva el texto original completo, sin "Ver más" ni
  espacios de relleno agregados
