# vinculacion-contratos-servicio-sepelio Specification

## Purpose

Vincular y desvincular contratos de prenecesidad a un servicio de sepelio desde `abm/funeraria_contratos`, con
avisos al usuario que reflejen el resultado real de cada operación.

## Requirements

### Requirement: Confirmación de desvinculación con texto fiel
Al pulsar "Eliminar" en una fila guardada de `GRIDPRENECESIDAD`, el formulario SHALL pedir confirmación con un
diálogo de la plataforma (no el `confirm` nativo) cuyo texto diga que se desasocia el contrato del servicio de
sepelio, no que se elimina el contrato.

#### Scenario: El usuario cancela
- **WHEN** el usuario pulsa "Eliminar" en una fila guardada y cancela la confirmación
- **THEN** no se invoca `Eliminar_Cont_Sepelio` y la grilla queda igual

### Requirement: Desvinculación rechazada visible
Si `Eliminar_Cont_Sepelio` (`PROC_DEL_SER_SEP_CONTRATO`) devuelve `SALIDA` distinto de 0, el formulario SHALL
mostrar `MENSAJE_SALIDA` con `BSAlert` y no SHALL informar que el contrato se desasoció.

#### Scenario: Contrato facturado en liquidación
- **WHEN** el usuario confirma desasociar un contrato con registros en `CONTRATOS_FACTURAS_LIQ`
- **THEN** se muestra "El contrato esta facturado en liquidación , no puede desasociarse"
- **AND** el contrato sigue en `GRIDPRENECESIDAD` y en `SERVICIOS_SEPELIOS_CONTRATOS`

#### Scenario: Contrato inexistente en el servicio
- **WHEN** `PROC_DEL_SER_SEP_CONTRATO` devuelve `SALIDA = 1`
- **THEN** se muestra su `MENSAJE_SALIDA` y la grilla queda igual

### Requirement: Desvinculación exitosa informada
Si `Eliminar_Cont_Sepelio` devuelve `SALIDA = 0`, el formulario SHALL avisar con `BSAlert` que el contrato se
desasoció del servicio y SHALL recargar `GRIDPRENECESIDAD` desde la base.

#### Scenario: Contrato sin facturar
- **WHEN** el usuario confirma desasociar un contrato sin registros en `CONTRATOS_FACTURAS_LIQ`
- **THEN** se muestra el aviso de contrato desasociado
- **AND** la fila ya no aparece en `GRIDPRENECESIDAD`

### Requirement: Errores de invocación visibles
Todo error de invocación de `Eliminar_Cont_Sepelio`, `Insertar_Contrato_Prenecesidad` y `Eliminar_Art_Cob_Sepelio`
SHALL mostrarse al usuario con `BSAlert`; ninguno se descarta en silencio ni solo por consola.

#### Scenario: Falla la invocación al desasociar
- **WHEN** `Eliminar_Cont_Sepelio` falla por excepción o red
- **THEN** se muestra un `BSAlert` con el detalle del error y la grilla queda igual

### Requirement: Guardar envía solo contratos nuevos
"Guardar" (control 100382275) SHALL invocar `Insertar_Contrato_Prenecesidad` solo para los contratos agregados
desde el buscador (control 100382274) que todavía no están guardados en el servicio; los ya existentes en
`SERVICIOS_SEPELIOS_CONTRATOS` no se reenvían.

#### Scenario: Grilla con contratos guardados y uno nuevo
- **WHEN** la grilla tiene dos contratos ya guardados, el usuario agrega uno desde el buscador y pulsa "Guardar"
- **THEN** se invoca `Insertar_Contrato_Prenecesidad` una sola vez, para el contrato agregado

#### Scenario: Sin contratos nuevos
- **WHEN** la grilla solo tiene contratos ya guardados y el usuario pulsa "Guardar"
- **THEN** no se invoca `Insertar_Contrato_Prenecesidad` y se avisa que no hay contratos nuevos para guardar

### Requirement: Resultado de Guardar fiel
"Guardar" SHALL mostrar "Cambios Guardados" solo si todas las invocaciones terminaron sin error; si alguna falló,
SHALL mostrar en un único `BSAlert` cada contrato que no se guardó con el motivo, y recargar la grilla.

#### Scenario: Falla un contrato
- **WHEN** el usuario guarda dos contratos nuevos y `Insertar_Contrato_Prenecesidad` falla para uno
- **THEN** no se muestra "Cambios Guardados"
- **AND** se muestra el contrato que falló con el detalle del error, y la grilla muestra el que sí se guardó

#### Scenario: Falla el borrado de artículos y coberturas
- **WHEN** el usuario acepta eliminar artículos y coberturas y `Eliminar_Art_Cob_Sepelio` falla
- **THEN** se muestra el error, no se invoca `Insertar_Contrato_Prenecesidad` y no se muestra "Cambios Guardados"
