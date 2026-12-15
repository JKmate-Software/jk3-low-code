## Context

Ver proposal.md - Why. Mecanismo ya existente que se reutiliza como transporte:
`ControlesChat.Send(destino, mensaje, evento)` / `ControlesChat.ReSend(callback, evento)` (SignalR),
ya usado en este Portal de Tickets de dos formas:

- **Dirigido** (campanita, `notificaciones/encabezado-estandar-y-recarga-en-vivo`): destino
  `onNotifMsjTicketRecibido_U<COD_USUARIO>` / `_C<COD_CLIENTE>`, atado a una fila insertada en
  `NOTIF_MENSAJE_TICKET`.
- **Broadcast scopeado por ticket** (chat en vivo/indicador "escribiendo" de `detalleTicket`/
  `detalleTicketInterno`, ver `170421168-FORM_ONLOAD.js`/`170421168-FORM_SCRIPTS.js`,
  `chatTicketEnviarSilencioso`/`enviarNotificacionSocketSilenciosa`): destino `""` (todos los
  conectados), evento con el `codReclamo` adentro del nombre (`onMensajeTicketRecibido_<cod>`) para
  que solo reaccione quien tiene ESE ticket abierto.

Esta tarea necesita un tercer modo, sin precedente todavía: broadcast a todos los conectados, **no**
scopeado por ticket (misTicketsInterno/misTickets no saben de antemano qué ticket van a necesitar
recargar), sin persistencia y sin aviso visible.

## Goals / Non-Goals

**Goals:**
- Un único canal/evento fijo, reusado por los 3 emisores (`detalleTicket`, `detalleTicketInterno`,
  `emisionReclamo`) y los 2 receptores (`misTicketsInterno`, `misTickets`).
- Reusar en cada receptor las funciones de recarga ya existentes (`cargarTickets`,
  `cargarConteoBandejas`, `cargarConteoMisPendientes`) -- no crear un endpoint ni un fetch nuevo.

**Non-Goals:**
- No se decide acá, formulario por formulario, en qué línea exacta de cada handler de cambio de
  estado/agenda va el disparo -- eso lo resuelve la implementación siguiendo el criterio ya fijado en
  la spec ("cualquier cambio que afecte visualmente a la grilla, no campo por campo").
- No se toca el mecanismo de campanita/`NOTIF_MENSAJE_TICKET` ni sus specs existentes.

## Decisions

### D1: Evento fijo `onGrillaTicketsRecargar`, no scopeado por ticket
A diferencia del chat en vivo (evento con `codReclamo` adentro, para que solo reaccione quien tiene
ESE ticket puntual abierto), acá el **mismo** evento sirve para cualquier ticket: el filtro de "me
importa o no" no es "¿tengo este ticket abierto?" sino "¿soy `misTicketsInterno` (siempre) o
`misTickets` del cliente dueño del ticket (según payload)?". Scopear el nombre del evento por ticket
no aportaría nada acá y obligaría a cada receptor a suscribirse a N canales sin saber de antemano
cuáles.

### D2: Payload mínimo `{ codReclamo, codCliente }`, sin `desde`
El patrón de chat en vivo usa `payload.desde` para ignorar el eco del propio emisor (necesario ahí
porque el emisor YA actualizó su propia UI localmente al enviar el mensaje, y volver a procesarlo
dupicaría la fila). Acá no aplica: `misTicketsInterno`/`misTickets` nunca son los que disparan el
evento, así que no hay eco propio que filtrar -- si el mismo usuario tiene `misTicketsInterno`
abierto en otra pestaña y modifica un ticket desde `detalleTicketInterno`, esa otra pestaña SÍ debe
recargarse iqual (así lo pide la spec: "sin importar si es asignado... debe llegar a todos"). No se
incluye `desde` en el payload por no tener ningún uso.

`codCliente` viaja siempre (incluso cuando lo dispara un usuario interno), porque es el único dato
que permite a `misTickets` decidir si el ticket le pertenece al cliente logueado.

### D3: Función de emisión duplicada por formulario (no un archivo compartido)
Igual que `enviarNotificacionSocketSilenciosa`/`chatTicketEnviarSilencioso` ya están duplicadas en
`detalleTicket` y `detalleTicketInterno` (cada formulario es un checkout independiente, sin un
mecanismo de import/require entre formularios JK3), la nueva función de emisión
(`dispararRecargaGrillaTickets(codReclamo, codCliente)` o nombre equivalente) se declara en el
`FORM_SCRIPTS` de cada uno de los 3 emisores, con el mismo cuerpo (mismo try/catch silencioso que ya
usan esas dos funciones existentes para tolerar que la conexión SignalR no esté lista todavía).

### D4: Receptor reusa las funciones de recarga ya existentes, sin nuevo fetch
`misTicketsInterno` ya tiene el patrón exacto de "recargar cards + grilla sin resetear filtros" en el
handler de `#selector-mostrar` (`170421179-FORM_SCRIPTS.js:300-301`,
`cargarConteoBandejas(); cargarTickets(filtrosActivos);`) y en el cambio de solapa (líneas 355-356,
que además dispara `cargarConteoMisPendientes()` cuando `solapaActiva === 'mias'`). El handler del
`ControlesChat.ReSend` nuevo replica esa misma combinación. `misTickets` ya scopea su propia consulta
por `_usuario.COD_CLIENTE` server-side (`P_COD_CLIENTE: _usuario.COD_CLIENTE` en su
`cargarTickets()`), así que alcanza con invocar `cargarTickets()` sin filtros nuevos una vez
confirmado client-side que `payload.codCliente === _usuario.COD_CLIENTE`.

## Risks / Trade-offs

- [Riesgo] Un `ControlesChat.ReSend` mal filtrado en `misTickets` podría recargar la grilla de un
  cliente aunque el ticket no sea suyo, si se olvida la comparación `codCliente` → Mitigación: la
  spec `misTickets/recarga-en-vivo-grilla-tickets` deja ese chequeo como requisito explícito con
  escenario negativo.
- [Riesgo] Mezclar "cambios triviales" (un mensaje de chat) con el disparo del broadcast generaría
  recargas innecesarias de grilla en todo el equipo cada vez que alguien comenta algo → Mitigación:
  las specs de `detalle_ticket`/`detalle_ticket_interno` dejan explícito el requisito negativo ("sin
  disparo ante acciones triviales").
