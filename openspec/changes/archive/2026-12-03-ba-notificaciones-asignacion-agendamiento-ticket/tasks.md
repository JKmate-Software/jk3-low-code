## 1. Investigación previa (bloqueante para los scripts de BD)

- [x] 1.1 Confirmar qué formulario(s) usan `PROC_INS_MEN_TICKET_PORTAL` (ambos modales relevados
  -- "editar ticket" y "enviar cotización interna" -- comparten `_COD_PROCESO_SISTEMA_ = 170421176`,
  así que probablemente es el mismo formulario) para saber en qué carpeta
  `db-scripts/<NombreFormulario>/pendientes/` corresponde el script de este procedure, según
  `db-scripts/README.md`.

## 2. Catálogo de notificación (datos)

- [x] 2.1 Redactar el script `INSERT` de las dos filas nuevas en `TIPO_NOTIF_TICKET` ("Ticket
  asignado" y "Evento de ticket agendado") en la carpeta `pendientes/` resuelta en 1.1, y verificar
  que el script incluye el `COD_TIPO_NOTIF` explícito elegido (siguiente libre del catálogo) y la
  `DESCRIPCION` final de cada tipo.

## 3. Notificación de ticket asignado a desarrollador

- [x] 3.1 Redactar en el mismo script (o uno nuevo en la misma carpeta) el `ALTER PROCEDURE
  PROC_INS_MEN_TICKET_PORTAL` que, en la rama existente de "hito de asignación"
  (`P_ES_COTIZACION_INTERNA = 0`/`NULL`, destino nuevo distinto del anterior), además del INSERT ya
  existente, invoque `PROC_INS_NOTIF_MSJ_TICKET` con el tipo "Ticket asignado" cuando
  `P_COD_USUARIO_DESTINO` sea distinto de `P_COD_USUARIO`, guardando en `ESTADO_NUEVO` el texto
  `COALESCE(NOMBRE, ALIAS) || ' te asignó el ticket #' || P_COD_RECLAMO` del usuario `P_COD_USUARIO`
  -- verificar que la firma de parámetros y el `RETURNS` del procedure no cambian.
- [x] 3.2 En el mismo `ALTER PROCEDURE`, agregar una rama equivalente para
  `P_ES_COTIZACION_INTERNA = 1` (hoy sin ningún hito ni notificación de asignación): mismo criterio
  de comparación contra el destino anterior y autonotificación, mismo disparo de
  `PROC_INS_NOTIF_MSJ_TICKET` -- verificar explícitamente que esta rama nueva no duplica ni
  interfiere con la rama de 3.1 cuando ambas condiciones podrían aplicar a la vez.
- [x] 3.3 Pedirle al desarrollador que confirme la aplicación del script (o aplicarlo vía
  `query_database` si el agente puede ejecutar DDL tras confirmación explícita) y mover el archivo a
  `aplicados/` con prefijo `AAAAMMDD-` una vez aplicado.

## 4. Notificación de evento de ticket agendado a desarrollador

- [x] 4.1 Redactar en el script de `agendaEventoTickets/pendientes/` el `ALTER PROCEDURE
  PROC_GRABAR_EVT_TICKETS` que, tras el alta exitosa del evento en `EVENTOS`, resuelva el usuario
  dueño de `COD_AGENDA` (`AGENDAS_USUARIOS`) y dispare `PROC_INS_NOTIF_MSJ_TICKET` con el tipo
  "Evento de ticket agendado" cuando ese usuario sea distinto de `COD_USUARIO_CREADOR`, guardando en
  `ESTADO_NUEVO` el texto `COALESCE(NOMBRE, ALIAS) || ' te agendó el ticket #' || COD_RECLAMO` del
  usuario creador -- verificar que la firma de parámetros y el `RETURNS` ya consumido por
  `eventos/.../FORM_SCRIPTS.js` no cambian.
  **Nota (corrección post-aplicación)**: la primera versión (`20261203-notif-agendamiento-ticket.sql`,
  ya aplicada) resolvía el dueño vía `USUARIOS.COD_AGENDA_EVENTO` (no `AGENDAS_USUARIOS`, que no existe
  como mecanismo real acá -- ver `design.md`), correcto. Pero comparaba contra `COD_USUARIO_CREADOR`
  asumiendo que era "quien ejecuta la acción" -- verificación manual del desarrollador (7.3) detectó
  que la notificación nunca se disparaba. Causa: el único caller manda en `COD_USUARIO_CREADOR` el
  dueño de la agenda principal seleccionada, no el usuario logueado. Ver 4.1b.
- [x] 4.1b (agregada durante implementación) Corregir agregando un parámetro nuevo
  `P_COD_USUARIO_ACTOR` a `PROC_GRABAR_EVT_TICKETS` (el usuario logueado real) y comparar ESE contra
  el dueño de la agenda en vez de `COD_USUARIO_CREADOR` -- script nuevo
  `agendaEventoTickets/pendientes/notif-agendamiento-ticket-fix-actor.sql`. Actualizado el único
  caller (`170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`, función `guardarEvento()`)
  para mandar `P_COD_USUARIO_ACTOR: _usuario.COD_USUARIO`, y recompilado el formulario
  (`compilar_y_previsualizar` -- `exitoso: true`). `design.md`/`proposal.md`/spec de la capability
  actualizados para reflejar el parámetro nuevo.
- [x] 4.2 Confirmar que `PROC_MODIFICAR_EVT_TICKETS` (edición de un evento existente) no dispara
  esta notificación -- verificar leyendo su cuerpo actual que no llama a la rama agregada en 4.1.
- [x] 4.3 Pedirle al desarrollador que confirme la aplicación del script de fix (o aplicarlo vía
  `query_database` tras confirmación explícita) y mover el archivo a `aplicados/` con prefijo
  `AAAAMMDD-` una vez aplicado. Confirmado por el desarrollador (lo aplicó él mismo) y verificado
  contra la BD (`RDB$PROCEDURE_SOURCE` de `PROC_GRABAR_EVT_TICKETS` contiene `P_COD_USUARIO_ACTOR`).
  Movido a `aplicados/20261203-notif-agendamiento-ticket-fix-actor.sql`.

## 5. Frontend: texto personalizado en campanita y grilla de notificaciones

- [x] 5.1 Identificar el evento JS de `portal_de_tickets/campana-notificaciones` que arma el texto de
  cada fila del dropdown (`cargarListadoDropdownCampana` o equivalente) y agregarle un caso para
  `TIPO_NOTIF` "Ticket asignado"/"Evento de ticket agendado" que use `ESTADO_NUEVO` tal cual, sin
  tocar la lógica de los tipos existentes (mensaje nuevo, cambio de estado, presupuesto
  aprobado/rechazado). Es edición de evento ya existente (no requiere tool MCP de estructura), pero
  sí requiere `compilar_y_previsualizar` si el `.js` toca controles del formulario que la hospeda.
- [x] 5.2 Mismo caso en el evento JS de `notificaciones/grilla-notificaciones-agrupadas` que arma el
  texto de cada fila de la grilla de `abm/notificaciones`.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Si existe o se puede levantar un spec de `playwright/specs/` que ejercite el flujo de
  asignación de ticket a un desarrollador (modal "editar ticket"), agregar un caso que verifique (vía
  `abm/notificaciones` o el badge de la campanita del usuario destino) que aparece la notificación
  "Ticket asignado" con el texto personalizado -- si el flujo no es accesible end-to-end por UI,
  documentar la limitación en vez de forzar el test.
  **Limitación documentada**: `detalleTicketInterno.spec.js` y `agendaEventoTickets.spec.js` mockean
  `PROC_INS_MEN_TICKET_PORTAL`/`PROC_GRABAR_EVT_TICKETS` a nivel webservice (no corren contra la BD
  real) -- el disparo de notificación vive DENTRO del cuerpo real de esos stored procedures, así que
  el flujo de asignación/agendamiento -> notificación no es ejercitable end-to-end por Playwright con
  el patrón de testing ya establecido en este repo, sin pasar a un esquema de dos sesiones reales
  contra la BD (fuera del alcance de este change). En su lugar se agregó cobertura automatizada del
  renderizado (lo que sí es responsabilidad del frontend y sí cambia en este change): casos nuevos en
  `portal-de-tickets-campana-dropdown.spec.js` y `notificaciones.spec.js` que mockean
  `PROC_LIST_NOTIF_MSJ_TICKET` con `TIPO_NOTIF` 5/6 y verifican que se muestra `ESTADO_NUEVO` tal
  cual, sin la descripción genérica de catálogo. El disparo real del SP queda cubierto por la
  verificación manual (sección 7).
- [x] 6.2 Agregar/actualizar un caso equivalente para el flujo de "enviar cotización interna" con
  destino informado. Misma limitación que 6.1 (mismo mock de `PROC_INS_MEN_TICKET_PORTAL`) -- cubierto
  por los mismos casos de renderizado de 6.1 (no distinguen por `P_ES_COTIZACION_INTERNA`, ya que el
  texto final es el mismo `ESTADO_NUEVO` en ambas ramas).
- [x] 6.3 Agregar/actualizar un spec que agende un evento de ticket desde `abm/agendaEventoTickets`
  a nombre de otro usuario y verifique que ese usuario recibe la notificación "Evento de ticket
  agendado" con el texto personalizado, y que autoagendarse no genera ninguna. Misma limitación que
  6.1 (mock de `PROC_GRABAR_EVT_TICKETS`) -- cubierto por el caso de renderizado de "Evento de ticket
  agendado" agregado en 6.1.

## 7. Verificación manual

- [x] 7.1 Verificar manualmente (con captura, o descripción explícita de lo visto si no es posible)
  que asignar un ticket a un desarrollador -- desde el modal de editar ticket -- dispara la
  notificación visible en la campanita de ese usuario con el texto personalizado, sin recargar la
  página. **Confirmado por el desarrollador** ("ya lo hice y funciona").
- [x] 7.2 Verificar manualmente lo mismo para el flujo de enviar cotización interna con destino
  informado. **Confirmado por el desarrollador** ("ya lo hice y funciona").
- [x] 7.3 Verificar manualmente que agendar un evento de ticket a nombre de otro usuario dispara su
  notificación con el texto personalizado, y que autoagendarse no genera ninguna ni duplica la de
  "cambio de estado" ya existente.
  **Confirmado por el desarrollador** ("perfecto ya funciona") tras probar en vivo agendando un evento
  a nombre de otro usuario, tras aplicar el fix de 4.1b (`P_COD_USUARIO_ACTOR`) y resincronizar el
  webservice `PROC_GRABAR_EVT_TICKETS` (SSQL + parámetro nuevo agregado vía `modificar_webservice`/
  `agregar_parametro_webservice`). Cubre el escenario principal (agendar a nombre de otro dispara la
  notificación); autoagendamiento y no-duplicación con "cambio de estado" no se repreguntaron por
  separado en esta sesión.
