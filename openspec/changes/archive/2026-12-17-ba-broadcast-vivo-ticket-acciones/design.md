## Context

El mecanismo de broadcast en vivo ya existente (chat) usa `ControlesChat.Send(destino, mensaje,
evento)` / `ControlesChat.ReSend(callback, evento)` de SignalR, con `destino: ""` para hacer
broadcast a todos los suscriptos a un nombre de evento por ticket (`onMensajeTicketRecibido_<cod
Reclamo>`). Cada formulario arma ese nombre de evento en el `onLoad`
(`window.chatTicketEventoMensaje = "onMensajeTicketRecibido_" + codReclamo`) y se suscribe con
`ControlesChat.ReSend(...)` dentro de un `setTimeout(..., 2000)` (dar tiempo a que la conexión
SignalR esté lista). El envío pasa siempre por un wrapper silencioso,
`chatTicketEnviarSilencioso(mensaje, evento)` (confirmado en
`170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js:963-972`), que ya es genérico: no asume
ningún evento ni contenido de mensaje en particular, solo evita que un `Send()` roto corte el resto
del callback. Ver proposal.md - Why para el problema que motiva este change.

## Goals / Non-Goals

**Goals:**
- Un único canal de broadcast nuevo, independiente del de chat, con un campo `tipo` que le dice al
  receptor qué refrescar — en vez de un evento separado por acción o de simular un mensaje de chat.
- Reusar el wrapper silencioso y el patrón de suscripción (`ReSend` + `setTimeout`) ya validados por
  el canal de chat, sin reimplementarlos.

**Non-Goals:**
- No se toca el canal de chat (`onMensajeTicketRecibido_<codReclamo>`) ni el de "escribiendo"
  (`onEscribiendoTicketRecibido_<codReclamo>`): siguen funcionando exactamente igual.
- No se reemplaza el canal de notificación dirigida a la campana
  (`onNotifMsjTicketRecibido_U/C<cod>`): sigue existiendo en paralelo.
- No se rediseña el contenido de cada panel (info, tareas, presupuesto, agenda, cotización interna):
  cada `tipo` dispara el mismo `recargarXxx()` que ya existe, sin tocar su lógica interna.

## Decisions

### Un solo evento genérico con campo `tipo`, no un evento por acción
Evaluado explícitamente a pedido del desarrollador (tarea #7221, sección "pendiente de decidir"):
reusar `onMensajeTicketRecibido_<codReclamo>` simulando un mensaje de chat, vs. un evento nuevo por
cada acción, vs. un evento genérico único con un campo `tipo`.

- **Reusar el canal de chat**: descartado — mezclaría en el mismo stream mensajes de chat reales con
  eventos de sistema, complicando el filtro en `recargarMensajes()` (que hoy asume que todo lo que
  llega por ese canal es displayable como hito/mensaje) y acoplando dos conceptos que ya están
  separados en `detalle_ticket_interno/panel-cotizaciones-internas` y
  `detalle_ticket_interno/chat-en-vivo-mensajes`.
- **Un evento SignalR distinto por acción** (`onInfoActualizada_<cod>`, `onTareaVinculada_<cod>`,
  etc.): descartado — multiplica suscripciones (`ReSend`) y nombres de evento a mantener en 2+
  formularios por cada acción nueva que se agregue a futuro, sin ganar nada sobre un campo de datos.
- **Elegido**: un único canal `onTicketActualizadoRecibido_<codReclamo>` con un payload
  `{ desde, tipo }` (análogo a como el payload de chat ya lleva `desde` para el filtro de eco). El
  handler recibe todo en un solo `ReSend`, hace un `switch`/mapa `tipo -> recargarXxx` y despacha —
  agregar una acción futura (ej. "cambio de estado") es sumar un `case` al dispatcher, no un canal
  SignalR nuevo. Resuelve además el pedido explícito del desarrollador de "una sola llamada por cada
  cosa [acción], indicando el tipo para saber qué refrescar".

### Reuso de `chatTicketEnviarSilencioso` para el envío, nombre propio para la suscripción
`chatTicketEnviarSilencioso(mensaje, evento)` ya es agnóstica del evento/contenido — se reusa tal
cual para emitir los broadcasts de este canal nuevo (sin duplicar el wrapper try/catch). La
suscripción (receptor) sí necesita un dispatcher propio (`ticketActualizadoRecibirYDespachar` o
similar) porque la lógica de "qué recargar según `tipo`" es nueva y distinta de la de
`recargarMensajes()`.

### PRESUPUESTO y AGENDA se emiten desde los formularios embebidos, no desde detalleTicketInterno/detalleTicket
`abm/emisioncomprobantev2` y `abm/agendaEventoTickets` corren en un iframe propio (`#framePresupuesto`/
`#frameAgenda`) y son los que realmente persisten el presupuesto/evento de agenda — el formulario
contenedor solo detecta el cierre del modal y refresca localmente. Igual que `abm/misTareas` (ver
decisión de abajo), no comparten código fuente con `detalleTicketInterno`: cada uno duplica el
wrapper silencioso y arma `onTicketActualizadoRecibido_<codReclamo>` a partir del identificador de
ticket que reciben por querystring (`cod_reclamo` / `nroTicket` respectivamente), no de una variable
de formulario ya calculada.

El broadcast ignora el eco del propio emisor (mismo criterio que el canal de chat) por identidad de
usuario, no por pestaña/ventana — insuficiente para `abm/agendaEventoTickets`, cuyo guardado ocurre
en un documento distinto (el iframe) del que necesita refrescarse (la pestaña contenedora, mismo
usuario). `abm/emisioncomprobantev2` ya resolvía esto llamando directo a
`window.parent.recargarPresupuesto()`/`recargarInfoTicket()` al guardar; `abm/agendaEventoTickets`
no tenía ese llamado cruzado (dependía solo de un click sobre el modal contenedor, que no se dispara
desde dentro del iframe) y se le agregó el mismo patrón, independiente del broadcast.

### Formulario `abm/misTareas` emite al mismo canal sin tenerlo suscripto
`abm/misTareas` no se suscribe al canal (no muestra el detalle del ticket), pero sí necesita poder
emitir sobre `onTicketActualizadoRecibido_<codReclamo>` del ticket que se está vinculando. Esto
requiere construir el nombre de evento a partir del `codReclamo` de la tarea igual que hacen
`detalleTicket`/`detalleTicketInterno`, y llamar a `ControlesChat.Send("", payload, evento)`
envuelto en el mismo wrapper silencioso (duplicado en ese formulario, ya que no comparte código
fuente con `detalleTicketInterno`).

## Risks / Trade-offs

- [Un nuevo canal SignalR por ticket agrega una suscripción `ReSend` más en el `onLoad` de ambos
  formularios] → Mismo patrón que las dos suscripciones de chat ya existentes (mensaje +
  escribiendo); costo de implementación y de runtime equivalente, no un mecanismo nuevo a aprender.
- [Un `tipo` no contemplado llega al dispatcher (bug futuro o valor mal tipeado)] → El dispatcher
  SHALL ignorar silenciosamente cualquier `tipo` no reconocido (no lanzar error ni mostrar aviso),
  igual criterio que el resto de estos canales.
- [Dos broadcasts casi simultáneos sobre el mismo ticket (ej. agenda + info) podrían disparar
  recargas superpuestas] → Cada `recargarXxx()` ya es idempotente y independiente hoy (se invocan
  juntas al llegar un mensaje de chat); no se requiere serialización adicional.
- [`abm/misTareas`, `abm/emisioncomprobantev2` y `abm/agendaEventoTickets` duplican el wrapper
  silencioso y el armado del nombre de evento en vez de compartir código con `detalleTicketInterno`]
  → Aceptado: los formularios Low-Code de JK3 no comparten módulos JS entre sí (cada uno tiene su
  propio `eventos/`), duplicar unas pocas líneas es el patrón ya usado en este repo para lógica
  compartida entre formularios.
