## Context

El mecanismo de notificaciones dirigidas ya existe y es genérico por `COD_USUARIO_DESTINO`/
`COD_CLIENTE_DESTINO`:

- `TIPO_NOTIF_TICKET` (catálogo, `COD_TIPO_NOTIF`): hoy incluye al menos tipo 1 ("mensaje nuevo") y
  tipo 2 ("cambio de estado"); cualquier tipo nuevo se renderiza automáticamente en la campanita
  (`portal_de_tickets/campana-notificaciones`) y en `abm/notificaciones`
  (`notificaciones/grilla-notificaciones-agrupadas`) usando la descripción del catálogo, sin cambio
  de frontend.
- `NOTIF_MENSAJE_TICKET` (tabla): `COD_NOTIF_MENSAJE_TICKET`, `COD_RECLAMO`, `TIPO_NOTIF`,
  `COD_USUARIO_DESTINO`, `COD_CLIENTE_DESTINO`, `COD_MENSAJE_CLIENTE`, `ESTADO_NUEVO`.
- `PROC_INS_NOTIF_MSJ_TICKET` (proc privado de alta, invocado solo por otros SPs dentro de la misma
  transacción): hoy lo invoca únicamente `PROC_GRABAR_EVT_TICKETS` para el tipo "cambio de estado".
- El canal en vivo es `ControlesChat.Send`/`ReSend` sobre `onNotifMsjTicketRecibido_U<COD_USUARIO>`
  (o `_C<COD_CLIENTE>` para clientes) — ya anda para destino usuario interno, no hace falta tocarlo.

La asignación de "a qué usuario/desarrollador le corresponde un ticket" se trackea en
`DET_RECLAMOS_CLIENTES.COD_USUARIO_DESTINO` (la fila más reciente por `FECHA_ORDEN`/
`COD_MENSAJE_CLIENTE`), no en `DET_RECLAMOS_USUARIOS`. El punto de alta real es
`PROC_INS_MEN_TICKET_PORTAL`, invocado desde al menos dos contextos de UI (modal "editar ticket" y
modal "enviar cotización interna"). Ya tiene una rama de "hito de asignación" (mensaje "Ticket
asignado a <alias>" en `DET_RECLAMOS_CLIENTES`/`MENSAJES_CLIENTES`) activa solo cuando
`P_ES_COTIZACION_INTERNA = 0` y el destino nuevo difiere del anterior -- pero no dispara
`PROC_INS_NOTIF_MSJ_TICKET`. La rama de cotización interna (`P_ES_COTIZACION_INTERNA = 1`) hoy no
genera ningún hito de asignación.

Ver `proposal.md` - Why para la motivación y `specs/` para el comportamiento exigido.

## Goals / Non-Goals

**Goals:**
- Agregar dos `TIPO_NOTIF_TICKET` nuevos y disparar `PROC_INS_NOTIF_MSJ_TICKET` para cada uno desde
  su punto de alta real, reusando el 100% del mecanismo de notificación/entrega existente.
- No modificar la firma pública (parámetros de entrada, columnas de `RETURNS`) de ningún procedure
  tocado.

**Non-Goals:**
- No se rediseña el canal de entrega (`ControlesChat`) ni la UI de campanita/grilla de
  notificaciones — ya son genéricos a cualquier `TIPO_NOTIF`.
- No se agrega ninguna preferencia de usuario para silenciar/configurar estos dos tipos de
  notificación (fuera de alcance según `proposal.md`).
- No se resuelve el caso de otros puntos de alta de `DET_RECLAMOS_USUARIOS` más allá de
  `AGREGAR_DET_RECLAMO` si existiera alguno (ver Open Questions).

## Decisions

- **Punto de alta real para "Ticket asignado": `PROC_INS_MEN_TICKET_PORTAL`, no
  `AGREGAR_DET_RECLAMO`**: relevado directamente con el desarrollador a partir de los payloads
  reales de los dos modales que asignan un ticket (editar ticket, enviar cotización interna).
  `AGREGAR_DET_RECLAMO` (candidato original) no recibe ni persiste `COD_USUARIO_DESTINO` en su rama
  `TABLA='USUARIOS'` -- no es el mecanismo de asignación, se descarta.
- **Dos ramas de disparo en el mismo procedure**: la rama existente de "hito de asignación"
  (`P_ES_COTIZACION_INTERNA = 0`) se extiende con el disparo de notificación; se agrega una rama
  nueva equivalente para `P_ES_COTIZACION_INTERNA = 1` (hoy sin hito ni notificación), pedida
  explícitamente por el desarrollador. Ambas comparan contra `P_COD_USUARIO` (autoasignación) antes
  de notificar.
- **Texto personalizado vía `ESTADO_NUEVO` + cambio de frontend**: a diferencia del resto de tipos
  (que se renderizan solo con `DESCRIPCION_TIPO_NOTIF` de catálogo), estos dos tipos necesitan texto
  dinámico con el nombre de quien ejecuta la acción. Se guarda el texto completo en
  `NOTIF_MENSAJE_TICKET.ESTADO_NUEVO` (reusando la columna libre que ya usa el tipo 2) y se extiende
  el JS de `notificaciones/grilla-notificaciones-agrupadas` y
  `portal_de_tickets/campana-notificaciones` para que, para estos dos `TIPO_NOTIF`, usen
  `ESTADO_NUEVO` tal cual en vez de la descripción genérica. Alternativa descartada: dejar el texto
  genérico de catálogo (no cumple el pedido explícito del desarrollador de mostrar quién
  asignó/agendó).
- **Reusar `PROC_INS_NOTIF_MSJ_TICKET` en vez de un proc de alta nuevo**: ya centraliza el INSERT en
  `NOTIF_MENSAJE_TICKET` y es privado (`PRV_`-like por convención de invocación aunque no lleve ese
  prefijo), pensado para ser llamado desde otros SPs en la misma transacción — exactamente el caso
  de uso. Alternativa descartada: un `PROC_INS_` paralelo específico para estos dos tipos, que
  duplicaría lógica sin necesidad (la tabla/columnas ya cubren el caso).
- **Disparar desde el procedure de alta, no desde un trigger `AFTER INSERT`**: `PROC_GRABAR_EVT_TICKETS`
  ya sigue este patrón para "cambio de estado" (dispara en el cuerpo del proc, no vía trigger de
  tabla), y mantenerlo consistente evita dos mecanismos distintos conviviendo sobre la misma tabla
  `EVENTOS`/`NOTIF_MENSAJE_TICKET`. Para `PROC_INS_MEN_TICKET_PORTAL` se sigue el mismo criterio por
  consistencia -- ambas ramas de asignación ya insertan directo en `DET_RECLAMOS_CLIENTES` dentro
  del cuerpo del proc, sin ningún trigger de por medio.
- **Comparación de autonotificación**: "Ticket asignado" compara `P_COD_USUARIO_DESTINO` (el
  parámetro de entrada, no el `V_COD_USUARIO_DESTINO` ya resuelto con el anterior) contra
  `P_COD_USUARIO` (usuario que ejecuta la acción) -- confirmado con el desarrollador a partir de los
  payloads reales de ambos modales. "Evento de ticket agendado" compara el dueño de `COD_AGENDA`
  (resuelto vía `USUARIOS.COD_AGENDA_EVENTO`, ver corrección más abajo) contra un parámetro nuevo
  `P_COD_USUARIO_ACTOR`.
- **[Corrección post-implementación] Dueño de agenda vía `USUARIOS.COD_AGENDA_EVENTO`, no
  `AGENDAS_USUARIOS`**: al implementar se encontró que `PROC_GRABAR_EVT_TICKETS` ya resolvía el dueño
  de `COD_AGENDA` server-side vía `USUARIOS.COD_AGENDA_EVENTO = COD_AGENDA` (variable
  `V_COD_USUARIO_AGENDA`, la misma que usa el mensaje de "cambio de estado" existente) -- no existía
  ninguna resolución vía `AGENDAS_USUARIOS` (esa tabla es de agendas *compartidas*, muchos-a-muchos,
  no de dueño único) como asumía la primera versión de esta decisión. Se reusa el mecanismo ya
  validado en vez de introducir `AGENDAS_USUARIOS`.
- **[Corrección post-implementación] `EVENTOS.COD_USUARIO_CREADOR` NO es "quien ejecuta la acción" --
  se agrega `P_COD_USUARIO_ACTOR`**: la primera versión de este change comparaba
  `V_COD_USUARIO_AGENDA` contra `COD_USUARIO_CREADOR` asumiendo que este último representaba al
  usuario logueado. Verificación manual del desarrollador detectó que la notificación nunca se
  disparaba. Causa raíz: el único caller
  (`agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`, función `guardarEvento()`) manda en
  `COD_USUARIO_CREADOR` el **dueño de la agenda principal seleccionada**
  (`$('#ddlAgendaPrincipal option:selected').data('usuario')`), no el usuario logueado -- es decir,
  el mismo valor que `V_COD_USUARIO_AGENDA` ya resuelve server-side. La comparación nunca daba
  distinto. Se agrega un parámetro nuevo `P_COD_USUARIO_ACTOR` (el usuario logueado real,
  `_usuario.COD_USUARIO` del lado del JS) al final de la firma -- excepción puntual a la decisión de
  "no modificar la firma pública", justificada porque `get_dependencies` confirma `"usedBy": {}`
  (ningún otro SP/trigger/vista invoca este procedure; único caller real es el webservice desde este
  mismo JS, actualizado en el mismo change). Si `P_COD_USUARIO_ACTOR` no viene informado, no se
  dispara la notificación (no hay forma confiable de inferir autoagendamiento sin él).
- **Catálogo vía script de datos, no vía tool MCP**: `TIPO_NOTIF_TICKET` es una tabla real de la
  base (no un control Low-Code), así que el alta de sus dos filas nuevas sigue la regla general de
  "Seguridad de datos" de `CLAUDE.md`: script en `db-scripts/.../pendientes/`, nunca INSERT directo.

## Risks / Trade-offs

- [Resuelto] El desarrollador confirmó, a partir de los payloads reales de los dos modales que
  asignan un ticket, que el punto de alta real es `PROC_INS_MEN_TICKET_PORTAL` (no
  `AGREGAR_DET_RECLAMO`, que se descarta por completo de este change) — ya no es un riesgo abierto.
- [Riesgo] `PROC_GRABAR_EVT_TICKETS` es consumido únicamente por `abm/agendaEventoTickets`
  (confirmado por `JKMT_DONDE_SE_USA`) → riesgo MEDIO (misma firma, solo lógica interna agregada);
  mitigación: agregar la notificación como una rama adicional sin tocar los parámetros ni los
  campos de `RETURNS` ya consumidos por el JS de ese formulario.
- [Riesgo] `PROC_INS_MEN_TICKET_PORTAL` tiene al menos dos llamadores (modal "editar ticket" y modal
  "enviar cotización interna") con distintas combinaciones de parámetros informados → riesgo
  MEDIO/ALTO; mitigación: agregar las dos ramas de notificación sin modificar la firma ni el
  comportamiento de ninguna rama existente para ningún llamador, y verificar explícitamente (task de
  testing) que la rama de cotización interna no duplica ni pisa la rama de asignación existente
  cuando ambas condiciones se cumplen a la vez.
- [Riesgo] Confundir "agendar un evento de ticket" (`PROC_GRABAR_EVT_TICKETS`, lo que pide la tarea)
  con "agendar un evento de tarea interna" (`PROC_GRABAR_EVENTO` + `COD_ASIGNACION_JK3`, capability
  ya existente `agendaEventoTickets/soporte-eventos-tarea`) → Mitigación: este change solo toca
  `PROC_GRABAR_EVT_TICKETS` (rama `COD_RECLAMO`), no `PROC_GRABAR_EVENTO`; si en el futuro se pide
  notificar también el agendamiento de una tarea interna, es un change aparte.
- [Riesgo] Tocar el JS de `notificaciones/grilla-notificaciones-agrupadas` y
  `portal_de_tickets/campana-notificaciones` (ambas capabilities ya implementadas) puede romper el
  render de los tipos 1 ("mensaje nuevo") y 2 ("cambio de estado") existentes si el caso nuevo no se
  agrega como rama aislada → Mitigación: agregar un caso propio para estos dos `TIPO_NOTIF` nuevos
  sin tocar la lógica ya validada de los tipos existentes.

## Open Questions

- Texto final de `DESCRIPCION_TIPO_NOTIF` para los dos catálogos nuevos (se usa como fallback en
  cualquier lugar que no arme el texto personalizado) — redacción menor, no afecta comportamiento.
