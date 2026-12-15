# importacion-movimientos-fondos Specification

## Purpose

Importar movimientos de fondos desde un Excel en `abm/importacion_movimientos_fondos`, mostrando el
número de comprobante que realmente se graba, validando tercero y centro de costo por cuenta, e
imprimiendo el comprobante generado sin permitir reimportar el mismo lote.

## Requirements

### Requirement: Número de comprobante mostrado igual al grabado
Al seleccionar un talonario en `talonario`, el formulario SHALL mostrar en `nroComprobante` el número
que devuelve `PROC_GET_PROX_NRO_COMPROB_REAL2` para ese talonario (letra, punto de venta y número), que
es el mismo que asigna `PROC_UPD_IMPORTA_MOV_FONDO_CC` al grabar (último `COMPROBANTES.NRO_COMPROBANTE`
del talonario + 1). El formulario MUST NOT usar `NUMEROS_EMITIR` (`getNroAEmitirTalonario`) para
mostrar el número.

#### Scenario: Talonario con comprobantes previos
- **WHEN** el usuario elige en `talonario` un talonario cuyo último comprobante en `COMPROBANTES` es `C-0101-00001446`
- **THEN** `nroComprobante` muestra `C-0101-00001447`, aunque `NUMEROS_EMITIR.NUMERO_EMITIR` del talonario tenga otro valor

#### Scenario: Número mostrado coincide con el grabado
- **WHEN** el usuario importa con éxito con ese talonario sin que otro usuario grabe en el medio
- **THEN** `MOVIMIENTOS_FONDOS.NRO_COMPROBANTE` del movimiento generado es igual al número que se mostraba en `nroComprobante`

#### Scenario: Talonario autoseleccionado al elegir el tipo de comprobante
- **WHEN** el usuario elige en `tipoCbte` un tipo con un único talonario activo y `TIPOCBTE_ONSELECTITEM` lo selecciona en `talonario`
- **THEN** `nroComprobante` muestra el número de `PROC_GET_PROX_NRO_COMPROB_REAL2` para ese talonario, sin que el usuario tenga que volver a elegirlo

#### Scenario: Se quita el talonario
- **WHEN** el usuario limpia la selección de `talonario`
- **THEN** `nroComprobante` queda vacío

### Requirement: Cuenta que asigna tercero exige tercero
`PROC_VALIDA_IMPORTA_MOV_FONDO` SHALL registrar un ERROR (fila de `SEMI_IMPORT_RDO_MOV_FONDO_CC` con
`RESULTADO` 0 y `MENSAJE_ERROR` que empieza con `ERROR:`) y devolver `RESULTADO` 0 cuando una fila usa
una cuenta (`CUENTAS_FONDOS.CODIGO`) con `ASIGNA_CUENTA_PROVEEDOR`, `ASIGNA_CUENTA_CLIENTE` o
`ASIGNA_CUENTA_EMPLEADO` en 1 y la fila no trae tercero (RUT vacío). Antes era una ALERTA que permitía
importar.

#### Scenario: Cuenta con tercero obligatorio y RUT vacío
- **WHEN** se valida (`btnValidar`) un lote con una fila cuya cuenta tiene `ASIGNA_CUENTA_PROVEEDOR = 1` y `NRO_DOCUMENTO` vacío
- **THEN** `grillaResultados` muestra esa fila con un mensaje `ERROR:` indicando que la cuenta exige tercero, la validación informa error y `btnImportar` no permite importar

#### Scenario: Cuenta sin tercero obligatorio y RUT vacío
- **WHEN** se valida una fila cuya cuenta tiene los tres `ASIGNA_CUENTA_*` en 0 y `NRO_DOCUMENTO` vacío
- **THEN** la fila queda `VALIDADO` y no impide importar

#### Scenario: Importación directa sin validar de nuevo
- **WHEN** `PROC_UPD_IMPORTA_MOV_FONDO_CC` se ejecuta sobre un `FILTRO` con una fila en esa condición
- **THEN** devuelve `RESULTADO` 0 con el mensaje de la validación y no graba `MOVIMIENTOS_FONDOS`, `COMPROBANTES` ni `DET_MOVIMIENTOS_FONDOS`

### Requirement: Cuenta que asigna centro de costo exige centro de costo y sucursal
`PROC_VALIDA_IMPORTA_MOV_FONDO` SHALL registrar un ERROR y devolver `RESULTADO` 0 cuando una fila usa una
cuenta con `ASIGNA_CENTRO_COSTO` = 1 (según `PROC_GET_DISTRIBUIR_CENTROS`) y la fila no trae
`COD_CENTRO_COSTO`, no trae `COD_SUCURSAL`, o no trae ninguno de los dos. Antes eran ALERTAS que
permitían importar sin generar `IMPUTACIONES_DET_FONDOS`.

#### Scenario: Falta el centro de costo
- **WHEN** se valida una fila cuya cuenta asigna centro de costo, con `COD_SUCURSAL` informado y `COD_CENTRO_COSTO` vacío
- **THEN** `grillaResultados` muestra un mensaje `ERROR:` de centro de costo faltante y no se puede importar

#### Scenario: Falta la sucursal
- **WHEN** se valida una fila cuya cuenta asigna centro de costo, con `COD_CENTRO_COSTO` informado y `COD_SUCURSAL` vacío
- **THEN** `grillaResultados` muestra un mensaje `ERROR:` de sucursal faltante y no se puede importar

#### Scenario: Centro de costo y sucursal informados
- **WHEN** se valida una fila cuya cuenta asigna centro de costo, con `COD_CENTRO_COSTO` y `COD_SUCURSAL` existentes
- **THEN** la fila no genera error por centro de costo y, al importar, se graba su `IMPUTACIONES_DET_FONDOS`

### Requirement: Impresión del comprobante al importar
Cuando `PROC_UPD_IMPORTA_MOV_FONDO_CC` devuelve `RESULTADO` 1, el formulario SHALL informar que la
importación terminó con éxito y abrir el comprobante del movimiento generado (donde figura el número
realmente grabado), resolviendo reporte y parámetros con
`PROC_GET_FORMATO_COMPROBANTE` a partir del `COD_MOVIMIENTO_FONDO` devuelto. Si
`PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO` 0, el formulario SHALL mostrar su `MENSAJE_ERROR` sin
deshacer la importación.

#### Scenario: Importación exitosa con talonario
- **WHEN** el usuario presiona `btnImportar` con datos validados y la importación termina con `RESULTADO` 1
- **THEN** se muestra el mensaje de éxito y se abre el reporte (`REPORTE_JK3`) del movimiento con `COD_MOVIMIENTO_FONDO` devuelto

#### Scenario: Talonario sin formato de impresión
- **WHEN** la importación es exitosa y `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO` 0
- **THEN** se informa el `MENSAJE_ERROR` ("El comprobante no tiene configurado un reporte de impresión") y el movimiento queda grabado

#### Scenario: Importación rechazada
- **WHEN** `PROC_UPD_IMPORTA_MOV_FONDO_CC` devuelve `RESULTADO` distinto de 1
- **THEN** se muestra "La grabación no se realizó." con su `MENSAJE_ERROR`, no se imprime nada y el formulario conserva los datos para corregir

### Requirement: Limpieza del formulario después de guardar
Después de una importación con `RESULTADO` 1, el formulario SHALL quedar en su estado inicial: `tipoCbte`,
`talonario`, `nroComprobante` y `concepto` vacíos; `grillaDatosImportacion` y `grillaResultados` vacías;
`stTotal`, `stTotalDebe`, `stTotalHaber`, `stCantTerceros`, `stCantDebe`, `stCantHaber` y `stFiltro`
vacíos; el archivo seleccionado en `inputFileToLoad` descartado; y el lote anterior inutilizable
(`filtro` 0, `datosValidados` false). La limpieza se hace después de lanzar la impresión.

#### Scenario: Reintento de importar el mismo lote
- **WHEN** después de una importación exitosa el usuario vuelve a presionar `btnImportar`
- **THEN** se muestra que los datos no están validados y no se graba ningún movimiento

#### Scenario: Nueva importación
- **WHEN** después de una importación exitosa el usuario quiere importar otro archivo
- **THEN** debe elegir de nuevo tipo de comprobante, talonario y archivo, cargarlo y validarlo antes de poder importar

#### Scenario: Botón Limpiar Datos
- **WHEN** el usuario presiona `btnLimpiarDatos`
- **THEN** el formulario queda en el mismo estado inicial que después de una importación exitosa
