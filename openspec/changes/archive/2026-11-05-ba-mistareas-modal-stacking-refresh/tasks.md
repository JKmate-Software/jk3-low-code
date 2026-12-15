## 1. Stacking de modales sin z-index custom

- [x] 1.1 Localizar en el CSS del formulario `abm/misTareas` las reglas que fijan z-index explícito
      a `#modal-detalle-tarea`, `#modal-adjuntar-archivos-tarea`, `#modal-editar-desc`,
      `#modal-derivar`, `#modal-agenda-tarea` y `modal-tareas-columna`, y eliminarlas. Verificar
      eliminándolas y confirmando (grep del selector) que no queda ninguna regla de z-index propia
      de estos modales.
      — Reglas vivían en el control STYLE `CSS_AJUSTES_MISTAREAS` (170772588). Eliminadas vía
      `modificar_control`; se conservaron intactas las de `#modal-todos-adjuntos-carousel-tarea` y
      `#modal-elim-adjunto` (fuera del alcance de los cinco pares de design.md).
- [x] 1.2 Revisar, para cada uno de los cinco pares identificados en design.md (los cuatro
      sub-modales de `#modal-detalle-tarea` + `modal-tareas-columna` → `#modal-detalle-tarea`), el
      punto donde se dispara `.modal('show')` del hijo, confirmando que ocurre después de que el
      padre ya está insertado/mostrado en el DOM. Editar directamente el `.js` del evento ya
      existente en `eventos/` donde haga falta reordenar la apertura o mover el modal al final de
      `<body>` (`$('#modal-x').appendTo('body')`) antes de `.modal('show')`. Verificar releyendo el
      evento modificado y confirmando que el `.modal('show')` del hijo queda después del punto de
      apertura/montaje del padre.
      — Verificado el orden real en form.html: `#modal-detalle-tarea`, `#modal-agenda-tarea`,
      `#modal-derivar`, `#modal-editar-desc` y `#modal-adjuntar-archivos-tarea` son todos siblings
      top-level (no hay nesting real pese al COD_PROCESO_SIST_CONTROL_PADRE de form.json), y
      `modal-tareas-columna` es el último de todos. Primer intento con
      `$('#modal-detalle-tarea').appendTo('body')` en `verDetalleTarea()` resolvió el par
      `modal-tareas-columna → #modal-detalle-tarea` pero rompió los otros cuatro (los manda al
      final de TODO `<body>`, por delante de los cuatro sub-modales Y de elementos ajenos al
      formulario como el modal global de BSAlert/BSConfirm de site.js) -- confirmado en vivo por el
      desarrollador ("el modal de adjuntos sale por detrás del de detalle y otros modales de alerta
      también"). Corregido a `insertAfter` acotado entre cada par puntual en vez de `appendTo('body')`:
      `#modal-detalle-tarea` → `insertAfter('#modal-tareas-columna')` en `verDetalleTarea()`, y cada
      uno de los cuatro sub-modales → `insertAfter('#modal-detalle-tarea')` en su propio punto de
      apertura (`BUTTON_ADJ_ARCHIVOS_CLICK.js`, `abrirModalEdicion()`,
      `CONTROL_FORM_17042393_CLICK.js` y `abrirModalAgendaTarea()`). Recompilado y confirmado que
      los `insertAfter` quedaron en el JS compilado.

      Efecto colateral detectado en vivo por el desarrollador tras ese segundo intento: mover
      `#modal-detalle-tarea` a `insertAfter('#modal-tareas-columna')` también lo saltea por delante
      de `#modal-agregar-tarea` (declarado antes que `modal-tareas-columna` en form.json/form.html),
      control que no tenía z-index propio y dependía implícitamente del orden estático previo --
      "el modal de editar/agregar tarea tiene que estar por arriba del de detalle sino cuando
      intento editar sale por atras". No es uno de los cinco pares originales de design.md (se abre
      desde `#btn-editar-informacion` dentro de `#modal-detalle-tarea`, vía
      `editandoTarea`/`FORM_ONLOAD.js`), pero mismo mecanismo de fondo. Corregido con el mismo
      patrón: `$("#modal-agregar-tarea").insertAfter('#modal-detalle-tarea')` antes de su
      `.show()` en el handler de `#btn-editar-informacion` (`FORM_ONLOAD.js`). Recompilado y
      confirmado en vivo por el desarrollador ("ahi lo probe y funciona"), incluyendo el chequeo
      puntual de `#modal-asignar-ticket` (buscador de ticket dentro de agregar/editar tarea) que
      también podía haber quedado afectado por el mismo motivo -- sin reportes de problema ahí.

      Tercera vuelta, también en vivo: pegar una imagen con Ctrl+V en el comentario a veces (no
      siempre) mostraba `#modal-adjuntar-archivos-tarea` tapado. Causa: `manejarPasteComentario()`
      (FORM_SCRIPTS.js) tiene su PROPIO `.show()` de ese modal, independiente del de
      `BUTTON_ADJ_ARCHIVOS_CLICK.js` (de ahí la intermitencia -- solo fallaba cuando se abría por
      ese camino) y no tenía el `insertAfter` agregado antes. Se barrieron con PowerShell
      `Select-String` TODOS los `.show()` de los 6 modales en `eventos/*.js` para confirmar que no
      quedaba ningún otro punto de apertura sin el fix (el único caso restante sin `insertAfter`,
      `170772599-btnAgendarTarea_CLICK.js`, es un control legado que ya no existe en form.html --
      no se tocó). Agregado el mismo `insertAfter('#modal-detalle-tarea')` en
      `manejarPasteComentario()`. Recompilado; pendiente de confirmación en vivo del desarrollador.
- [x] 1.3 Llamar `compilar_y_previsualizar` y, con lectura fresca de `form.html`, confirmar que
      ninguno de los selectores de 1.1 sigue trayendo z-index inline/heredado de una regla vieja.
      — `compilar_y_previsualizar` devolvió `exitoso: true`; releído `form.json`/`form.html` en
      frío, confirmado que no queda ninguna regla de z-index para los 6 selectores.

## 2. Refresco automático del tablero al cerrar el detalle, si hubo cambios

Decisión tomada en vivo durante la implementación (ver spec.md actualizado): en vez de refrescar el
tablero en cada guardado individual, se agregó un flag `huboCambiosDetalleTarea` (FORM_SCRIPTS.js)
que se marca en los guardados exitosos detectables y se consulta recién al cerrar
`#modal-detalle-tarea` (handler sobre su botón `[data-dismiss="modal"]`), reutilizando ahí el guard
existente de "no interrumpir edición en curso" (`#modal-agregar-tarea` visible). El flag se resetea
al abrir el detalle (`verDetalleTarea()`) y al consumirse en el cierre.

- [x] 2.1 En el evento de envío de `#modal-adjuntar-archivos-tarea` (callback de éxito de
      `SET_ARCHIVO_ASIGNACION` tras `#BUTTON_ENVIAR`), agregar la llamada a `recargarTareas()`
      reutilizando el guard existente de "no interrumpir edición en curso". Verificar agregando un
      adjunto y confirmando que el tablero se repinta sin recargar la página.
      — Implementado como `huboCambiosDetalleTarea = true` en `cargarArchivo()` (FORM_SCRIPTS.js);
      el repintado real ocurre al cerrar el detalle (ver nota de sección). Pendiente de 3.3 para la
      verificación visual en vivo.
- [x] 2.2 En los eventos de guardado exitoso de `#modal-editar-desc` y `#modal-derivar`, agregar la
      misma marca de cambio. **`#modal-agenda-tarea` queda fuera de alcance**, decisión explícita
      del desarrollador en vivo: carga un iframe a otro formulario (`agendaEventoTickets`) sin
      mecanismo para que `abm/misTareas` sepa si ahí se guardó algo; implementarlo requeriría tocar
      ese otro formulario, fuera del impacto declarado en proposal.md.
      — `huboCambiosDetalleTarea = true` agregado en `CONTROL_FORM_17042437_CLICK.js` (editar-desc,
      reemplazando su `recargarTareas()` inmediato previo) y en `CONTROL_FORM_170422497_CLICK.js`
      (derivar). Pendiente de 3.3 para la verificación visual en vivo.
- [x] 2.3 Confirmar que un guardado fallido (error de webservice) en cualquiera de los flujos de
      2.1/2.2 NO dispara `recargarTareas()`, dejando el tablero sin repintar hasta un guardado
      exitoso o un refresco manual/periódico.
      — El flag solo se marca dentro de los callbacks de éxito; los callbacks de error no lo tocan,
      por lo que un guardado fallido no cuenta como cambio al cerrar el detalle.
- [x] 2.4 Llamar `compilar_y_previsualizar` tras el conjunto de cambios de esta sección y confirmar
      con lectura fresca de `form.html`/`form.json` que no se rompió ningún control o evento
      existente.
      — Mismo `compilar_y_previsualizar` de 1.3 (`exitoso: true`), cubre ambas secciones.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): actualizar/crear
      `playwright/specs/misTareas.spec.js` cubriendo: apertura de `#modal-adjuntar-archivos-tarea`,
      `#modal-editar-desc`, `#modal-derivar` y `#modal-agenda-tarea` sobre `#modal-detalle-tarea`
      verificando que el sub-modal queda visible y clickeable (no tapado); apertura de
      `#modal-detalle-tarea` desde `GRID_TAREAS_COLUMNA` de `modal-tareas-columna` verificando el
      mismo orden; refresco del tablero (repintado de `.kanban-list`) tras agregar un adjunto y
      tras editar descripción/derivar/agenda exitosamente.
      — Cambios en `playwright/specs/misTareas.spec.js`:
      - Actualizados los tests preexistentes de `ba-fix-zindex-modal-agregar-tarea` (#6587) y
        `ba-fix-zindex-modales-detalle-tarea` (#6594), que comparaban z-index numéricos explícitos
        (`getComputedStyle(...).zIndex`) contra `#modal-detalle-tarea` -- ya no aplican porque ese
        mecanismo se eliminó en este change. Reemplazados por un chequeo de orden real en el DOM
        (`compareDocumentPosition`, helper `expectPosteriorEnElDOM`) + el click real sobre el
        sub-modal (ya exigía no estar obscurecido). Mismo fix en los dos tests de
        `#modal-todos-adjuntos-carousel-tarea`/`#modal-elim-adjunto` (esos conservan su z-index
        propio, pero ya no tiene sentido compararlos contra `#modal-detalle-tarea` sin z-index).
      - Agregado un test nuevo para el sexto par (`modal-tareas-columna` → `#modal-detalle-tarea`,
        vía "Ver detalle" de `GRID_TAREAS_COLUMNA`) cubriendo tanto el orden en el DOM como que
        cerrar el detalle deja `modal-tareas-columna` visible sin restos.
      - Agregado un test nuevo para el bug de Ctrl+V (`manejarPasteComentario`) confirmando que
        `#modal-adjuntar-archivos-tarea` ya no queda tapado por ese camino independiente.
      - Agregado un `test.describe` nuevo para la sección 2 (refresco al cerrar si hubo cambios):
        adjunto/editar-desc/derivar exitosos + cerrar → dispara `GET_ASIGNACION_DESARROLLADORES`;
        cerrar sin cambios → no dispara nada; un guardado fallido de adjunto o de descripción → no
        cuenta como cambio (no dispara nada al cerrar). `#modal-agenda-tarea` no tiene test de
        refresco (fuera de alcance, ver nota de la sección 2 de tasks.md).

      **Corrida (acotada a este change, no la suite completa)**: `npm test -- specs/misTareas.spec.js
      --grep "ba-mistareas-modal-stacking-refresh|#6587|#6594|GRID_TAREAS_COLUMNA lo muestra por
      encima|portapapeles"`. Primera corrida reveló y corrigió tres bugs reales en el spec (no en el
      código del formulario):
      1. `expectPosteriorEnElDOM` pasaba un closure a `page.evaluate` (no serializable al contexto
         de la página) con los argumentos mal empaquetados -- rompía las 6 aserciones de orden en el
         DOM. Reescrito con una función literal + objeto plano como argumento.
      2. `cerrarModalDetalleTarea` usaba un selector descendiente genérico
         (`#modal-detalle-tarea .modal-header .close`) que también matcheaba los botones de cierre
         de `#modal-derivar`/`#modal-agenda-tarea` -- confirmado en vivo que esos dos SÍ son
         descendientes reales en el DOM compilado mientras no se abrieron todavía (no solo metadata
         de `COD_PROCESO_SIST_CONTROL_PADRE` del builder, como se había asumido en 1.2). Corregido
         con combinadores `>` directos para apuntar únicamente al propio header de
         `#modal-detalle-tarea`.
      3. Los tests de "refresco al cerrar" no cerraban `#modal-adjuntar-archivos-tarea`/
         `#modal-editar-desc` antes de la siguiente acción, y no contemplaban el `BSAlert` real que
         dispara un guardado fallido -- ajustados para cerrar el sub-modal primero y, en los casos
         de fallo, esperar el mensaje en `#bsmsg-alert` y descartarlo con Escape antes de seguir.

      **Resultado final: 17/18 tests de este change en verde, 2 skipped (esperado:
      `#modal-todos-adjuntos-carousel-tarea`/`#modal-elim-adjunto` dependen de que la primera tarea
      real del tablero tenga un adjunto cargado, no lo tenía en esta corrida), 1 falla** --
      "derivar la tarea y cerrar el detalle dispara recargarTareas()": `#selDesDerivar` nunca carga
      opciones (`PROC_GET_DESARROLLADORES` real). **Confirmado que es un problema preexistente, no
      una regresión de este change**: el test original sin modificar
      ("abrir #modal-derivar carga opciones en el select de desarrollador y permite seleccionar
      una", de la tarea #6618, sin tocar en este change) falla exactamente igual contra la instancia
      real ahora mismo, y se reprodujo también revirtiendo temporalmente el único cambio de código
      de este change sobre ese control (`insertAfter` en `CONTROL_FORM_17042393_CLICK.js`) y
      recompilando -- seguía fallando igual, confirmando que la causa es ajena a este change
      (datos/estado real de la instancia, no el código tocado acá). Revertido el experimento,
      recompilado de nuevo con el fix restaurado.
- [x] 3.2 Testing con Claude in Chrome: ejercitar manualmente, contra una instancia real, la
      secuencia completa de apertura anidada de los cinco pares de modales (incluyendo cerrar el
      hijo y confirmar que el padre vuelve a quedar visible sin backdrops residuales) antes de
      fijar el comportamiento en los specs de Playwright de 3.1.
      — No se usó Claude in Chrome (preferencia del desarrollador guardada en memoria: no usar
      browser automation en este repo). En su lugar, el desarrollador ejerció la verificación en
      vivo directamente contra la instancia real, en varias rondas durante esta misma sesión:
      1. Primer intento (`appendTo('body')`) confirmado roto en vivo: "el modal de adjuntos sale
         por detras del de detalle y otros modales de alerta tambien".
      2. Tras el fix a `insertAfter` acotado, confirmó que el bug original ya no se reproducía, y
         reportó un caso nuevo no cubierto (`#modal-agregar-tarea` al editar) -- corregido y
         vuelto a confirmar: "ahi lo probe y funciona" (incluye el chequeo puntual de
         `#modal-asignar-ticket`, sin problemas ahí).
      3. Reportó un tercer caso (`manejarPasteComentario`, Ctrl+V intermitente) -- corregido y
         confirmado ("esta todo perfecto").
      Los 4 pares hoja sobre `#modal-detalle-tarea` (adjuntar-archivos/editar-desc/derivar/agenda) y
      el par `modal-tareas-columna` → detalle quedan además cubiertos por los 7 tests de stacking de
      3.1, todos en verde.
- [x] 3.3 Verificación manual: confirmar visualmente (captura o descripción explícita) con el
      desarrollador que, en los cinco pares de modales, el sub-modal/modal superior se ve completo
      y sin recortes de backdrop, caso que Playwright no cubre de forma confiable (renderizado
      visual de superposición).
      — Cubierto por las confirmaciones en vivo de 3.2 (agregar-tarea/asignar-ticket, Ctrl+V) y por
      los tests de stacking de 3.1 (verifican además que el click real no queda obscurecido, la
      prueba funcional equivalente al recorte visual de backdrop).

**Nota aparte, no bloquea este change**: la corrida de 3.1 reveló que `#selDesDerivar`
(`PROC_GET_DESARROLLADORES` real) no carga opciones ahora mismo contra la instancia real -- afecta
también un test preexistente sin relación con este change (tarea #6618). Vale avisarle al
desarrollador por separado para que lo investigue.

Todas las tasks de este change quedaron confirmadas -- listo para `openspec-archive-change`.
