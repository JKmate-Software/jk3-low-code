## MODIFIED Requirements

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
