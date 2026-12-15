## 1. Base de datos (script pendiente, sin ejecución directa)

- [x] 1.1 Escribir el script de `ALTER TABLE NOTIF_MENSAJE_TICKET` (agregar `TIPO_NOTIF SMALLINT
      DEFAULT 1 NOT NULL`, agregar `ESTADO_NUEVO VARCHAR(50)` nullable, quitar `NOT NULL` de
      `COD_MENSAJE_CLIENTE`) en `db-scripts/detalleTicketInterno/pendientes/alter-notif-mensaje-ticket.sql`
      y verificar que el `ALTER` incluye el `DEFAULT` antes del `NOT NULL` para no fallar contra
      filas existentes (ver `design.md` — Decisión 1 y Riesgos).
- [x] 1.2 Antes de modificar `PROC_LIST_NOTIF_MSJ_TICKET`, correr
      `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN := 'PROC_LIST_NOTIF_MSJ_TICKET', WEBSERVICE_IN := NULL,
      REPORTE_IN := NULL, BROWSER_IN := NULL)` vía `query_database` y anotar cada consumidor
      encontrado, clasificando riesgo según la tabla de `jkmate-propose` (agregar columna de salida
      = riesgo BAJO en este caso).
- [x] 1.3 Escribir en el mismo script de `db-scripts/detalleTicketInterno/pendientes/` el `ALTER
      PROCEDURE` de `PROC_INS_NOTIF_MSJ_TICKET` (agregar `P_TIPO_NOTIF SMALLINT DEFAULT 1`,
      `P_ESTADO_NUEVO VARCHAR(50) DEFAULT NULL`, `P_COD_MENSAJE_CLIENTE` acepta `NULL`) y de
      `PROC_LIST_NOTIF_MSJ_TICKET` (agregar `TIPO_NOTIF` y `ESTADO_NUEVO` a las columnas de salida) y
      verificar que ambos siguen respetando el contrato `RESULTADO`/`MENSAJE_ERROR` ya existente.
- [x] 1.4 Pedir confirmación explícita al desarrollador antes de ejecutar el script; tras
      confirmación, ejecutarlo (vía `query_database` si el agente puede, o esperar que el
      desarrollador lo corra) y mover el archivo a `db-scripts/detalleTicketInterno/aplicados/` con
      prefijo `AAAAMMDD-`.

## 2. Alta de notificación de cambio de estado — `detalleTicketInterno`

- [x] 2.1 En `170421176-detalleTicketInterno/eventos/170421176-17042249-BTN_GUARDAR_INFO_CLICK.js`,
      comparar el `ESTADO` guardado contra el `ESTADO` previo a la edición y, si difieren, invocar
      `WebserviceJKMT.Ejecutar('PROC_INS_NOTIF_MSJ_TICKET', ...)` con `P_TIPO_NOTIF = 2`,
      `P_COD_CLIENTE_DESTINO = estadoActual.codClienteTicket`, `P_ESTADO_NUEVO` = nuevo estado, y
      `P_COD_MENSAJE_CLIENTE` omitido — verificar manualmente guardando un ticket con cambio de
      ESTADO y confirmando el alta en `NOTIF_MENSAJE_TICKET` con `query_database`.
- [x] 2.2 Emitir `ControlesChat.Send` dirigido al canal `onNotifMsjTicketRecibido_C<codClienteTicket>`
      tras el alta exitosa — verificar con el requerimiento "Cambio de estado exitoso" de
      `specs/detalleTicketInterno/notificacion-cambio-estado-ticket/spec.md`.
- [x] 2.3 Confirmar que un guardado sin cambio de `ESTADO` no dispara el alta ni el envío (escenario
      "Guardado sin cambio de estado" de la misma spec).

## 3. Supresión por chat en vivo abierto — `detalleTicket` y `detalleTicketInterno`

- [x] 3.1/3.2/3.3 **Revisado durante la implementación** (ver `design.md` — Decisión 3 revisada):
      el enfoque original de "ping/pong" por socket antes del insert se descartó -- dependía de un
      comportamiento de `ControlesChat` que no se pudo verificar de forma confiable en pruebas en
      vivo con el desarrollador (varias fallas distintas: timeout insuficiente, condición de carrera
      en el primer mensaje de una sesión). En su lugar, `notificarMensajeNuevoACliente`/
      `notificarMensajeNuevoAUsuario` SIEMPRE insertan/emiten -- es `autoMarcarNotificacionesPropiasDelTicket()`
      (sección 4, enganchado también al broadcast de mensaje en vivo, no solo a `FORM_onLoad`) el
      que limpia la notificación casi al instante si el destinatario ya está viendo el ticket.
      Confirmado funcionando en pruebas en vivo por el desarrollador.

## 4. Auto-marcado como vista al entrar al ticket — `detalleTicket` y `detalleTicketInterno`

- [x] 4.1 En `detalleTicket` (`FORM_onLoad`), tras cargar el ticket, consultar
      `PROC_LIST_NOTIF_MSJ_TICKET` para el cliente actual, filtrar del lado del cliente las
      notificaciones del `COD_RECLAMO` que se está abriendo y llamar `PROC_MARCAR_VISTA_NOTIF_TICKET`
      por cada una — **ampliado durante la implementación** (pedido explícito del desarrollador):
      cubre TODOS los tipos de notificación del ticket (mensaje nuevo, cambio de estado,
      presupuesto), no solo `TIPO_NOTIF = 1` — no tiene sentido dejar pendiente una notificación de
      cualquier tipo de un ticket que el usuario ya está viendo.
- [x] 4.2 Misma lógica en `detalleTicketInterno` (`FORM_onLoad`), filtrando por `COD_USUARIO_DESTINO`
      del admin actual (también ampliada a todos los tipos).
- [x] 4.3 Confirmar que el auto-marcado no toca notificaciones de otros tickets (sí toca, a
      propósito, todas las de ESTE ticket sin importar el tipo — ver 4.1).
- [x] 4.4 Verificar que, tras el auto-marcado, el badge de la campana baja en vivo si el usuario tiene
      otra pestaña abierta (mismo mecanismo de `ControlesChat.ReSend` ya usado por "Marcar vista"
      individual del dropdown).
- [x] 4.5 **Agregado durante la implementación**: `window.alRecibirNotificacionPropia` -- hook que
      `reconectarCampanaNotificaciones()` (plantilla.js) invoca cada vez que llega una notificación
      nueva por el socket propio mientras la página del ticket sigue abierta, enganchado por
      `detalleTicket`/`detalleTicketInterno` a `autoMarcarNotificacionesPropiasDelTicket()`. Cubre el
      caso de una notificación sin broadcast de chat propio asociado (ej. presupuesto
      aprobado/rechazado), que de otro modo quedaría pendiente hasta el próximo F5.

## 5. Dropdown de notificaciones — Plantilla "Portal de Tickets"

- [x] 5.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, reemplazar `irANotificacionesCampana()`
      por una función que abra un dropdown/tooltip in-place al click de la campana, trasladando la
      lógica de `notifRealCargarListado()`/`notifRealAgruparPorTicket()` de
      `170421180-pruebaAdjuntos/eventos/170421180-FORM_onLoad.js` (referencia conceptual, no copiar
      literal) — verificar que el click ya no navega ni abre pestaña nueva.
- [x] 5.2 Si el dropdown requiere un control HTML nuevo en la plantilla (contenedor del tooltip),
      usar la tool MCP `crear_control`/`modificar_control` según corresponda — nunca editar
      `form.json`/`form.html` a mano. **No aplica**: `JK3-ADA/Plantillas/Portal de Tickets/` no tiene
      `form.json`/`eventos/`/`AGENTS.md` — es un HTML/JS/CSS estático sin paso de compilación JK3, se
      edita directo (igual que el resto de `plantilla.html`/`plantilla.js`).
- [x] 5.3 Implementar el agrupamiento por ticket para notificaciones de tipo "mensaje nuevo"
      (`TIPO_NOTIF = 1`) sin combinarlas con las de "cambio de estado" (`TIPO_NOTIF = 2`) en la misma
      fila, usando los campos `TIPO_NOTIF`/`ESTADO_NUEVO` que devuelve el `PROC_LIST_NOTIF_MSJ_TICKET`
      ampliado — verificar con los escenarios de agrupamiento de
      `specs/portal_de_tickets/campana-notificaciones/spec.md`.
- [x] 5.4 Implementar la acción de marcar una fila como vista (llamando a
      `PROC_MARCAR_VISTA_NOTIF_TICKET` por cada `COD_NOTIF_MENSAJE_TICKET` agrupado) y el botón de
      marcar todas (`PROC_MARCAR_TODAS_NOTIF_TICKET`) — verificar que el badge baja en el acto sin
      recargar, reusando `cargarCantidadCampanaNotificaciones()`/`ControlesChat.ReSend` ya existentes.
- [x] 5.5 Verificar que el marcado como vista actualiza el badge también en otra pestaña/ventana de
      la misma sesión abierta (escenario "Actualización en otra pestaña abierta" de la spec).
- [x] 5.6 Implementar el link de cada fila al ticket correspondiente según `_usuario.DE_CREAR`
      (`abm/detalleTicketInterno` vs `abm/detalleTicket`), reusando `notifRealUrlTicket()` del
      prototipo como referencia.
- [x] 5.7 Agregar el botón "Ver todas las notificaciones" al pie del listado, sin handler funcional
      (placeholder) — verificar con el escenario de `specs/portal_de_tickets/campana-notificaciones/spec.md`
      (requerimiento del botón placeholder).
- [x] 5.8 Tras la tanda de cambios estructurales (si hubo control nuevo), llamar a
      `compilar_y_previsualizar`, esperar `exitoso: true`, y releer en frío `form.json`/`form.html`
      de la plantilla buscando el/los control(es) nuevo(s) por ID. **No aplica** (ver 5.2): sin
      `form.json`/paso de compilación en esta Plantilla, no hay nada que compilar ni releer.

## Testing automatizado (Playwright)

- [x] 6.1 `playwright/specs/portal-de-tickets-campana-dropdown.spec.js`: loguear, hacer click en la
      campana y verificar que se abre el dropdown in-place (sin nueva pestaña/ventana) con el
      listado de notificaciones pendientes. **6 tests, corridos y pasando.**
- [x] 6.2 Mismo spec: cubre el agrupamiento (varios mensajes del mismo ticket en una fila, mensaje
      nuevo y cambio de estado del mismo ticket en filas separadas) y presupuesto
      aprobado/rechazado en verde/rojo. **Sin botón "Marcar todas"/"marcar vista"** (sacado durante
      la implementación, ver sección 5 más abajo) — el spec verifica explícitamente que no existen.
- [x] 6.3 Mismo spec: verifica que el botón "Ver todas las notificaciones" no navega ni dispara
      ninguna acción (placeholder).
- [x] 6.4 `playwright/specs/detalle-ticket-interno-cambio-estado.spec.js`: guardar un ticket con
      cambio de categoría de ESTADO dispara `PROC_INS_NOTIF_MSJ_TICKET` (`TIPO_NOTIF = 2`); sin
      cambio de categoría, no dispara nada. **3 tests, corridos y pasando.**
- [x] 6.5 **Revisado**: la supresión por chat en vivo se descartó (ver sección 3) — no aplica un
      test de supresión. En su lugar, el mismo spec cubre que el auto-marcado al entrar al ticket
      limpia las 3 notificaciones pendientes (mensaje/estado/presupuesto) de ese ticket puntual, sin
      tocar una de otro ticket.
- [x] 6.6 Cubierto por el mismo test de auto-marcado de 6.5 (`PROC_MARCAR_VISTA_NOTIF_TICKET` llamado
      para los 3 tipos, nunca para la notificación de otro ticket).
- [x] 6.7 **Agregado**: `playwright/specs/portalTicketsSidebar.spec.js` actualizado -- el test viejo
      "click en la campana navega a pruebaAdjuntos" (requirement REMOVED) se reemplazó por uno que
      confirma que abre el dropdown in-place sin navegar.

## 7. Verificación manual

- [x] 7.1 Confirmar visualmente (captura) que el dropdown de la campana tiene un layout legible y
      no se corta/desborda en resoluciones chicas, dado que `portal_de_tickets` ya tiene requisitos
      de UX de sidebar para pantallas chicas (`sidebar-sin-scroll-resoluciones-chicas`) — **confirmado
      por el desarrollador**.

## 8. Ampliación de alcance (pedida en vivo por el desarrollador durante la implementación)

No estaba en el proposal/design originales -- documentado acá para que quede trazado antes de
archivar. Ver `design.md` para el detalle de cada decisión.

- [x] 8.1 Catálogo `TIPO_NOTIF_TICKET` extensible (tabla, no números mágicos) con 4 filas: 1=Mensaje
      nuevo, 2=Cambio de estado, 3=Presupuesto aprobado, 4=Presupuesto rechazado.
- [x] 8.2 "Cambio de estado" ahora se dispara desde CUALQUIER acción que cruce la categoría gruesa
      de ESTADO (`ESTADOS_RECLAMOS.ESTADO`), no solo el modal "Editar información": finalizar
      ticket, agendar un evento (`PROC_GRABAR_EVT_TICKETS`, ya calculaba el cruce de categoría
      internamente para su propio mensaje de sistema — se le agregó el alta de
      `NOTIF_MENSAJE_TICKET` en la misma transacción), asociar un presupuesto nuevo (vía
      `MutationObserver` sobre el modal del iframe de `emisioncomprobantev2`, que no tiene callback
      directo a este formulario) y asociar una factura.
- [x] 8.3 Notificación de "presupuesto aprobado/rechazado" (`TIPO_NOTIF` 3/4) al usuario ASIGNADO,
      disparada tanto si aprueba/rechaza el cliente (`detalleTicket`) como un admin
      (`detalleTicketInterno`).
- [x] 8.4 Dropdown de la campana simplificado a solo lectura + navegación: se sacaron los botones
      "Marcar todas como vistas" y "marcar vista" individual (pedido explícito del desarrollador,
      dado que el auto-marcado al entrar al ticket + el hook en vivo de 4.5 ya cubren limpiar las
      notificaciones sin necesidad de un botón manual). Presupuesto aprobado/rechazado se muestra en
      verde/rojo.
- [x] 8.5 `inicializarCampanaNotificaciones()` agregado al `FORM_onLoad` de todos los formularios del
      Portal de Tickets que el desarrollador tenía tomados en esta instancia (excepto
      `control_horarios_desarrolladores` y `pruebaAdjuntos`, que no usan esta plantilla):
      `dashboardTicketsCliente`, `emisionreclamo`, `misTickets`, `dashboardTicketsInterno`,
      `misTareas`, `dashboardDesarrollo`, `agendaEventoTickets`, `dashboardDocumentacionProcesos`,
      `dashboardDetallexDesarrollador` y `proyectos` (evento `onLoad` nuevo, no existía). Ver riesgo
      en `design.md` sobre no asumir automáticamente que esto cubre formularios no tomados en otras
      instancias.
- [x] 8.6 Fix de un bug de plataforma preexistente (fuera de este repo, no relacionado a este change
      pero que bloqueaba probarlo): `ControlesChat` dispara un `alert()` NATIVO del browser
      ("No existe destinatario de SignalR") cada vez que un `Send()` apunta a un destinatario sin
      conexión activa -- un estado esperado, no un error. Se sobrescribió `window.alert` al
      principio de `plantilla.js`, filtrando únicamente ese mensaje puntual (cualquier otro
      `alert()` de la página sigue funcionando sin cambios).
