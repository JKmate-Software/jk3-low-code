**Tarea JKmate:** #6090 -- Optimizar carga del tablero Kanban de Mis Tareas con lazy loading por columna (frontend + backend)

## Why

Con muchas asignaciones, `recargarTareas()` en `170421183-misTareas` trae de una sola vez el universo
completo de tareas vía `GET_ASIGNACION_DESARROLLADORES` y renderiza todas las tarjetas de todas las
columnas del tablero Kanban en el mismo ciclo (`$('.kanban-list').empty()` + `append(construirTarea(...))`
por cada tarea). Para un desarrollador con un número grande de asignaciones, esto degrada notablemente
el tiempo de carga inicial y la fluidez del scroll dentro de cada columna.

## What Changes

- El render del tablero Kanban (`recargarTareas()` / `construirTarea()`) pasa a pintar inicialmente
  solo un lote de cartas por columna (ej. 20) y cargar el siguiente lote de esa misma columna cuando
  el usuario, haciendo scroll dentro de su contenedor, se acerca al final de las cartas ya renderizadas
  (paginación de render independiente por columna, con indicador de carga al pie si el tiempo lo amerita).
- Si la evaluación de performance (ver design.md) determina que el cuello de botella está también del
  lado del servidor, se evalúa acotar/paginar la consulta de `GET_ASIGNACION_DESARROLLADORES` (procedure
  y/o webservice) en vez de traer siempre el universo completo en una sola llamada.
- `recargarTareaEnCurso()` / `GET_ACTUAL_HORARIOS_DES` (tareas en curso) queda explícitamente fuera de
  este lazy loading: sigue cargando y renderizando de forma inmediata y completa, como hoy.
- Se preservan intactos: `window.tareasMap` (ahora poblado en más de un ciclo por columna, pero con el
  mismo contrato de acceso por `COD_ASIGNACION_JK3`), el drag & drop entre columnas (SortableJS), los
  timers de tarea en curso, los filtros/búsqueda existentes, `actualizarContadores()` (debe seguir
  contando el total real de la columna, no solo lo ya renderizado) y la actualización de estados.

## Capabilities

### New Capabilities
- `misTareas/carga-progresiva-tablero-kanban`: paginación de render por columna (lazy loading /
  infinite scroll) del listado general de tareas del tablero Kanban, manteniendo intactos drag & drop,
  timers, filtros y contadores.

### Modified Capabilities

(ninguna -- `misTareas/actualizacion-automatica-listado` sigue cumpliéndose sin cambios: tanto el botón
"Refrescar" como el polling automático de 5 minutos siguen ejecutando `recargarTareas()` y repintando el
tablero con los datos vigentes; el hecho de que ese repintado ahora sea progresivo por columna en vez de
íntegro no cambia ninguno de sus requisitos observables -- sigue repintando con los datos vigentes en la
base, solo que el primer lote se pinta de inmediato y el resto a medida que el usuario scrollea.)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  -- funciones `recargarTareas()` (línea ~575), `construirTarea()` (línea ~405), `actualizarContadores()`
  (línea ~896) y el bloque de instanciación de `Sortable` por `.kanban-list` (línea ~702). Se modifica
  código de eventos ya existente (edición directa del `.js`, sin tools MCP de estructura).
- **Tools MCP para el cambio estructural**: ninguna -- no se agregan/modifican controles ni columnas de
  grilla, solo lógica JS de un evento ya existente. Si el diseño final agrega un elemento visual nuevo
  (ej. spinner/indicador de carga al pie de columna), se evalúa en design.md si alcanza con markup
  generado desde JS o si hace falta `crear_control`.
- **Cambios de BD**: sin cambios de esquema. Se evaluó paginar también `GET_ASIGNACION_DESARROLLADORES`
  del lado del servidor (ver design.md, Decisión 1) y se descartó para este change: el frontend de
  todos modos necesita el dataset completo en memoria para `window.tareasMap` y los contadores por
  columna, así que paginar la query no reduce lo que hay que tener disponible y solo movería el
  problema. La optimización queda acotada al render (lazy loading en cliente).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna prevista -- se sigue usando el mismo
  webservice `GET_ASIGNACION_DESARROLLADORES` ya linkeado; si se creara un webservice nuevo para una
  variante paginada, se linkea con confirmación explícita antes de usarlo.
