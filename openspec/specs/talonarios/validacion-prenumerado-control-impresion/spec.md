# talonarios/validacion-prenumerado-control-impresion Specification

## Purpose

Evitar que el ABM Talonarios (`abm/talonarios`) envíe a la base un talonario que viola `CK_TALONARIOS`
(`CHECK ((CONTROL_IMPRESION = PRENUMERADO) OR (PRENUMERADO = 0))`), validando la regla en el formulario antes de
guardar y mostrando un mensaje claro en lugar del error crudo de base de datos.

## Requirements

### Requirement: Prenumerado exige control post impresión al guardar
Al guardar un talonario, tanto en alta (`FORM_onBeforeInsertRecord`) como en modificación
(`FORM_onBeforeUpdateRecord`), el sistema SHALL evaluar el estado actual de los checkboxes `CONTROL_FORM_10037`
(`PRENUMERADO`) y `CONTROL_FORM_10039` (`CONTROL_IMPRESION`, "Exigir el control post impresión"). Si `PRENUMERADO`
está tildado y `CONTROL_IMPRESION` no lo está, el sistema MUST cancelar el guardado (el evento `onBefore*` devuelve
`false`), MUST NOT enviar el registro a la tabla `TALONARIOS`, y SHALL mostrar un `BSAlert` con el mensaje:
"Si el talonario es prenumerado, debe tildar también 'Exigir el control post impresión'." El valor de
`CONTROL_FORM_10041` (`EDITAR_NUMERO`) MUST NOT influir en esta validación.

#### Scenario: Alta prenumerado con editar número y sin control post impresión
- **WHEN** en un alta el usuario tilda `CONTROL_FORM_10037` (Prenumerado) y `CONTROL_FORM_10041` (Editar Número),
  deja sin tildar `CONTROL_FORM_10039` y guarda
- **THEN** `FORM_onBeforeInsertRecord` devuelve `false`, se muestra el `BSAlert` con el mensaje de la regla, no se
  inserta ninguna fila en `TALONARIOS`, no se ejecuta `FORM_ONAFTERINSERTRECORD` y no aparece el error de
  `CK_TALONARIOS`

#### Scenario: Alta prenumerado sin editar número y sin control post impresión
- **WHEN** en un alta el usuario tilda solo `CONTROL_FORM_10037` (Prenumerado), sin `CONTROL_FORM_10039` ni
  `CONTROL_FORM_10041`, y guarda
- **THEN** se muestra el mismo `BSAlert` y el guardado se cancela

#### Scenario: Modificación que destilda control post impresión en un prenumerado
- **WHEN** se edita un talonario existente con `PRENUMERADO = 1` y `CONTROL_IMPRESION = 1`, el usuario destilda
  `CONTROL_FORM_10039` y guarda
- **THEN** `FORM_onBeforeUpdateRecord` devuelve `false`, se muestra el `BSAlert` y la fila de `TALONARIOS` queda sin
  cambios

#### Scenario: Usuario corrige y vuelve a guardar
- **WHEN** después del `BSAlert` el usuario tilda `CONTROL_FORM_10039` y vuelve a guardar
- **THEN** el guardado se completa normalmente con `PRENUMERADO = 1` y `CONTROL_IMPRESION = 1`

### Requirement: Combinaciones permitidas por CK_TALONARIOS guardan sin cambios
El sistema SHALL permitir guardar, sin mostrar el mensaje de la regla, toda combinación que cumpla `CK_TALONARIOS`:
`PRENUMERADO = 1` con `CONTROL_IMPRESION = 1`, y `PRENUMERADO = 0` con cualquier valor de `CONTROL_IMPRESION`,
independientemente de `EDITAR_NUMERO`.

#### Scenario: Prenumerado con control post impresión
- **WHEN** el usuario tilda `CONTROL_FORM_10037` y `CONTROL_FORM_10039` (con o sin `CONTROL_FORM_10041`) y guarda
- **THEN** el guardado se completa y no se muestra el `BSAlert` de la regla

#### Scenario: No prenumerado con control post impresión
- **WHEN** el usuario deja `CONTROL_FORM_10037` sin tildar, tilda `CONTROL_FORM_10039` y guarda
- **THEN** el guardado se completa sin mensaje (combinación válida según el CK)

#### Scenario: No prenumerado sin control post impresión
- **WHEN** el usuario deja sin tildar `CONTROL_FORM_10037` y `CONTROL_FORM_10039` y guarda
- **THEN** el guardado se completa sin mensaje
