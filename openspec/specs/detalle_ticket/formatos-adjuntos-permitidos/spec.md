# formatos-adjuntos-permitidos Specification

## Purpose

Unifica el set de extensiones de adjunto permitidas al subir un archivo en `detalleTicket` (vista
cliente) con el resto de los formularios del módulo de tickets, sumando formatos de oficina e
imagen hoy bloqueados pese a que el carrusel de adjuntos ya sabe previsualizar estos últimos.

## Requirements

### Requirement: Carga de formatos de oficina y de imagen adicionales habilitada

`extensionesPermitidas` (usada al validar un adjunto nuevo en `detalleTicket`) SHALL incluir el
set: `jpg`, `jpeg`, `png`, `pdf`, `docx`, `doc`, `txt`, `xlsx`, `xls`, `csv`, `pptx`, `ppt`, `gif`,
`bmp`, `webp`. Un archivo con una extensión fuera de ese set SHALL seguir siendo rechazado con el
mensaje "Los formatos permitidos son: ..." existente.

#### Scenario: Adjuntar un archivo de oficina nuevo
- **WHEN** el usuario selecciona un archivo `.xlsx`, `.xls`, `.csv`, `.pptx` o `.ppt` para
  adjuntar en `detalleTicket`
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
el modal por mensaje (`abrirModalAdjuntos`) como en el carrusel de "todos los adjuntos"
(`abrirCarouselTodosAdjuntos`), SHALL mostrarse con un ícono acorde al tipo de archivo y la acción
"Descargar", sin intentar renderizarlo como `<img>`.

#### Scenario: Descargar un adjunto .csv
- **WHEN** se invoca `obtenerMimeTypePorExtension` con la extensión `csv`
- **THEN** devuelve el mime type de CSV (no `application/octet-stream`)

#### Scenario: Ver un adjunto .pptx desde el modal por mensaje
- **WHEN** el usuario abre `abrirModalAdjuntos` para un mensaje con un adjunto `.pptx`
- **THEN** ve únicamente un bloque con ícono + nombre y la acción "Descargar", sin Vista previa ni
  intento de renderizarlo como imagen
