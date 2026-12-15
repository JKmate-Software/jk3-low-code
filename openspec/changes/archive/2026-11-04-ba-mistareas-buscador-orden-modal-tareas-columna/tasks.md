## 1. Controles nuevos en modal-tareas-columna

- [x] 1.1 Con `crear_control`, agregar dentro de `#modal-tareas-columna` (`COD_PROCESO_SISTEMA_CONTROL`
      170772631), arriba de `GRID_TAREAS_COLUMNA`, un contenedor `PANEL`/`DIV` (`col-md-12`) con un
      `INPUT TEXT` "Buscar" (`col-12 col-md-8 col-lg-10`, clase extra para engancharlo por JS, ej.
      `barraBusquedaColumna`) y un `SELECT` "Ordenar por" (`col-12 col-md-4 col-lg-2`), replicando el
      layout/propiedades de `CONTROL_FORM_170422487`/`170422488`/`170422489` de `#modal-archivados`.
      Verificar con `compilar_y_previsualizar` + lectura fresca de `form.json`/`form.html` que ambos
      controles aparecen con el `ID` real y el layout esperado.
- [x] 1.2 En `eventos/170421183-FORM_SCRIPTS.js`, cargar las opciones del select nuevo ("Mas
      recientes" valor `1`, "Mas antiguos" valor `2`, "Mas recientes" seleccionado por defecto) con
      `.html(...)`, igual patrón que la línea ~366 para `CONTROL_FORM_170422489`. Verificar abriendo
      el modal: el select muestra ambas opciones con "Mas recientes" preseleccionado.

## 2. Orden y búsqueda client-side

- [x] 2.1 En `abrirModalTareasColumna()`, guardar el array `tareas` ya armado (antes de mapear a
      `filas`) en una variable de módulo (ej. `tareasColumnaActual`), reasignada al inicio de cada
      apertura del modal. Verificar que abrir dos columnas distintas en secuencia deja
      `tareasColumnaActual` con las tareas de la última columna abierta, no una mezcla de ambas.
- [x] 2.2 Extraer a una función propia (ej. `repintarGrillaTareasColumna()`) la lógica de mapear
      `tareasColumnaActual` a `filas` (el `.map(...)` ya existente) + `llenarGrillaConPost` +
      `mostrarMensajeVacio`, parametrizada por el array de tareas a pintar (para poder invocarla con
      el array ya ordenado/filtrado). Verificar que `abrirModalTareasColumna()` sigue pintando la
      grilla igual que antes del refactor (mismo contenido, mismo orden) al llamarla con
      `tareasColumnaActual` sin ordenar/filtrar.
- [x] 2.3 Agregar listener `change` sobre el select "Ordenar por" nuevo: con valor `1` invoca
      `repintarGrillaTareasColumna(tareasColumnaActual)`; con valor `2`, con
      `tareasColumnaActual.slice().reverse()`. Verificar manualmente que cambiar el select invierte
      el orden de las filas sin ninguna llamada de red (chequear que no aparece ningún request nuevo
      en Network al cambiarlo).
- [x] 2.4 Agregar listener `input` sobre el input "Buscar" nuevo: filtra `tareasColumnaActual` por
      los mismos campos que ya usa `coincideBusquedaKanban` (reutilizar esa función o una variante
      equivalente) y repinta con `repintarGrillaTareasColumna`, respetando el orden vigente del
      select. Al vaciar el input, repinta sin filtrar. Verificar manualmente: escribir un término que
      matchea una sola tarea de la columna deja solo esa fila visible; borrar el input restaura todas.

## 3. Eliminar el CSS que fuerza el orden del buscador nativo

- [x] 3.1 Ubicar dónde se generan las reglas CSS de `form.html` líneas ~1333-1338 (`#GRID_TAREAS_COLUMNA
      .dataTables_wrapper > .row:first-child > div:first-child { order: 2; }` / `div:last-child {
      order: 1; }`, comentario tarea JKmate #6614) — confirmar si vienen de un control de tipo
      `SCRIPT`/`PANEL` con CSS embebido o de otro mecanismo, usando `search_objects`/lectura de
      `form.json` (máximo 1-2 búsquedas puntuales; si no aparece, preguntar al desarrollador dónde
      vive antes de seguir).
- [x] 3.2 Eliminar esas reglas con la tool MCP correspondiente al control donde viven (`modificar_control`
      si es una propiedad de estilos de un control existente). Compilar con `compilar_y_previsualizar`
      y verificar en una lectura fresca de `form.html` que esas reglas ya no existen y que no quedó
      ninguna otra regla equivalente forzando el orden de `GRID_TAREAS_COLUMNA`.

## 4. Verificación de modal-archivados sin cambios

- [x] 4.1 Tras completar 1-3 y compilar, abrir `#modal-archivados` y confirmar visualmente (o con
      Playwright si ya existe spec para este formulario) que su input "Buscar" y su select "Ordenar
      por" siguen funcionando exactamente igual que antes (recarga vía `recargarTareas()` con
      `IN_ORDEN_DESC`), sin ningún efecto colateral de los cambios anteriores.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Si existe `playwright/specs/misTareas.spec.js` (o equivalente para `abm/misTareas`),
      agregar casos: (a) abrir `#modal-tareas-columna` desde una columna con al menos 2 tareas y
      verificar que aparecen el input "Buscar" y el select "Ordenar por"; (b) cambiar a "Mas
      antiguos" y verificar que la primera fila pasa a ser la que antes era la última; (c) escribir
      un término en "Buscar" y verificar que solo quedan visibles las filas que matchean; (d) abrir
      `#modal-archivados` y verificar que su búsqueda/orden siguen funcionando igual que antes del
      change. Si no existe spec previo para este formulario, crear
      `playwright/specs/misTareas.spec.js` con, como mínimo, estos casos (ver
      `playwright/README.md` y `docs/testing/playwright-config.md` para la config de instancia).
