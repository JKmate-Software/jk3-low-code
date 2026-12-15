## Context

`abm/agendaEventoTickets` (ID 170421186) ya resuelve el origen del evento por querystring
(`nroTicket` → `codReclamo`, `nroTarea` → `codAsignacionJk3Tarea`, ver
`agendaEventoTickets/soporte-eventos-tarea`) y ya llama, en `iniciarAgendaEventoTickets`
(`eventos/170421186-FORM_SCRIPTS.js`), tanto a `PROC_GET_INFO_TICKET_PORTAL` (caso ticket) como a
`GET_ASIGNACION_DESARROLLADORES` (caso tarea) — hoy solo para armar `asuntoTicket`/`asuntoTarea`,
que precargan `#txtEvento` (nombre del evento) en `abrirModalNuevoEvento`. Ninguna de las dos
llamadas toca hoy `#txtDescripcion` ni `#ddlAgendaPrincipal` (la agenda principal del modal, que
determina a quién queda asignado el evento — cada `<option>` trae `data-usuario` con el
`COD_USUARIO` de esa agenda, poblado en `cargarAgendasDeCrear`). Ver proposal.md - Why / What
Changes.

Hallazgo clave de esta investigación: `COD_DESARROLLADOR` (tabla `DESARROLLADORES`, lo que
devuelve `GET_ASIGNACION_DESARROLLADORES`) y `COD_USUARIO` (tabla `USUARIOS`, el dominio que usan
las agendas) son IDs de tablas distintas sin relación 1:1 por valor — confirmado contra la base:
BAUTISTAR es `COD_DESARROLLADOR=170421` pero `COD_USUARIO=34`. El único vínculo existente entre
ambas tablas es la columna `USUARIOS.COD_DESARROLLADOR` (nullable, no todo desarrollador tiene un
usuario asociado). `PROC_GET_INFO_TICKET_PORTAL.COD_USUARIO_ASIGNADO` sí es directamente un
`COD_USUARIO` (viene de `DET_RECLAMOS_CLIENTES.COD_USUARIO_DESTINO` → `USUARIOS`), sin este
problema.

## Goals / Non-Goals

**Goals:**
- Resolver, para ambos orígenes (ticket y tarea), un `COD_USUARIO` candidato para preseleccionar
  `#ddlAgendaPrincipal`, reusando las dos llamadas a webservice que el formulario ya hace al cargar.
- Mantener intacto el fallback existente a `window._cod_agenda_seleccionada` (agenda propia del
  usuario logueado) en todos los casos donde no hay un `COD_USUARIO` candidato o no tiene agenda.

**Non-Goals:**
- No se toca `misTareas`/`COD_DESARROLLADOR_RESP` (fuera de alcance, ver proposal.md - What
  Changes).
- No se agrega ninguna UI nueva para mostrar explícitamente "agenda sugerida por X" — la
  preselección es silenciosa, igual que el fallback actual.
- No se resuelve el caso general de "un desarrollador sin usuario asociado" más allá de no romper
  nada (cae al fallback existente) — no se crea un usuario ni se fuerza la relación.

## Decisions

### Resolver COD_USUARIO del desarrollador agregando un campo de salida a GET_ASIGNACION_DESARROLLADORES

Se agrega `COD_USUARIO` como campo de salida nuevo de `GET_ASIGNACION_DESARROLLADORES`, vía
`LEFT JOIN USUARIOS U ON U.COD_DESARROLLADOR = A.COD_DESARROLLADOR` (alias `A` ya usado en el SP
para `ASIGNACION_JK3`).

Alternativas consideradas:
- **Nuevo webservice/SP dedicado** (ej. `PROC_GET_USUARIO_X_DESARROLLADOR`) que reciba
  `COD_DESARROLLADOR` y devuelva `COD_USUARIO`: evita tocar un SP con 4 consumidores existentes,
  pero agrega una llamada de red extra en serie (primero resolver `COD_DESARROLLADOR` de la tarea,
  después resolver `COD_USUARIO`) para un dato que el SP ya consultado puede traer en la misma
  vuelta. Se descarta por latencia/complejidad innecesaria frente al riesgo real de la alternativa
  elegida (agregar un campo de salida es BAJO riesgo, ver proposal.md - Impact).
- **Resolver el join del lado del cliente JS** (traer todos los `COD_USUARIO`/`COD_DESARROLLADOR`
  y cruzar en JavaScript): requeriría un webservice nuevo igual (no hay uno que liste
  `USUARIOS.COD_DESARROLLADOR` hoy) y mueve lógica de datos al cliente sin necesidad. Se descarta.

### La preselección se hace una sola vez, al cargar la página, sobre `#panelAgendas` — no en `abrirModalNuevoEvento`

Primer diseño (descartado tras probar en vivo): calcular un `codAgendaPreseleccionada` dentro de
`abrirModalNuevoEvento` y pisar `$('#ddlAgendaPrincipal')` con ese valor en el momento de abrir el
modal. Es innecesario: `#ddlAgendaPrincipal` ya lee `window._cod_agenda_seleccionada` como fallback
(línea existente, sin tocar), y ese mismo valor es el que determina qué agenda se ve seleccionada en
`#panelAgendas`/`GRIDAGENDAS` y qué eventos carga el calendario principal (`cargarEventos`/
`obtenerEventos`). Si en vez de tocar el modal se cambia **qué fila se preselecciona en
`#panelAgendas` al cargar la página**, `window._cod_agenda_seleccionada` ya queda seteado
correctamente y el modal hereda el valor correcto sin ningún cómputo propio — el mismo mecanismo que
ya usaba el formulario antes de este change, solo que ahora el candidato a preseleccionar no es
siempre la agenda propia del usuario logueado.

Esto también evita duplicar la fuente de verdad de "qué agenda está activa": con el primer diseño,
`#panelAgendas` y `#ddlAgendaPrincipal` podían mostrar selecciones distintas (uno con la agenda
propia, el otro con la del responsable) al mismo tiempo, algo confuso que el desarrollador señaló
explícitamente al revisar la implementación.

### Búsqueda de la agenda candidata por `COD_USUARIO`, con `agendaPorCodUsuario`

`#panelAgendas` selecciona filas de `GRIDAGENDAS` (identificadas por `COD_AGENDA_EVENTO`), no
usuarios directamente. Para encontrar "la agenda del usuario X" hace falta recorrer `_agendasDeCrear`
buscando `COD_USUARIO === X`. Se centraliza en `agendaPorCodUsuario(codUsuario)`, que devuelve el
objeto de agenda completo (o `undefined`) — reusable para el caso ticket y el caso tarea.

La función que aplica la selección inicial (ver más abajo) intenta primero
`agendaPorCodUsuario(codUsuarioResponsableTicket || codUsuarioDesarrolladorTarea)` y, si no hay
match, cae a `agendaPorCodUsuario(_cod_usuario)` (la agenda propia, comportamiento preexistente) —
sin agregar ninguna rama de error visible al usuario si ninguna de las dos tiene match (ver specs:
"sin error visible para el usuario").

### Sincronización explícita entre la carga de agendas y la resolución del origen

Antes de este change, la selección de la agenda propia solo dependía de `cargarAgendasDeCrear`
(con un `setTimeout` de 300ms ya existente, para darle tiempo a DataTables a terminar de dibujar
antes de seleccionar una fila). Ahora la selección también depende de `PROC_GET_INFO_TICKET_PORTAL`/
`GET_ASIGNACION_DESARROLLADORES` -- dos llamadas async independientes que compiten con la carga de
agendas. Sin sincronizarlas, `cargarAgendasDeCrear` podía terminar primero y seleccionar la agenda
propia antes de que el origen resolviera, mostrando un "salto" visible de agenda propia a agenda del
responsable si el origen tardaba más (confirmado como el bug real reportado por el desarrollador:
`PROC_GET_INFO_TICKET_PORTAL` hace más joins que `PROC_GET_AGENDA_EVENT_DE_CREAR` y puede resolver
después).

Se agrega un contador simple `_origenesPendientes` (incrementado por cada uno de `nroTicket`/
`nroTarea` presente en el querystring) y un flag `_agendasListas`. Cada callback relevante
(`cargarAgendasDeCrear`, y los de `PROC_GET_INFO_TICKET_PORTAL`/`GET_ASIGNACION_DESARROLLADORES`,
tanto éxito como error) llama a una función común `intentarAplicarAgendaInicial()` que solo aplica
la selección cuando `_agendasListas` es `true` y `_origenesPendientes` llegó a 0 -- con un flag
`_agendaInicialAplicada` para que se aplique una sola vez. Si `nroTicket`/`nroTarea` no están
presentes, `_origenesPendientes` arranca en 0 y la selección se aplica apenas cargan las agendas,
igual que antes de este change.

## Risks / Trade-offs

- **Carrera entre la carga de agendas y la apertura del modal**: si el usuario crea un evento
  haciendo click en el calendario antes de que `cargarAgendasDeCrear` haya resuelto
  `_agendasDeCrear`, `agendaPorCodUsuario` no encuentra nada todavía y cae al fallback existente
  (que también depende de `_agendasDeCrear`/`window._cod_agenda_seleccionada`, ya con esta misma
  limitación hoy) → sin regresión nueva, mismo comportamiento que ya tiene el formulario.
- **Campo de salida nuevo en un SP con 4 consumidores** (`abm/agendaEventoTickets`,
  `abm/control_horarios_desarrolladores`, `abm/detalleTicketInterno`, `abm/misTareas`, ver
  proposal.md - Impact) → riesgo BAJO (agregar columna no rompe lectura por nombre ni
  posicional de los campos existentes), pero igual requiere recompilar/revisar esos formularios
  si su código JS arma el payload leyendo el dataset por posición en vez de por nombre de campo
  (no relevado en este change, fuera de alcance tocarlos).
- **Desarrollador sin usuario vinculado** (no todo `COD_DESARROLLADOR` tiene fila en `USUARIOS`) →
  mitigado por diseño: `COD_USUARIO` nulo en ese caso, `agendaPorCodUsuario(null)` no encuentra
  match, fallback al comportamiento existente (ver specs: "Desarrollador de la tarea sin usuario
  vinculado").
