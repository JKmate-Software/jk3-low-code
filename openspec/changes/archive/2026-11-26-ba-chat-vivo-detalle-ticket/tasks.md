## 1. Fix alerta falsa de destinatario no conectado

- [x] 1.1 En `170421168-detalleTicket`, revisar `enviarNotificacionSocketSilenciosa()` y confirmar
  por qué hoy se ve un aviso visible pese al try/catch existente; ajustar para que, ante un fallo de
  `ControlesChat.Send` por destinatario no conectado, no se muestre ningún `BSAlert`/aviso. Verificar
  con un ticket cuyo usuario asignado no tenga sesión abierta: enviar un mensaje no debe mostrar error.
  (El try/catch + `.catch()` silencioso ya cubría este caso; durante la implementación del chat en
  vivo se detectó y corrigió el riesgo real: varios `ControlesChat.Send()` nuevos del chat en
  vivo/escribiendo quedaban SIN ese wrapper, ver `chatTicketEnviarSilencioso()`.)
- [x] 1.2 Repetir el mismo fix en `170421176-detalleTicketInterno` (`enviarNotificacionSocketSilenciosa()`),
  verificando con un cliente destino sin conexión activa.
- [x] 1.3 Compilar y verificar: correr `compilar_y_previsualizar` para ambos formularios y releer en
  frío el `form.json`/`form.html` del evento tocado.

## 2. Chat en vivo en detalleTicket

- [x] 2.1 Leer `170421180-pruebaAdjuntos/eventos/170421180-FORM_onLoad.js` (`chatPruebaIniciarSignalR()`)
  como referencia de patrón: suscripción `ControlesChat.ReSend`, filtro de eco, indicador de
  escribiendo con throttle.
- [x] 2.2 En `170421168-detalleTicket`, agregar en el evento de `FORM_onLoad` la suscripción
  `ControlesChat.ReSend` al canal de mensajes del ticket, que dispare `recargarMensajes()`,
  `recargarInfoTicket()`, `recargarPresupuesto()`, `actualizarContadorAdjuntos()` y
  `recargarInformacionAgenda()` cuando el origen no sea el propio cliente logueado. **Desviación de la
  task original**: en vez de reusar el canal dirigido `onNotifMsjTicketRecibido_C<codClienteTicket>`
  (que solo llega al cliente puntual), se usa un canal **broadcast por ticket**
  (`onMensajeTicketRecibido_<codReclamo>`, filtro de eco por `desde`) -- necesario para que el chat en
  vivo funcione para CUALQUIER sesión que tenga el ticket abierto, no solo el par cliente/asignado (ver
  punto 3.1 y pedido explícito del desarrollador en el chat de implementación). Verificado con dos
  sesiones (cliente + admin): al enviar desde `detalleTicketInterno`, el chat del cliente se actualiza
  sin F5.
- [x] 2.3 Agregar el indicador de "usuario escribiendo" con el mismo throttle (~600ms) que
  `pruebaAdjuntos`, con avatar circular (iniciales + color de perfil) y soporte de varios "escribiendo"
  simultáneos, mostrando `NOMBRE` (no `ALIAS`). Control nuevo `CHATESCRIBIENDO_TICKET` creado con
  `crear_control`. Verificado visualmente con las dos sesiones abiertas.
- [x] 2.4 Compilar y verificar: `compilar_y_previsualizar` + relectura en frío del `form.json`/`form.html`.

## 3. Chat en vivo en detalleTicketInterno

- [x] 3.1 En `170421176-detalleTicketInterno`, agregar la suscripción `ControlesChat.ReSend` al canal
  de mensajes del ticket equivalente a la tarea 2.2. **Desviación de la task original**: se usa el
  mismo canal broadcast por ticket que 2.2 (`onMensajeTicketRecibido_<codReclamo>`) en vez del canal
  dirigido `onNotifMsjTicketRecibido_U<codDesarrollador>` -- así CUALQUIER admin que abra este ticket
  recibe el refresco en vivo, no solo el usuario asignado (pedido explícito del desarrollador: "el
  chat en vivo deberia ser para todos"). Dispara las funciones de recarga de chat/adjuntos/info/agenda/
  tareas de este formulario cuando el origen no sea la propia sesión. Verificado con las dos sesiones:
  al enviar desde `detalleTicket`, el admin ve el chat actualizado sin F5.
- [x] 3.2 Agregar el indicador de "usuario escribiendo" equivalente a la tarea 2.3 (avatar + color de
  perfil propio vía `PROC_GET_USUARIOS_COLOR_PERFIL`, lista acumulada de activos, `NOMBRE` en vez de
  `ALIAS`), mostrándose mientras el cliente (o cualquier otro admin) tipea. Control nuevo
  `CHATESCRIBIENDO_TICKET_INTERNO` creado con `crear_control`.
- [x] 3.3 Compilar y verificar: `compilar_y_previsualizar` + relectura en frío del `form.json`/`form.html`.

## 4. Diagnóstico y fix de sincronización multi-pestaña (campana y listado de pruebaAdjuntos)

**Alcance final acotado a la campana**, a pedido explícito del desarrollador (no se diagnosticó en
vivo con consola -- el desarrollador ya tenía identificada la causa raíz por experiencia propia con el
hub). El listado de `pruebaAdjuntos?testNotificacion=1` queda explícitamente sin tocar (prototipo que
de todos modos deja de ser la vía de notificaciones reales, ver tarea nueva para BAUTISTAR).

- [x] 4.1 ~~Reproducir el caso reportado con diagnóstico en vivo/consola~~ -- omitido: el desarrollador
  ya identificó la causa raíz (el hub de SignalR usado por `ControlesChat` es 1 a 1 por identidad --
  `Conectar()` desde una pestaña nueva reemplaza la conexión "vigente" de esa identidad, dejando sin
  recibir broadcasts a la pestaña que no reconecta) sin necesitar reproducirlo paso a paso.
- [x] 4.2 Corregido en `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`: extraída la lógica de
  conexión de `inicializarCampanaNotificaciones()` a `reconectarCampanaNotificaciones()`, invocada una
  vez al cargar la página y de nuevo cada vez que la pestaña vuelve a foco
  (`document.addEventListener("visibilitychange", ...)` -> `ControlesChat.ConectarServidor()` +
  `Conectar()` + `ReSend()` de nuevo). Así la pestaña que el usuario está mirando reclama la conexión
  vigente de su identidad. No requiere `compilar_y_previsualizar` (Plantillas no tienen paso de
  compilación, a diferencia de los Forms).
- [ ] ~~4.3 Fix compartido con `pruebaAdjuntos`~~ -- descartado a pedido del desarrollador: el
  prototipo `CHAT_PRUEBA`/`?testNotificacion=1` queda sin tocar.
- [x] 4.4 Verificación: edición directa de `plantilla.js` (no hay `compilar_y_previsualizar` para
  Plantillas); pendiente de confirmación manual del desarrollador en vivo (ver 5.3).

Nota: el rediseño completo de las notificaciones (campana con dropdown, mensaje nuevo vs cambio de
estado, supresión de notificación cuando el chat en vivo ya está abierto) quedó cargado como una tarea
nueva para BAUTISTAR en el sistema de tickets JKmate, fuera de este change.

## 5. Testing

- [ ] 5.1 Testing automatizado (Playwright): **omitida a pedido del desarrollador** -- la verificación
  quedó cubierta por pruebas manuales con dos sesiones reales (ver 5.3), sin specs de Playwright
  nuevos/actualizados para `detalleTicket.spec.js`/`detalleTicketInterno.spec.js`.
- [x] 5.2 Testing con Claude in Chrome: NO USAR (según guardrail de memoria de este repo) -- reemplazado
  por verificación manual en los puntos que Playwright no cubrió.
- [x] 5.3 Verificación manual: indicador de "escribiendo" (avatar, color, nombre) y refresco en vivo del
  chat en ambos formularios, y el fix de reconexión en `visibilitychange` de la campana (sección 4.2)
  -- todo confirmado por el desarrollador con pruebas reales ("ya lo probé y funciona" / "confirmo lo
  probé y funciona"). El listado de `pruebaAdjuntos?testNotificacion=1` queda explícitamente sin
  tocar (ver sección 4).
