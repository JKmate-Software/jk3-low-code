# proceso-sistema-sin-seleccion-manual Specification

## Purpose

Garantiza que el campo "Formulario" (`COD_PROCESO_SISTEMA`) de `abm/emisionreclamo` solo quede
cargado en un ticket nuevo cuando el usuario lo elige explícitamente, nunca por un valor asignado
automáticamente por el sistema.

## Requirements

### Requirement: Campo "Formulario" vacío al crear un ticket sin selección manual
Al abrir `abm/emisionreclamo` para crear un ticket nuevo, el control `COD_PROCESO_SISTEMA` SHALL
quedar sin ningún valor preseleccionado. El valor enviado a `PROC_INSERT_MENSAJE_RECLAMO_JK3` en el
parámetro `COD_PROCESO_SISTEMA` SHALL ser `undefined`/vacío salvo que el usuario haya seleccionado
una opción a mano en ese control antes de guardar.

#### Scenario: Crear un ticket sin tocar el campo Formulario
- **WHEN** un usuario abre `abm/emisionreclamo`, completa título y descripción, y hace click en
  "Guardar" (`CONTROL_FORM_1704266`) sin tocar el select `COD_PROCESO_SISTEMA`
- **THEN** el ticket se crea con `RECLAMOS.COD_PROCESO_SISTEMA` nulo

#### Scenario: Crear un ticket seleccionando el Formulario a mano
- **WHEN** un usuario abre `abm/emisionreclamo`, selecciona explícitamente una opción en el select
  `COD_PROCESO_SISTEMA`, completa título y descripción, y hace click en "Guardar"
  (`CONTROL_FORM_1704266`)
- **THEN** el ticket se crea con `RECLAMOS.COD_PROCESO_SISTEMA` igual al `COD_PROCESO_SISTEMA`
  elegido por el usuario

### Requirement: El valor asignado en la creación se refleja fielmente en el modal de edición
`abm/detalleTicketInterno` no SHALL introducir ninguna asignación propia de `COD_PROCESO_SISTEMA`:
el modal de edición (`modal-editar-informacion`) SHALL reflejar exactamente el valor persistido en
`RECLAMOS.COD_PROCESO_SISTEMA` al momento de la creación del ticket (ver
`detalle_ticket_interno/proceso-sistema-editable-modal-informacion`, requirement "Precarga del
proceso de sistema actual").

#### Scenario: Ticket creado sin Formulario seleccionado se ve vacío en el modal de edición
- **WHEN** se abre `modal-editar-informacion` en `abm/detalleTicketInterno` para un ticket creado
  desde `abm/emisionreclamo` sin que el usuario haya seleccionado el campo "Formulario"
- **THEN** el select "Proceso sistema" del modal se muestra sin ninguna opción preseleccionada
