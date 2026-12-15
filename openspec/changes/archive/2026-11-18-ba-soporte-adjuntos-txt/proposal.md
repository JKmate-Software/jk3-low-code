**Tarea JKmate:** #6807 -- Soporte de adjuntos .txt (carga y vista previa) en misTareas, detalleTicket y detalleTicketInterno

## Why

Hoy un adjunto `.txt` en `misTareas`, `detalleTicket` y `detalleTicketInterno` solo puede verse
descargándolo primero: `misTareas` ni siquiera permite subirlo (`extensionesPermitidas` no incluye
`txt`), y en el carrusel de adjuntos de `misTareas` un `.txt` caería en la rama genérica de "otros
formatos" (link "Abrir" en pestaña nueva), sin vista previa en pantalla. A diferencia de PDF/DOCX
(ver `detalle_ticket/acciones-adjuntos-pdf-docx`), el contenido de un `.txt` es texto plano y se
puede traer con el mismo `fetch`/`blob` que ya se usa para la descarga, sin depender de un visor
externo ni de HTTPS — por eso tiene sentido resolverlo ahora como un caso simple, en vez de
quedar atado a la misma limitación que DOCX.

## What Changes

- Agregar `txt` a `extensionesPermitidas` en `misTareas`, `detalleTicket` y `detalleTicketInterno`
  (hoy falta en los tres; ajustar el mensaje de error de formatos permitidos si corresponde).
- Agregar detección de `.txt` junto a `esImagen`/`esPdf`/`esDocx` en las funciones de render de
  adjuntos de cada formulario (modal por mensaje y carrusel de "todos los adjuntos" en
  `detalleTicket`/`detalleTicketInterno`; carrusel de adjuntos de tarea en `misTareas`), y en la
  miniatura del chat donde aplique (`construirMensaje`).
- Mostrar el contenido del `.txt` como texto plano en pantalla (con scroll si es largo), trayéndolo
  vía `fetch`/`blob` — mismo patrón ya usado para la descarga — en vez de obligar a "Descargar"
  para verlo.
- Mantener disponible la acción "Descargar" además de la vista en pantalla.
- Actualizar `obtenerMimeTypePorExtension` para devolver `text/plain` en `.txt`.

## Capabilities

### New Capabilities

- `detalle_ticket/acciones-adjuntos-txt`: carga y vista previa en pantalla de adjuntos `.txt` en
  el modal por mensaje y en el carrusel de "todos los adjuntos" de `detalleTicket`, manteniendo
  "Descargar".
- `detalle_ticket_interno/acciones-adjuntos-txt`: mismo comportamiento que el anterior, para la
  vista interna/operador (`detalleTicketInterno`).
- `misTareas/acciones-adjuntos-txt`: habilita la carga de adjuntos `.txt` en `misTareas` (hoy
  rechazados por extensión) y su vista previa en pantalla dentro del carrusel de adjuntos de
  tarea.

### Modified Capabilities

- `misTareas/carrousel-adjuntos-detalle-tarea`: el escenario "Click en un adjunto no-imagen (PDF,
  docx u otro)" deja de tratar `.txt` como un formato genérico con solo link "Abrir" en pestaña
  nueva — un `.txt` ahora muestra vista previa de texto en el propio carrusel.

## Impact

- **Código/formularios afectados** (`JK3-ADA/Forms/<id>-<nombre>/eventos/*-FORM_SCRIPTS.js`):
  - `misTareas` (170421183): `extensionesPermitidas`, `obtenerExtensionArchivo`,
    `obtenerMimeTypePorExtension`, función de render del carrusel de adjuntos de tarea
    (`abrirCarouselTodosAdjuntos`/equivalente).
  - `detalleTicket` (170421168): mismas funciones, más `abrirModalAdjuntos` y `construirMensaje`.
  - `detalleTicketInterno` (170421176): ídem `detalleTicket`.
- **Tools MCP**: ninguna esperada — es código dentro de eventos `.js` ya existentes, no requiere
  `crear_control`/`modificar_control` ni columnas de grilla nuevas. Si al implementar aparece la
  necesidad de un control nuevo, se usa la tool MCP correspondiente y se corre
  `compilar_y_previsualizar` después.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna — reutiliza el mismo servidor de adjuntos (CORS ya abierto) y el
  patrón `fetch`/`blob` ya usado para la descarga; no agrega webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
