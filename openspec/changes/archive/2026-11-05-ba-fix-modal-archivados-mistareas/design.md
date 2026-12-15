## Context

En `abm/misTareas` (`JK3-ADA/Forms/170421183-misTareas/`), `#modal-archivados` (control
`170422485`) y `#modal-tareas-columna` (control `170772631`) son dos modales de listado
independientes, ambos con grillas DataTables (`GRID_ARCHIVADOS` / `GRID_TAREAS_COLUMNA`).

`#modal-tareas-columna` ya tiene resuelto en `form.html` lo que `#modal-archivados` no tiene:

- Scroll interno acotado al cuerpo de la grilla (tarea JKmate #6611):
  `#GRID_TAREAS_COLUMNA .dataTables_scrollBody { max-height: 50vh; overflow: hidden auto !important; }`.
- Wrap de la columna "Nombre" sin truncar: ancho fijo en `th`/`td` (`width/max-width: 15vw`,
  `white-space: normal`) más la clase `.celda-nombre-tarea { word-break: break-word; }` aplicada al
  contenido de la celda.

`GRID_ARCHIVADOS` no tiene ninguna de las dos reglas, por eso el modal crece/achica con la cantidad
de filas en vez de quedar fijo, y el nombre no hace wrap consistente.

El input "Buscar" de `#modal-archivados` (`CONTROL_FORM_170422488`) usa la clase compartida
`barraBusqueda` (ver `eventos/170421183-FORM_SCRIPTS.js`, comentario junto a
`filtrarTareasKanban`), enganchada por `moverBusqueda()` — una función de la plantilla compartida
`Plantillas/Portal de Tickets/plantilla.js`, reutilizada por varios formularios, no exclusiva de
`misTareas`. `#modal-tareas-columna`, en cambio, resuelve su búsqueda con lógica propia
(`filtrarTareasColumna()`, puramente client-side en memoria, sin `moverBusqueda()`).

Ver proposal.md - Why para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Diagnosticar por qué `moverBusqueda()`/`barraBusqueda` no produce ningún filtro visible sobre
  `GRID_ARCHIVADOS` hoy, y dejarlo funcional.
- Fijar el tamaño de ambos modales reutilizando el mismo mecanismo de scroll interno
  (`dataTables_scrollBody` con `max-height`) ya probado en `GRID_TAREAS_COLUMNA`.
- Igualar el wrap de la columna "Nombre" de `GRID_ARCHIVADOS` al de `GRID_TAREAS_COLUMNA`
  (mismo patrón de ancho fijo + clase de wrap).
- Ocultar `dataTables_filter` nativo de `GRID_TAREAS_COLUMNA` sin afectar el input custom existente.

**Non-Goals:**
- No se toca la lógica de orden (`IN_ORDEN_DESC` / "Mas recientes-Mas antiguos") de ninguno de los
  dos modales — solo que no dispare cambios de tamaño.
- No se migra `#modal-archivados` al patrón 100% client-side de `#modal-tareas-columna`
  (`filtrarTareasColumna`); `GRID_ARCHIVADOS` sigue reconsultando `GET_ASIGNACION_DESARROLLADORES`
  vía `recargarTareas()` para el orden, sin cambios de esquema.
- No se toca `moverBusqueda()` en sí (vive en una plantilla compartida por otros formularios) salvo
  que el diagnóstico confirme que el bug está ahí y no en cómo `misTareas` la usa; si el bug
  resultara estar en la plantilla compartida, se trata como hallazgo a reportar antes de tocarla
  (afecta a otros formularios), no como parte de este change.

## Decisions

**1. Tamaño fijo (80vh) vía `.modal-body` como contenedor flex column, no `max-height` en
`.dataTables_scrollBody`.** Revisión en vivo durante la implementación: el enfoque original (limitar
solo el `dataTables_scrollBody` de cada grilla a `max-height`, reusando el patrón de
`GRID_TAREAS_COLUMNA`/tarea JKmate #6611) deja un `max-height`, no un alto fijo -- con pocos
resultados o cero, el `scrollBody` se achica a su contenido real (por debajo del máximo) y el modal
entero se encoge con él, exactamente el síntoma que el change pedía eliminar. A pedido explícito del
desarrollador se reemplaza por: `#modal-archivados`/`#modal-tareas-columna .modal-body` con
`height: 80vh !important` + `display:flex; flex-direction:column` (el `!important` en `height` y en
`flex: 0 0 auto` es necesario porque `.modal-body` hereda `flex: 1 1 0%` de una librería externa a
este formulario, y ese `flex-basis:0%` ignora el `height` explícito si no se lo pisa), con el panel
de búsqueda/orden en su alto natural (`flex: 0 0 auto`) y la grilla ocupando todo el resto del
espacio (`flex: 1 1 auto; min-height:0` encadenado en cada nivel -- `.datagrid`, `.contenedor-grid`,
`.dataTables_wrapper`, su 2do `.row`, `.col-sm-12`, `.dataTables_scroll` -- hasta
`.dataTables_scrollBody`, que pasa de `max-height:50vh` a `flex:1 1 auto` sin tope, llenando siempre
el espacio disponible). Confirmado en vivo (Playwright, midiendo `.modal-body` antes/después de
buscar con 0 resultados) que el alto queda clavado en 576px (80vh de un viewport de 720px) en todos
los casos. Mantiene el objetivo original (panel + grilla no "se separan" visualmente, sin scroll de
página completa) pero con un alto realmente fijo en vez de un tope.

**2. Diagnóstico de la búsqueda de archivados antes de tocar código.** Como `moverBusqueda()` es
compartida por otros formularios (`Plantillas/Portal de Tickets/plantilla.js`), la primera tarea de
implementación es reproducir el bug e identificar si la causa es: (a) un problema de wiring puntual
de `misTareas` (ej. orden de inicialización entre `moverBusqueda()` y el `llenarGrillaConPost` de
`GRID_ARCHIVADOS`), o (b) un bug en la plantilla compartida. Solo en el caso (a) se corrige dentro de
este formulario; el caso (b) se resuelve fuera de este change (ver Non-Goals).

**3. Wrap de "Nombre" en `GRID_ARCHIVADOS`: mismas clases, no una nueva.** Se reutilizan las reglas
ya existentes para `GRID_TAREAS_COLUMNA` (ancho fijo de columna + `.celda-nombre-tarea`) aplicadas a
la columna "Nombre" (`CONTROL_GRID_170422486_2`) de `GRID_ARCHIVADOS`, en vez de crear una clase
nueva equivalente — evita que ambas grillas diverjan de estilo a futuro.

**4. Ocultar `dataTables_filter` de `GRID_TAREAS_COLUMNA` por CSS (`display: none`), no quitando la
opción `searching` de DataTables.** Deshabilitar `searching` en la config de inicialización de la
grilla podría tener efectos secundarios no pedidos (ej. sobre atajos internos de DataTables que
dependen de que el feature exista). Ocultarlo visualmente con una regla CSS acotada a
`#modal-tareas-columna .dataTables_filter` es más seguro y más fácil de revertir.

**5. `mostrarMensajeVacio()` (plantilla compartida) sí se corrige, con autorización explícita del
desarrollador -- pero solo el fix de scoping, no la reactividad en vivo.** Hallazgo en vivo durante
la verificación visual (no estaba en el alcance original): el mensaje custom "sin resultados" a veces
aparecía debajo de la grilla equivocada. Causa confirmada en `Plantillas/Portal de Tickets/plantilla.js`
(función `mostrarMensajeVacio`, usada también por `detalleTicketInterno` y `misTicketsInterno`):
selectores globales (`.mensaje-sin-resultados`/`.dataTables_scroll`) sin acotar a `#${grid}` --
`misTareas` es el primer caso con dos grillas en la misma página, así que `.after()` global inserta
el mensaje después de cada una. A diferencia de `moverBusqueda()` (Decisión 2/Non-Goals, donde el bug
terminó siendo local a `misTareas`), acá el bug sí estaba en la plantilla compartida -- se consultó
al desarrollador explícitamente (no se asumió el Non-Goal por default) y autorizó arreglarla como
parte de este change, en vez de reportarla aparte.

Se intentó además, dentro de la misma función, hacerla reactiva a la búsqueda en vivo (reconsultando
la API de DataTables en `draw.dt` para que el mensaje se actualizara al filtrar `GRID_ARCHIVADOS` a 0
resultados), pero **se revirtió dos veces en vivo** por causar regresiones confirmadas en otros
llamadores/estados: la primera versión consultaba la API de DataTables en la evaluación inicial
(sincrónica), rompiendo `misTicketsInterno` (el mensaje aparecía siempre, con o sin resultados, por
una carrera con el redraw real de esa grilla); la segunda versión (reactiva solo en `draw.dt`
futuros) seguía rompiendo en `GRID_ARCHIVADOS` mismo (un `draw.dt` intermedio con 0 filas durante la
inicialización de la grilla, sin corregirse después). Sin visibilidad del motor de grillas interno
(`FuncionesGrillas`/`cFuncionesGrillas.js`, fuera de este repo) para diagnosticar ese timing con
seguridad, se prioriza no reintroducir una regresión sobre una mejora "nice to have".

Tras revertir la reactividad, quedó un TERCER bug propio del `.one("draw.dt", ...)` original
(reportado en vivo por el desarrollador después del fix de scoping: "ahora no funciona el mensaje
vacío en archivados"): `mostrarMensajeVacio()` se llama en `GRID_ARCHIVADOS` DESPUÉS de que
`llenarGrillaConPost` ya dibujó la grilla (sincrónico en ese caso), así que el único `draw.dt` de esa
carga ya pasó antes de registrarse el `.one()` -- nunca vuelve a disparar, el mensaje no aparece
nunca (ni con 0 resultados reales). Fix final: si `.dataTables_scroll` ya existe en el DOM al llamar
la función, pintar de inmediato sin esperar ningún evento; si no, recién ahí esperar el próximo
`draw.dt` (mismo camino que el original). Es un chequeo de EXISTENCIA del wrapper en el DOM -- no
una consulta a la API de DataTables en vivo, que fue lo que causó los dos intentos revertidos arriba.

La limitación que quedaba (el mensaje custom no reacciona a una búsqueda client-side que filtra
`GRID_ARCHIVADOS` a 0 resultados, porque esa búsqueda pasa por la API nativa de DataTables y nunca
vuelve a invocar código de este form) también fue reportada en vivo por el desarrollador ("funciona
en todo menos en la grilla de archivados") y se resolvió -- pero NO tocando `plantilla.js` una
tercera vez: un hook LOCAL en `eventos/170421183-FORM_SCRIPTS.js`, acotado a `#GRID_ARCHIVADOS` y
registrado dentro del callback de `llenarGrillaConPost` (por lo que nunca captura el draw inicial,
solo draws posteriores por búsqueda/orden), que re-invoca `mostrarMensajeVacio()` con el conteo real
de filas filtradas en cada `draw.dt`. Esto evita repetir el riesgo de tocar la función compartida
mientras logra el mismo resultado que `GRID_TAREAS_COLUMNA` ya tenía (su búsqueda, 100% JS propio,
re-llama a `mostrarMensajeVacio()` en cada tecla). Ver tasks.md sección 6 (6.1/6.2/6.3).

## Risks / Trade-offs

- [Riesgo -- materializado, resuelto] El bug de `moverBusqueda()` podía estar en la plantilla
  compartida, fuera del alcance de este change → en los hechos resultó ser un problema local de
  `misTareas` (dos grillas en la misma página pisando el rebind global de `.barraBusqueda`, ver
  comentario en `recargarTareas`/`FORM_SCRIPTS.js`), corregido dentro del formulario sin tocar
  `plantilla.js`. El riesgo sí se materializó para una función *distinta* de la misma plantilla
  (`mostrarMensajeVacio`, ver Decisión 5) -- ahí se consultó al desarrollador antes de tocarla.
- [Riesgo] Fijar un alto por `flex` en `.dataTables_scrollBody`/`.dataTables_scroll` de ambas
  grillas interactúa mal con el paginado nativo de DataTables si en algún momento se habilita
  paginado para alguna de las dos (hoy `data-PAGINADO="0"`) → Mitigación: el fix queda acotado al
  estado actual (sin paginado nativo); si se agrega paginado más adelante, es responsabilidad de ese
  change revisar la interacción.

## Open Questions

Ninguna — el único punto pendiente (causa raíz exacta del bug de búsqueda) se resuelve como parte de
la primera tarea de implementación (Decisión 2), no después.
