## MODIFIED Requirements

### Requirement: Modal carrousel al visualizar un adjunto

Al clickear cualquier adjunto listado en la sección "Archivos adjuntos" del detalle de tarea
(panel `CONTROL_FORM_17042421`, cargado por `recargarAdjuntos()` desde `GET_ARCHIVO_ASIGNACION`),
el sistema SHALL abrir el modal `#modal-todos-adjuntos-carousel-tarea` posicionado en el adjunto
clickeado, en vez de `#modal-adjunto-tarea` (eliminado) o de abrir el archivo en una pestaña nueva.

#### Scenario: Click en un adjunto imagen
- **WHEN** el usuario clickea un adjunto de tipo imagen en el listado de "Archivos adjuntos" de
  una tarea
- **THEN** se abre `#modal-todos-adjuntos-carousel-tarea` mostrando esa imagen dentro de
  `#carousel-todos-adjuntos-tarea-inner`

#### Scenario: Click en un adjunto .txt
- **WHEN** el usuario clickea un adjunto `.txt` en el listado de "Archivos adjuntos" de una tarea
- **THEN** se abre `#modal-todos-adjuntos-carousel-tarea` posicionado en ese adjunto, mostrando su
  contenido como texto plano (ver `misTareas/acciones-adjuntos-txt`) en vez de solo un link
  "Abrir" en pestaña nueva

#### Scenario: Click en un adjunto no-imagen (PDF, docx u otro)
- **WHEN** el usuario clickea un adjunto PDF, docx u otro formato distinto de `.txt` en el listado
  de "Archivos adjuntos" de una tarea
- **THEN** se abre `#modal-todos-adjuntos-carousel-tarea` posicionado en ese adjunto (PDF con
  vista previa embebida + botones "Abrir"/"Descargar"; docx con botón "Descargar"; otros formatos
  con link "Abrir" en pestaña nueva), en vez de abrirlo directamente en una pestaña nueva
