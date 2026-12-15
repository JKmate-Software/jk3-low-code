**Tarea JKmate:** #6723 -- Recarga de adjuntos en abm/misTareas tras subir/eliminar

## Why

En el detalle de tarea de `abm/misTareas`, subir o eliminar un adjunto no refresca los datos
relacionados: al subir, el listado de adjuntos dentro de la modal queda desactualizado hasta
cerrarla y reabrirla; al eliminar el único adjunto (el usado como portada), la kanban-card de esa
tarea en el tablero sigue mostrando la portada vieja hasta que algo más dispare un refresco.

## What Changes

- Al subir un adjunto con éxito en el detalle de tarea, se vuelve a llamar al webservice
  `GET_ARCHIVO_ASIGNACION` para refrescar el listado de adjuntos dentro de la modal, sin cerrarla.
- Al eliminar un adjunto que era el primero del listado (portada de la kanban-card, mismo criterio
  de "primero" que usa `GET_ARCHIVO_ASIGNACION`/`imagen-adjunta-kanban-card`), se suma como disparador
  de `recargarTareas()` al cierre de `#modal-detalle-tarea`, junto a los disparadores ya existentes
  (alta de adjunto, edición de descripción, derivación).

## Capabilities

### New Capabilities
- `misTareas/recarga-adjuntos-modal-tras-subir`: refresco del listado de adjuntos dentro de la
  modal de detalle de tarea inmediatamente después de subir uno nuevo, sin cerrar/reabrir.

### Modified Capabilities
- `misTareas/actualizacion-automatica-listado`: el requirement que recarga el tablero al cerrar
  `#modal-detalle-tarea` (hoy disparado solo por alta de adjunto, edición de descripción o
  derivación) debe sumar como disparador también la eliminación del adjunto portada (el primero del
  listado).

## Impact

- Código/formulario afectado: `JK3-ADA/Forms/<id>-misTareas/` (ruta exacta a confirmar contra el
  checkout montado de esta instancia) — eventos JS del flujo de subida y eliminación de adjuntos
  dentro de `#modal-detalle-tarea`, y la bandera de "hubo guardado exitoso" que ya usa
  `actualizacion-automatica-listado` para decidir si recargar el tablero al cerrar.
- Tools MCP: sin cambios estructurales de controles/grillas — se edita directamente el `.js` de
  eventos ya existentes (subida y eliminación de adjunto), según el protocolo de este repo para
  eventos ya creados.
- Cambios de BD: sin cambios de esquema (no se toca ningún SP/tabla; se reutilizan
  `GET_ARCHIVO_ASIGNACION` y `GET_ASIGNACION_DESARROLLADORES` ya existentes).
- Dependencias nuevas: ninguna — `GET_ARCHIVO_ASIGNACION` y `recargarTareas()`/
  `GET_ASIGNACION_DESARROLLADORES` ya están linkeados en `dependencias/dependencias.json` del
  formulario (usados por capabilities previas del mismo formulario).
