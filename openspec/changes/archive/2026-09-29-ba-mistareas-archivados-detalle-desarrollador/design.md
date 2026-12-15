## Context

`GRID_ARCHIVADOS` (`COD_PROCESO_SISTEMA_CONTROL` 170422486) se puebla en `recargarTareas()`
(`eventos/170421183-FORM_SCRIPTS.js`), a partir del mismo array `listaGeneral` que llena
`window.tareasMap` (línea ~767) y alimenta el tablero kanban. El `forEach` sobre `tareasArchivadas`
(líneas ~789-803) es el único lugar donde hoy se arma el HTML de `BTN_ACCIONES` para esa grilla. Ver
proposal.md - Why para la motivación.

## Goals / Non-Goals

**Goals:**
- Reusar exactamente el markup visual del botón de detalle de `GRID_MISTICKETS`
  (`abm/misTicketsInterno`, `eventos/170421179-FORM_SCRIPTS.js` líneas 192-200), adaptado a
  `verDetalleTarea` y sin el comportamiento de nueva pestaña.
- Identificar el campo correcto de `GET_ASIGNACION_DESARROLLADORES` para la columna "Desarrollador".

**Non-Goals:**
- No se toca `GET_ASIGNACION_DESARROLLADORES` ni ningún otro SP/webservice — el dato ya viene en la
  respuesta actual.
- No se cambia el comportamiento de `BTN_FILTROS` ni de `desarchivarTarea`.

## Decisions

### Campo de desarrollador para la columna nueva: `DESARROLLADOR_ACTUAL`, no `DESARROLLADOR_MOD`

La redacción original de la tarea #6133 sugería `DESARROLLADOR_MOD` "o equivalente" a confirmar. Se
extrajo el DDL de `GET_ASIGNACION_DESARROLLADORES` (`extract_ddl`) y el procedure devuelve, entre
otros, tres campos de nombre de desarrollador distintos:
- `DESARROLLADOR_CREA` = `DC.NOMBRE`, join por `A.COD_DESARROLLADOR_CREA` (quién creó la tarea).
- `DESARROLLADOR_MOD` = `DM.Nombre`, join por `A.COD_DESARROLLADOR_MOD` (quién la modificó por
  última vez).
- `DESARROLLADOR_ACTUAL` = `DA.NOMBRE`, join por `A.COD_DESARROLLADOR` (el desarrollador dueño/actual
  de la tarea) — este es el mismo campo (`COD_DESARROLLADOR`) que usa el propio formulario como
  `codDesarrolladorFiltro` para filtrar "mis tareas" y el que expone `filtro-desarrollador-admin` en
  el selector "Desarrollador".

La columna nueva SHALL usar `DESARROLLADOR_ACTUAL`, porque es el campo que representa "a qué
desarrollador pertenece la tarea" (criterio de aceptación de la tarea), no quién la creó o modificó
por última vez.

### Markup del botón "Ver detalle": copiar el patrón de `misTicketsInterno`, sin la apertura en pestaña nueva

Se reutiliza el mismo `<button>` con `<div class="icon-ellipsis"></div>`, mismo `style` inline (borde
`#ddd`, `border-radius: 0.5rem`, fondo transparente) y misma clase `d-flex align-items-center gap-2`.
Se omite `onmousedown="abrirTicketNuevaPestana(...)"` porque no hay una vista de tarea en pestaña
nueva equivalente en `misTareas` — el modal de detalle (`verDetalleTarea`) es la única forma de
consulta, igual que ya ocurre desde el kanban.

Alternativa descartada: crear un ícono/botón nuevo en vez de reusar el markup de
`misTicketsInterno`. Se descarta porque el pedido explícito del usuario fue igualar visualmente
ambos botones.

### Orden de los botones en `BTN_ACCIONES`

"Ver detalle" se concatena en el string HTML antes que "Desarchivar" (mismo `<button>` de
Desarchivar sin modificar, solo se le antepone el nuevo), cumpliendo el criterio de aceptación
"a la izquierda del botón Desarchivar existente".

## Risks / Trade-offs

- [`DESARROLLADOR_ACTUAL` puede ser `NULL` si `COD_DESARROLLADOR` no tiene join válido en
  `DESARROLLADORES` (el join es `LEFT JOIN`)] → mostrar la columna vacía en ese caso, sin lanzar
  error; no es un escenario esperado en datos reales de tareas archivadas.
- [Dos botones + texto pueden generar overflow horizontal en `BTN_ACCIONES` si la grilla es angosta]
  → mismo riesgo que ya asume `GRID_MISTICKETS` con su propio botón de una sola letra/ícono; el botón
  "Ver detalle" nuevo es solo ícono (sin texto), igual que su fuente, así que el ancho agregado es
  mínimo. Ambos botones se envuelven en un `<div class="d-flex align-items-center gap-2">` para que
  queden uno al lado del otro con separación consistente.

## Bugs encontrados durante la verificación manual (no anticipados en el diseño original)

- **Aliasing entre `tareasArchivadas` y `window.tareasMap`**: en `recargarTareas()`, cada tarea
  archivada se guarda por referencia en `window.tareasMap[codStr]` (línea ~767) y esa misma
  referencia se empuja a `tareasArchivadas`. El mapeo original para `GRID_ARCHIVADOS` mutaba esos
  objetos en el lugar (`el.COD_ASIGNACION_JK3 = "<span>...</span>"`, etc.), corrompiendo el objeto que
  `verDetalleTarea` lee de `window.tareasMap` para armar el título del modal (`$('#modal-detalle-tarea
  .modal-title').text(...)`, línea ~370) -- el título terminaba mostrando el HTML crudo en vez del
  texto plano. Antes de este change esto era invisible porque nada abría el modal de detalle desde una
  tarea archivada. Se corrigió construyendo un array nuevo (`filasArchivadas`, vía `.map`) para poblar
  la grilla, sin tocar los objetos originales de `tareasArchivadas`/`window.tareasMap`.
- **Orden de apilado entre `modal-archivados` y `modal-detalle-tarea`**: `modal-archivados` tenía
  `ORDEN` 20 (mayor que el `ORDEN` 12 de `modal-detalle-tarea`), por lo que quedaba más abajo en el
  DOM y se pintaba por encima del modal de detalle al abrirlo desde Archivados, tapándolo por
  completo. Se bajó el `ORDEN` de `modal-archivados` a 2 (vía `modificar_control`) para que quede
  antes en el DOM que `modal-detalle-tarea`.
