# formatos-adjuntos-permitidos Specification

## Purpose

Introduce en `emisionReclamo` la misma validación de extensiones permitidas que ya existe en los
otros formularios del módulo de tickets — hoy este formulario no valida ningún formato al
adjuntar, aceptando cualquier archivo, incluidos videos.

## Requirements

### Requirement: Validación de extensión permitida al adjuntar

`agregarArchivoDesdeAdjunto` SHALL validar la extensión del archivo seleccionado contra el set
unificado: `jpg`, `jpeg`, `png`, `pdf`, `docx`, `doc`, `txt`, `xlsx`, `xls`, `csv`, `pptx`, `ppt`,
`gif`, `bmp`, `webp`, rechazando cualquier archivo fuera de ese set (incluidos explícitamente los
formatos de video) con un mensaje de formato no permitido, antes de agregarlo a la grilla de
adjuntos (`CONTROL_FORM_1704263`). Este es un comportamiento nuevo: hoy `emisionReclamo` no
realiza ninguna validación de extensión.

#### Scenario: Adjuntar un archivo de un formato permitido
- **WHEN** el usuario selecciona un archivo `.pdf`, `.jpg`, `.docx`, `.xlsx`, `.gif` (o cualquier
  otro del set unificado) para adjuntar en `emisionReclamo`
- **THEN** el archivo se acepta y se agrega a la grilla de adjuntos, igual que hoy

#### Scenario: Adjuntar un archivo de un formato no permitido
- **WHEN** el usuario selecciona un archivo `.mp4` (u otro formato fuera del set unificado, por
  ejemplo un ejecutable) para adjuntar en `emisionReclamo`
- **THEN** el archivo se rechaza con un mensaje de formato no permitido (vía `BSNotify`, siguiendo
  el patrón ya usado en este mismo formulario para otros errores de adjunto) y no se agrega a la
  grilla

### Requirement: Mime type correcto para los formatos nuevos

`obtenerMimeTypePorExtension` (hoy solo resuelve `pdf`, `png`, `jpg`/`jpeg`) SHALL devolver el
mime type correcto para el resto del set unificado: `docx`, `doc`, `txt`, `xlsx`, `xls`, `csv`,
`pptx`, `ppt`, `gif`, `bmp`, `webp` — usado por `verAdjuntoEnGrilla` al construir el `data:` URL
para abrir el adjunto en una pestaña nueva.

#### Scenario: Ver un adjunto .docx desde la grilla
- **WHEN** el usuario clickea "Ver" sobre un adjunto `.docx` ya staged en la grilla
- **THEN** `obtenerMimeTypePorExtension` devuelve el mime type de Word (no
  `application/octet-stream`) y el adjunto se abre con ese mime type en el `data:` URL
