# carrousel-adjuntos-detalle-tarea Specification

## Purpose

Reemplaza el modal de visualización de un único adjunto en el detalle de tarea (`abm/misTareas`)
por un modal carrousel que permite navegar entre todos los adjuntos persistidos de la tarea,
replicando el comportamiento ya existente en `abm/detalleTicket`.

## Requirements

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

### Requirement: Posicionamiento en el adjunto clickeado

El carrousel SHALL posicionarse, al abrirse, en el adjunto que disparó el click (identificado por
su índice dentro de la lista completa de adjuntos de la tarea), no siempre en el primero.

#### Scenario: Click en un adjunto que no es el primero de la lista
- **WHEN** la tarea tiene 3 o más adjuntos y el usuario clickea el segundo o un adjunto posterior
- **THEN** el carrousel abre mostrando ese adjunto como activo, no el primero de la lista

### Requirement: Navegación entre todos los adjuntos de la tarea

El carrousel SHALL permitir navegar con las flechas `.carousel-control-prev`/
`.carousel-control-next` entre todos los adjuntos persistidos de la tarea actualmente abierta,
sin recargar el modal.

#### Scenario: Navegar al siguiente adjunto
- **WHEN** el carrousel está abierto mostrando un adjunto y el usuario presiona la flecha
  "siguiente"
- **THEN** el carrousel muestra el adjunto inmediatamente posterior en la lista de adjuntos de la
  tarea

#### Scenario: Navegar al adjunto anterior
- **WHEN** el carrousel está abierto mostrando un adjunto y el usuario presiona la flecha
  "anterior"
- **THEN** el carrousel muestra el adjunto inmediatamente anterior en la lista de adjuntos de la
  tarea

### Requirement: Ocultar flechas con un único adjunto

Cuando la tarea tiene exactamente un adjunto, el carrousel SHALL ocultar ambas flechas de
navegación (clase `d-none` en `.carousel-control-next` y `.carousel-control-prev`). Cuando tiene
más de uno, ambas flechas SHALL estar visibles y habilitadas.

#### Scenario: Tarea con un único adjunto
- **WHEN** el usuario abre el carrousel de una tarea que tiene un único adjunto persistido
- **THEN** ninguna flecha de navegación es visible en el modal

#### Scenario: Tarea con dos o más adjuntos
- **WHEN** el usuario abre el carrousel de una tarea que tiene dos o más adjuntos persistidos
- **THEN** ambas flechas de navegación son visibles y permiten recorrer el resto de los adjuntos
