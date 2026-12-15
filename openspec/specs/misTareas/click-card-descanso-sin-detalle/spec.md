# click-card-descanso-sin-detalle Specification

## Purpose

Evita que el click sobre una card de tablero que representa un descanso NO compartido dispare la
apertura del detalle de tarea en `170421183-misTareas`, ya que ese descanso no es una tarea real y
no tiene información de detalle para ver ni editar. Un descanso COMPARTIDO por varios
desarrolladores (misTareas/tarjetas-descanso-compartido) es la excepción: ahí el detalle sí sirve
-- es la forma en que un admin ve qué desarrollador puntual está en ese descanso -- así que el click
sigue abriéndolo sin cambios.

## Requirements

### Requirement: Click en card de descanso NO compartido no abre detalle

En el tablero kanban de `170421183-misTareas`, el handler global `$(document).on('click',
'.kanban-card', ...)` (evento `CLICK` de ámbito formulario, `eventos/170421183-FORM_ONLOAD.js`)
SHALL omitir la llamada a `verDetalleTarea()` cuando la tarea asociada a la card clickeada tenga
`ES_DESCANSO` verdadero (`1` o `true`) y ese descanso NO sea compartido (no hay más de una entrada
en `window.tareasMap` con el mismo `COD_ASIGNACION_JK3`, ver claveTarea() en
`eventos/170421183-FORM_SCRIPTS.js`).

#### Scenario: Click sobre una card de descanso no compartido
- **WHEN** el usuario hace click sobre el `.card-body` de una `.kanban-card` cuya tarea
  (resuelta por `data-id` contra `window.tareasMap`) tiene `ES_DESCANSO` igual a `1` o `true`, y
  ese `COD_ASIGNACION_JK3` no tiene ninguna otra tarjeta asociada en `window.tareasMap`
- **THEN** no se llama a `verDetalleTarea()` y no se abre ningún modal/pantalla de detalle

### Requirement: Click en card de descanso compartido sigue abriendo detalle

El mismo handler SHALL seguir llamando a `verDetalleTarea(codAsignacion)` sin cambios cuando la
card clickeada corresponde a un descanso compartido por varios desarrolladores (más de una entrada
en `window.tareasMap` con el mismo `COD_ASIGNACION_JK3`), igual que el comportamiento ya cubierto
por el change `ba-fix-tarjetas-descanso-compartido-mis-tareas` (identidad propia por tarjeta).

#### Scenario: Click sobre una card de descanso compartido
- **WHEN** el usuario hace click sobre el `.card-body` de una `.kanban-card` cuya tarea tiene
  `ES_DESCANSO` igual a `1` o `true`, y ese `COD_ASIGNACION_JK3` tiene más de una tarjeta asociada
  en `window.tareasMap` (una por desarrollador)
- **THEN** se llama a `verDetalleTarea(codAsignacion)` y se abre el detalle con los datos del
  desarrollador dueño de esa tarjeta puntual, como hasta ahora

### Requirement: Click en card de tarea normal sigue abriendo detalle

El mismo handler SHALL seguir llamando a `verDetalleTarea(codAsignacion)` sin cambios cuando la
tarea asociada a la card clickeada tenga `ES_DESCANSO` falso (`0` o `false`), igual que el
comportamiento previo a este cambio.

#### Scenario: Click sobre una card de tarea normal
- **WHEN** el usuario hace click sobre el `.card-body` de una `.kanban-card` cuya tarea tiene
  `ES_DESCANSO` igual a `0` o `false`
- **THEN** se llama a `verDetalleTarea(codAsignacion)` con el `COD_ASIGNACION_JK3` de esa tarea,
  abriendo el detalle como hasta ahora
