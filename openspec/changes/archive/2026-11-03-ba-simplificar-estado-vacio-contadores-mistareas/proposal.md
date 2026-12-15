**Tarea JKmate:** #6593 -- Simplificar estado vacío y contadores dinámicos del kanban en misTareas

## Why

El estado vacío del tablero kanban de `abm/misTareas` usa un padding excesivo (`p-5`) y textos largos
sin icono, lo que lo hace visualmente pesado. Además, el contador de cada columna
(`badge-count-circular`) siempre muestra el total real de tareas de esa columna, incluso cuando el
desarrollador está filtrando con `#barraBusquedaMisTareas` -- si el filtro deja una sola tarjeta
visible en una columna, el contador sigue mostrando el total original en vez de reflejar lo que
realmente se ve en pantalla, lo cual confunde.

## What Changes

- Cambiar el padding del contenedor de estado vacío (`kanban-empty-msg`) de `p-5` a `p-3`.
- Acortar el mensaje de "no hay tareas asignadas" a un texto más breve en español, con icono.
- Acortar el mensaje de "sin resultados para la búsqueda" a un texto más breve en español, con icono.
- Al tipear en `#barraBusquedaMisTareas`, recalcular en vivo el número de cada
  `badge-count-circular` de columna según la cantidad de tarjetas visibles en esa columna tras el
  filtro (reutilizando el filtrado en cliente ya implementado sobre `window.tareasMap`, sin tocar su
  lógica de matching).
- Al limpiar el filtro, los contadores vuelven a reflejar el total real de cada columna.

## Capabilities

### New Capabilities
- `misTareas/estado-vacio-kanban`: define el padding y los mensajes (cortos, en español, con icono)
  del estado vacío del tablero kanban, tanto para "sin tareas asignadas" como para "sin resultados de
  búsqueda".
- `misTareas/contador-dinamico-columna-kanban`: define que el contador de cada columna del kanban se
  recalcula en vivo según las tarjetas visibles tras aplicar el filtro de
  `#barraBusquedaMisTareas`, y vuelve al total real al limpiar el filtro.

### Modified Capabilities
(ninguna -- `misTareas/busqueda-tiempo-real-tareas` no cambia su contrato de filtrado, solo gana un
efecto adicional sobre los contadores, cubierto por la nueva capability de arriba)

## Impact

- **Formulario afectado:** `abm/misTareas` (`170421183-misTareas`, `JK3-ADA/Forms/170421183-misTareas/`).
- **Elementos existentes involucrados:** contenedor de estado vacío con clase
  `kanban-empty-msg text-center p-5`; contadores de columna con clase
  `badge-count badge-count-circular`; input de búsqueda `#barraBusquedaMisTareas`.
- **Tools MCP:** el padding/mensajes del estado vacío y la lectura de `badge-count-circular` ya
  existen como HTML/control -- si el markup de esos mensajes vive en un control editable por MCP
  (HTMLBOX u otro), el ajuste de clase/texto se hace con `modificar_control`; la recalculación de los
  contadores es lógica JS sobre un evento ya existente (handler de tecleo de
  `#barraBusquedaMisTareas`), por lo que se edita directamente el `.js` en `eventos/` según la regla
  general del repo.
- **Cambios de BD:** sin cambios de esquema -- no hay DDL ni INSERT involucrados en este change.
- **Dependencias nuevas:** ninguna -- no se introduce ningún webservice/browser/reporte nuevo a
  declarar en `dependencias/dependencias.json`.
