# acciones-adjuntos-txt Specification

## Purpose

Habilita la carga de adjuntos `.txt` en el detalle de tarea de `misTareas` (hoy rechazados por
extensión) y su vista previa en pantalla como texto plano dentro del carrusel de adjuntos de la
tarea, sin obligar a descargarlos primero.

## Requirements

### Requirement: Carga de adjuntos .txt habilitada

`extensionesPermitidas` SHALL incluir `txt`, de modo que un archivo `.txt` ya no sea rechazado al
intentar adjuntarlo desde `#modal-adjuntar-archivos-tarea` (panel `CONTROL_FORM_17042425`,
`#INPUT_ADJ`/`#BTN_AGREGAR_AD`).

#### Scenario: Adjuntar un archivo .txt
- **WHEN** el usuario selecciona un archivo `.txt` para adjuntar en el modal de adjuntos de una
  tarea
- **THEN** el archivo se acepta y queda staged en la grilla de "nuevos a enviar"
  (`CONTROL_FORM_17042422`), sin disparar el mensaje de error de formato no permitido

### Requirement: Vista previa en pantalla de adjuntos .txt

Un adjunto `.txt` persistido SHALL mostrar su contenido como texto plano directamente dentro del
carrusel `#modal-todos-adjuntos-carousel-tarea` (`#carousel-todos-adjuntos-tarea-inner`), trayendo
el archivo vía `fetch`/`blob` (mismo mecanismo ya usado para la descarga) en vez de solo ofrecer un
link "Abrir" en pestaña nueva. Si el contenido es largo, el bloque de texto SHALL tener scroll
propio en vez de expandir el carrusel sin límite. La acción "Descargar" SHALL seguir disponible
además de la vista en pantalla.

#### Scenario: Click en un adjunto .txt de la tarea
- **WHEN** el usuario clickea un adjunto `.txt` en el listado de "Archivos adjuntos"
  (`CONTROL_FORM_17042421`) de una tarea
- **THEN** se abre `#modal-todos-adjuntos-carousel-tarea` posicionado en ese adjunto, mostrando su
  contenido como texto plano y con la acción "Descargar" disponible

#### Scenario: .txt con contenido largo
- **WHEN** el adjunto `.txt` abierto en el carrusel tiene un contenido que excede el alto visible
- **THEN** el bloque de texto muestra scroll interno en vez de expandir el carrusel

### Requirement: Mimetype correcto para .txt

`obtenerMimeTypePorExtension` SHALL devolver `text/plain` para la extensión `txt`.

#### Scenario: Resolver el mimetype de un .txt
- **WHEN** se invoca `obtenerMimeTypePorExtension` con la extensión `txt`
- **THEN** devuelve `text/plain`
