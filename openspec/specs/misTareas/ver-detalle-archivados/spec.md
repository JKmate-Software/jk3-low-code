# ver-detalle-archivados Specification

## Purpose

Permitir ver el detalle completo de una tarea archivada directamente desde `GRID_ARCHIVADOS`, sin
tener que desarchivarla primero para consultarla.

## Requirements

### Requirement: Botón "Ver detalle" en GRID_ARCHIVADOS
El sistema SHALL mostrar, en la columna `BTN_ACCIONES` de cada fila de `GRID_ARCHIVADOS`, un botón
"Ver detalle" ubicado a la izquierda del botón "Desarchivar" existente. El botón SHALL usar el mismo
markup visual (`<div class="icon-ellipsis"></div>` dentro de un `<button>` sin fondo, con borde
`#ddd` y `border-radius: 0.5rem`) que ya usa el botón de ver detalle de `GRID_MISTICKETS` en
`abm/misTicketsInterno`, sin el comportamiento de apertura en nueva pestaña (`onmousedown` /
`abrirTicketNuevaPestana`), que es específico de tickets.

#### Scenario: Fila de tarea archivada muestra el botón de detalle
- **WHEN** se renderiza una fila de `GRID_ARCHIVADOS` para una tarea archivada
- **THEN** la columna `BTN_ACCIONES` de esa fila SHALL mostrar el botón "Ver detalle" (con
  `<div class="icon-ellipsis"></div>`) a la izquierda del botón "Desarchivar"

### Requirement: Ver detalle reutiliza el modal de detalle existente
Al hacer click en el botón "Ver detalle" de una fila de `GRID_ARCHIVADOS`, el sistema SHALL invocar la
función ya existente `verDetalleTarea(codAsignacion)` con el `COD_ASIGNACION_JK3` de esa fila,
abriendo el mismo modal de detalle que ya usan las tarjetas del tablero kanban, sin implementar lógica
de carga de datos adicional (el detalle se resuelve contra `window.tareasMap`, que ya incluye las
tareas archivadas).

#### Scenario: Click en "Ver detalle" abre el modal con los datos correctos
- **WHEN** un usuario hace click en el botón "Ver detalle" de una fila de `GRID_ARCHIVADOS`
  correspondiente a la tarea con código `COD_ASIGNACION_JK3`
- **THEN** el sistema SHALL abrir el modal de detalle de tarea mostrando los datos de esa tarea
  archivada, tal como los devuelve `window.tareasMap[COD_ASIGNACION_JK3]`

### Requirement: "Desarchivar" no cambia de comportamiento
El sistema SHALL mantener el botón "Desarchivar" de `GRID_ARCHIVADOS` funcionando exactamente igual
que antes de agregar el botón "Ver detalle" (misma llamada a `desarchivarTarea(codAsignacion)`, mismo
resultado).

#### Scenario: Desarchivar sigue funcionando igual
- **WHEN** un usuario hace click en el botón "Desarchivar" de una fila de `GRID_ARCHIVADOS`
- **THEN** el sistema SHALL invocar `desarchivarTarea(codAsignacion)` con el mismo comportamiento que
  tenía antes de este cambio
