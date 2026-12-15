# frame_editar_prospecto_crm/validacion-fecha-agenda Specification

## Purpose

Define cuándo el modal de `abm/frame_editar_prospecto_crm` exige la fecha de agenda del evento y qué mensaje muestra al usuario si falta.

## Requirements

### Requirement: Fecha de agenda obligatoria con mensaje propio
En `FRAME_PROSPECTO_ValidarCliente`, cuando el bloque de evento (`FORM_EVENTO`) está visible y el control `FRAME_PROSPECTO_dFechaAgenda` está habilitado y vacío, el sistema SHALL impedir el guardado y mostrar el mensaje "Debe indicar la fecha de agenda del evento".

#### Scenario: Falta la fecha de agenda
- **WHEN** el usuario completa canal (`FRAME_PROSPECTO_sPilarProspeccion`), tipo de evento (`FRAME_PROSPECTO_sAccion`) y resultado (`FRAME_PROSPECTO_sResultado`), deja vacía `FRAME_PROSPECTO_dFechaAgenda` (habilitada) y pulsa `FRAME_PROSPECTO_bGuardar`
- **THEN** no se guarda y se muestra "Debe indicar la fecha de agenda del evento"

#### Scenario: Fecha de agenda deshabilitada
- **WHEN** `FRAME_PROSPECTO_dFechaAgenda` está deshabilitada y vacía al pulsar `FRAME_PROSPECTO_bGuardar`
- **THEN** la validación de fecha no bloquea el guardado

#### Scenario: Falta el canal
- **WHEN** `FRAME_PROSPECTO_sPilarProspeccion` está vacío al pulsar `FRAME_PROSPECTO_bGuardar`
- **THEN** se muestra "Debe indicar el pilar de prospección del prospecto" (mensaje del canal, sin cambios)
