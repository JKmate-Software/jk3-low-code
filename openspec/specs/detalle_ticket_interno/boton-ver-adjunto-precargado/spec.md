# boton-ver-adjunto-precargado Specification

## Purpose

Permite que, antes de guardar el ticket, el usuario pueda revisar en una pestaña nueva la imagen
de un adjunto que acaba de agregar a la grilla de adjuntos precargados de
`abm/detalleTicketInterno`.

## Requirements

### Requirement: Vista previa funcional del botón "Ver" en adjuntos precargados
En la grilla de adjuntos precargados (`CONTROL_FORM_17042289`), al hacer click en el botón "Ver" de
una fila cuyo adjunto es una imagen (extensión `jpg`/`jpeg`/`png`), el handler `verAdjuntoEnGrilla`
SHALL abrir la vista previa de esa imagen en una pestaña nueva del navegador. La apertura NO SHALL
depender de navegar directamente a una URL `data:` (bloqueado como navegación de top-frame por
navegadores basados en Chromium); SHALL construirse en su lugar una URL `blob:` a partir del
contenido `BASE64` de la fila (vía `Blob` + `URL.createObjectURL`) y abrir esa URL con
`window.open`.

#### Scenario: Ver un adjunto imagen recién agregado
- **WHEN** el usuario adjuntó una imagen a la grilla de adjuntos precargados y hace click en "Ver"
  en esa fila
- **THEN** se abre una pestaña nueva mostrando la imagen, sin que el navegador bloquee la
  navegación

### Requirement: Sin regresión en el botón "Borrar"
El botón "Borrar" de la misma grilla (handler `borrarAdjuntoEnGrilla`) SHALL seguir eliminando la
fila correspondiente sin cambios de comportamiento.

#### Scenario: Borrar sigue funcionando
- **WHEN** el usuario hace click en "Borrar" sobre una fila de la grilla de adjuntos precargados
- **THEN** la fila se elimina de `CONTROL_FORM_17042289` igual que antes de este cambio
