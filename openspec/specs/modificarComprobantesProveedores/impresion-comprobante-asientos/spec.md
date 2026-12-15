# impresion-comprobante-asientos Specification

## Purpose

Permite imprimir desde `abm/modificarComprobantesProveedores` el comprobante de proveedor cargado, su asiento de módulo y su asiento contable, para que los contadores verifiquen el comprobante y su contabilidad sin salir del formulario.

## Requirements

### Requirement: Impresión del comprobante y sus asientos
`abm/modificarComprobantesProveedores` SHALL ofrecer, al lado de `btnArchivos`, `btnImprimirComprobante`, `btnImprimirAsientoModulo` y `btnImprimirAsiento`, que imprimen el comprobante cargado, su asiento de módulo y su asiento contable.

#### Scenario: Imprimir el comprobante
- **WHEN** hay un comprobante cargado y el usuario presiona `btnImprimirComprobante`
- **THEN** se abre el reporte que devuelve `PROC_GET_FORMATO_COMPROBANTE` (con `COD_TALONARIO` y `COD_COMPROBANTE_PROVEEDOR` del comprobante) con sus `JSON_PARAMETROS`

#### Scenario: Comprobante sin formato de impresión
- **WHEN** `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO` 0
- **THEN** se muestra su `MENSAJE_ERROR` con `BSAlert` y no se abre ningún reporte

#### Scenario: Imprimir los asientos
- **WHEN** el comprobante tiene asiento de módulo pasado a la contabilidad y el usuario presiona `btnImprimirAsientoModulo` o `btnImprimirAsiento`
- **THEN** se abre `reporteAsientoModulos` con ese `COD_ASIENTO_MODULO`, o `crAsientosContablesModulos` con `PCOD_ASIENTO` = el asiento contable y `COD_EMPRESA_ENTRADA` = la empresa del comprobante

### Requirement: Habilitación de los botones de impresión
`btnImprimirComprobante` SHALL estar habilitado siempre que haya un comprobante cargado. `btnImprimirAsientoModulo` MUST estar habilitado solo si el comprobante tiene una fila en `ASIENTOS_MODULOS`, y `btnImprimirAsiento` solo si esa fila tiene un `COD_ASIENTO_CONTABLE` que existe en `ASIENTOS`. Sin comprobante cargado los tres quedan deshabilitados.

#### Scenario: Comprobante contabilizado
- **WHEN** `PROC_GET_COMP_PROV_COM_X_COD` devuelve `COD_ASIENTO_MODULO` y `COD_ASIENTO_CONTABLE` con valor
- **THEN** los tres botones están habilitados

#### Scenario: Asiento de módulo sin contabilizar
- **WHEN** el comprobante tiene `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` nulo
- **THEN** `btnImprimirAsiento` está deshabilitado y los otros dos habilitados

#### Scenario: Sin asiento de módulo
- **WHEN** el comprobante no tiene ninguna fila en `ASIENTOS_MODULOS`
- **THEN** `btnImprimirAsientoModulo` y `btnImprimirAsiento` están deshabilitados y `btnImprimirComprobante` habilitado

#### Scenario: El asiento cambia durante la sesión
- **WHEN** se confirma una división o un cambio de artículo
- **THEN** la habilitación de los botones se recalcula con los datos actuales de la base (p. ej. la división de un no contabilizado borra el asiento de módulo y deja deshabilitados sus dos botones)

#### Scenario: Guardar cambios
- **WHEN** se guardan los cambios del comprobante (el formulario se limpia al terminar)
- **THEN** los tres botones quedan deshabilitados, igual que con Limpiar

#### Scenario: Limpiar
- **WHEN** el usuario presiona Limpiar (`CONTROL_FORM_111122802`)
- **THEN** los tres botones quedan deshabilitados
