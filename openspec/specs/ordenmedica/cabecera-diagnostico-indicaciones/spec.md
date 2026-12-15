# ordenmedica/cabecera-diagnostico-indicaciones Specification

## Purpose

Define cómo la cabecera del ABM Orden Médica (`1000010195-ordenmedica`) elige el diagnóstico en la
función externa `innovamedDiagnostico` y carga indicaciones, observaciones y confidencial, igual que
el Recetario, y cómo los exige y los muestra.

## Requirements

### Requirement: Búsqueda y elección de diagnóstico en innovamedDiagnostico
La cabecera SHALL tener el INPUT SEARCH `search_diag` ("Diagnóstico"). Su evento `ClickBuscar` SHALL
abrir el modal `dxLookupModal` con los diagnósticos que devuelve
`WebserviceJKMT.FuncionExterna('innovamedDiagnostico', ...)` para el texto escrito. Al elegir uno,
`btn_seleccionarDiagnostico(obj)` SHALL:
- poner `obj.descdiagnostico` en `search_diag`;
- guardar ese texto, recortado a 200 caracteres, en `_DIAGNOSTICO`;
- ejecutar `PROC_SET_INNOVAME_TO_DIAG` (`CODDIAGNOSTICO`, `DESCDIAGNOSTICO`, `IDDIAGNOSTICO`) y
  guardar el `COD_DIAGNOSTICO` devuelto en `_COD_DIAGNOSTICO`.

Si el webservice falla o responde vacío, SHALL avisar con `BSAlert`.

#### Scenario: Buscar y elegir un diagnóstico
- **WHEN** el usuario escribe "faringitis" en `search_diag`, presiona buscar y elige un diagnóstico del modal
- **THEN** `search_diag` muestra la descripción elegida, `_DIAGNOSTICO` tiene ese texto y `_COD_DIAGNOSTICO` el código que devuelve `PROC_SET_INNOVAME_TO_DIAG`

### Requirement: Limpiar el diagnóstico elegido
El evento `ClickLimpiar` de `search_diag` SHALL borrar el texto de `search_diag` y dejar
`_COD_DIAGNOSTICO` y `_DIAGNOSTICO` en `null`.

#### Scenario: Limpiar después de elegir
- **WHEN** el usuario eligió un diagnóstico y presiona el botón limpiar de `search_diag`
- **THEN** `search_diag` queda vacío y, al presionar `BGENERAR`, se avisa que falta el diagnóstico

### Requirement: Indicaciones, observaciones y confidencial en la cabecera
La cabecera SHALL tener el TEXTAREA `INDICACIONES` (hasta 200 caracteres), mantener el TEXTAREA
`OBSERVACIONES` y tener el INPUT CHECK `CONFIDENCIAL`, destildado al abrir una orden nueva. Ningún
control nuevo de la cabecera SHALL repetir un `ID` del detalle (`PRACTICA`, `DIAGNOSTICO`, `DETALLES`,
`COD_CODIGO_CIE`).

#### Scenario: Orden nueva
- **WHEN** se abre `1000010195-ordenmedica` sin `COD_ORDEN_MEDICA`
- **THEN** se ven `INDICACIONES` y `OBSERVACIONES` vacíos y `CONFIDENCIAL` destildado

### Requirement: Datos obligatorios y grabación al generar
`insertarOrdenMedica()` SHALL validar, después de los datos que ya valida, que haya diagnóstico
elegido (`_COD_DIAGNOSTICO`) y que `INDICACIONES` y `OBSERVACIONES` no estén vacíos. Si falta alguno,
SHALL mostrar un `BSAlert` que indique cuál y no llamar a `setInsertaOrdenMed`. Si están todos,
SHALL enviar:
- `DIAGNOSTICO` = `_DIAGNOSTICO`
- `COD_DIAGNOSTICO` = `_COD_DIAGNOSTICO`
- `INDICACIONES` y `OBSERVACIONES` con el valor de cada textarea
- `CONFIDENCIAL` = 1 si `CONFIDENCIAL` está tildado y 0 si no

#### Scenario: Falta un dato
- **WHEN** el usuario completa todo menos `INDICACIONES` y presiona `BGENERAR`
- **THEN** se muestra un `BSAlert` avisando que faltan las indicaciones y no se genera la orden

#### Scenario: Generar con todos los datos y sin tildar confidencial
- **WHEN** el usuario completa la cabecera, elige diagnóstico, carga indicaciones y observaciones, no tilda `CONFIDENCIAL` y presiona `BGENERAR`
- **THEN** la fila de `ORDENES_MEDICAS` queda con `DIAGNOSTICO`, `COD_DIAGNOSTICO`, `INDICACIONES` y `OBSERVACIONES` cargados y `CONFIDENCIAL = 0`

#### Scenario: Generar con confidencial tildado
- **WHEN** el usuario genera la orden con `CONFIDENCIAL` tildado
- **THEN** la fila de `ORDENES_MEDICAS` queda con `CONFIDENCIAL = 1`

### Requirement: Datos visibles al reabrir
Al abrir una orden existente, `getOrdenMedica()` SHALL mostrar `DIAGNOSTICO` en `search_diag`,
restaurar `_DIAGNOSTICO`/`_COD_DIAGNOSTICO`, cargar `INDICACIONES` y `OBSERVACIONES` y tildar
`CONFIDENCIAL` si vale 1.

#### Scenario: Reabrir una orden confidencial
- **WHEN** se abre una orden generada con diagnóstico, indicaciones, observaciones y `CONFIDENCIAL = 1`
- **THEN** se ven el diagnóstico, las indicaciones y las observaciones grabadas, y `CONFIDENCIAL` aparece tildado
