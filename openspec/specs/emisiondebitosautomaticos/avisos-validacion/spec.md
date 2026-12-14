# emisiondebitosautomaticos/avisos-validacion Specification

## Purpose

Define qué avisos muestra el formulario `abm/emisiondebitosautomaticos` cuando falta un dato antes de combinar la
información, guardar la emisión, actualizar comprobantes o guardar el archivo, para que el usuario identifique el
campo por el título que ve en pantalla.

## Requirements

### Requirement: Aviso por Fecha Primer Débito faltante
Al hacer clic en `btnCombinar`, si `fechaDesde` (título "Fecha Primer Débito") no tiene una fecha válida en formato
`DD/MM/YYYY`, el formulario SHALL mostrar un `BSAlert` que nombre el campo "Fecha Primer Débito" y MUST NOT ejecutar
`PROC_COMBINAR_DEBITO_AUTOMATICO`. El aviso MUST NOT mencionar "fecha desde de la emisión".

#### Scenario: Fecha Primer Débito vacía
- **GIVEN** hay un banco seleccionado en `selBanco` con comercio en `comercio`
- **WHEN** `fechaDesde` está vacía y el usuario hace clic en `btnCombinar`
- **THEN** se muestra un `BSAlert` que pide ingresar la "Fecha Primer Débito"
- **AND** no se invoca `PROC_COMBINAR_DEBITO_AUTOMATICO` ni se recarga `GRILLA_INFO_COMBINADA`

### Requirement: Aviso por Fecha Segundo Débito faltante
Al hacer clic en `btnCombinar`, con `fechaDesde` válida, si `fechaHasta` (título "Fecha Segundo Débito") no tiene una
fecha válida en formato `DD/MM/YYYY`, el formulario SHALL mostrar un `BSAlert` que nombre el campo "Fecha Segundo
Débito" y MUST NOT ejecutar `PROC_COMBINAR_DEBITO_AUTOMATICO`. El aviso MUST NOT mencionar "fecha hasta de la emisión".

#### Scenario: Fecha Segundo Débito vacía (caso del ticket 75719)
- **GIVEN** hay un banco seleccionado en `selBanco` con comercio en `comercio` y `fechaDesde` tiene una fecha válida
- **WHEN** `fechaHasta` está vacía y el usuario hace clic en `btnCombinar`
- **THEN** se muestra un `BSAlert` que pide ingresar la "Fecha Segundo Débito"
- **AND** no se invoca `PROC_COMBINAR_DEBITO_AUTOMATICO`

#### Scenario: Fecha hasta de comprobantes no reemplaza a la Fecha Segundo Débito
- **GIVEN** `fechaHastaComprobantes` tiene una fecha y `fechaHasta` está vacía
- **WHEN** el usuario hace clic en `btnCombinar`
- **THEN** el aviso nombra "Fecha Segundo Débito", de modo que el usuario no lo confunde con la fecha hasta de comprobantes

### Requirement: Combinación sin cambios con los datos completos
Las validaciones de `btnCombinar` SHALL conservar su orden y sus condiciones: `selBanco`, `comercio`, `fechaDesde`,
`fechaHasta`, `fechaPresentar` y `filtro`. Con todos los datos válidos, el formulario SHALL invocar
`PROC_COMBINAR_DEBITO_AUTOMATICO` con los mismos parámetros que antes y recargar la información combinada.

#### Scenario: Todas las fechas cargadas
- **GIVEN** `selBanco`, `comercio`, `fechaDesde`, `fechaHasta`, `fechaPresentar` y `filtro` tienen valores válidos
- **WHEN** el usuario hace clic en `btnCombinar`
- **THEN** no se muestra ningún aviso de validación
- **AND** se invoca `PROC_COMBINAR_DEBITO_AUTOMATICO` con `FILTRO`, `POR_CLIENTE`, `POR_TARJETA`, `POR_LEGAJO` y `POR_CUENTA_CTE`, y se recarga la información combinada

### Requirement: Aviso por Entidad de cobro faltante al combinar
Al hacer clic en `btnCombinar`, si `selBanco` (título "Entidad de cobro") está vacío (valor `""` o `null`), el
formulario SHALL mostrar un `BSAlert` que pida seleccionar la "Entidad de cobro" antes que cualquier otro aviso y MUST
NOT ejecutar `PROC_COMBINAR_DEBITO_AUTOMATICO`. El aviso MUST NOT pedir "un banco".

#### Scenario: Entidad de cobro sin seleccionar
- **GIVEN** el formulario recién abierto, sin entidad seleccionada en `selBanco`
- **WHEN** el usuario hace clic en `btnCombinar`
- **THEN** se muestra un `BSAlert` que pide seleccionar la "Entidad de cobro"
- **AND** no se muestra el aviso del comercio ni se invoca `PROC_COMBINAR_DEBITO_AUTOMATICO`

### Requirement: Aviso por Entidad de cobro faltante al actualizar comprobantes
Al hacer clic en `btnActualizarComprobantes`, con `fechaHastaComprobantes` y `fechaPresentar` cargadas, si `selBanco`
está vacío (valor `""` o `null`) el formulario SHALL mostrar el `BSAlert` "Debe seleccionar una entidad" y MUST NOT
invocar `GENERAR_CUOTAS_PER_DEB_AUT`.

#### Scenario: Actualizar comprobantes sin entidad
- **GIVEN** `fechaHastaComprobantes` y `fechaPresentar` tienen fecha y `selBanco` está vacío
- **WHEN** el usuario hace clic en `btnActualizarComprobantes`
- **THEN** se muestra "Debe seleccionar una entidad"
- **AND** no se invoca `GENERAR_CUOTAS_PER_DEB_AUT`

### Requirement: Aviso por fecha Presentar faltante
Al hacer clic en `btnCombinar` o en `btnActualizarComprobantes`, si falta `fechaPresentar` (título "Presentar", en la
sección "Fechas del archivo"), el formulario SHALL mostrar un `BSAlert` que pida ingresar la fecha "Presentar" en
"Fechas del archivo" y MUST NOT continuar con la acción. El aviso MUST NOT hablar de "fecha de presentación de
comprobantes".

#### Scenario: Combinar sin fecha Presentar
- **GIVEN** `selBanco`, `comercio`, `fechaDesde` y `fechaHasta` tienen valores válidos
- **WHEN** `fechaPresentar` está vacía y el usuario hace clic en `btnCombinar`
- **THEN** se muestra un `BSAlert` que pide ingresar la fecha "Presentar" en "Fechas del archivo"
- **AND** no se invoca `PROC_COMBINAR_DEBITO_AUTOMATICO`

#### Scenario: Actualizar comprobantes sin fecha Presentar
- **GIVEN** `fechaHastaComprobantes` tiene una fecha
- **WHEN** `fechaPresentar` está vacía y el usuario hace clic en `btnActualizarComprobantes`
- **THEN** se muestra un `BSAlert` que pide ingresar la fecha "Presentar" en "Fechas del archivo"
- **AND** no se invoca `GENERAR_CUOTAS_PER_DEB_AUT`

### Requirement: Avisos de fechas al guardar la emisión
Al guardar una emisión nueva (`guardarNuevoRegistro`), si `fechaDesde` está vacía el formulario SHALL mostrar un
`BSAlert` que nombre "Fecha Primer Débito"; si `fechaDesde` tiene valor y `fechaHasta` está vacía, SHALL mostrar uno
que nombre "Fecha Segundo Débito". En ambos casos MUST NOT guardar. Los avisos MUST NOT decir "fecha desde" ni
"fecha hasta".

#### Scenario: Guardar sin Fecha Primer Débito
- **WHEN** el usuario guarda una emisión nueva con `fechaDesde` vacía
- **THEN** se muestra un `BSAlert` que pide ingresar la "Fecha Primer Débito"
- **AND** no se invoca `PROC_GUARDAR_DEBITO_AUTOMATICO`

#### Scenario: Guardar sin Fecha Segundo Débito
- **GIVEN** `fechaDesde` tiene una fecha
- **WHEN** el usuario guarda una emisión nueva con `fechaHasta` vacía
- **THEN** se muestra un `BSAlert` que pide ingresar la "Fecha Segundo Débito"
- **AND** no se invoca `PROC_GUARDAR_DEBITO_AUTOMATICO`

### Requirement: Aviso de modo al guardar el archivo
Al descargar el archivo generado (`btnDescargarArchivo`/`btnDescargarArchivo2`, que llaman a `GuardarArchivo`), si `selModoFormulario` (título "Elegir modo") no tiene valor, el
formulario SHALL mostrar el `BSAlert` "Debe seleccionar el modo para ejecutar esta acción." con los acentos
correctos y MUST NOT continuar.

#### Scenario: Guardar archivo sin modo
- **WHEN** `selModoFormulario` no tiene valor y se ejecuta `GuardarArchivo`
- **THEN** se muestra "Debe seleccionar el modo para ejecutar esta acción." sin caracteres rotos
