**Tarea JKmate:** #6226 — Adjuntos: agregar Descargar a PDF y unificar DOCX con el mismo
comportamiento (detalleTicket y detalleTicketInterno)

## Why

Los adjuntos PDF y DOCX de un ticket se ven hoy con acciones inconsistentes según el visor desde
el que se los abre, y en ningún caso existe una acción explícita de "Descargar". En el modal por
mensaje (`abrirModalAdjuntos`) un PDF se muestra como un simple `<iframe>` sin ningún botón, y un
DOCX cae en el bloque genérico de "otro archivo" que solo ofrece un link "Abrir" — sin vista previa
embebida. En el carrusel de "todos los adjuntos" (`abrirCarouselTodosAdjuntos`) PDF y DOCX ya
comparten el mismo bloque (Vista previa + Abrir), pero esa "Vista previa" solo funciona de verdad
para PDF: un navegador no renderiza un `.docx` dentro de un `<iframe>`, así que para DOCX el botón
existe pero no muestra nada útil. El usuario que navega adjuntos de un ticket se encuentra así con
un comportamiento que depende del tipo de visor y del tipo de archivo sin ninguna razón de negocio
para esa diferencia, y sin forma de descargar el archivo directamente desde ningún visor.

## What Changes

- Agregar la acción **Descargar** a los adjuntos PDF, en los dos visores (modal por mensaje y
  carrusel de "todos los adjuntos") de los dos formularios (`detalleTicket`, `detalleTicketInterno`).
- En el modal por mensaje (`abrirModalAdjuntos`), reemplazar el `<iframe>` "pelado" de PDF (sin
  botones) por el mismo patrón de tres acciones (Vista previa / Abrir / Descargar) que ya existe en
  el carrusel de "todos los adjuntos", reutilizando `toggleVistaPrevia` tal cual.
- Hacer que los adjuntos DOCX ofrezcan las mismas tres acciones que un PDF en ambos visores:
  - **Abrir** y **Descargar**: igual que PDF, apuntan directo a la URL del archivo.
  - **Vista previa**: como un navegador no puede renderizar `.docx` nativamente en un `<iframe>`,
    se implementa embebiendo un visor externo (Office Online Viewer o Google Docs Viewer, a definir
    en `design.md`) que recibe la URL del archivo y la muestra dentro del mismo `<iframe>` que hoy
    usa `toggleVistaPrevia`, en vez de apuntar el `src` directo al `.docx`.
- No se modifica el tratamiento de imágenes ni de videos en ninguno de los dos visores.

## Capabilities

### New Capabilities

- `detalle_ticket/acciones-adjuntos-pdf-docx`: acción Descargar para PDF y unificación de las tres
  acciones (Vista previa, Abrir, Descargar) entre PDF y DOCX, en el modal por mensaje y en el
  carrusel de "todos los adjuntos" de `detalleTicket`.
- `detalle_ticket_interno/acciones-adjuntos-pdf-docx`: misma capacidad, en `detalleTicketInterno`.

### Modified Capabilities

(ninguna — no hay spec previa archivada que documente el comportamiento actual de estos visores de
adjuntos; el carrusel "todos los adjuntos" y el modal por mensaje nunca tuvieron spec propio hasta
ahora)

## Impact

- **Código/formularios afectados** (ambos ya montados en esta instancia):
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`:
    - `abrirModalAdjuntos` (rama `esPdf`, hoy solo iframe; rama `else`, hoy solo "Abrir" para DOCX
      y cualquier no-imagen/no-video).
    - `abrirCarouselTodosAdjuntos` (rama `else` que hoy agrupa PDF y DOCX con Vista previa + Abrir,
      sin Descargar).
    - `toggleVistaPrevia` (función de toggle de la vista previa, reutilizable sin cambios para
      DOCX siempre que el `<iframe>` apunte al visor externo en vez de al archivo directo).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`: mismas
    funciones espejadas (`abrirModalAdjuntos`, `abrirCarouselTodosAdjuntos`, `toggleVistaPrevia`
    propio de ese formulario).
  - Ninguno de los dos formularios permite hoy subir `.docx` desde su selector de adjuntos
    (`extensionesPermitidas` solo incluye `jpg/jpeg/png/pdf` + extensiones de video) — los DOCX que
    aparecen en estos visores llegan por otra vía (ej. adjuntos de cotización). Este change no
    toca el selector de subida ni amplía qué se puede subir.
- **Tools MCP para el cambio estructural:** ninguna de creación de control — las tres acciones ya
  se renderizan como HTML embebido dentro de template strings de JS, no como controles declarados
  en el formulario. Todo el cambio es edición directa de código de eventos ya existentes
  (`eventos/*.js`), permitida sin `crear_evento_*` porque los eventos ya existen. **Importante:**
  aun editando solo el `.js` de un evento existente, sigue siendo obligatorio correr
  `compilar_y_previsualizar` al final de la tanda de cambios en cada formulario antes de dar la
  tarea por terminada (no alcanza con guardar el archivo).
- **Base de datos:** sin cambios de esquema. Ninguna acción nueva (Descargar, visor externo)
  requiere un endpoint, SP ni tabla nueva — reutilizan la misma URL (`adj.RUTA`) que ya usan hoy
  "Abrir" y la vista previa de PDF.
- **Dependencias nuevas a declarar en `dependencias.json`:** ninguna — el visor externo para DOCX
  (Office Online Viewer / Google Docs Viewer) es una URL pública de terceros embebida directo en el
  `src` del `<iframe>` vía JS, no un webservice/browser/reporte de JK3. Punto de atención para
  `design.md`: ambos visores dependen de que `adj.RUTA` sea una URL alcanzable desde internet (no
  solo red interna), porque esos visores externos descargan el archivo del lado del servidor para
  renderizarlo — a confirmar antes de implementar.
