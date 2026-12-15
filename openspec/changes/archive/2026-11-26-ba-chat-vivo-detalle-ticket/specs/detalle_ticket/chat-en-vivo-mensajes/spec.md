## Purpose

Define cómo `abm/detalleTicket` (vista cliente) reacciona en vivo, sin recargar la página, al recibir
por `ControlesChat.ReSend` un mensaje nuevo o el indicador de "usuario escribiendo" de la otra parte,
sobre un canal broadcast compartido por ticket (no un canal dirigido a un destinatario puntual).

## ADDED Requirements

### Requirement: Refresco en vivo al recibir un mensaje nuevo en el ticket
`abm/detalleTicket` SHALL suscribirse por `ControlesChat.ReSend` al canal broadcast
`onMensajeTicketRecibido_<codReclamo>`. Al recibir en ese canal un mensaje cuyo campo `desde` no
coincide con la identidad propia (`"C" + COD_CLIENTE` del cliente logueado), el formulario SHALL
ejecutar `recargarMensajes()`, `recargarInfoTicket()`, `recargarPresupuesto()`,
`actualizarContadorAdjuntos()` y `recargarInformacionAgenda()` sin que el usuario recargue la página.
Este canal es independiente del mecanismo de notificación dirigida (`onNotifMsjTicketRecibido_*`, ver
capability `notificacion-mensaje-nuevo`) usado para el badge de la campana -- el broadcast por ticket
existe específicamente para que el chat en vivo funcione sin F5 sin depender de a quién esté dirigida
la notificación.

#### Scenario: Mensaje nuevo desde detalleTicketInterno
- **WHEN** llega por `ControlesChat.ReSend` en `onMensajeTicketRecibido_123` un mensaje con
  `desde: "U17017111"` (un admin)
- **THEN** se ejecutan `recargarMensajes()`, `recargarInfoTicket()`, `recargarPresupuesto()`,
  `actualizarContadorAdjuntos()` y `recargarInformacionAgenda()` sin ningún F5

#### Scenario: Eco del propio envío ignorado
- **WHEN** llega por `ControlesChat.ReSend` en `onMensajeTicketRecibido_123` un mensaje con
  `desde: "C501"` y el cliente logueado en esta sesión es `COD_CLIENTE = 501`
- **THEN** no se ejecuta ninguna función de recarga

### Requirement: Indicador de "usuario escribiendo" con avatar, por ticket
Mientras cualquier admin está escribiendo en `detalleTicketInterno` sobre el mismo ticket,
`abm/detalleTicket` SHALL mostrar un indicador de "escribiendo" con un avatar circular (iniciales +
color) y el `NOMBRE` (no `ALIAS`) de quien tipea, emitido con el mismo throttle (~600ms) que usa
`abm/pruebaAdjuntos?nroTicket` sobre el canal broadcast `onEscribiendoTicketRecibido_<codReclamo>`, y
SHALL ocultarlo al perder el foco del campo de mensaje o al enviarse un mensaje. El indicador SHALL
soportar más de un "escribiendo" simultáneo (acumulando una lista de activos, mostrando el primero más
un contador "+N" de los demás), ya que más de un admin puede tener el ticket abierto a la vez.

#### Scenario: Indicador aparece mientras el otro lado escribe
- **WHEN** un admin tipea en el campo de mensaje de `detalleTicketInterno` sobre el mismo ticket
- **THEN** `abm/detalleTicket` muestra el indicador de "escribiendo" (avatar + `NOMBRE`) dentro de los
  ~600ms

#### Scenario: Indicador desaparece al enviar o perder foco
- **WHEN** el admin que estaba escribiendo envía el mensaje o saca el foco del campo de texto
- **THEN** ese admin deja de aparecer en la lista de activos, y si no queda nadie más escribiendo el
  indicador deja de mostrarse en `abm/detalleTicket`

### Requirement: Los Send() de broadcast nunca muestran un error visible
Todo `ControlesChat.Send()` emitido para el chat en vivo o el indicador de "escribiendo" (mensaje
nuevo, escribiendo true/false) SHALL pasar por un wrapper silencioso (try/catch + `.catch()`) que
nunca muestre un `BSAlert`/aviso visible al usuario, incluso si la conexión SignalR todavía no está
lista (ventana típica: los primeros ~2s tras cargar la página). El wrapper SHALL además garantizar que
el resto del callback donde se invoca (ej. el éxito de `enviarMensaje()`) sigue ejecutándose aunque el
`Send()` falle.

#### Scenario: Send() falla por conexión no lista, sin cortar el resto del callback
- **WHEN** el usuario envía un mensaje inmediatamente después de cargar la página, antes de que
  `ControlesChat.Conectar()` haya terminado, y el `Send()` del broadcast de mensaje tira una excepción
- **THEN** no se muestra ningún error visible, y el resto del callback de éxito (guardado de adjuntos,
  notificación dirigida al usuario asignado) se ejecuta igual
