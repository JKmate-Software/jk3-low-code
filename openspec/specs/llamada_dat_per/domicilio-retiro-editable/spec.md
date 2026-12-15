# domicilio-retiro-editable Specification

## Purpose

Define que el campo Domicilio Retiro de la solapa "Datos del Difunto" en `abm/llamada_dat_per`
queda siempre editable, sin que la selección de un cliente lo bloquee.

## Requirements

### Requirement: Domicilio Retiro siempre editable
El campo Domicilio Retiro (`#txtDomRetFin`) de la solapa "Datos del Difunto" en
`abm/llamada_dat_per` SHALL permanecer habilitado y editable independientemente de si se
seleccionó un cliente en esa solapa. La función `bloquearCamposExtinto()` SHALL dejar de incluir
`#txtDomRetFin` entre los campos que deshabilita, sin afectar el bloqueo del resto de los campos
que hoy maneja esa función.

#### Scenario: Selección de cliente por documento
- **WHEN** en la solapa "Datos del Difunto" se selecciona un cliente mediante la búsqueda por
  documento
- **THEN** `#txtDomRetFin` queda habilitado y editable, y su valor no se pisa ni se bloquea

#### Scenario: Selección de cliente por nombre/apellido
- **WHEN** en la solapa "Datos del Difunto" se selecciona un cliente mediante la búsqueda por
  nombre/apellido
- **THEN** `#txtDomRetFin` queda habilitado y editable, y su valor no se pisa ni se bloquea

#### Scenario: Deselección de cliente
- **WHEN** se deselecciona el cliente elegido en la solapa "Datos del Difunto"
- **THEN** `#txtDomRetFin` sigue habilitado y editable

#### Scenario: Otros campos bloqueados no cambian
- **WHEN** `bloquearCamposExtinto()` se ejecuta tras seleccionar o deseleccionar un cliente
- **THEN** el resto de los campos que la función bloquea (todos excepto `#txtDomRetFin`) mantienen
  el mismo comportamiento de bloqueo/habilitación que tenían antes de este cambio
