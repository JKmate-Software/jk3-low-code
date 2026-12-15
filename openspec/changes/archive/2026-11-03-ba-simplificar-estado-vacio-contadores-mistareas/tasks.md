## 1. Estado vacío del kanban

- [x] 1.1 En `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`, cambiar `p-5` por
      `p-3` en los dos literales HTML que arman `kanban-empty-msg`: el de `actualizarContadores()`
      (línea ~1727, "No hay tareas asignadas") y el de `actualizarMensajeVacioKanbanFiltrado()`
      (línea ~418, "Sin resultados para la búsqueda"). Verificar buscando `kanban-empty-msg` en el
      archivo y confirmando que ningún literal restante use `p-5`.
- [x] 1.2 Acortar el texto "No hay tareas asignadas" (línea ~1727) a un mensaje más breve en español
      con icono (por ejemplo un `<i>`/`<div>` con clase de icono ya usada en el formulario, como
      `icon-eye`/similar, seguido del texto corto). Verificar visualmente que el nuevo HTML se
      renderiza en una columna sin tareas.
- [x] 1.3 Acortar el texto "Sin resultados para la búsqueda" (línea ~418) a un mensaje más breve en
      español con icono, distinto del de 1.2 (debe seguir distinguiéndose de "sin tareas asignadas"
      según el comentario ya existente en el código). Verificar visualmente filtrando con un término
      sin coincidencias.

## 2. Contador dinámico por columna al filtrar

- [x] 2.1 En el mismo archivo, agregar una función propia (ej. `actualizarContadoresKanbanFiltrado()`)
      que recorra `#board .col` y, para cada columna, cuente `$list.children('.kanban-card').length`
      sobre el DOM ya filtrado y actualice su `.badge-count` con `.text()` (mismo truncado a `+99` que
      usa `actualizarContadores()`, para mantener el mismo límite visual del indicador circular).
      Verificar que la función no tiene lógica inline fuera de sí misma.
- [x] 2.2 Invocar esa función nueva con una sola línea de llamada al final de `filtrarTareasKanban()`,
      junto al llamado existente a `actualizarMensajeVacioKanbanFiltrado()`. Verificar que
      `filtrarTareasKanban()` no duplica la lógica de conteo inline.
- [x] 2.3 Confirmar que al vaciar `#barraBusquedaMisTareas` (rama `if (!termino)` de
      `filtrarTareasKanban()`, que ya llama a `recargarTareas()`) los contadores vuelven al total real
      de cada columna, ya que `recargarTareas()` termina invocando `actualizarContadores()` sin pasar
      por la función nueva de 2.1. Verificar leyendo el flujo de `recargarTareas()` y, si no está
      garantizado, ajustar para que así sea.

## 3. Compilación y verificación

- [x] 3.1 Llamar a `compilar_y_previsualizar` para el formulario `170421183-misTareas` tras guardar
      los cambios en `170421183-FORM_SCRIPTS.js` y esperar `exitoso: true` (aplica igual aunque sea
      edición de un evento ya existente). Verificar la respuesta de la tool antes de continuar.
- [x] 3.2 Releer en frío (no desde memoria) el bloque del evento recién editado para confirmar que los
      tres cambios (padding, mensajes, contador dinámico) quedaron persistidos tal cual se escribieron.

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/misTareas.spec.js` (crear si no existe un spec para este formulario, o
      sumar casos si ya existe), agregar un caso que verifique que el contenedor de estado vacío usa
      la clase `p-3` (no `p-5`) y que el texto visible es el mensaje corto nuevo, tanto para "sin
      tareas asignadas" como para "sin resultados de búsqueda" (forzando un filtro sin coincidencias
      en `#barraBusquedaMisTareas`).
- [x] 4.2 Agregar un caso que, escribiendo en `#barraBusquedaMisTareas` un término que deje visible una
      sola tarjeta en una columna con varias tareas, verifique que el `.badge-count-circular` de esa
      columna muestra `1`; y que al borrar el texto del filtro, ese mismo contador vuelve a mostrar el
      total original de la columna.
