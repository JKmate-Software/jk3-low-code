## 1. Investigación previa

- [x] 1.1 Localizar dónde se dispara hoy el toggle exclusivo de `.badge-filtro` sobre
      `CONTROL_FORM_17042223` (handler genérico de plataforma para `COD_TIPO_CONTROL` 230, no
      presente en `eventos/` ni en `form.html` de este formulario) y confirmar cómo neutralizarlo/
      interceptarlo sin afectar otros formularios (`misTareas`, `170421172-misTickets`). Verificar
      leyendo el resultado de esa investigación documentado como comentario en
      `170421179-FORM_SCRIPTS.js` antes de escribir el resto de la lógica.
- [x] 1.2 Confirmar en `form.json` (lectura fresca) el `data-filtro`/propiedad equivalente de cada
      badge de estado (`badge-tramite` `17042209`, `badge-iniciados` `17042211`,
      `badge-iniciados-tramite` `17042212`, `badge-cancelados` `17042213`, `badge-pendientes`
      `17042262`, `badge-agendados` `17042261`, `badge-presupuesto-aprobados` `17042263`,
      `badge-finalizados` `17042325`) y su mapeo contra los valores de `el.ESTADO` devueltos por
      `PROC_GET_TICKETS_ADMIN_PORTAL`, para reusar el mismo mapeo en el filtrado por unión.

## 2. Badges de estado: selección múltiple acumulativa

- [x] 2.1 Eliminar el control `badge-todos` (`17042210`) con la tool MCP `eliminar_control`, luego
      `compilar_y_previsualizar` y verificar en `form.json`/`form.html` (lectura fresca, buscando el
      ID `17042210`) que ya no aparece.
- [x] 2.2 En `170421179-FORM_SCRIPTS.js`, reemplazar el campo `filtrosActivos.filtro` (string único)
      por una colección `estadosFiltroActivos` (ej. `Set`) inicializada con el estado por defecto
      (todos los badges restantes activos excepto `badge-cancelados` y `badge-finalizados`).
      Verificar imprimiendo `estadosFiltroActivos` en consola al cargar el formulario sin parámetros
      en la URL y confirmando que contiene exactamente 6 claves.
- [x] 2.3 Agregar el listener delegado propio sobre `#CONTROL_FORM_17042223` para `.badge-filtro`
      que alterna (toggle) independientemente la clase `badge-activo` del badge clickeado y
      actualiza `estadosFiltroActivos`, sin desmarcar los demás badges. Verificar clickeando 3
      badges distintos en secuencia y confirmando que los 3 quedan con `badge-activo` simultáneamente.
- [x] 2.4 Adaptar `cargarTickets()` para invocar `PROC_GET_TICKETS_ADMIN_PORTAL` sin `P_ESTADO`
      (equivalente al comportamiento actual de "todos") y filtrar el array `resultados` dejando solo
      los tickets cuyo estado pertenece a `estadosFiltroActivos` antes de pasarlo a
      `FuncionesGrillas.llenarGrillaConPost`. Verificar con 2 badges activos de estados distintos
      que la grilla muestra únicamente tickets de esos 2 estados.
- [x] 2.5 Manejar el caso de cero badges activos: la grilla se pinta vacía sin llamar con un filtro
      inconsistente. Verificar desmarcando todos los badges y confirmando que `GRID_MISTICKETS`
      queda sin filas y sin error en consola.
- [x] 2.6 Actualizar la persistencia en la URL (`actualizarURL`/`obtenerFiltrosDesdeURL`) para leer y
      escribir el parámetro `filtro` como lista (ej. CSV `tramite,iniciados`), manteniendo
      retrocompatibilidad con una URL vieja de un único valor. Verificar cargando la URL con
      `?filtro=tramite,iniciados` y confirmando que ambos badges quedan activos.

## 3. Desarmar el panel flotante y fijar el layout

- [x] 3.1 Mover los controles `select-responsable` (`17042219`), `select-prioridad` (`17042220`),
      `select-cliente` (`17042265`), `select-tipo` (`17042271`), `input-nro-ticket` (`17042320`),
      `filtro-fecha-desde` (`17042218`), `filtro-fecha-hasta` (`17042266`), `filtro-fecha-agenda`
      (`170772553`), `select_agendado_a` (`170772554`) y `CONTROL_FORM_1704278` fuera de
      `CONTROL_FORM_17042357` con la tool MCP `mover_control`, ubicándolos en un contenedor visible
      debajo de `CONTROL_FORM_17042223`. Verificar con `compilar_y_previsualizar` seguido de una
      lectura fresca de `form.html` confirmando que ninguno de esos IDs queda anidado bajo
      `CONTROL_FORM_17042357`.
- [x] 3.2 Eliminar (o vaciar de contenido) el panel `CONTROL_FORM_17042357` con `eliminar_control`
      una vez confirmado que quedó sin controles propios tras la tarea 3.1. Verificar en `form.json`
      (lectura fresca) que `CONTROL_FORM_17042357` ya no existe o no tiene `CONTROLES` hijos.
- [x] 3.3 Eliminar el control `BTN_FILTROS` (`17042358`) con `eliminar_control`. Verificar en
      `form.html` (lectura fresca) que el ID `17042358` ya no se renderiza.
- [x] 3.4 En `170421179-FORM_SCRIPTS.js`, eliminar las funciones
      `abrirFiltrosPopoverMisTicketsInterno`/`cerrarFiltrosPopoverMisTicketsInterno`/
      `toggleFiltrosPopoverMisTicketsInterno` y su invocación desde `focusControles()` (ya no hay
      panel que abrir al enfocar `select-responsable` vía `?focus=selResponsable`). Verificar
      revisando que ninguna referencia a esas funciones queda en el archivo.

## 4. Reubicar "Limpiar filtros" y su contador

- [x] 4.1 Mover `BTN_LIMPIAR` (`17042224`) con `mover_control` para que quede ubicado junto a
      `barraBusqueda` (`17042214`), fuera de la zona de badges y de filtros secundarios. Verificar
      con `compilar_y_previsualizar` y lectura fresca de `form.html` confirmando la posición relativa
      de ambos IDs en el árbol.
- [x] 4.2 Actualizar `obtenerCantidadFiltrosActivos()` para contar, en vez de "badge distinto de
      todos", la cantidad de badges de `estadosFiltroActivos` que difieren del set por defecto
      (activados de más o desactivados de menos) sumado al resto de filtros secundarios ya
      contemplados. Verificar desmarcando un badge del default y cargando un valor en
      `select-responsable`, confirmando que el contador muestra 2.
- [x] 4.3 Actualizar `BTN_LIMPIAR_CLICK.js` para que, además de lo que ya limpia hoy, restablezca
      `estadosFiltroActivos` al set por defecto (no a "todos" como string) y refresque las clases
      `badge-activo` en consecuencia. Verificar presionando "Limpiar filtros" con badges y filtros
      secundarios modificados y confirmando que el listado vuelve al estado por defecto.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar `playwright/specs/misTicketsInterno.spec.js` (crear si no existe) cubriendo:
      carga inicial con el set de badges por defecto activo (sin `badge-cancelados`/
      `badge-finalizados`), toggle independiente de 2+ badges sin desmarcar los demás, filtrado por
      unión con 2 badges de estados distintos, grilla vacía con 0 badges activos, ausencia de
      `BTN_FILTROS` y de `badge-todos` en el DOM, y contador de `BTN_LIMPIAR` reflejando cambios en
      badges + un filtro secundario.

## 6. Verificación manual

- [x] 6.1 Confirmar con el desarrollador (captura o descripción explícita) que el layout fijo de
      filtros se ve correctamente en desktop y en una resolución angosta (mobile/tablet), dado que
      la spec `filtros-panel-flotante` removida cubría específicamente ese caso responsive y la
      nueva spec `filtros-siempre-visibles` no fija un layout responsive detallado.
