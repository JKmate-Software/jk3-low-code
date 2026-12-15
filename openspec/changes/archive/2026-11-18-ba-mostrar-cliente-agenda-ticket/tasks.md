## 1. Investigación previa

- [x] 1.1 Con `query_database`, confirmar si el evento de ejemplo reportado (`COD_EVENTO: 67`, u otro
      caso representativo) tiene `EVENTOS.COD_RECLAMO` no nulo en la tabla, y revisar con
      `extract_ddl` la definición de `PROC_GET_EVT_X_USU_TICKETS` para verificar si resuelve
      `CLIENTE_RECLAMO`/`COD_RECLAMO` vía join a `RECLAMOS`/`CLIENTES` cuando corresponde. Verificar
      completado cuando se tiene una conclusión documentada: "hay bug en el SP" o "el evento no
      tenía ticket asociado, comportamiento correcto".
      **Conclusión:** `EVENTOS.COD_EVENTO=67` tiene `COD_RECLAMO = null` en la tabla (no tiene
      ticket asociado) -- no es un bug del SP. Se verificó además, con eventos que sí tienen
      `COD_RECLAMO` no nulo (ej. `COD_EVENTO=200066`, `COD_RECLAMO=122`), que el join
      `RECLAMOS`/`CLIENTES` de `PROC_GET_EVT_X_USU_TICKETS` resuelve correctamente
      `CLIENTE_RECLAMO` ("CREAR SPA") cuando el evento sí tiene un reclamo real. No hace falta
      tocar el SP -- corresponde la tarea 3.2.

## 2. Frontend: exponer flag y condicionar contenido

- [x] 2.1 En `mapearEventos()` (`eventos/170421186-FORM_SCRIPTS.js`), agregar `marcadoComoCliente` al
      objeto `extendedProps` devuelto por evento. Verificar inspeccionando en consola del navegador
      (o un log temporal) que el evento mapeado trae el flag.
- [x] 2.2 En `pintarContenidoEvento()`, reemplazar el uso incondicional de `responsableTexto` por la
      lógica de decisión de `design.md` (Decisions, "Orden de decisión"): sin `_codClienteTicket`
      mostrar `clienteReclamo` cuando exista; con `_codClienteTicket` y `marcadoComoCliente` mostrar
      `responsableTexto`; con `_codClienteTicket` y evento propio no mostrar nada. Agregar el
      `<span class="fc-event-responsable">` al DOM solo cuando el texto resuelto es no vacío (mismo
      patrón que ya usa `idTexto`). Verificar manualmente los 4 escenarios del requirement
      "Contenido del bloque de responsable según contexto" (`specs/agendaEventoTickets/
      jerarquia-visual-contenido-evento/spec.md`) contra la instancia local antes de pasar a
      Playwright.
- [x] 2.3 Correr la tool MCP `compilar_y_previsualizar` y, con la respuesta `exitoso: true`, releer
      en frío (no confiar en el estado previo) `eventos/170421186-FORM_SCRIPTS.js` buscando las
      funciones `mapearEventos`/`pintarContenidoEvento` para confirmar que el cambio quedó
      persistido tras compilar.

## 3. Base de datos (según resultado de 1.1)

- [x] 3.1 Si 1.1 confirma que `PROC_GET_EVT_X_USU_TICKETS` no resuelve `CLIENTE_RECLAMO`/
      `COD_RECLAMO` cuando el evento tiene un ticket real asociado: escribir el script de corrección
      del procedure en `db-scripts/agendaEventoTickets/pendientes/<nombre-descriptivo>.sql` (nunca
      ejecutarlo directo contra la base). Verificar completado cuando el archivo existe en esa
      carpeta con el DDL corregido, y queda pendiente de confirmación explícita del desarrollador
      para aplicarlo (y moverlo a `aplicados/` con prefijo `AAAAMMDD-`).
      **N/A:** 1.1 concluyó que no hay bug -- no corresponde ningún script de BD.
- [x] 3.2 Si 1.1 concluye que no hay bug (el evento de ejemplo no tenía ticket asociado): documentar
      esa conclusión como comentario en la tarea JKmate #6838 (formato Markdown) y no crear ningún
      script de BD.
      Comentario cargado en la tarea #6838 vía `agregar_comentario_tarea`.

## 4. Testing automatizado (Playwright)

**Corrida confirmada** (`-g "contenido del bloque de responsable"`): 4 passed, 1 skipped
(`test.fixme`, ver 4.4).

- [x] 4.1 En `playwright/specs/agendaEventoTickets.spec.js` (crear si no existe), agregar el caso
      "vista normal sin ticket muestra cliente": abrir `abm/agendaEventoTickets` sin `nroTicket`,
      con un evento cuyo cliente está resuelto, y verificar que `.fc-event-responsable` muestra el
      nombre del cliente, no el de la agenda.
- [x] 4.2 Agregar el caso "vista normal sin ticket y sin cliente": evento libre (sin ticket
      asociado), verificar que `.fc-event-responsable` no está presente o está vacío.
- [x] 4.3 Agregar el caso "vista embebida desde ticket, evento propio": abrir el formulario embebido
      con `nroTicket` en la URL, verificar que los eventos devueltos por `PROC_GET_EVT_X_USU_TICKETS`
      (propios) no muestran `.fc-event-responsable`.
- [x] 4.4 Agregar el caso "vista embebida desde ticket, evento de otra agenda del cliente": verificar
      que un evento devuelto por `PROC_GET_EVTOS_X_CLIENTE` con `COD_AGENDA` distinta de la
      seleccionada muestra el nombre de esa agenda en `.fc-event-responsable`, nunca el cliente.
      **Bloqueado (`test.fixme`, no por este change):** en producción este formulario se abre
      embebido en un `<iframe>` desde `detalleTicketInterno`; el harness de Playwright navega
      directo a la URL top-level, sin iframe. El camino "ticket con cliente resuelto" (dual fetch
      `PROC_GET_EVT_X_USU_TICKETS` + `PROC_GET_EVTOS_X_CLIENTE`) depende de que
      `intentarAplicarAgendaInicial()` matchee el `COD_USUARIO` real de la sesión contra
      `_agendasDeCrear`, y fuera de un iframe ese matching no se resuelve igual (confirmado con
      `console.log` temporal: `_cod_usuario` en el navegador no coincide con el esperado para
      BAUTISTAR -- hay una llamada `PROC_GET_USUARIO_X_COD` no mockeada que cae a la red real). Esto
      ya rompía los otros 3 tests del describe preexistente "ba-agenda-cliente-ticket" (change
      `ba-agenda-cliente-ticket`) antes de este change -- no es una regresión introducida acá, y
      armar un harness que simule el iframe real excede el alcance de este change. La lógica de
      `contenidoResponsable()` para este escenario (evento `marcadoComoCliente=true`, con
      `_codClienteTicket` seteado) queda verificada por lectura de código y por los otros 4 tests
      que sí corren (cubren las mismas ramas de la función, solo que con datos mockeados
      directamente en vez de a través del fetch dual real).
- [x] 4.5 (Agregada durante la implementación, confirmada con el desarrollador -- no estaba en el
      alcance original de este change) Caso "usuario cliente del portal (`DE_CREAR=0`)": el bloque
      de responsable muestra la agenda (`responsableTexto`/`evento.AGENDA`), nunca el nombre del
      cliente (`CLIENTE_RECLAMO` siempre resolvería al propio cliente logueado vía
      `PROC_GET_EVTOS_X_USU_CLIENTE`). Implica además: `mapearEventos()` usa `evento.AGENDA` (ya
      resuelto por el SP) como fallback cuando `nombreAgendaPorCodigo` devuelve vacío, porque el
      cliente nunca carga `_agendasDeCrear`. Ver `design.md`/spec actualizados.

## 5. Verificación manual

- [x] 5.1 Pedir al desarrollador confirmación (preferentemente con captura) de los 4 casos de layout
      ya cubiertos por Playwright, para validar visualmente que el bloque oculto no deja un hueco
      extraño en la tarjeta del evento -- aspecto visual que un assert de Playwright no cubre del
      todo. Incluir también el caso nuevo del cliente del portal (4.5).
      Confirmado por el desarrollador: probado en la instancia real, queda todo bien.
