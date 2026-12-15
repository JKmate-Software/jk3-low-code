## Context

El manejo de adjuntos está duplicado por formulario: `misTareas` (170421183), `detalleTicket`
(170421168) y `detalleTicketInterno` (170421176) tienen cada uno su propia copia, en su
`eventos/*-FORM_SCRIPTS.js`, de `obtenerExtensionArchivo`, `obtenerMimeTypePorExtension`, el array
`extensionesPermitidas` y las funciones de render de adjuntos (`abrirModalAdjuntos`/
`abrirCarouselTodosAdjuntos`/`construirMensaje` en `detalleTicket`/`detalleTicketInterno`; el
carrusel de tarea en `misTareas`). Ya existe el patrón de descarga vía `fetch` + `blob:` URL
(documentado en `detalle_ticket/acciones-adjuntos-pdf-docx`) porque el servidor de adjuntos
permite CORS abierto pero es cross-origin respecto al formulario, así que `<a download>` directo
no sirve. Ver `proposal.md` - Why para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Reutilizar el mismo mecanismo `fetch`/`blob:` ya validado para la descarga, ahora para traer el
  contenido de texto y mostrarlo inline, sin agregar una dependencia nueva.
- Mantener "Descargar" funcionando igual que para los demás tipos de adjunto.
- Resolver los tres formularios con la misma forma de detección/render (mismo nombre de función
  por formulario, misma estructura de marcado), aunque el código siga duplicado entre ellos (no es
  objetivo de este change unificarlo en un módulo compartido).

**Non-Goals:**
- Unificar la lógica de adjuntos duplicada entre los tres formularios en un módulo común — fuera
  de alcance, se mantiene la duplicación existente.
- Vista previa de otros formatos no mencionados en la propuesta.
- Sanitizar o interpretar el contenido del `.txt` más allá de mostrarlo como texto plano (sin
  renderizar HTML/Markdown embebido).

## Decisions

### Traer el contenido con `fetch` + `.text()`, no con `<iframe>`/`<object>`

A diferencia de PDF (que usa un `<iframe>` apuntando directo a `adj.RUTA` para la vista previa
embebida), un `.txt` se vuelca directo a un `<pre>`/`<div>` con el texto ya decodificado. Esto
evita depender de que el navegador sepa renderizar `text/plain` dentro de un iframe cross-origin
(no garantizado en todos los navegadores) y reutiliza exactamente el mismo `fetch` que ya arma el
`blob:` para la descarga — simplemente se llama `.text()` sobre la respuesta en vez de `.blob()`
cuando el usuario abre la vista previa, y se arma el `blob:` aparte, bajo demanda, cuando presiona
"Descargar". Alternativa descartada: `<iframe src="adj.RUTA">` — funciona en algunos navegadores
pero el comportamiento de renderizar `text/plain` plano vs. forzar descarga varía según el
navegador y no es controlable desde el formulario.

### Sin límite de tamaño ni truncado del contenido mostrado

El criterio de "Fuera de alcance" de la propuesta excluye validación de contenido/tamaño más allá
de lo que ya aplica a los demás adjuntos — el `.txt` se muestra completo, con scroll CSS
(`overflow-y: auto`, alto máximo fijo) en vez de truncar. Si un `.txt` es excepcionalmente grande,
el único límite real es el que ya aplica a la carga de cualquier adjunto (sin cambios en este
change).

### Mismo nombre de función de detección en los tres formularios

Siguiendo el patrón ya usado para `esImagen`/`esPdf`/`esDocx`, se agrega `esTxt(nombreArchivo)` en
cada uno de los tres `eventos/*-FORM_SCRIPTS.js`, con la misma firma e implementación (chequeo de
extensión), para que el resto de la lógica de render siga el mismo `if/else if` que ya usan PDF y
DOCX en cada formulario. No se extrae a un archivo compartido (ver Non-Goals).

## Risks / Trade-offs

- [Riesgo] Un archivo `.txt` con encoding distinto de UTF-8 puede mostrarse con caracteres mal
  decodificados al usar `.text()` (que asume UTF-8 por defecto en el `Response` de `fetch`).
  → Mitigación: igual que con PDF/DOCX, no se agrega detección/transcodificación de encoding en
  este change (fuera de alcance); si aparece un caso real, es un change aparte.
- [Riesgo] Un `.txt` que en realidad contenga HTML/script (nombre de archivo con extensión `.txt`
  pero contenido arbitrario) podría ejecutarse si se inyecta como HTML en vez de como texto.
  → Mitigación: el contenido se inserta siempre vía una API segura de texto (nunca
  `innerHTML`/`.html()` con el contenido crudo del archivo), igual que ya se exige para cualquier
  dato proveniente de una fuente externa en este codebase.
