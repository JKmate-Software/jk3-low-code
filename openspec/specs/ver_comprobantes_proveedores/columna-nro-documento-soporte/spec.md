# ver_comprobantes_proveedores/columna-nro-documento-soporte Specification

## Purpose

Que el listado de comprobantes de proveedores muestre el número de documento soporte de cada
comprobante, así el usuario no tiene que entrar al detalle para verlo.

## Requirements

### Requirement: Columna Nro. Documento Soporte en la grilla de comprobantes
La grilla `GRILLA_COMP_PROV` del formulario `abm/ver_comprobantes_proveedores` SHALL mostrar una
columna de solo lectura titulada "Nro. Documento Soporte", ubicada inmediatamente después de la
columna "Nro. Comprobante", con el valor de `COMPROBANTES_PROVEEDORES.NRO_DOCUMENTO_SOPORTE` de
cada comprobante, tal como lo devuelve `PROC_GET_COMP_PROVEEDORES_FIL` a través del webservice
`getComprobanteProveedorXFiltrado`.

#### Scenario: Comprobante con documento soporte
- **WHEN** el usuario filtra con `FILTRAR` y el resultado incluye un comprobante cuyo
  `NRO_DOCUMENTO_SOPORTE` tiene valor
- **THEN** la fila de ese comprobante en `GRILLA_COMP_PROV` muestra ese número en la columna
  "Nro. Documento Soporte", sin separador de miles

#### Scenario: Comprobante sin documento soporte
- **WHEN** el usuario filtra con `FILTRAR` y el resultado incluye un comprobante con
  `NRO_DOCUMENTO_SOPORTE` en `NULL`
- **THEN** la celda "Nro. Documento Soporte" de esa fila queda vacía, sin texto `null`/`undefined` y
  sin errores en consola ni mensajes al usuario

#### Scenario: Orden de columnas
- **WHEN** se muestra `GRILLA_COMP_PROV`
- **THEN** las columnas visibles aparecen en este orden: "Talonario", "Nro. Comprobante",
  "Nro. Documento Soporte", "Proveedor", "Tipo Comprobante", "Fecha", "Total", y después los botones
  de PDF y XML

### Requirement: El resto del listado no cambia
Agregar la columna MUST NOT alterar los filtros del formulario (número, fecha, importe, proveedor,
CUIT, talonarios, tipos de comprobante) ni los valores y el comportamiento de las demás columnas de
`GRILLA_COMP_PROV`, incluidos los botones "Ver PDF"/"Ver XML" (`VER_PDF`/`VER_XML`) que dependen de
`TIENE_PDF`/`TIENE_XML`.

#### Scenario: Filtros y columnas existentes
- **WHEN** el usuario filtra con la misma combinación de filtros que antes del cambio
- **THEN** `GRILLA_COMP_PROV` devuelve los mismos comprobantes, con los mismos valores en las
  columnas existentes, y la única diferencia es la columna nueva

#### Scenario: Botones de adjuntos
- **WHEN** el resultado incluye comprobantes con y sin PDF/XML cargado
- **THEN** los botones "Ver PDF"/"Ver XML" aparecen solo en las filas cuyo comprobante tiene el
  archivo correspondiente, igual que lo exige `carga-optimizada-adjuntos-grilla`
