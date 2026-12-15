## Purpose

Permite adjuntar una captura de pantalla a un comentario de tarea sin pasos manuales, detectando una
imagen pegada desde el portapapeles en el textarea de comentario y precargándola como adjunto.

## ADDED Requirements

### Requirement: Pegar imagen en textarea de comentario abre el modal de adjuntos y la precarga

Al posicionarse en `#textarea-comentario` (modal de detalle de tarea) y pegar (Ctrl+V) contenido del
portapapeles que incluya una imagen, el sistema SHALL abrir automáticamente
`#modal-adjuntar-archivos-tarea` y agregar esa imagen a la grilla de adjuntos "precargados"
(`CONTROL_FORM_17042422`), reutilizando el mismo mecanismo que usa la carga manual de archivos
(`agregarArchivoDesdeAdjunto`), sin pasos adicionales del usuario.

#### Scenario: Pegar una captura de pantalla en el comentario

- **WHEN** el usuario copia una captura de pantalla al portapapeles del sistema operativo, hace foco
  en `#textarea-comentario` y pega (Ctrl+V)
- **THEN** se abre `#modal-adjuntar-archivos-tarea` y la imagen pegada aparece como una fila nueva en
  la grilla `CONTROL_FORM_17042422`, lista para enviarse con `BUTTON_ENVIAR` igual que un adjunto
  cargado manualmente desde `#INPUT_ADJ`/`#BTN_AGREGAR_AD`

### Requirement: Pegar texto normal no altera el comportamiento del textarea

Si el contenido pegado en `#textarea-comentario` no incluye ninguna imagen (solo texto), el sistema
SHALL dejar que el pegado ocurra de forma normal, sin abrir `#modal-adjuntar-archivos-tarea` ni
modificar el comportamiento existente del textarea.

#### Scenario: Pegar texto copiado desde otra fuente

- **WHEN** el usuario copia texto plano (por ejemplo, desde otro comentario o un documento) y lo pega
  en `#textarea-comentario`
- **THEN** el texto se inserta en el textarea como antes del cambio y `#modal-adjuntar-archivos-tarea`
  no se abre

### Requirement: Solo la primera imagen del portapapeles se precarga

Si el evento de pegado incluye múltiples imágenes en el portapapeles, el sistema SHALL precargar
únicamente la primera imagen detectada, ignorando el resto.

#### Scenario: Portapapeles con más de una imagen

- **WHEN** el portapapeles contiene varios elementos de imagen y el usuario pega en
  `#textarea-comentario`
- **THEN** solo la primera imagen detectada se agrega a la grilla `CONTROL_FORM_17042422`
