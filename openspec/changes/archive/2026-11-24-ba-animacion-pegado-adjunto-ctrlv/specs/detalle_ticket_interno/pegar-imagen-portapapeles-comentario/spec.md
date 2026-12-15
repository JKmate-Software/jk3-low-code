## MODIFIED Requirements

### Requirement: Pegar imagen en cualquiera de los dos textareas de comentario abre el modal de adjuntos y la precarga

Al posicionarse en `#textarea-comentario` (mensaje al cliente) o en `#textarea-comentario-interno`
(nota interna) y pegar (Ctrl+V) contenido del portapapeles que incluya una imagen, el sistema SHALL
agregar esa imagen a la grilla de adjuntos `CONTROL_FORM_17042289`, reutilizando el mismo mecanismo
que usa la carga manual de archivos (`agregarArchivoDesdeAdjunto`), sin pasos adicionales del
usuario y **sin abrir** `#modal-adjuntar-archivos`. El modal permanece cerrado salvo que el usuario
lo abra manualmente. Además, el sistema SHALL mostrar un rectángulo temporal con una miniatura de la
imagen pegada, que se anima con trayectoria curva y achicamiento progresivo hasta el contador de
adjuntos de `CONTROL_FORM_17042289`, de forma puramente visual (sin introducir esperas artificiales
en el guardado/procesamiento real del adjunto), y el contador debe reflejar el nuevo adjunto recién
al finalizar (o casi finalizar) esa animación, no antes. Esto aplica por igual al pegado desde
`#textarea-comentario` y desde `#textarea-comentario-interno`.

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

#### Scenario: Animación de "traga" al pegar una imagen desde cualquiera de los dos textareas

- **WHEN** el usuario pega (Ctrl+V) una imagen en `#textarea-comentario` o en
  `#textarea-comentario-interno` y esta se agrega como adjunto nuevo
- **THEN** aparece un rectángulo con la miniatura de la imagen pegada que se desplaza siguiendo una
  trayectoria curva y se achica progresivamente hasta desaparecer sobre el contador de adjuntos de
  `CONTROL_FORM_17042289`, y el contador se actualiza al nuevo valor recién cuando la animación llega
  a destino, sin demorar el guardado real del adjunto

#### Scenario: La animación no desborda el layout en anchos responsive

- **WHEN** se dispara la animación de pegado en un ancho de formulario reducido (layout responsive
  angosto)
- **THEN** el rectángulo animado permanece dentro de los límites visibles del formulario, sin
  desbordar ni generar scroll horizontal
