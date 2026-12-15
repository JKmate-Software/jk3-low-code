# carga-optimizada-adjuntos-grilla Specification

## Purpose

Permite que la grilla de comprobantes de proveedores (`GRILLA_COMP_PROV`) muestre si cada comprobante
tiene PDF/XML disponible sin ejecutar una consulta adicional por fila al filtrar.

## Requirements

### Requirement: Disponibilidad de PDF/XML sin consulta por fila
Al ejecutar `FILTRAR_CLICK` en el formulario `ver_comprobantes_proveedores`, el sistema SHALL
determinar la disponibilidad de PDF y de XML de cada comprobante devuelto usando únicamente el
resultado de `getComprobanteProveedorXFiltrado` (columnas `TIENE_PDF`/`TIENE_XML` de
`PROC_GET_COMP_PROVEEDORES_FIL`), sin invocar `getPDFXMLCompProv` durante el llenado de
`GRILLA_COMP_PROV`.

#### Scenario: Comprobante con PDF y XML disponibles
- **WHEN** `getComprobanteProveedorXFiltrado` devuelve una fila con `TIENE_PDF = 1` y `TIENE_XML = 1`
- **THEN** la columna `VER_PDF` de esa fila en `GRILLA_COMP_PROV` muestra el botón para ver el PDF y
  la columna `VER_XML` muestra el botón para ver el XML, sin que se haya ejecutado
  `getPDFXMLCompProv` para esa fila durante `FILTRAR_CLICK`

#### Scenario: Comprobante sin PDF ni XML
- **WHEN** `getComprobanteProveedorXFiltrado` devuelve una fila con `TIENE_PDF = 0` y `TIENE_XML = 0`
- **THEN** las columnas `VER_PDF` y `VER_XML` de esa fila quedan sin botón (comportamiento
  equivalente al actual cuando `PDF`/`XML` son `NULL`)

#### Scenario: Ver un archivo puntual desde la grilla ya cargada
- **WHEN** el usuario hace click en el botón "Ver PDF" o "Ver XML" de una fila ya cargada en
  `GRILLA_COMP_PROV`
- **THEN** el sistema invoca `getPDFXMLCompProv` (vía `verArchivoPDF`/`verArchivoXML`) solo para esa
  fila puntual, igual que hoy
