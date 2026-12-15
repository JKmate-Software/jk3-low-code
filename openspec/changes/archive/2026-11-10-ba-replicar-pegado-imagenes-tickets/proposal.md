**Tarea JKmate:** #6661 -- Replicar pegado de imágenes (Ctrl+V) de misTareas en detalleTicket y detalleTicketInterno

## Why

En `misTareas` el usuario puede pegar (Ctrl+V) una captura de pantalla directamente sobre el
textarea de comentario y queda precargada como adjunto, sin pasos manuales. En `detalleTicket` y
`detalleTicketInterno` esa misma necesidad existe (adjuntar una captura al responder un ticket) pero
hoy obliga a guardar la imagen como archivo y subirla a mano con el selector de adjuntos.

## What Changes

- En `abm/detalleTicket`: agregar un listener de `paste` sobre `#textarea-comentario` que, al
  detectar una imagen en el portapapeles, abra `#modal-adjuntar-archivos` y la agregue a la grilla
  de adjuntos reutilizando la función `agregarArchivoDesdeAdjunto` ya existente.
- En `abm/detalleTicketInterno`: mismo comportamiento, bindeado tanto en `#textarea-comentario`
  (mensaje al cliente) como en `#textarea-comentario-interno` (nota interna), reutilizando también
  su `agregarArchivoDesdeAdjunto` existente.
- No se modifica la lógica de validación de extensión, conversión a base64 ni armado de fila de la
  grilla de adjuntos en ninguno de los dos formularios -- se reutiliza tal cual.
- No se modifica `abm/misTareas` (es solo la referencia de implementación).

## Capabilities

### New Capabilities
- `detalle_ticket/pegar-imagen-portapapeles-comentario`: pegar una imagen con Ctrl+V sobre el
  textarea de comentario de `detalleTicket` la precarga automáticamente como adjunto.
- `detalle_ticket_interno/pegar-imagen-portapapeles-comentario`: mismo comportamiento en
  `detalleTicketInterno`, sobre el textarea de comentario público y el de nota interna.

### Modified Capabilities
(ninguna -- no se modifica ningún requirement existente de `misTareas/pegar-imagen-portapapeles-comentario`, que queda como referencia)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/<id>-detalleTicket/eventos/170421168-FORM_ONLOAD.js` (COD_PROCESO_SISTEMA
    170421168): agregar binding de `paste` sobre `#textarea-comentario`.
  - `JK3-ADA/Forms/<id>-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`: agregar función de manejo
    de paste (análoga a `manejarPasteComentario` de misTareas), reutilizando
    `agregarArchivoDesdeAdjunto` (línea ~1190) y la grilla `CONTROL_FORM_1704290`.
  - `JK3-ADA/Forms/<id>-detalleTicketInterno/eventos/170421176-FORM_ONLOAD.js` (COD_PROCESO_SISTEMA
    170421176): agregar binding de `paste` sobre `#textarea-comentario` y
    `#textarea-comentario-interno`.
  - `JK3-ADA/Forms/<id>-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`: agregar función de
    manejo de paste, reutilizando `agregarArchivoDesdeAdjunto` (línea ~1739) y la grilla
    `CONTROL_FORM_17042289`.
  - Referencia (sin modificar): `JK3-ADA/Forms/<id>-misTareas/eventos/170421183-FORM_ONLOAD.js`
    (línea 91) y `170421183-FORM_SCRIPTS.js` (función `manejarPasteComentario`, línea ~2751).
- **Tools MCP para el cambio estructural**: ninguna -- son eventos de formulario ya existentes
  (`FORM_ONLOAD`/`FORM_SCRIPTS`), se edita directamente el `.js` en `eventos/` y se corre
  `compilar_y_previsualizar` en cada formulario después de editar.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo ni se usa
  uno no declarado en `dependencias/dependencias.json`.
