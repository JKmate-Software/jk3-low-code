## MODIFIED Requirements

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

Si el mensaje que originó el broadcast tenía adjunto(s), el emisor SHALL emitir un segundo broadcast
sobre el mismo canal `onMensajeTicketRecibido_<codReclamo>` recién cuando el/los adjunto(s) terminaron
de subirse y guardarse -- no en el momento de enviar el mensaje. Cada vez que
`abm/detalleTicket` recibe un broadcast de este canal (sea el primero, de texto, o este segundo, de
adjuntos ya guardados) SHALL volver a ejecutar `recargarMensajes()`, de forma que el bloque de adjunto
pendiente (mostrado con el mismo indicador de carga que usa la carga inicial del chat mientras
`PROC_GET_ADJUNTOS_TICKET_PORTAL` no trajo esa fila) se reemplace por el adjunto ya resuelto apenas
esté disponible, sin esperar a un F5.

#### Scenario: Mensaje nuevo desde detalleTicketInterno
- **WHEN** llega por `ControlesChat.ReSend` en `onMensajeTicketRecibido_123` un mensaje con
  `desde: "U17017111"` (un admin)
- **THEN** se ejecutan `recargarMensajes()`, `recargarInfoTicket()`, `recargarPresupuesto()`,
  `actualizarContadorAdjuntos()` y `recargarInformacionAgenda()` sin ningún F5

#### Scenario: Eco del propio envío ignorado
- **WHEN** llega por `ControlesChat.ReSend` en `onMensajeTicketRecibido_123` un mensaje con
  `desde: "C501"` y el cliente logueado en esta sesión es `COD_CLIENTE = 501`
- **THEN** no se ejecuta ninguna función de recarga

#### Scenario: Mensaje con un adjunto, recibido en vivo en otra pestaña
- **WHEN** desde `detalleTicketInterno` un admin envía un mensaje con un adjunto sobre el ticket 123,
  y `abm/detalleTicket` tiene ese mismo ticket abierto en otra pestaña
- **THEN** el texto del mensaje aparece de inmediato en `detalleTicket` (primer broadcast), el bloque
  del adjunto se muestra con el indicador de carga ya existente mientras el adjunto todavía no está
  guardado, y al llegar el segundo broadcast (emitido una vez que el adjunto terminó de subirse) el
  bloque se reemplaza por el adjunto ya renderizado, sin que el cliente necesite hacer F5

#### Scenario: Mensaje con varios adjuntos, resueltos todos antes del segundo broadcast
- **WHEN** el mensaje recibido en vivo tiene más de un adjunto
- **THEN** el segundo broadcast se emite solo después de que todos los adjuntos del mensaje
  terminaron de guardarse, y `recargarMensajes()` en la pestaña receptora los resuelve a todos en esa
  misma recarga

#### Scenario: Mensaje sin adjuntos no dispara un segundo broadcast
- **WHEN** el mensaje enviado no tiene ningún adjunto cargado
- **THEN** no se emite ningún segundo broadcast sobre `onMensajeTicketRecibido_<codReclamo>` -- el
  primero ya es suficiente, porque no hay ningún adjunto pendiente de resolver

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
