# generadorAsientosCompras/impresion-comprobante-asiento-compras Specification

## Purpose

Permitir, desde la grilla del generador de asientos de compras (`abm/generadorAsientosCompras`), ver/imprimir
el comprobante del proveedor de una fila e imprimir los asientos de los comprobantes seleccionados.

## Requirements

### Requirement: Ver comprobante del proveedor desde la grilla
Cada fila de `GRILLA_LISTADO_COMPROBANTES` SHALL tener en la columna "Ver Comprobante" (`VER_COMPROBANTE`) un
ícono que, al hacer click, abre el reporte del comprobante del proveedor de esa fila según lo que devuelva
`PROC_GET_FORMATO_COMPROBANTE` para su `COD_COMPROBANTE_PROVEEDOR` (`REPORTE_JK3` con `JSON_PARAMETROS`).

#### Scenario: Comprobante con formato configurado
- **WHEN** el usuario hace click en el ícono "Ver Comprobante" de una fila y `PROC_GET_FORMATO_COMPROBANTE`
  devuelve `RESULTADO` distinto de 0
- **THEN** se abre el reporte `REPORTE_JK3` devuelto, con los parámetros de `JSON_PARAMETROS`, mostrando ese
  comprobante

#### Scenario: Tipo de comprobante sin formato configurado
- **WHEN** el tipo de comprobante de la fila no tiene formato de impresión configurado
- **THEN** se abre el reporte por defecto `FacturaProv` que devuelve `PROC_GET_FORMATO_COMPROBANTE`

#### Scenario: Error al obtener el formato
- **WHEN** `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO = 0`
- **THEN** se muestra al usuario el `MENSAJE_ERROR` devuelto y no se abre ningún reporte

### Requirement: Imprimir asientos de los comprobantes seleccionados
El formulario SHALL tener un botón "Imprimir Asiento" (`btnImprimirAsiento`) en el pie
(`CONTROL_FORM_100202082`), a continuación de "Eliminar Asiento" y "Generar Asiento", que imprime con el reporte
`reporteAsientoModulos` los asientos (`COD_ASIENTO_MODULO`) de las filas seleccionadas de
`GRILLA_LISTADO_COMPROBANTES` que tienen asiento, ignorando las seleccionadas sin asiento. El encabezado de cada
asiento impreso SHALL mostrar el proveedor y su NIT.

#### Scenario: Selección con asientos
- **WHEN** el usuario selecciona varias filas con asiento y presiona `btnImprimirAsiento`
- **THEN** se abre `reporteAsientoModulos` con un asiento por cada fila seleccionada, y el encabezado de cada uno
  muestra el proveedor y el NIT del comprobante

#### Scenario: Selección mixta
- **WHEN** el usuario selecciona filas con asiento y filas sin asiento y presiona `btnImprimirAsiento`
- **THEN** el reporte incluye solo los asientos de las filas que lo tienen

#### Scenario: Sin selección
- **WHEN** el usuario presiona `btnImprimirAsiento` sin ninguna fila seleccionada
- **THEN** se muestra un aviso indicando que debe seleccionar al menos un comprobante y no se imprime nada

#### Scenario: Ninguna fila seleccionada tiene asiento
- **WHEN** todas las filas seleccionadas carecen de asiento y el usuario presiona `btnImprimirAsiento`
- **THEN** se muestra un aviso indicando que los comprobantes seleccionados no tienen asiento generado y no se
  imprime nada
