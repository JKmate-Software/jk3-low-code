## Purpose

Permite adjuntar una captura de pantalla a un comentario de ticket interno (público o nota interna)
sin pasos manuales, detectando una imagen pegada desde el portapapeles en el textarea de comentario y
precargándola como adjunto.

## ADDED Requirements

### Requirement: Pegar imagen en cualquiera de los dos textareas de comentario abre el modal de adjuntos y la precarga

Al posicionarse en `#textarea-comentario` (mensaje al cliente) o en `#textarea-comentario-interno`
(nota interna) y pegar (Ctrl+V) contenido del portapapeles que incluya una imagen, el sistema SHALL
abrir automáticamente `#modal-adjuntar-archivos` y agregar esa imagen a la grilla de adjuntos
`CONTROL_FORM_17042289`, reutilizando el mismo mecanismo que usa la carga manual de archivos
(`agregarArchivoDesdeAdjunto`), sin pasos adicionales del usuario.

#### Scenario: Pegar una captura de pantalla en el comentario público

- **WHEN** el usuario copia una captura de pantalla al portapapeles del sistema operativo, hace foco
  en `#textarea-comentario` y pega (Ctrl+V)
- **THEN** se abre `#modal-adjuntar-archivos` y la imagen pegada aparece como una fila nueva en la
  grilla `CONTROL_FORM_17042289`, lista para enviarse junto con el mensaje público al cliente

#### Scenario: Pegar una captura de pantalla en la nota interna

- **WHEN** el usuario copia una captura de pantalla al portapapeles del sistema operativo, hace foco
  en `#textarea-comentario-interno` y pega (Ctrl+V)
- **THEN** se abre `#modal-adjuntar-archivos` y la imagen pegada aparece como una fila nueva en la
  grilla `CONTROL_FORM_17042289`, lista para enviarse junto con la nota interna

### Requirement: Pegar texto normal no altera el comportamiento de ninguno de los dos textareas

Si el contenido pegado en `#textarea-comentario` o `#textarea-comentario-interno` no incluye ninguna
imagen (solo texto), el sistema SHALL dejar que el pegado ocurra de forma normal, sin abrir
`#modal-adjuntar-archivos` ni modificar el comportamiento existente del textarea.

#### Scenario: Pegar texto copiado desde otra fuente

- **WHEN** el usuario copia texto plano (por ejemplo, desde otro comentario o un documento) y lo
  pega en `#textarea-comentario` o en `#textarea-comentario-interno`
- **THEN** el texto se inserta en el textarea como antes del cambio y `#modal-adjuntar-archivos` no
  se abre

### Requirement: Solo la primera imagen del portapapeles se precarga

Si el evento de pegado incluye múltiples imágenes en el portapapeles, el sistema SHALL precargar
únicamente la primera imagen detectada, ignorando el resto, en cualquiera de los dos textareas.

#### Scenario: Portapapeles con más de una imagen

- **WHEN** el portapapeles contiene varios elementos de imagen y el usuario pega en
  `#textarea-comentario` o en `#textarea-comentario-interno`
- **THEN** solo la primera imagen detectada se agrega a la grilla `CONTROL_FORM_17042289`
