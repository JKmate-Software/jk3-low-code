## 1. Clasificación por columna y render del primer lote

- [x] 1.1 En `recargarTareas()` (eventos/170421183-FORM_SCRIPTS.js:575), reemplazar el append directo
  del `listaGeneral.forEach` por: seguir poblando `window.tareasMap` igual que hoy, appendear de
  inmediato las tareas presentes en `mapaActivas` (como hoy), y para el resto agrupar por `estadoBD` en
  un nuevo `window.kanbanPaginacion[estadoBD].tareas` (array), sin tocar el DOM todavía. Verificar
  releyendo el `.js` editado que ya no queda ningún `append(construirTarea(...))` dentro de ese forEach
  salvo para tareas activas.
- [x] 1.2 Agregar una función (ej. `renderizarLotePendiente(estadoBD)`) que, dado
  `window.kanbanPaginacion[estadoBD]`, appendea las siguientes `tamañoLote` tareas pendientes
  (constante `TAMANO_LOTE_KANBAN = 20`) vía `construirTarea(tarea)` y actualiza `renderizadas`; si
  `tareas.length <= tamañoLote`, deja todas renderizadas sin dejar pendientes. Invocarla una vez por
  columna al final de `recargarTareas()`. Verificar manualmente cargando el tablero con un
  desarrollador con muchas tareas asignadas: cada columna muestra como máximo `TAMANO_LOTE_KANBAN`
  tarjetas al cargar, y una columna con menos tareas que el lote las muestra todas.

## 2. Scroll infinito por columna

- [x] 2.1 Tras renderizar el primer lote de una columna, si quedan tareas pendientes, appendear un
  centinela (`<div class="kanban-scroll-sentinel">`) al final de su `.kanban-list`; si no quedan
  pendientes, no agregar centinela.
- [x] 2.2 Implementar un `IntersectionObserver` por columna (creado una vez, reutilizado en cada
  `recargarTareas()`) cuyo `root` sea el contenedor scrolleable de esa columna: al intersectar el
  centinela, llama a `renderizarLotePendiente(estadoBD)` y reubica el centinela al final de la lista
  (o lo remueve si ya no quedan lotes pendientes).
- [x] 2.3 Verificar manualmente en una columna con varios lotes pendientes que: scrollear hasta cerca
  del final carga el siguiente lote sin recargar la página, no aparecen tarjetas duplicadas ni faltan
  tarjetas al llegar al final, y que hacer scroll en una columna no dispara carga ni altera el estado
  de paginación de otra columna.

## 3. Indicador de carga al pie de columna

- [x] 3.1 Agregar un elemento simple de indicador (ej. `<div class="kanban-loading-indicator">Cargando
  más tareas...</div>`) que se muestra justo antes de invocar `renderizarLotePendiente(estadoBD)` y se
  oculta apenas termina el append de ese lote.
- [x] 3.2 Verificar manualmente (throttling de red/CPU del navegador si hace falta para notar el
  indicador) que aparece antes de un lote adicional y se oculta al terminar, sin quedar visible cuando
  ya no hay lotes pendientes.

## 4. Drag & drop y contadores consistentes con la paginación

- [x] 4.1 En los handlers `onAdd`/`onRemove` de la instancia `Sortable` por `.kanban-list` (línea
  ~702), al mover una tarjeta entre columnas actualizar `window.kanbanPaginacion` de la columna origen
  y destino (quitar la tarea movida del array `tareas`/ajustar `renderizadas` de origen si corresponde,
  sumarla como ya renderizada en destino) para que el conteo no quede desincronizado.
- [x] 4.2 Modificar `actualizarContadores()` (línea 896) para que `count` sea la suma de tareas activas
  ya appendeadas en esa columna más `window.kanbanPaginacion[estadoBD]?.tareas.length || 0`, en vez de
  `$list.children('.kanban-card').length`. Verificar que el mensaje "No hay tareas asignadas" sigue
  apareciendo/ocultándose según ese mismo total.
- [x] 4.3 Verificar manualmente: arrastrar una tarjeta ya renderizada (de cualquier lote) a otra columna
  sigue funcionando igual que antes (mismo comportamiento de `cambiarEstadoTarea`, timers, avisos de
  descanso), `window.tareasMap` sigue resolviéndola por `COD_ASIGNACION_JK3`, y los badges de ambas
  columnas (origen y destino) quedan con el total correcto después del drag & drop.
- [x] 4.4 Verificar manualmente que una columna con 50+ tareas pero solo el primer lote renderizado
  muestra en su badge el total real (ej. 50), no la cantidad de tarjetas en el DOM.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Agregar a `playwright/specs/misTareas.spec.js` un test que, con una columna que tiene más
  tareas que `TAMANO_LOTE_KANBAN`, verifica que el render inicial solo muestra `TAMANO_LOTE_KANBAN`
  `.kanban-card` en esa columna (y que el badge de conteo muestra el total real, no el renderizado).
- [x] 5.2 Agregar un test que simula scroll dentro de `.kanban-list` de esa misma columna y verifica
  que se renderiza el siguiente lote (más tarjetas en el DOM, sin duplicados de `COD_ASIGNACION_JK3`),
  y que otra columna con pocas tareas no se ve afectada.
- [x] 5.3 Agregar un test de regresión de drag & drop: arrastrar una tarjeta ya renderizada entre
  columnas con lazy loading activo sigue disparando el mismo flujo existente (`cambiarEstadoTarea`) y
  actualiza correctamente los badges de origen y destino.
