## MODIFIED Requirements

### Requirement: Pegar imagen en textarea de comentario abre el modal de adjuntos y la precarga

Al posicionarse en `#textarea-comentario` (modal de detalle de tarea) y pegar (Ctrl+V) contenido del
portapapeles que incluya una imagen, el sistema SHALL agregar esa imagen a la grilla de adjuntos
"precargados" (`CONTROL_FORM_17042422`), reutilizando el mismo mecanismo que usa la carga manual de
archivos (`agregarArchivoDesdeAdjunto`), sin pasos adicionales del usuario y **sin abrir**
`#modal-adjuntar-archivos-tarea`. El modal permanece cerrado salvo que el usuario lo abra
manualmente.

#### Scenario: Pegar una captura de pantalla en el comentario

- **WHEN** el usuario copia una captura de pantalla al portapapeles del sistema operativo, hace foco
  en `#textarea-comentario` y pega (Ctrl+V)
- **THEN** la imagen pegada aparece como una fila nueva en la grilla `CONTROL_FORM_17042422`, lista
  para enviarse con `BUTTON_ENVIAR` igual que un adjunto cargado manualmente desde
  `#INPUT_ADJ`/`#BTN_AGREGAR_AD`, y `#modal-adjuntar-archivos-tarea` no se abre automáticamente

## ADDED Requirements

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
