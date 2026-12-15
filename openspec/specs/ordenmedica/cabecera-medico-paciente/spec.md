# ordenmedica/cabecera-medico-paciente Specification

## Purpose

Define cómo la cabecera del ABM Orden Médica (`1000010195-ordenmedica`) identifica la matrícula del
médico y el nro. de afiliado del paciente, igual que el Recetario, y cómo los exige y los muestra.

## Requirements

### Requirement: Selección de matrícula del médico de la consulta
La cabecera SHALL tener el SELECT AJAX `cbo_matricula` ("Matrícula médico"). Sus opciones SHALL ser
solo las filas de `MATRICULAS_MEDICOS` cuyo `COD_MEDICO` sea el médico de la sesión
(`_cod_proveedor`, de `user.COD_MEDICO`), con descripción `TIPOS_MATRICULAS_MEDICOS.CODIGO ||
MATRICULAS_MEDICOS.MATRICULA`. El filtro SHALL aplicarse en el evento `onSearch` del control.

#### Scenario: El combo muestra solo las matrículas del médico
- **WHEN** el médico de la sesión tiene dos matrículas y otro médico tiene una tercera, y el usuario despliega `cbo_matricula`
- **THEN** el combo lista solo las dos matrículas del médico de la sesión, cada una como `CODIGO || MATRICULA`

### Requirement: Nro. de afiliado de carga manual
La cabecera SHALL tener el INPUT TEXT `NRO_AFILIADO` ("Nro. afiliado"), de carga manual y que acepte
hasta 50 caracteres.

#### Scenario: Carga del nro. de afiliado
- **WHEN** el usuario escribe un nro. de afiliado en `NRO_AFILIADO`
- **THEN** el valor queda en el control para enviarse al generar la orden

### Requirement: Matrícula y nro. de afiliado obligatorios al generar
Al presionar `BGENERAR`, `insertarOrdenMedica()` SHALL validar que haya una matrícula seleccionada en
`cbo_matricula` y un `NRO_AFILIADO` no vacío. Si falta alguno, SHALL mostrar un `BSAlert` que
indique cuál falta y no llamar a `setInsertaOrdenMed`. Si están los dos, SHALL enviar
`COD_MATRICULA_MEDICO` (valor de `cbo_matricula`) y `NRO_AFILIADO` a `setInsertaOrdenMed`, junto con
los parámetros que ya envía.

#### Scenario: Falta la matrícula
- **WHEN** el usuario presiona `BGENERAR` sin seleccionar matrícula en `cbo_matricula`
- **THEN** se muestra un `BSAlert` avisando que falta la matrícula del médico y no se genera la orden

#### Scenario: Falta el nro. de afiliado
- **WHEN** el usuario presiona `BGENERAR` con matrícula seleccionada y `NRO_AFILIADO` vacío
- **THEN** se muestra un `BSAlert` avisando que falta el nro. de afiliado y no se genera la orden

#### Scenario: Generación con matrícula y nro. de afiliado
- **WHEN** el usuario selecciona una matrícula, carga el nro. de afiliado y presiona `BGENERAR`
- **THEN** se genera la orden y la fila de `ORDENES_MEDICAS` queda con ese `COD_MATRICULA_MEDICO` y ese `NRO_AFILIADO`

### Requirement: Matrícula y nro. de afiliado visibles al reabrir
Al abrir una orden existente, `getOrdenMedica()` SHALL mostrar en `cbo_matricula` la matrícula
grabada (`selectItem` con `COD_MATRICULA_MEDICO` y `MATRICULA_MEDICO`, que devuelve
`getOrdenMedica`) y en `NRO_AFILIADO` el nro. de afiliado grabado. Las órdenes anteriores a este
cambio, sin matrícula, SHALL abrirse igual, con el combo vacío.

#### Scenario: Reabrir una orden con matrícula y afiliado
- **WHEN** se abre `1000010195-ordenmedica` con el `COD_ORDEN_MEDICA` de una orden generada con matrícula y nro. de afiliado
- **THEN** `cbo_matricula` muestra la descripción de esa matrícula y `NRO_AFILIADO` muestra el valor grabado

#### Scenario: Reabrir una orden sin matrícula
- **WHEN** se abre una orden cuyo `COD_MATRICULA_MEDICO` es NULL
- **THEN** la orden se muestra sin errores, con `cbo_matricula` y `NRO_AFILIADO` vacíos
