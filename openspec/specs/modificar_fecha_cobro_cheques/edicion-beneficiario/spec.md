# modificar_fecha_cobro_cheques/edicion-beneficiario Specification

## Purpose

Permite corregir errores de carga en el nombre del beneficiario de un cheque propio directamente
desde el formulario "Modificar Fecha de Cobro de Cheques Propios", en vez de quedar como un dato
solo informativo e inmodificable.

## Requirements

### Requirement: Edición habilitada del campo Beneficiario
El control `BENEFICIARIO` del formulario `111161040-modificar_fecha_cobro_cheques` SHALL permitirse
editar en pantalla, sin exigir ningún formato ni contenido obligatorio, admitiendo cualquier texto
de hasta 150 caracteres (incluido vacío).

#### Scenario: El usuario edita el Beneficiario de un cheque no conciliado
- **WHEN** se carga un cheque propio que no está presentado en conciliación bancaria y el usuario
  modifica el valor del control `BENEFICIARIO`
- **THEN** el control acepta la edición sin bloquear la escritura ni exigir formato

#### Scenario: Beneficiario vacío es un valor válido
- **WHEN** el usuario borra por completo el contenido del control `BENEFICIARIO`
- **THEN** el formulario no marca error de validación por ese campo

### Requirement: Persistencia del Beneficiario editado
Al confirmar el guardado, el evento de click del botón Guardar (`CONTROL_FORM_11116952_CLICK`)
SHALL enviar el valor actual de `BENEFICIARIO` como parámetro `BENEFICIARIO_ENTRA` al webservice
`UPDATE_FECHA_CHEQUES_PROPIOS`, y el procedure `UPDATE_FECHA_CHEQUES_PROPIOS` SHALL persistir ese
valor en `CHEQUES.BENEFICIARIO` junto con fecha de emisión, fecha de cobro, fecha de vencimiento y
número de cheque, en ambas ramas de actualización (con y sin `NRO_CHEQUE_ENTRA`).

#### Scenario: Guardado persiste el nuevo Beneficiario
- **WHEN** el usuario edita `BENEFICIARIO` y confirma el guardado de un cheque que no está en
  conciliación bancaria
- **THEN** `CHEQUES.BENEFICIARIO` queda actualizado con el valor editado

### Requirement: Compatibilidad con otros consumidores del procedure
El procedure `UPDATE_FECHA_CHEQUES_PROPIOS` SHALL declarar `BENEFICIARIO_ENTRA` con un valor por
defecto que preserve el comportamiento actual para cualquier llamador que no lo envíe (los
webservices `actualizarCheque` usados por `abm/chequesPropiosImpresion`,
`abm/movimientosfondos` y `abm/movimientosfondosV2` no llegan a enviarlo).

#### Scenario: Un llamador que no envía Beneficiario no lo modifica
- **WHEN** el procedure `UPDATE_FECHA_CHEQUES_PROPIOS` se invoca sin el parámetro
  `BENEFICIARIO_ENTRA` (como ya hacen `abm/chequesPropiosImpresion` y `abm/movimientosfondos`/
  `movimientosfondosV2` vía el webservice `actualizarCheque`)
- **THEN** `CHEQUES.BENEFICIARIO` conserva el valor que ya tenía, sin quedar en blanco ni con error

### Requirement: Bloqueo de guardado por conciliación bancaria también aplica a Beneficiario
El bloqueo total de guardado que ya existe cuando el cheque está presentado en conciliación
bancaria (validado contra `PROC_GET_DET_CONC_BAN_X_COD`) SHALL seguir aplicando sin excepción
cuando el único campo modificado es `BENEFICIARIO`.

#### Scenario: Cheque en conciliación bancaria no permite guardar el cambio de Beneficiario
- **WHEN** el usuario edita `BENEFICIARIO` de un cheque que sí está presentado en conciliación
  bancaria y confirma el guardado
- **THEN** el guardado se bloquea completo (ningún campo se persiste), igual que ocurre hoy con el
  resto de los campos
