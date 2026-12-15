# acciones-adjuntos-pdf-docx Specification

## Purpose

Da a los adjuntos PDF del ticket (vista interna/operador) una acción "Descargar" que funciona de
verdad en los dos visores de adjuntos de `detalleTicketInterno` (modal por mensaje y carrusel de
"todos los adjuntos"), y simplifica los adjuntos DOC/DOCX a una única acción "Descargar", dado que
ni la vista previa embebida ni "Abrir" son viables para ese tipo de archivo en este entorno (ver
design.md, Risks, para el detalle de por qué se revirtió el plan original de paridad de tres
acciones).

## Requirements

### Requirement: Descarga real de adjuntos PDF
Un adjunto PDF SHALL ofrecer una acción "Descargar" en el modal por mensaje (`abrirModalAdjuntos`)
y en el carrusel de "todos los adjuntos" (`abrirCarouselTodosAdjuntos`), además de Vista previa y
Abrir, y esa acción SHALL disparar una descarga real al dispositivo del usuario — no limitarse a
abrir el archivo en una pestaña nueva. Dado que `adj.RUTA` es cross-origin real respecto al origen
del formulario (confirmado: corre en un puerto distinto), un `<a download>` directo no alcanza
porque los navegadores ignoran ese atributo en links cross-origin; la descarga se logra trayendo el
archivo con `fetch` (el servidor de adjuntos permite CORS abierto, confirmado) y forzando la
descarga vía un `blob:` URL, que el navegador siempre trata como same-origin.

#### Scenario: Descargar un PDF desde el modal por mensaje
- **WHEN** el operador abre `abrirModalAdjuntos` para un mensaje con un adjunto `.pdf` y hace click
  en "Descargar"
- **THEN** el navegador descarga el archivo PDF al dispositivo, sin navegar fuera de la página ni
  reemplazar el contenido del modal

#### Scenario: Descargar un PDF desde el carrusel de todos los adjuntos
- **WHEN** el operador abre `abrirCarouselTodosAdjuntos` en un item cuyo adjunto es `.pdf` y hace
  click en "Descargar"
- **THEN** el navegador descarga el archivo PDF al dispositivo, sin cerrar el carrusel ni perder la
  posición (`indexInicial`) actual

### Requirement: Adjuntos DOC/DOCX ofrecen únicamente Descargar
Un adjunto DOC o DOCX SHALL ofrecer únicamente la acción "Descargar" en el modal por mensaje y en
el carrusel de "todos los adjuntos" — sin botón de Vista previa ni link de Abrir. Esto reemplaza el
plan original de paridad de tres acciones con PDF: Office Online Viewer (la Vista previa planeada)
requiere que el origen del archivo sea HTTPS, y el host de adjuntos de esta instancia no lo es
(confirmado); y sin un visor embebido, "Abrir" tampoco muestra nada útil porque ningún navegador
renderiza `.docx`/`.doc` nativamente — simplemente dispara una descarga silenciosa indistinguible
de clickear "Descargar".

#### Scenario: DOC/DOCX en el modal por mensaje muestra solo Descargar
- **WHEN** el operador abre `abrirModalAdjuntos` para un mensaje con un adjunto `.docx` o `.doc`
- **THEN** ve únicamente la acción "Descargar", sin Vista previa ni Abrir

#### Scenario: DOC/DOCX en el carrusel de todos los adjuntos muestra solo Descargar
- **WHEN** el operador abre `abrirCarouselTodosAdjuntos` en un item cuyo adjunto es `.docx` o `.doc`
- **THEN** ve únicamente la acción "Descargar", sin Vista previa ni Abrir, y la navegación
  anterior/siguiente del carrusel sigue funcionando

### Requirement: Miniatura de adjunto DOC/DOCX en el chat con el mismo formato que PDF
En la burbuja de chat de un mensaje (`construirMensaje`), un primer adjunto DOC/DOCX SHALL
mostrarse con el mismo bloque (ícono + nombre de archivo) que ya se usa para PDF, en vez de caer en
el `<img>` genérico pensado para imágenes — con un ícono de color azul para diferenciarlo
visualmente del ícono rojo de PDF.

#### Scenario: Miniatura de DOC/DOCX en el chat
- **WHEN** se construye la burbuja de un mensaje cuyo primer adjunto es `.docx` o `.doc`
- **THEN** se muestra el bloque ícono+nombre (igual que para PDF), con el ícono en color azul en vez
  de rojo, y no se intenta renderizar el archivo como `<img>`
