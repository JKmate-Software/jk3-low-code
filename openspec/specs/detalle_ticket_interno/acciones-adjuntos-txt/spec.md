# acciones-adjuntos-txt Specification

## Purpose

Permite cargar adjuntos `.txt` en `detalleTicketInterno` (vista interna/operador, hoy rechazados
por extensión) y verlos como texto plano en pantalla, sin obligar a descargarlos primero, en los
dos visores de adjuntos del formulario (modal por mensaje y carrusel de "todos los adjuntos").

## Requirements

### Requirement: Carga de adjuntos .txt habilitada

`extensionesPermitidas` SHALL incluir `txt`, de modo que un archivo `.txt` ya no sea rechazado al
intentar adjuntarlo en `detalleTicketInterno`.

#### Scenario: Adjuntar un archivo .txt
- **WHEN** el operador selecciona un archivo `.txt` para adjuntar en `detalleTicketInterno`
- **THEN** el archivo se acepta y se sube igual que una imagen, PDF o DOCX, sin disparar el
  mensaje de error de formato no permitido

### Requirement: Vista previa en pantalla de adjuntos .txt

Un adjunto `.txt` SHALL mostrar su contenido como texto plano directamente en pantalla, tanto en
el modal por mensaje (`abrirModalAdjuntos`) como en el carrusel de "todos los adjuntos"
(`abrirCarouselTodosAdjuntos`), trayendo el archivo vía `fetch`/`blob` (mismo mecanismo ya usado
para la descarga) en vez de exigir "Descargar" para ver el contenido. Si el contenido es largo, el
bloque de texto SHALL tener scroll propio en vez de expandir el modal/carrusel sin límite. La
acción "Descargar" SHALL seguir disponible además de la vista en pantalla.

#### Scenario: Ver un .txt desde el modal por mensaje
- **WHEN** el operador abre `abrirModalAdjuntos` para un mensaje con un adjunto `.txt`
- **THEN** ve el contenido del archivo como texto plano en el propio modal, y puede igual
  presionar "Descargar" para bajar el archivo

#### Scenario: Ver un .txt desde el carrusel de todos los adjuntos
- **WHEN** el operador abre `abrirCarouselTodosAdjuntos` en un item cuyo adjunto es `.txt`
- **THEN** ve el contenido del archivo como texto plano dentro del carrusel, sin perder la
  posición (`indexInicial`) actual, y puede igual presionar "Descargar"

#### Scenario: .txt con contenido largo
- **WHEN** el adjunto `.txt` abierto tiene un contenido que excede el alto visible del modal o
  carrusel
- **THEN** el bloque de texto muestra scroll interno en vez de expandir el contenedor

### Requirement: Mimetype correcto para .txt

`obtenerMimeTypePorExtension` SHALL devolver `text/plain` para la extensión `txt`.

#### Scenario: Resolver el mimetype de un .txt
- **WHEN** se invoca `obtenerMimeTypePorExtension` con la extensión `txt`
- **THEN** devuelve `text/plain`

### Requirement: Miniatura de adjunto .txt en el chat

En la burbuja de chat de un mensaje (`construirMensaje`), un primer adjunto `.txt` SHALL mostrarse
con el mismo bloque (ícono + nombre de archivo) que ya se usa para PDF/DOCX, en vez de caer en el
`<img>` genérico pensado para imágenes.

#### Scenario: Miniatura de .txt en el chat
- **WHEN** se construye la burbuja de un mensaje cuyo primer adjunto es `.txt`
- **THEN** se muestra el bloque ícono+nombre, y no se intenta renderizar el archivo como `<img>`
