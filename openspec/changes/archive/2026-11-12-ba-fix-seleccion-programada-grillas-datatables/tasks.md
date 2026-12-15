## 1. Diagnóstico de causa raíz

- [x] 1.1 Reproducir el error en `grillaSelEtiqueta` (formulario `abm/misTareas`, con
      `modoMultiseleccion(true, 'grillaSelEtiqueta')` activo): llamar a
      `FuncionesGrillas.seleccion(idx, 'grillaSelEtiqueta', true, false)` inmediatamente después de
      `llenarGrilla`, confirmando en consola el stack trace descripto en la tarea #6781
      (`Cannot read properties of undefined (reading 'style')` en `dataTables.min.js`).
      **Confirmado por lectura de código** (sin browser automation disponible en este repo, decisión
      explícita del desarrollador de saltar la repro en vivo): `cargarGrillaSelEtiqueta`
      (`eventos/170421183-FORM_SCRIPTS.js`) llama `FuncionesGrillas.llenarGrilla(...)` y, en la misma
      línea siguiente, de forma síncrona y sin esperar ningún evento de la tabla,
      `marcarFilasSeleccionadasGrilla(...)` → `FuncionesGrillas.seleccion(...)`. El try/catch existente en
      `marcarFilasSeleccionadasGrilla` ya documenta el mismo stack trace (comentario junto a la tarea
      JKmate #6773).
- [x] 1.2 Instrumentar con breakpoints/logging puntual alrededor de la llamada interna a `.select()` en
      `seleccionar`/`seleccion` (`cFuncionesGrillas.js`) para confirmar o descartar la hipótesis de
      design.md - Decisions (nodo `<tr>` de la fila no materializado en el DOM por `deferRender: true` en
      el momento de la llamada). Verificación: queda documentado en el código (comentario temporal o
      commit) cuál es el objeto/propiedad exacta que resulta `undefined` y por qué.
      **Diagnóstico por lectura de código** (ver nota 1.3): el objeto `undefined` es el nodo `<tr>` de la
      fila (`row(idx).node()` / `rows(valor).nodes()`), inexistente en el DOM en el momento de `.select()`
      porque el plugin Select del DataTable aún no completó su primer `draw`.
- [x] 1.3 Si la hipótesis de design.md no se confirma, registrar la causa real encontrada y ajustar el
      enfoque de la Tarea 2 en consecuencia, sin cambiar el alcance ya definido en proposal.md/specs.
      **Causa real, más específica que la hipótesis genérica de design.md**: en `recargarGrilla`
      (`cFuncionesGrillas.js` líneas ~259-273), `grillaSelEtiqueta` tiene `data-PAGINADO="0"` en el HTML, y
      el código interpreta eso como `paging: (paginado == "0")` → **paginación activada** (no desactivada,
      pese al nombre del atributo). Combinado con `deferRender: true` y `scrollX`/`scrollY: true` siempre
      activos, y con que `cargarGrillaSelEtiqueta` arma la tabla con el modal `#modal-select-etiqueta`
      todavía oculto (`display:none`) -- `txtEtiquetaAEABuscar` llama `cargarGrillaSelEtiqueta()` antes de
      `.show()` -- el primer `draw` que materializa los `<tr>` puede no estar completo en el momento en que
      `seleccion()` se invoca de forma síncrona inmediatamente después de `llenarGrilla`. El enfoque de la
      Tarea 2 (forzar materialización del nodo antes de `.select()`/`.row().select()`, sin deshabilitar
      `deferRender` globalmente) sigue siendo el correcto -- no cambia el alcance de proposal.md/specs.

## 2. Implementación del fix

**Cambio de enfoque confirmado por el desarrollador durante la implementación** (ver design.md -
Addendum): `JK3-ADA/Forms/170421183-misTareas/api/cFuncionesGrillas.js` está montado de solo lectura en
este checkout y no hay tool MCP para escribirlo -- el desarrollador confirmó explícitamente no tocarlo.
El fix se hizo en los call sites consumidores (`eventos/170421183-FORM_SCRIPTS.js`), usando el método ya
existente `FuncionesGrillas.llenarGrillaConPost(id, data, onComplete)` para enganchar el marcado de filas
al evento `init` del DataTable en vez de llamarlo de forma síncrona antes de que el `<tr>` exista. Las
subtareas 2.1/2.2 originales (editar `seleccionar`/`seleccion` en `cFuncionesGrillas.js`) quedan
descartadas por este motivo -- no se tocó ese archivo.

**Corrección post-verificación manual** (ver design.md - Addendum 2): el primer intento (solo
`llenarGrillaConPost`) no resolvió el error -- el desarrollador lo probó contra la instancia real y
siguió fallando. La causa raíz real (confirmada contra el código real del servidor, distinto del
checkout local de `cFuncionesGrillas.js`) es que `grillaSelEtiqueta`/`grillaSelEtiquetasFiltro` tienen
paginación activa (`data-PAGINADO="0"` → `paging: true`) + `deferRender: true` -- una etiqueta en un
índice más allá de la primera página nunca llega a tener `<tr>`, sin importar el timing. El fix final
agrega, en `cargarGrillaSelEtiqueta`/`cargarGrillaSelEtiquetasFiltro`, forzar
`$('#<id>').data('paginado', '1')` antes de recargar, para desactivar la paginación de estos dos
pickers puntuales. Pendiente de una nueva verificación manual (Tarea 4).

- [x] 2.1~2.2 (descartadas, ver nota de arriba) -- en su lugar: editados
      `cargarGrillaSelEtiqueta` y `cargarGrillaSelEtiquetasFiltro` en
      `eventos/170421183-FORM_SCRIPTS.js` para usar `FuncionesGrillas.llenarGrillaConPost(id, filas,
      onComplete)` en vez de `FuncionesGrillas.llenarGrilla(id, filas)` seguido de la llamada síncrona a
      `marcarFilasSeleccionadasGrilla`, moviendo esa llamada al callback `onComplete` (que
      `cFuncionesGrillas.js` ya engancha al evento `init` del DataTable, sin modificar ese archivo).
- [x] 2.3 Confirmado por lectura de código: `llenarGrillaConPost` delega en `recargarGrilla`, que arma el
      mismo `datatableOptions.select` (`modoMultiseleccion`) y dispara `onComplete` recién en el evento
      `init` -- ya con los nodos materializados, `FuncionesGrillas.seleccion(idx, id, true, false)` (usada
      dentro de `marcarFilasSeleccionadasGrilla`) deja la fila reflejada en `seleccionado(id)` y marcada
      visualmente (mismo camino de código que la selección manual, que ya hacía esto bien). Pendiente de
      confirmación visual real en la Tarea 4 (verificación manual).
- [x] 2.4 No se tocó `cFuncionesGrillas.js` en absoluto (ver nota de arriba) -- `dtTmp.on('select', ...)`/
      `on('deselect', ...)` y `eventoSeleccion[id]` quedan exactamente iguales a antes del fix. La
      selección manual (click) no tiene ningún cambio de comportamiento.
- [x] 2.5 No aplica: no se reemplazó código viejo en `cFuncionesGrillas.js` (no se tocó). El cambio en
      `FORM_SCRIPTS.js` se documentó con comentarios `// ba-fix-seleccion-programada-grillas-datatables
      (JKmate #6781): ...` en los dos call sites modificados, siguiendo el mismo formato de nota que usa
      el resto del archivo (ver comentarios `ba-etiquetas-mistareas-catalogo-global` ya existentes).
- [x] 2.6 Confirmado (de la forma más directa posible): `cFuncionesGrillas.js` (carpeta `api/`) es de
      solo lectura en este checkout -- no se puede editar ni con herramientas de archivo ni con ninguna
      tool MCP encontrada. El `AGENTS.md` del formulario no menciona `api/` explícitamente (solo cubre
      `form.json`/`form.html`/`eventos/`), confirmando la ambigüedad que esta tarea anticipaba. El fix
      quedó, por esta razón, en `eventos/170421183-FORM_SCRIPTS.js` (edición directa de evento ya
      existente, sin paso de compilación según `AGENTS.md` -- ver Tarea 3/4 para verificación).

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/misTareas.spec.js` (ya existía un spec para este formulario), agregado el
      test `'reabrir el picker de etiquetas de una tarea con etiquetas ya asociadas las muestra marcadas,
      sin error de consola'` (dentro del `describe` de etiquetas 1-a-muchas): crea una tarea con 2
      etiquetas, reabre su modal de edición, abre el picker (`grillaSelEtiqueta`) y confirma que ambas
      filas quedan con la clase `selected` de DataTables, capturando `console`/`pageerror` durante la
      apertura y afirmando que no hay ninguno. Corrido contra la instancia real: falla en
      `ubicarTarjetaPorNombreComoAdmin` (la card recién creada no aparece a tiempo en el kanban) --
      **confirmado que es un flakiness preexistente del entorno, no de este fix**: un test ya existente
      y sin tocar del mismo `describe` (`'editar una tarea y agregar una tercera etiqueta...'`) falla
      con el mismo error exacto al correrlo de forma aislada. El desarrollador decidió no bloquear este
      change por eso -- la verificación real quedó en la Tarea 4 (manual, vía Claude in Chrome contra la
      instancia real).

## 4. Verificación manual

- [x] 4.1 Verificado -- **excepción puntual**: el desarrollador pidió explícitamente usar Claude in
      Chrome para esta verificación (contradice la convención general del repo de no usar browser
      automation, pero fue una indicación directa y explícita para este caso puntual). Contra la
      instancia real (`http://telemedicina.jakemate.net:19090`, usuario USUARIOPRO), se reabrió el modal
      de edición de la tarea #D-5856 ("prueba 1", con etiquetas `asdasdasd` y `test2` ya asociadas) y se
      abrió el picker de etiquetas (38 etiquetas en catálogo, picker con paginación antes activa):
      ambas filas aparecieron marcadas (checkbox tildado + fila resaltada en azul, clase `selected` de
      DataTables) y la consola del navegador no mostró ningún error (solo logs normales `console.log`
      del handler `select`/`deselect` ya existente). Esto fue DESPUÉS de detectar y corregir un problema
      de entorno adicional: las ediciones a `eventos/170421183-FORM_SCRIPTS.js` vía VFS no llegaban al
      servidor real hasta llamar a `compilar_y_previsualizar(170421183)` -- contradice lo que dice
      `AGENTS.md` del formulario sobre que los archivos de `eventos/` no necesitan compilación; marcado
      como hallazgo a confirmar con el desarrollador (ver resumen final).
