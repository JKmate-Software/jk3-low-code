# ver_comprobantes_proveedores/ver-asiento-contable Specification

## Purpose

Que el usuario pueda ver el asiento contable que generó un comprobante de proveedor directamente
desde el listado de "Ver Comprobantes Proveedores", sin tener que buscarlo en "Asientos Modulos".

## Requirements

### Requirement: La grilla de comprobantes trae el asiento de módulo de cada comprobante
`PROC_GET_COMP_PROVEEDORES_FIL`, a través del webservice `getComprobanteProveedorXFiltrado` que usa
`FILTRAR`, SHALL devolver en cada fila el campo `COD_ASIENTO_MODULO` con el `COD_ASIENTO` de
`ASIENTOS_MODULOS` asociado al comprobante (`ASIENTOS_MODULOS.COD_COMPROBANTE_PROVEEDOR`), o `NULL`
si el comprobante no tiene asiento de módulo. Cada comprobante MUST seguir apareciendo una sola vez
en `GRILLA_COMP_PROV`, aunque tenga más de un asiento de módulo; en ese caso se devuelve el de mayor
`COD_ASIENTO`.

#### Scenario: Comprobante con asiento de módulo
- **WHEN** el usuario filtra con `FILTRAR` y el resultado incluye un comprobante con una fila en
  `ASIENTOS_MODULOS` para su `COD_COMPROBANTE_PROVEEDOR`
- **THEN** la fila de ese comprobante en `GRILLA_COMP_PROV` tiene `COD_ASIENTO_MODULO` igual al
  `COD_ASIENTO` de esa fila

#### Scenario: Comprobante sin asiento de módulo
- **WHEN** el resultado de `FILTRAR` incluye un comprobante sin filas en `ASIENTOS_MODULOS`
- **THEN** la fila de ese comprobante tiene `COD_ASIENTO_MODULO` en `NULL` y sigue apareciendo en
  `GRILLA_COMP_PROV`

#### Scenario: Comprobante con más de un asiento de módulo
- **WHEN** el resultado de `FILTRAR` incluye un comprobante con dos filas en `ASIENTOS_MODULOS`
- **THEN** el comprobante aparece una sola vez en `GRILLA_COMP_PROV`, con `COD_ASIENTO_MODULO`
  igual al mayor de los dos `COD_ASIENTO`

### Requirement: "Ver Asiento" abre el asiento del comprobante seleccionado
Al pulsar `BTN_VER_ASIENTO` con un comprobante seleccionado en `GRILLA_COMP_PROV` que tenga
`COD_ASIENTO_MODULO`, el formulario SHALL abrir el reporte `reporteAsientoModulos` enviando
`P_COD_ASIENTO_MODULO` y `COD_ASIENTO_MODULO` con ese valor, de modo que el reporte muestre el
encabezado (`PROC_GET_ASIENTOS_MODULOS_ENCAB`) y las cuentas (`PROC_GET_ASIENTOS_MODULOS_CUENT`) de
ese asiento. El formulario MUST NOT enviar al reporte parámetros que sus webservices no tengan
registrados.

#### Scenario: Comprobante con asiento
- **WHEN** el usuario selecciona en `GRILLA_COMP_PROV` un comprobante con `COD_ASIENTO_MODULO` y
  pulsa `BTN_VER_ASIENTO`
- **THEN** se abre `reporteAsientoModulos` con el encabezado y las cuentas de ese asiento, no en
  blanco

#### Scenario: Comprobante sin asiento
- **WHEN** el usuario selecciona un comprobante con `COD_ASIENTO_MODULO` en `NULL` y pulsa
  `BTN_VER_ASIENTO`
- **THEN** se muestra "El comprobante no tiene asiento" y no se abre el reporte

#### Scenario: Sin selección
- **WHEN** el usuario pulsa `BTN_VER_ASIENTO` sin seleccionar un comprobante en `GRILLA_COMP_PROV`
- **THEN** se muestra "Debe seleccionar un comprobante para continuar." y no se abre el reporte

### Requirement: El resto del listado no cambia
Agregar `COD_ASIENTO_MODULO` MUST NOT alterar los filtros del formulario, los campos que ya
devuelve `PROC_GET_COMP_PROVEEDORES_FIL` (incluidos `TIENE_PDF`, `TIENE_XML` y
`NRO_DOCUMENTO_SOPORTE`) ni las columnas y botones de `GRILLA_COMP_PROV`.

#### Scenario: Botones de PDF/XML y documento soporte
- **WHEN** el usuario filtra con `FILTRAR` comprobantes con PDF, XML y `NRO_DOCUMENTO_SOPORTE`
- **THEN** `GRILLA_COMP_PROV` sigue mostrando los botones `VER_PDF`/`VER_XML` y la columna
  "Nro. Documento Soporte" igual que antes del cambio
