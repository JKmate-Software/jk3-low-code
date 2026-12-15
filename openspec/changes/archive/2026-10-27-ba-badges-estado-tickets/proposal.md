**Tarea JKmate:** #6467 — Rehacer badges de estado y proxima accion de tickets: mapear valores
nuevos, corregir contraste y quitar hover

## Why

La Plantilla "Portal de Tickets" (`COD_PLANTILLA_JK3 170424`) define las clases de color de badge
(`badge-ambar`, `badge-morado`, `badge-azul`, etc.) que usan los badges de estado/prioridad/resultado
en toda la plataforma, incluido el badge de bandeja de "próxima acción" de `misTicketsInterno` (que
asigna una de esas clases vía su propia lógica de agrupamiento local). Dos problemas detectados:

1. El fondo de varias de esas clases `badge-*` es demasiado claro y se confunde con el blanco.
2. El mapeo valor → clase de badge en `plantilla.js` no cubre todos los valores vigentes de
   `ESTADOS_RECLAMOS`/`RESULTADOS_RECLAMOS` — hay valores nuevos (ej. `NUEVO`) sin badge asignado, y
   posiblemente entradas viejas para valores que ya no se usan.

Además persiste un efecto `:hover` no deseado en `plantilla.css`.

## What Changes

- Consultar `ESTADOS_RECLAMOS` y `RESULTADOS_RECLAMOS` (`query_database`) para obtener el listado
  vigente de valores (activos e inactivos/legacy).
- En `plantilla.js`, completar el mapeo valor → clase de badge: agregar badge a cada valor que hoy
  no tiene uno asignado (ej. `NUEVO` → `badge-azul`), y quitar entradas que correspondan a valores
  que ya no existen/no se usan en la base.
- En `plantilla.css`, corregir el color de fondo de las clases `badge-*` de bajo contraste,
  preservando la paleta/estética general del sistema.
- Eliminar el efecto `:hover` de los badges en `plantilla.css`.
- **Explícitamente fuera de alcance:** cambiar la lógica de negocio de `ESTADOS_RECLAMOS`/
  `RESULTADOS_RECLAMOS` (altas/bajas de valores), cualquier rediseño estético más allá de
  contraste/mapeo/hover, y la lógica de agrupamiento por bandeja de `misTicketsInterno`
  (`getEstiloBandeja` sigue local — solo se beneficia indirectamente de que las clases `badge-*`
  que ya usa queden con mejor contraste).

## Capabilities

### Modified Capabilities

- `shared/centralizacion-estilos-badges-stat-cards`: completa el mapeo valor → clase de badge para
  todos los valores vigentes de `ESTADOS_RECLAMOS`/`RESULTADOS_RECLAMOS`, corrige el contraste de
  las clases `badge-*` de bajo contraste, y elimina el efecto `:hover`.

## Impact

- **Código/formulario afectado:**
  - Plantilla "Portal de Tickets" (`COD_PLANTILLA_JK3 170424`, `plantilla.js`/`plantilla.css`) —
    único lugar editado directamente: mapeo valor→clase y clases `badge-*`.
  - `abm/misTicketsInterno`, `abm/misTareas`, `abm/agendaEventoTickets` — consumen las clases
    `badge-*`; se verifican visualmente tras el fix pero no requieren cambio de código propio salvo
    que el relevamiento encuentre lo contrario.
- **Tools MCP:** edición de JS/CSS de la Plantilla vía las tools correspondientes de
  `crear_evento_*`/`modificar_control`; `compilar_y_previsualizar` tras cada tanda de cambios.
- **Base de datos:** sin cambios de esquema.
- **Dependencias nuevas:** ninguna identificada.
