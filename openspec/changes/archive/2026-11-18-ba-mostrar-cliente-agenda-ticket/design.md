## Context

Ver proposal.md - Why. El dato `marcadoComoCliente` ya existe como variable local dentro de
`mapearEventos()` (`eventos/170421186-FORM_SCRIPTS.js`, línea ~130) pero no se expone en
`extendedProps`; `pintarContenidoEvento()` (línea ~681-702) solo tiene acceso hoy a `idTexto`,
`responsableTexto`, `descripcionTexto`. El cliente del evento (`clienteReclamo`) ya se expone en
`extendedProps` pero no se usa en `pintarContenidoEvento()`.

No se confirmó todavía si el bug de `CLIENTE_RECLAMO`/`COD_RECLAMO` en `null` es realmente un bug
del SP `PROC_GET_EVT_X_USU_TICKETS` o si el evento de ejemplo reportado (`COD_EVENTO: 67`,
`COD_RECLAMO: null`) simplemente no tiene ticket asociado (en cuyo caso el comportamiento actual es
correcto). Esto se investiga como primera tarea de implementación, antes de decidir si hace falta
tocar el SP.

## Goals / Non-Goals

**Goals:**
- Decidir cómo propagar `marcadoComoCliente` desde `mapearEventos()` hasta `pintarContenidoEvento()`
  sin romper el contrato de `extendedProps` que ya consume `abrirModalEditarEvento()` (ver
  `agendaEventoTickets/cliente-visible-modal-detalle-evento`).
- Fijar el orden de prioridad para decidir qué mostrar en el bloque de responsable.

**Non-Goals:**
- No se rediseña el layout/estructura de `fc-content-fila-superior` (badge + hora) -- eso ya está
  resuelto por `agendaEventoTickets/jerarquia-visual-contenido-evento` y no cambia.
- No se toca la lógica de color de `mapearEventos()` (`COLOR_EVENTO_CLIENTE` / `COLOR_EVENTO_TAREA` /
  `COLOR_EVENTO_DEFAULT`), que ya usa el mismo flag `marcadoComoCliente` internamente.

## Decisions

**Exponer `marcadoComoCliente` en `extendedProps` en vez de recalcularlo en `pintarContenidoEvento`.**
`pintarContenidoEvento()` solo recibe `info.event` (con su `extendedProps`), no el objeto crudo del
webservice ni `window._cod_agenda_seleccionada` en el momento del fetch original -- recalcular ahí
sería redundante y podría desincronizarse si la agenda seleccionada cambia entre el fetch y el
render. Exponer el flag ya calculado en `mapearEventos()` es la fuente de verdad única.

**Lógica de decisión en `pintarContenidoEvento()` como una función pura `contenidoResponsable(extendedProps)`.**
Alternativa descartada: ensuciar `mapearEventos()` para que ya arme el texto final (ej. agregar un
`responsableMostrar` ya resuelto). Se descarta porque `mapearEventos()` no sabe en qué contexto va a
renderizarse el evento (eso lo determina `_codClienteTicket`, una variable de closure del scope de
`iniciarAgendaEventoTickets()`, no de `mapearEventos()`) -- mezclar esa decisión ahí acoplaría una
función de mapeo de datos con una variable de presentación. Mantener la decisión en
`pintarContenidoEvento()` (que sí tiene acceso a `_codClienteTicket` vía closure) separa
responsabilidades: `mapearEventos` resuelve datos, `pintarContenidoEvento` resuelve presentación.

**Orden de decisión (replica el Requirement: Contenido del bloque de responsable según contexto):**
0. Si `_es_cliente` (usuario del portal, `DE_CREAR == 0`) → mostrar `responsableTexto` (nombre de
   agenda), nunca `clienteReclamo`. El reemplazo de nombre de agenda por nombre de cliente solo
   tiene sentido para el operador interno (`DE_CREAR == 1`): para el propio cliente,
   `clienteReclamo` resuelto por `PROC_GET_EVTOS_X_USU_CLIENTE` es siempre su propio nombre
   (redundante), pero la agenda sigue distinguiendo entre las varias agendas de su propia cuenta.
1. Si `!_codClienteTicket` → mostrar `clienteReclamo` (o vacío si no hay).
2. Si `_codClienteTicket` y `marcadoComoCliente` → mostrar `responsableTexto`.
3. Si `_codClienteTicket` y `!marcadoComoCliente` → vacío.

**Bloque vacío se oculta, no se renderiza como `<span>` sin texto.** Para que no quede un hueco visual
cuando no hay contenido, `pintarContenidoEvento()` solo hace `.appendTo($filaResponsable...)` -- en
realidad, solo agrega el `<span class="fc-event-responsable">` al DOM cuando el texto resuelto es no
vacío (mismo patrón que ya usa para `idTexto` en la fila superior, línea ~691: `if (idTexto) { ... }`).

**Investigación del bug de `CLIENTE_RECLAMO` null es una tarea previa a decidir si se toca el SP.**
No se asume de antemano que `PROC_GET_EVT_X_USU_TICKETS` tiene un bug -- se verifica primero contra
el caso reportado (`COD_EVENTO: 67`) si ese evento realmente tiene un `COD_RECLAMO` no nulo en la
tabla `EVENTOS`. Si el evento no tiene ticket asociado, no hay nada que corregir (comportamiento ya
correcto) y esa parte del change se cierra sin tocar el SP.

## Risks / Trade-offs

- [Falso positivo en el bug reportado] → si al investigar se confirma que el evento de ejemplo no
  tiene ticket asociado, no se modifica ningún SP; se documenta la conclusión en el comentario de la
  tarea JKmate #6838 y se cierra ese objetivo sin cambios de BD.
- [Dato de cliente desactualizado si el ticket cambia de cliente después de creado el evento] →
  mismo comportamiento que ya documenta `agendaEventoTickets/cliente-visible-modal-detalle-evento`
  (se resuelve en el momento de la consulta, no se guarda un valor fijo en el evento) -- no es un
  riesgo nuevo introducido por este change.
- [Confundir "sin cliente" con "cliente vacío por error"] → al ocultar el bloque cuando no hay
  `clienteReclamo`, un evento libre (sin ticket) se ve igual que un evento cuyo cliente falló en
  resolverse. Mitigación: la tarea de investigación del SP reduce la probabilidad de este segundo
  caso; no se agrega manejo de error adicional porque el webservice ya reporta error a nivel de toda
  la llamada (`alFallar`), no por evento individual.
