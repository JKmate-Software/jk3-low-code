# formatos-adjuntos-permitidos Specification

## Purpose

Unifica el set de extensiones de adjunto permitidas al subir un archivo en el detalle de tarea de
`misTareas` con el de los otros formularios del módulo de tickets, sumando formatos de oficina e
imagen hoy bloqueados, y corrige la previsualización como imagen para que sea consistente entre
el thumbnail del kanban y el carrusel de adjuntos.

## Requirements

### Requirement: Carga de formatos de oficina y de imagen adicionales habilitada

`extensionesPermitidas` (usada por `agregarArchivoDesdeAdjunto` al validar un adjunto nuevo) SHALL
incluir el set: `jpg`, `jpeg`, `png`, `pdf`, `docx`, `doc`, `txt`, `xlsx`, `xls`, `csv`, `pptx`,
`ppt`, `gif`, `bmp`, `webp`. Un archivo con una extensión fuera de ese set SHALL seguir siendo
rechazado con el mensaje de "formato incompatible" existente (`BSAlert`, basado en
`erroresExtension`).

#### Scenario: Adjuntar un archivo de oficina nuevo
- **WHEN** el usuario selecciona un archivo `.xlsx`, `.xls`, `.csv`, `.pptx` o `.ppt` para
  adjuntar en el modal de adjuntos de una tarea (`#modal-adjuntar-archivos-tarea`)
- **THEN** el archivo se acepta y queda staged en la grilla de "nuevos a enviar"
  (`CONTROL_FORM_17042422`), sin disparar el mensaje de formato no permitido

#### Scenario: Adjuntar una imagen de los formatos nuevos
- **WHEN** el usuario selecciona un archivo `.gif`, `.bmp` o `.webp` para adjuntar en una tarea
- **THEN** el archivo se acepta igual que `.jpg`/`.jpeg`/`.png`

#### Scenario: Un formato de video sigue rechazado
- **WHEN** el usuario intenta adjuntar un archivo `.mp4` (u otro formato de video)
- **THEN** el archivo se rechaza con el mismo mensaje de "formato incompatible" que hoy

#### Scenario: Los formatos ya soportados no tienen regresión
- **WHEN** el usuario adjunta un archivo `.jpg`, `.jpeg`, `.png`, `.pdf`, `.docx`, `.doc` o `.txt`
- **THEN** el archivo se acepta igual que antes de este cambio

### Requirement: Previsualización como imagen consistente entre kanban y carrusel

Las tres listas de extensiones reconocidas como "imagen" dentro del formulario — el thumbnail de
la card de kanban (`adjuntoEsImagen`), y las dos usadas por el carrusel de "todos los adjuntos"
(`esImagen`) — SHALL reconocer el mismo set: `jpg`, `jpeg`, `png`, `gif`, `bmp`, `webp` (se
mantiene fuera de este set `svg`, que no forma parte del alcance de este change). Hoy el thumbnail
de kanban reconoce menos extensiones (`jpg`, `jpeg`, `png`, `gif`) que el carrusel (que además
incluye `bmp`, `webp`, `svg`).

#### Scenario: Thumbnail de kanban con un adjunto .bmp o .webp
- **WHEN** una tarjeta del tablero kanban tiene como primer adjunto un archivo `.bmp` o `.webp`
- **THEN** el thumbnail de la card lo muestra como imagen, igual que ya hace con `.gif`

#### Scenario: Carrusel de adjuntos con los formatos nuevos de imagen
- **WHEN** el usuario abre el carrusel de "todos los adjuntos" de una tarea
  (`#modal-todos-adjuntos-carousel-tarea`) en un ítem `.gif`, `.bmp` o `.webp`
- **THEN** se muestra como imagen, con la acción "Descargar" disponible

### Requirement: Mime type e ícono correctos para los formatos de oficina nuevos

`obtenerMimeTypePorExtension` SHALL devolver el mime type correcto para `xlsx`, `xls`, `csv`,
`pptx` y `ppt` (no el genérico `application/octet-stream`). En el carrusel de "todos los
adjuntos", un adjunto de estos formatos SHALL mostrarse con un ícono acorde al tipo de archivo y
la acción "Descargar", sin intentar renderizarlo como `<img>`.

#### Scenario: Descargar un adjunto .xlsx
- **WHEN** se invoca `obtenerMimeTypePorExtension` con la extensión `xlsx`
- **THEN** devuelve el mime type de Excel (no `application/octet-stream`)

#### Scenario: Ver un adjunto .pptx en el carrusel
- **WHEN** el usuario abre el carrusel de "todos los adjuntos" en un ítem `.pptx`
- **THEN** ve un bloque con ícono + nombre de archivo y la acción "Descargar", sin intento de
  mostrarlo como imagen
