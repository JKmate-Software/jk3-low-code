# formatos-adjuntos-permitidos Specification

## Purpose

Unifica el set de extensiones de adjunto permitidas al subir un archivo en `detalleTicketInterno`
con el resto de los formularios del módulo de tickets, sumando formatos de oficina e imagen hoy
bloqueados pese a que el carrusel de adjuntos ya sabe previsualizar estos últimos.

## Requirements

### Requirement: Carga de formatos de oficina y de imagen adicionales habilitada

`extensionesPermitidas` (usada al validar un adjunto nuevo en `detalleTicketInterno`) SHALL
incluir el set: `jpg`, `jpeg`, `png`, `pdf`, `docx`, `doc`, `txt`, `xlsx`, `xls`, `csv`, `pptx`,
`ppt`, `gif`, `bmp`, `webp`. Un archivo con una extensión fuera de ese set SHALL seguir siendo
rechazado con el mensaje de formato no permitido existente.

#### Scenario: Adjuntar un archivo de oficina nuevo
- **WHEN** el usuario selecciona un archivo `.xlsx`, `.xls`, `.csv`, `.pptx` o `.ppt` para
  adjuntar en `detalleTicketInterno`
- **THEN** el archivo se acepta y se sube igual que una imagen, PDF o DOCX

#### Scenario: Adjuntar una imagen de los formatos nuevos
- **WHEN** el usuario selecciona un archivo `.gif`, `.bmp` o `.webp` para adjuntar
- **THEN** el archivo se acepta — el carrusel de adjuntos ya reconoce estas extensiones como
  imagen (`esImagen`), solo estaban bloqueadas en la carga

#### Scenario: Un formato de video sigue rechazado
- **WHEN** el usuario intenta adjuntar un archivo `.mp4` (u otro formato de video)
- **THEN** el archivo se rechaza con el mismo mensaje de formato no permitido que hoy

#### Scenario: Los formatos ya soportados no tienen regresión
- **WHEN** el usuario adjunta un archivo `.jpg`, `.jpeg`, `.png`, `.pdf`, `.docx`, `.doc` o `.txt`
- **THEN** el archivo se acepta igual que antes de este cambio

### Requirement: Mime type e ícono correctos para los formatos de oficina nuevos

`obtenerMimeTypePorExtension` SHALL devolver el mime type correcto para `xlsx`, `xls`, `csv`,
`pptx` y `ppt` (no el genérico `application/octet-stream`). Un adjunto de estos formatos, tanto en
el modal por mensaje como en el carrusel de "todos los adjuntos", SHALL mostrarse con un ícono
acorde al tipo de archivo y la acción "Descargar", sin intentar renderizarlo como `<img>`.

#### Scenario: Descargar un adjunto .xls
- **WHEN** se invoca `obtenerMimeTypePorExtension` con la extensión `xls`
- **THEN** devuelve el mime type de Excel (no `application/octet-stream`)

#### Scenario: Ver un adjunto .ppt desde el carrusel de todos los adjuntos
- **WHEN** el usuario abre el carrusel de "todos los adjuntos" en un ítem `.ppt`
- **THEN** ve únicamente un bloque con ícono + nombre y la acción "Descargar", sin intento de
  renderizarlo como imagen
