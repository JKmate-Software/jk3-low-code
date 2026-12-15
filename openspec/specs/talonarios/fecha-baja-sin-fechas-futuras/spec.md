# talonarios/fecha-baja-sin-fechas-futuras Specification

## Purpose

Evitar que en el ABM Talonarios (`abm/talonarios`) se cargue una fecha de baja futura creyendo que programa la baja,
cuando el sistema trata toda `FECHA_BAJA` cargada como talonario dado de baja.

## Requirements

### Requirement: Aviso visible bajo Fecha de Baja
El formulario SHALL mostrar, debajo del control `CONTROL_FORM_10021` ("Fecha de Baja", campo `FECHA_BAJA`), el texto
"Solo ingresar fecha si está dado de baja, el sistema no reconoce fechas futuras", visible siempre que el control
esté visible (alta, modificación y consulta). El control `CONTROL_FORM_10021` SHALL tener cargado ese mismo texto en
su propiedad `AYUDA`.

#### Scenario: Aviso al abrir el formulario
- **WHEN** el usuario abre Talonarios y ve el control `CONTROL_FORM_10021`
- **THEN** debajo del campo se lee "Solo ingresar fecha si está dado de baja, el sistema no reconoce fechas
  futuras", una sola vez

#### Scenario: Aviso al editar un registro
- **WHEN** el usuario selecciona un talonario existente y entra en modificación
- **THEN** el aviso sigue visible debajo de `CONTROL_FORM_10021`, sin duplicarse

### Requirement: Fecha de baja futura no se graba
Al guardar un talonario, en alta (`FORM_onBeforeInsertRecord`) y en modificación (`FORM_onBeforeUpdateRecord`), si
`CONTROL_FORM_10021` tiene una fecha posterior a la fecha actual, el sistema MUST cancelar el guardado (el evento
`onBefore*` devuelve `false`), MUST NOT enviar el registro a la tabla `TALONARIOS` y SHALL mostrar un `BSAlert` con
el mensaje: "La fecha de baja no puede ser posterior a hoy. Solo ingresar fecha si el talonario ya está dado de
baja." Una `FECHA_BAJA` vacía, igual a hoy o anterior MUST grabarse sin este mensaje. La validación existente de
`talonarios/validacion-prenumerado-control-impresion` MUST seguir aplicándose igual.

#### Scenario: Alta con fecha de baja futura
- **WHEN** en un alta el usuario carga en `CONTROL_FORM_10021` la fecha de mañana y guarda
- **THEN** `FORM_onBeforeInsertRecord` devuelve `false`, se muestra el `BSAlert` con el mensaje y no se inserta
  ninguna fila en `TALONARIOS`

#### Scenario: Modificación con fecha de baja futura
- **WHEN** se edita un talonario existente con `FECHA_BAJA` nula, el usuario carga una fecha futura y guarda
- **THEN** `FORM_onBeforeUpdateRecord` devuelve `false`, se muestra el `BSAlert` y la fila de `TALONARIOS` queda con
  `FECHA_BAJA` nula

#### Scenario: Fecha de baja de hoy o anterior
- **WHEN** el usuario carga en `CONTROL_FORM_10021` la fecha de hoy (o una anterior) y guarda
- **THEN** el guardado se completa y `TALONARIOS.FECHA_BAJA` queda con esa fecha

#### Scenario: Sin fecha de baja
- **WHEN** el usuario deja `CONTROL_FORM_10021` vacío y guarda
- **THEN** el guardado se completa sin el mensaje y `TALONARIOS.FECHA_BAJA` queda nula

#### Scenario: Convive con la validación de prenumerado
- **WHEN** el usuario tilda `CONTROL_FORM_10037` (Prenumerado) sin `CONTROL_FORM_10039`, carga una fecha de baja
  válida y guarda
- **THEN** se muestra el `BSAlert` de la regla de prenumerado y el guardado se cancela, como antes de este change
