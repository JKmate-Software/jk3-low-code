## MODIFIED Requirements

### Requirement: Pegar imagen en cualquiera de los dos textareas de comentario abre el modal de adjuntos y la precarga

Al posicionarse en `#textarea-comentario` (mensaje al cliente) o en `#textarea-comentario-interno`
(nota interna) y pegar (Ctrl+V) contenido del portapapeles que incluya una imagen, el sistema SHALL
agregar esa imagen a la grilla de adjuntos `CONTROL_FORM_17042289`, reutilizando el mismo mecanismo
que usa la carga manual de archivos (`agregarArchivoDesdeAdjunto`), sin pasos adicionales del
usuario y **sin abrir** `#modal-adjuntar-archivos`. El modal permanece cerrado salvo que el usuario
lo abra manualmente.

#### Scenario: Pegar una captura de pantalla en el comentario público

- **WHEN** el usuario copia una captura de pantalla al portapapeles del sistema operativo, hace foco
  en `#textarea-comentario` y pega (Ctrl+V)
- **THEN** la imagen pegada aparece como una fila nueva en la grilla `CONTROL_FORM_17042289`, lista
  para enviarse junto con el mensaje público al cliente, y `#modal-adjuntar-archivos` no se abre
  automáticamente

#### Scenario: Pegar una captura de pantalla en la nota interna

- **WHEN** el usuario copia una captura de pantalla al portapapeles del sistema operativo, hace foco
  en `#textarea-comentario-interno` y pega (Ctrl+V)
- **THEN** la imagen pegada aparece como una fila nueva en la grilla `CONTROL_FORM_17042289`, lista
  para enviarse junto con la nota interna, y `#modal-adjuntar-archivos` no se abre automáticamente

## ADDED Requirements

### Requirement: Pegar una imagen con nombre ya adjuntado pide confirmación

Si la imagen pegada en `#textarea-comentario` o en `#textarea-comentario-interno` tiene el mismo
nombre de archivo que un adjunto ya cargado en `CONTROL_FORM_17042289`, el sistema SHALL mostrar un
modal de confirmación indicando que ya existe un adjunto con ese nombre y preguntando si desea
subirla igualmente, en lugar de agregarla directamente. La imagen solo se agrega a la grilla si el
usuario confirma; si cancela, no se agrega ningún adjunto nuevo.

#### Scenario: Pegar una imagen con el mismo nombre que un adjunto ya cargado

- **WHEN** la grilla `CONTROL_FORM_17042289` ya tiene un adjunto cargado llamado
  `imagenejemplo.png` y el usuario pega (Ctrl+V), desde cualquiera de los dos textareas, una nueva
  imagen cuyo nombre de archivo también es `imagenejemplo.png`
- **THEN** se muestra un modal de confirmación avisando que ya hay un archivo adjunto con ese nombre
  y preguntando si desea subirla igualmente, y la imagen pegada no se agrega a la grilla hasta que el
  usuario confirme

#### Scenario: Confirmar la subida de una imagen con nombre duplicado

- **WHEN** aparece el modal de confirmación por nombre duplicado y el usuario confirma que desea
  subirla igualmente
- **THEN** la imagen pegada se agrega como una fila nueva en `CONTROL_FORM_17042289`, conviviendo con
  el adjunto existente del mismo nombre

#### Scenario: Cancelar la subida de una imagen con nombre duplicado

- **WHEN** aparece el modal de confirmación por nombre duplicado y el usuario cancela
- **THEN** la imagen pegada no se agrega a `CONTROL_FORM_17042289` y la grilla queda sin cambios
