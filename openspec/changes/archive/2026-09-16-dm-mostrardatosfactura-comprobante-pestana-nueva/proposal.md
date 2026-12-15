## Why

En `abm/mostrardatosfactura`, el botón de la columna `LINK` de la grilla `GRILLA_FACTURAS` abre el
comprobante (PDF) dentro de un modal embebido (`#modalPdf` con `<iframe id="framePdf">`). Se pidió
que, al hacer click, el archivo se abra directamente en una pestaña nueva del navegador en lugar de
en esa modal, para una experiencia de visualización más cómoda (zoom, impresión y descarga nativos
del visor del navegador, en vez del visor embebido en un iframe).

## What Changes

- El botón de la columna `LINK` de `GRILLA_FACTURAS` deja de abrir `#modalPdf` y en su lugar abre el
  comprobante en una pestaña nueva del navegador.
- Para evitar que el navegador bloquee la apertura de la pestaña (la URL del PDF se conoce recién
  dentro de un callback asíncrono, no en el handler síncrono del click), la pestaña se abre en blanco
  de forma síncrona en el click y se le asigna el `location` una vez que la URL está disponible.
- El control `modalPdf`/`framePdf` no se elimina: queda en el formulario sin uso (decisión explícita
  del desarrollador, fuera de alcance de este change).

## Capabilities

### New Capabilities
- `mostrardatosfactura/visualizacion-comprobante-pdf`: comportamiento de apertura del comprobante PDF
  desde la grilla de últimas facturas del formulario `mostrardatosfactura`.

### Modified Capabilities
(ninguna — el formulario `mostrardatosfactura` no tiene capability previa registrada en
`openspec/specs/`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1007311530-mostrardatosfactura/eventos/1007311530-FORM_SCRIPTS.js`
  — funciones `obtenerReporte(i)` y `mostrarPDF(params)`. Es edición directa de JS de un evento ya
  existente (`FORM_SCRIPTS`), no requiere tools MCP de estructura.
- **Tools MCP para el cambio estructural**: ninguna — no se crea/modifica/elimina ningún control ni
  columna de grilla. El control `modalPdf`/`framePdf` queda como está.
- **Cambios de BD**: sin cambios de esquema. No hay DDL ni INSERT involucrados.
- **Dependencias nuevas**: ninguna — el flujo sigue usando los mismos webservices ya declarados
  (`PROC_GET_FORMATO_COMPROBANTE` vía `WebserviceJKMT.Ejecutar`, `stimulsoft/getreportpdf` vía
  `WebapiJKMT.llamada`), no se agrega ningún webservice/browser/reporte nuevo.
