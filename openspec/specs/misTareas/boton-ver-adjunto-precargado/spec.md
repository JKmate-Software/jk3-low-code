# boton-ver-adjunto-precargado Specification

## Purpose

Permite que, antes de guardar la tarea, el usuario pueda revisar en una pestaña nueva la imagen de
un adjunto que acaba de agregar a la grilla de adjuntos precargados de `abm/misTareas`.

## Requirements

### Requirement: Botón "Ver" implementado en adjuntos precargados
En la grilla de adjuntos precargados (`CONTROL_FORM_17042422`), el botón "Ver" de cada fila invoca
`onclick="verAdjuntoEnGrilla(ruta)"`, pero esa función no está definida en el formulario (bug:
`verAdjuntoEnGrilla is not defined`). El formulario SHALL definir `verAdjuntoEnGrilla` (junto con su
dependencia `obtenerMimeTypePorExtension`) siguiendo el mismo patrón ya usado en `abm/detalleTicket`
y `abm/detalleTicketInterno`, adaptado a la grilla `CONTROL_FORM_17042422`. Para una fila cuyo
adjunto es una imagen (extensión `jpg`/`jpeg`/`png`), el handler SHALL abrir la vista previa de esa
imagen en una pestaña nueva del navegador, construyendo una URL `blob:` a partir del contenido
`BASE64` de la fila (vía `Blob` + `URL.createObjectURL`) en vez de navegar directamente a una URL
`data:` (bloqueado como navegación de top-frame por navegadores basados en Chromium).

#### Scenario: Ver un adjunto imagen recién agregado
- **WHEN** el usuario adjuntó una imagen a la grilla de adjuntos precargados de una tarea y hace
  click en "Ver" en esa fila
- **THEN** se abre una pestaña nueva mostrando la imagen, sin que la consola reporte
  `verAdjuntoEnGrilla is not defined` ni el navegador bloquee la navegación

### Requirement: Sin regresión en el botón "Borrar"
El botón "Borrar" de la misma grilla (handler `borrarAdjuntoEnGrilla`) SHALL seguir eliminando la
fila correspondiente sin cambios de comportamiento.

#### Scenario: Borrar sigue funcionando
- **WHEN** el usuario hace click en "Borrar" sobre una fila de la grilla de adjuntos precargados
- **THEN** la fila se elimina de `CONTROL_FORM_17042422` igual que antes de este cambio
