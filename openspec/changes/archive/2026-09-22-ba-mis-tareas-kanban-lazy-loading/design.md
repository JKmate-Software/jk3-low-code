## Context

Ver `proposal.md - Why` para la motivación. Puntos del estado actual relevantes para el diseño:

- `recargarTareas()` (eventos/170421183-FORM_SCRIPTS.js:575) hace un único
  `WebserviceJKMT.Ejecutar('GET_ASIGNACION_DESARROLLADORES', {...})`, vacía todas las `.kanban-list` y
  para cada tarea de la respuesta llama `construirTarea(tarea)` y la appendea a la columna
  correspondiente (`document.getElementById(estadoBD)`).
- `window.tareasMap` se reconstruye desde cero en cada `recargarTareas()` (`window.tareasMap = {}`) y
  se puebla con **todas** las tareas recibidas (línea 634), no solo las que terminan visibles en el
  DOM — el drag & drop (`Sortable`), el timer de tarea en curso y `cambiarEstadoTarea` dependen de
  poder resolver cualquier tarea por `COD_ASIGNACION_JK3` desde ese mapa.
- `actualizarContadores()` (línea 896) hoy cuenta el badge de cada columna con
  `$list.children('.kanban-card').length` — es decir, cuenta nodos del DOM, no el dataset recibido del
  backend. Esto deja de ser válido en cuanto el render pasa a ser parcial.
- `EN_CURSO` es un estado derivado, no persistido: solo lo toma la tarea que además aparece en
  `listaActivas` (resultado de `GET_ACTUAL_HORARIOS_DES`, vía `recargarTareaEnCurso()`), así que esa
  columna en la práctica tiene 0-1 tarjetas por desarrollador — nunca es la columna con el problema de
  volumen.
- Cada columna Kanban ya scrollea de forma independiente dentro de su `.kanban-list` (estructura de
  layout existente, fuera del alcance de este change) — el lazy loading se apoya en ese contenedor
  existente para detectar "cerca del final".

## Goals / Non-Goals

**Goals:**
- Reducir el costo de render inicial (construcción de nodos DOM) del tablero cuando una columna tiene
  muchas tareas, sin cambiar los datos que maneja `window.tareasMap` ni el contrato con drag & drop,
  timers, filtros y contadores.
- Mantener la solución dentro de un único evento ya existente (`recargarTareas()` y funciones
  asociadas en el mismo `.js`), sin introducir un mecanismo de carga nuevo por columna que dependa de
  round-trips adicionales al servidor.

**Non-Goals:**
- No se toca `recargarTareaEnCurso()` / `GET_ACTUAL_HORARIOS_DES` (fuera de alcance, ver proposal.md).
- No se cambia el diseño visual de las cartas ni de las columnas.
- No se pagina la consulta `GET_ASIGNACION_DESARROLLADORES` del lado del servidor (ver Decisión 1).

## Decisions

### 1. Paginar solo el render en cliente; no tocar `GET_ASIGNACION_DESARROLLADORES` en el backend

La tarea habilita explícitamente evaluar paginar también el backend, pero se descarta para este
change:

- `window.tareasMap` debe seguir teniendo una entrada por **cada** tarea que devuelve
  `GET_ASIGNACION_DESARROLLADORES`, esté o no su tarjeta renderizada todavía (lo exige el
  requirement "Integridad de datos..." de la nueva capability, para que drag & drop, timer y cambio de
  estado sigan funcionando igual). Lo mismo aplica al contador de columna, que debe reflejar el total
  real y no lo renderizado. Es decir: el frontend de todos modos necesita el dataset completo de la
  respuesta en memoria — paginar la query del lado del servidor no reduciría el payload real que hoy
  hace falta tener disponible, solo movería el problema a orquestar múltiples llamadas y fusionar sus
  resultados en `tareasMap`.
  Además, `recargarTareas()` procesa un solo resultado en memoria (no hay loop de red), así que el
  costo dominante para un desarrollador con muchas asignaciones es la
  construcción y el append de cientos de nodos DOM complejos (`construirTarea`) y la inicialización de
  `Sortable` sobre listas grandes — no el tiempo de respuesta de la stored procedure.
- Paginar el backend agrega complejidad real (nuevo contrato de parámetros de
  `GET_ASIGNACION_DESARROLLADORES` o un webservice nuevo, cambio de SP sujeto a
  `db-scripts/misTareas/pendientes/` + confirmación explícita del desarrollador) sin resolver el
  requirement de contador/tareasMap completos.

**Alternativa considerada**: paginar `GET_ASIGNACION_DESARROLLADORES` por columna/lote y fusionar
resultados incrementalmente en `tareasMap`. Se descarta por lo anterior: no reduce lo que igual hay que
tener en memoria, y agrega una modificación de SP/webservice (con su costo de DB script + confirmación)
que no ataca el cuello de botella real identificado. Impacto de BD de este change: **sin cambios de
esquema**.

### 2. Estructura de estado de paginación por columna

Se agrega un objeto en memoria, scoped al mismo cierre de `SCRIPT` donde ya vive `window.tareasMap`,
ej. `window.kanbanPaginacion`, indexado por `estadoBD` (el mismo string que hoy identifica el
contenedor de columna vía `document.getElementById(estadoBD)`):

```js
window.kanbanPaginacion[estadoBD] = {
  tareas: [ /* tareas de esa columna, en el mismo orden que llegaron del webservice */ ],
  renderizadas: 0,   // cuántas de esas tareas ya tienen tarjeta en el DOM
  tamañoLote: 20,
};
```

En `recargarTareas()`, el `listaGeneral.forEach(...)` que hoy appendea directo pasa a solo clasificar
cada tarea en `window.tareasMap` (igual que hoy, sin cambios) y agruparla en
`window.kanbanPaginacion[estadoBD].tareas`, **excepto** las tareas activas (presentes en
`mapaActivas`), que se appendean de inmediato como hoy y no entran en ningún `kanbanPaginacion`
(cumple el requirement "Las tareas en curso quedan fuera de la carga progresiva"). Terminada la
clasificación, se recorre cada columna y se renderiza su primer lote (`tamañoLote`, o todas si tiene
menos).

**Alternativa considerada**: guardar el puntero de paginación como atributo `data-*` en el DOM de cada
`.kanban-list` en vez de un objeto JS. Se descarta por simplicidad de acceso/lectura y porque el dataset
completo de la columna (`tareas`) de todos modos tiene que vivir en JS, no solo el puntero.

### 3. Disparo de carga del siguiente lote: `IntersectionObserver` con centinela por columna

Se agrega un elemento centinela (`<div class="kanban-scroll-sentinel">`) al final de cada `.kanban-list`
que tiene lotes pendientes. Un `IntersectionObserver` con `root` = el contenedor scrolleable de esa
columna observa el centinela; cuando entra en viewport, se renderiza el siguiente lote de
`window.kanbanPaginacion[estadoBD]`, se actualiza `renderizadas`, y el centinela se reubica al final
(o se remueve si ya no quedan lotes pendientes). Un observer por columna mantiene el estado de
paginación de cada una completamente independiente (requirement correspondiente de la spec).

**Alternativa considerada**: listener de `scroll` con cálculo manual de `scrollTop`/`scrollHeight`.
Se descarta por ser más propenso a bugs de umbral y por reimplementar algo que `IntersectionObserver`
ya resuelve de forma nativa y eficiente; es soporte estándar en los navegadores que usa el sistema (no
es una librería externa, no viola la prohibición de CDNs).

### 4. Indicador de carga al pie de columna

Dado que la Decisión 1 mantiene todo el dataset en memoria (sin round-trip adicional al servidor), el
render de un lote es una operación síncrona sobre datos ya disponibles — no hay espera de red que
justifique un spinner persistente. El indicador se muestra igual (reutilizando un elemento simple, sin
depender de un control nuevo vía MCP) inmediatamente antes de renderizar el lote y se oculta apenas
termina el append, de forma que quede visible solo si el navegador tarda en pintar un lote grande;
cumple el requirement sin necesitar un mecanismo de temporización adicional.

### 5. `actualizarContadores()` pasa a contar sobre el dataset, no sobre el DOM

Se cambia `count = $cards.length` por la suma de: tareas activas ya appendeadas en esa columna (no
pasan por `kanbanPaginacion`) + `window.kanbanPaginacion[estadoBD]?.tareas.length || 0`. Esto cumple el
requirement "Contador de columna refleja el total real" sin cambiar el resto de la función (mensaje de
"No hay tareas asignadas" sigue evaluando el mismo total).

## Risks / Trade-offs

- **[Riesgo] Reordenar por drag & drop entre columnas interactúa con `kanbanPaginacion`** — al mover
  una tarjeta ya renderizada a otra columna, esa tarjeta no forma parte del array `tareas` de la
  columna destino. → Mitigación: el drag & drop no depende de `kanbanPaginacion` para resolver datos
  (sigue usando `window.tareasMap`, que no cambia), y `actualizarContadores()` ya recalcula contando
  tareas activas + `kanbanPaginacion` por columna en cada llamada — al moverse una tarjeta via
  `Sortable`, se debe además ajustar en el `onAdd`/`onRemove` existente el array `tareas` de origen y
  destino en `kanbanPaginacion` (quitar de una, sumar 1 "ya renderizada" en la otra) para que el
  contador no quede desincronizado tras un drag & drop. Se detalla como task explícita.
- **[Riesgo] `mostrarMensajeVacio`/`kanban-empty-msg` mal disparado si una columna arranca con 0 tareas
  pero luego recibe una por drag & drop** — comportamiento preexistente de `actualizarContadores()`, no
  se modifica su lógica de detección de vacío, solo la fuente del conteo. → Sin mitigación adicional
  necesaria, ya lo maneja el código actual.
- **[Trade-off] El payload completo de `GET_ASIGNACION_DESARROLLADORES` se sigue trayendo entero en una
  sola llamada** (Decisión 1) — si en el futuro el cuello de botella real resulta estar también en el
  tamaño de esa respuesta/costo de query (no solo en el render), este change no lo resuelve. →
  Aceptado conscientemente: no hay evidencia hoy de que la query sea el cuello de botella, y agregar
  paginación de servidor sin esa evidencia sería complejidad prematura; puede abordarse como change
  separado si el dashboard/telemetría de performance lo justifica más adelante.
