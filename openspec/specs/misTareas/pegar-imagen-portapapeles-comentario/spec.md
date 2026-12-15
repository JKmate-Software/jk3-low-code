# pegar-imagen-portapapeles-comentario Specification

## Purpose

Permite adjuntar una captura de pantalla a un comentario de tarea sin pasos manuales, detectando una
imagen pegada desde el portapapeles en el textarea de comentario y precargándola como adjunto.

## Requirements

### Requirement: Pegar imagen en textarea de comentario abre el modal de adjuntos y la precarga

Al posicionarse en `#textarea-comentario` (modal de detalle de tarea) y pegar (Ctrl+V) contenido del
portapapeles que incluya una imagen, el sistema SHALL agregar esa imagen a la grilla de adjuntos
"precargados" (`CONTROL_FORM_17042422`), reutilizando el mismo mecanismo que usa la carga manual de
archivos (`agregarArchivoDesdeAdjunto`), sin pasos adicionales del usuario y **sin abrir**
`#modal-adjuntar-archivos-tarea`. El modal permanece cerrado salvo que el usuario lo abra
manualmente. Además, el sistema SHALL mostrar un rectángulo temporal con una miniatura de la imagen
pegada, que se anima con trayectoria curva y achicamiento progresivo hasta el contador de adjuntos de
`CONTROL_FORM_17042422`, de forma puramente visual (sin introducir esperas artificiales en el
guardado/procesamiento real del adjunto), y el contador debe reflejar el nuevo adjunto recién al
finalizar (o casi finalizar) esa animación, no antes.

#### Scenario: Pegar una captura de pantalla en el comentario

- **WHEN** el usuario copia una captura de pantalla al portapapeles del sistema operativo, hace foco
  en `#textarea-comentario` y pega (Ctrl+V)
- **THEN** la imagen pegada aparece como una fila nueva en la grilla `CONTROL_FORM_17042422`, lista
  para enviarse con `BUTTON_ENVIAR` igual que un adjunto cargado manualmente desde
  `#INPUT_ADJ`/`#BTN_AGREGAR_AD`, y `#modal-adjuntar-archivos-tarea` no se abre automáticamente

#### Scenario: Animación de "traga" al pegar una imagen

- **WHEN** el usuario pega (Ctrl+V) una imagen en `#textarea-comentario` y esta se agrega como
  adjunto precargado nuevo
- **THEN** aparece un rectángulo con la miniatura de la imagen pegada que se desplaza siguiendo una
  trayectoria curva y se achica progresivamente hasta desaparecer sobre el contador de adjuntos de
  `CONTROL_FORM_17042422`, y el contador se actualiza al nuevo valor recién cuando la animación llega
  a destino, sin demorar el guardado real del adjunto

#### Scenario: La animación no desborda el layout en anchos responsive

- **WHEN** se dispara la animación de pegado en un ancho de formulario reducido (layout responsive
  angosto) dentro del modal de detalle de tarea
- **THEN** el rectángulo animado permanece dentro de los límites visibles del modal, sin desbordar ni
  generar scroll horizontal

### Requirement: Pegar una imagen con nombre ya adjuntado pide confirmación

Si la imagen pegada en `#textarea-comentario` tiene el mismo nombre de archivo que un adjunto ya
precargado en `CONTROL_FORM_17042422`, el sistema SHALL mostrar un modal de confirmación indicando
que ya existe un adjunto con ese nombre y preguntando si desea subirla igualmente, en lugar de
agregarla directamente. La imagen solo se agrega a la grilla si el usuario confirma; si cancela, no
se agrega ningún adjunto nuevo.

#### Scenario: Pegar una imagen con el mismo nombre que un adjunto ya precargado

- **WHEN** la grilla `CONTROL_FORM_17042422` ya tiene un adjunto precargado llamado
  `imagenejemplo.png` y el usuario pega (Ctrl+V) desde el portapapeles una nueva imagen cuyo nombre
  de archivo también es `imagenejemplo.png`
- **THEN** se muestra un modal de confirmación avisando que ya hay un archivo adjunto con ese nombre
  y preguntando si desea subirla igualmente, y la imagen pegada no se agrega a la grilla hasta que el
  usuario confirme

#### Scenario: Confirmar la subida de una imagen con nombre duplicado

- **WHEN** aparece el modal de confirmación por nombre duplicado y el usuario confirma que desea
  subirla igualmente
- **THEN** la imagen pegada se agrega como una fila nueva en `CONTROL_FORM_17042422`, conviviendo con
  el adjunto existente del mismo nombre

#### Scenario: Cancelar la subida de una imagen con nombre duplicado

- **WHEN** aparece el modal de confirmación por nombre duplicado y el usuario cancela
- **THEN** la imagen pegada no se agrega a `CONTROL_FORM_17042422` y la grilla queda sin cambios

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
