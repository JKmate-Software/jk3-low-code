## 1. Base de datos (requiere confirmación del programador antes de aplicar, ver `jkmate-apply`)

- [ ] 1.1 Aplicar `db-scripts/notificaciones-mensaje-ticket/pendientes/ba-notif-asignado-tipo7-accion-nueva.sql`
      (`ALTER TABLE NOTIF_MENSAJE_TICKET ADD ACCION_NUEVA`, `INSERT` en `TIPO_NOTIF_TICKET` tipo 7, y
      `CREATE OR ALTER` de `PROC_INS_NOTIF_MSJ_TICKET`/`PROC_LIST_NOTIF_MSJ_TICKET`) en DESARROLLO.
      Rollback ya extraído en `db-scripts/notificaciones-mensaje-ticket/rollback/20261215-ba-notif-asignado-*`.
      Verificar con `extract_ddl` que ambos procedures quedaron con la firma nueva
      (`P_ACCION_NUEVA`/`ACCION_NUEVA`) y que `SELECT * FROM TIPO_NOTIF_TICKET WHERE COD_TIPO_NOTIF = 7`
      devuelve la fila.
- [ ] 1.2 Aplicar `db-scripts/agendaEventoTickets/pendientes/ba-notif-asignado-evento-agendado.sql`
      (`CREATE OR ALTER PROC_GRABAR_EVT_TICKETS` con `HUBO_NOTIF_ASIGNADO`/`COD_USUARIO_NOTIF_ASIGNADO`),
      **después** de la task 1.1 (usa `PROC_INS_NOTIF_MSJ_TICKET` con tipo 7). Rollback en
      `db-scripts/agendaEventoTickets/rollback/20261215-ba-notif-asignado-rollback-proc-grabar-evt-tickets.sql`.
      Verificar con `extract_ddl` que el procedure quedó con los 2 parámetros de salida nuevos.
- [ ] 1.3 Confirmar si `PROC_GET_CANT_NOTIF_MSJ_TICKET` (el que arma el badge de la campana) filtra
      por una lista cerrada de `TIPO_NOTIF` o cuenta todo lo no visto del destino (ver design.md,
      Open Questions / Risks). Si filtra, agregar el tipo 7 a esa lista con su propio `CREATE OR
      ALTER` en `db-scripts/notificaciones-mensaje-ticket/pendientes/`, con su rollback. Si no
      filtra, dejar constancia acá de que no hizo falta tocarlo.

## 2. Cliente de `detalleTicketInterno` (guardar edición, cerrar, asociar factura, asociar presupuesto)

- [ ] 2.1 En `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`, en
      `cargarInformacionTicket(datos)`: además de comparar `estadoActual.estadoAnteriorParaNotifCliente`
      contra `estadoActual.estado` (ya existente), evaluar si corresponde notificar al asignado,
      usando `estadoActual.codUsuarioAsignado` (ya trackeado) comparado contra `_usuario.COD_USUARIO`:
      si son distintos y el estado cambió, armar la llamada a `PROC_INS_NOTIF_MSJ_TICKET` con
      `P_TIPO_NOTIF=7`, `P_COD_USUARIO_DESTINO=codUsuarioAsignado`, `P_ESTADO_NUEVO` igual al texto
      nuevo. Verificar leyendo el código en frío que el flag se consume una sola vez (mismo patrón
      que `estadoAnteriorParaNotifCliente`, sin duplicar la llamada en recargas no relacionadas).
- [ ] 2.2 Agregar el snapshot de la Accion vigente: una nueva propiedad (p. ej.
      `estadoActual.resultadoAnteriorParaNotifAsignado`), seteada únicamente antes del
      `WebserviceJKMT.Ejecutar('PROC_INS_MEN_TICKET_PORTAL', ...)` de `BTN_GUARDAR_INFO_CLICK`
      (`170421176-17042249-BTN_GUARDAR_INFO_CLICK.js`), con el valor de Accion/`RESULTADO_RECLAMO`
      vigente antes de guardar (confirmar en el código real qué propiedad de `estadoActual`/`datos`
      ya refleja ese valor, o agregarla si no existe todavía, replicando cómo se trackea `ESTADO`).
      Verificar que el valor se lee de la respuesta de `PROC_GET_INFO_TICKET_PORTAL` sin una llamada
      extra.
- [ ] 2.3 En `cargarInformacionTicket(datos)`, cuando el flag de la task 2.2 está seteado: comparar
      la Accion nueva contra la snapshoteada. Si cambió y el actor no es el asignado, armar la
      notificación tipo 7 correspondiente:
      - Si **solo** cambió Accion (sin cruce de `ESTADO`): `P_ESTADO_NUEVO` nulo, `P_ACCION_NUEVA`
        con la descripción de la Accion nueva.
      - Si **también** cambió `ESTADO` en la misma operación: UNA sola notificación con
        `P_ESTADO_NUEVO` y `P_ACCION_NUEVA` ambos completos (no dos llamadas separadas).
      Verificar con los 3 escenarios de
      `specs/detalleTicketInterno/notificacion-cambio-estado-accion-asignado/spec.md` (solo estado,
      solo Accion, unificado).
- [ ] 2.4 Después de la llamada a `PROC_INS_NOTIF_MSJ_TICKET` para el asignado (tasks 2.1/2.3), si
      `RESULTADO = 1`, emitir el socket con `enviarNotificacionSocketSilenciosa("U"+codUsuarioAsignado,
      "onNotifMsjTicketRecibido_U"+codUsuarioAsignado)` (reusar la función ya existente, mismo patrón
      que la notificación de "ticket asignado"). Verificar que nunca se dispara si el actor es el
      propio asignado (requirement "Sin autonotificación").
- [ ] 2.5 Confirmar, leyendo el código real de `PROC_CERRAR_TICKET_PORTAL`/`PROC_ASOCIAR_FACTURA_TICKET`
      y del `MutationObserver` de `abrirFormPresupuesto()` (`170421176-FORM_ONLOAD.js`), que sus 3
      flujos efectivamente pasan por `recargarInfoTicket() → cargarInformacionTicket()` sin flags
      adicionales propios — si alguno tiene una particularidad no cubierta por el análisis de
      design.md, ajustar la task 2.1 en consecuencia antes de darla por cerrada. Verificar
      manualmente (ver sección 5) que las 3 vías disparan la notificación al asignado igual que
      guardar la edición.

## 3. `agendaEventoTickets` (única vía 100% server-side)

- [ ] 3.1 En `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`, junto al
      bloque ya existente que lee `HUBO_NOTIF_AGENDA`/`COD_USUARIO_NOTIF_AGENDA` (líneas ~681-692):
      agregar el análogo para `HUBO_NOTIF_ASIGNADO`/`COD_USUARIO_NOTIF_ASIGNADO`, emitiendo
      `ControlesChat.Send("U"+cod, "", "onNotifMsjTicketRecibido_U"+cod)` envuelto en el mismo
      try/catch (necesario por el `alert()` nativo si el destinatario no tiene socket activo).
      Verificar agendando un evento que cruce de categoría de `ESTADO` en un ticket asignado a un
      usuario distinto del que agenda.

## 4. Dropdown de la campana y toast (`plantilla.js`)

- [ ] 4.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, extender el agrupamiento por ticket
      para `TIPO_NOTIF = 7` (generalizar `agruparNotifMensajeNuevoPorTicket` para recibir el tipo a
      agrupar, o agregar un agrupador paralelo si generalizarla es más invasivo — a criterio de quien
      implemente, documentando la elección) y usarlo en `cargarListadoDropdownCampana()` para armar
      una fila por grupo de tipo 7 del mismo ticket, en vez de iterar sin agrupar. Verificar con el
      escenario "Varias notificaciones de cambio de estado/Accion del asignado del mismo ticket se
      agrupan" de `specs/portal_de_tickets/campana-notificaciones/spec.md`.
- [ ] 4.2 En `cargarListadoDropdownCampana()` y `textoToastNotif()`, agregar el armado de texto para
      tipo 7 con las 3 variantes (`ESTADO_NUEVO` solo / `ACCION_NUEVA` solo / ambos), anteponiendo
      "Tenés N novedades en el ticket #&lt;nro&gt;:" cuando el grupo tiene más de una notificación.
      Verificar los 3 escenarios de texto de `specs/portal_de_tickets/campana-notificaciones/spec.md`.
- [ ] 4.3 En `datosAvatarToastNotif()`, confirmar que tipo 7 cae en la rama "sin persona real" (devuelve
      `null`, igual que tipo 2) — no debería requerir código nuevo, solo verificar que no rompe.
      Verificar con el escenario "Cambio de estado/Accion del asignado no muestra avatar" de
      `specs/portal_de_tickets/toast-notificacion-recibida/spec.md`.

## 5. Grilla `abm/notificaciones`

- [ ] 5.1 Ubicar, dentro de `abm/notificaciones` (`FORM_SCRIPTS`/`FORM_onLoad`), el código que arma el
      texto por `TIPO_NOTIF` (la grilla ya agrupa por ticket+tipo de forma genérica, ver design.md —
      solo falta el texto). Confirmar si reimplementa el criterio de `plantilla.js` o lo importa, y
      documentarlo si no estaba claro.
- [ ] 5.2 Agregar las 3 variantes de texto de tipo 7 (igual criterio que la task 4.2), incluyendo
      `ACCION_NUEVA` en lo que la grilla ya recibe de `PROC_LIST_NOTIF_MSJ_TICKET`. Verificar con los
      escenarios de `specs/notificaciones/grilla-notificaciones-agrupadas/spec.md` (unificado e
      individual de solo Accion).

## 6. Testing

- [ ] 6.1 Testing automatizado (Playwright): `detalleTicketInterno`, `agendaEventoTickets`,
      `notificaciones` y la plantilla "Portal de Tickets" ya están en `playwright/formularios.json` —
      cubiertos por el smoke genérico (`npm test -- -g "detalleTicketInterno"`, ídem para los otros
      3), sin necesitar un spec puntual (no hay un paso previo que el genérico no pueda inferir).
- [ ] 6.2 Verificación manual (no automatizable: requiere dos usuarios y sockets en vivo): con dos
      sesiones (un operador no asignado y el usuario asignado), reproducir los 6 escenarios de
      `specs/detalleTicketInterno/notificacion-cambio-estado-accion-asignado/spec.md` (estado,
      Accion, unificado, autonotificación, sin cambios, agendar evento) y confirmar que el asignado
      recibe el toast/badge correspondiente y el cliente sigue recibiendo exactamente lo mismo que
      antes del change. Requiere confirmación del desarrollador (captura o descripción explícita de
      lo visto).
