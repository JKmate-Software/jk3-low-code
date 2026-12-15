## Context

Ver `proposal.md` -- `Why`/`What Changes` para la motivación y el alcance general. Este documento
cubre únicamente las decisiones técnicas necesarias para implementarlo.

Estado actual relevado en el repo (no asumido, verificado leyendo el código real):

- **`abm/detalleTicket`** (cliente): `enviarMensaje()` en `eventos/170421168-FORM_SCRIPTS.js` solo
  llama a `WebserviceJKMT.Ejecutar("PROC_INS_MEN_TICKET_PORTAL", {P_COD_RECLAMO, P_COD_USUARIO:
  _usuario.COD_USUARIO, P_MENSAJE, P_ES_INTERNO: 0, ...})`. No usa `ControlesChat` todavía.
  `recargarInfoTicket()` ya trae `COD_USUARIO_ASIGNADO` y `COD_CLIENTE_TICKET` vía
  `PROC_GET_INFO_TICKET_PORTAL` (confirmado en su DDL), pero `cargarInformacionTicket()` solo los usa
  para pintar la UI -- no los guarda en `estadoActual`.
- **`abm/detalleTicketInterno`** (admin): dos funciones de envío distintas, confirmado por el valor
  de `P_ES_INTERNO` que mandan a `PROC_INS_MEN_TICKET_PORTAL`: `enviarMensaje()`
  (`BUTTON_ENVIAR_CLICK`, `P_ES_INTERNO: 0`) es el mensaje **visible para el cliente**;
  `enviarMensajeInterno()` (`BUTTON_ENVIAR_INTERNO_CLICK`, `P_ES_INTERNO: 1`) es una nota interna que
  el cliente nunca ve. La notificación solo se dispara desde `enviarMensaje()`. `recargarInfoTicket()`
  también trae `COD_CLIENTE_TICKET` del mismo SP.
- **`abm/pruebaAdjuntos`**: ya tiene un prototipo completo de notificaciones (tabla/SPs
  `*_CHAT_PRUEBA`, vista `?notificaciones=1`, canal `onNotifChatPruebaRecibido_34`) sobre un chat
  ficticio por `nroTicket`, sin relación con `RECLAMOS`/mensajes reales. Queda intacto, en paralelo.
  Decisión ya confirmada con el desarrollador: **no** reusar/extender esa tabla/esos SPs.
- **Plantilla "Portal de Tickets"**: es compartida por sesiones de cliente portal y de
  admin/soporte (`plantilla.js`): una sesión de cliente trae `COD_CLIENTE_LOGIN` (global, seteado
  desde la respuesta de login, representa la empresa/cliente logueado); `_usuario.COD_USUARIO` existe
  en ambos tipos de sesión (`esAdmin = _usuario.DE_CREAR === 1` distingue el rol). La condición de
  visibilidad de la campana (`_usuario.COD_USUARIO === 34`) es independiente de si esa sesión es de
  cliente o de admin -- no hace falta saberlo para cumplir el criterio de aceptación, solo evaluar la
  condición literal.
- Mecanismo de sockets (`ControlesChat.Conectar/Send/ReSend`): `Conectar(id)` registra la conexión
  actual bajo `id` en el hub; `Send(destino, mensaje, evento)` con `destino` no vacío entrega el
  mensaje únicamente a las conexiones registradas bajo ese `id` (dirigido); `destino = ""` es
  broadcast a todos los conectados (lo que usa hoy `pruebaAdjuntos` y que esta tarea tiene prohibido
  para los canales nuevos).

## Goals / Non-Goals

**Goals:**
- Definir el modelo de datos nuevo (tabla + SPs) para notificaciones de mensajes reales de ticket,
  independiente de `CHAT_PRUEBA`.
- Definir cómo se resuelve el destinatario en cada dirección (cliente→usuario, usuario→cliente) con
  los datos que el formulario ya tiene cargados, sin pedir un webservice de lectura extra donde no
  hace falta.
- Definir el esquema de identidades de `Conectar`/`Send` para que un `COD_USUARIO` y un `COD_CLIENTE`
  con el mismo valor numérico nunca se crucen al rutear un mensaje dirigido.
- Mantener la implementación en `detalleTicket`/`detalleTicketInterno` mínima y acotada (unas pocas
  líneas agregadas a una función que ya existe), reservando cualquier solución menos prolija para
  `pruebaAdjuntos` (pedido explícito del desarrollador).

**Non-Goals:**
- No se diseña un modelo de notificaciones generalizable a todos los usuarios -- la tabla nueva
  alcanza para la prueba acotada a `COD_USUARIO=34`, generalizar es trabajo futuro fuera de esta
  tarea.
- No se resuelve el posible choque de namespace `COD_USUARIO`/`COD_CLIENTE` en el hub de sockets de
  forma genérica para todo el sistema -- solo se evita puntualmente para los canales nuevos de esta
  tarea (ver Decisión 4).

## Decisions

### Decisión 1 -- Tabla y SPs nuevos, dedicados

Tabla `NOTIF_MENSAJE_TICKET` (20 caracteres, deja margen para el prefijo `COD_` de 31):

```sql
CREATE TABLE NOTIF_MENSAJE_TICKET (
    COD_NOTIF_MENSAJE_TICKET INTEGER NOT NULL,
    COD_RECLAMO INTEGER NOT NULL,
    COD_MENSAJE_CLIENTE INTEGER NOT NULL,
    COD_USUARIO_DESTINO INTEGER,
    COD_CLIENTE_DESTINO INTEGER,
    VISTA SMALLINT DEFAULT 0 NOT NULL,
    FECHA_HORA TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT PK_NOTIF_MENSAJE_TICKET PRIMARY KEY (COD_NOTIF_MENSAJE_TICKET)
);
```

`COD_USUARIO_DESTINO`/`COD_CLIENTE_DESTINO` son mutuamente excluyentes por fila: una notificación
cliente→usuario completa solo `COD_USUARIO_DESTINO`; una usuario→cliente completa solo
`COD_CLIENTE_DESTINO`. Se modelan como dos columnas nullable (no una columna + un flag de tipo) para
que `PROC_LIST_NOTIF_MSJ_TICKET`/`PROC_GET_CANT_NOTIF_MSJ_TICKET` puedan filtrar con un `WHERE`
directo sin casos.

SPs nuevos (contrato `RESULTADO`/`MENSAJE_ERROR` en los que insertan/modifican, ver
`firebird-conventions`; los de solo lectura devuelven el dataset sin ese contrato, igual que
`PROC_GET_NOTI_CHAT_PRUEBA`):
- `PROC_INS_NOTIF_MSJ_TICKET(P_COD_RECLAMO, P_COD_MENSAJE_CLIENTE, P_COD_USUARIO_DESTINO,
  P_COD_CLIENTE_DESTINO)` -- inserta la notificación (exactamente uno de los dos destino viene
  informado, el otro `undefined`/omitido desde el JS).
- `PROC_GET_CANT_NOTIF_MSJ_TICKET(P_COD_USUARIO, P_COD_CLIENTE)` -- cuenta pendientes (`VISTA = 0`)
  para el destinatario que corresponda (exactamente uno de los dos parámetros viene informado).
- `PROC_LIST_NOTIF_MSJ_TICKET(P_COD_USUARIO, P_COD_CLIENTE)` -- lista pendientes del destinatario
  actual (mismo criterio de parámetro informado), trayendo también `COD_RECLAMO` y el nombre de quien
  mandó el mensaje para pintar el listado en `pruebaAdjuntos`.
- `PROC_MARCAR_VISTA_NOTIF_TICKET(P_COD_NOTIF_MENSAJE_TICKET)` -- marca una notificación puntual
  como vista.
- `PROC_MARCAR_TODAS_NOTIF_TICKET(P_COD_USUARIO, P_COD_CLIENTE)` -- marca todas las del destinatario
  actual como vistas.

Todos los nombres de tabla/SP están dentro del límite de 31 caracteres de Firebird 3 (el más largo,
`PROC_GET_CANT_NOTIF_MSJ_TICKET`, tiene 30).

**Alternativa descartada**: extender `CHAT_PRUEBA` y sus SPs -- descartada por pedido explícito del
desarrollador (mezclaría datos de prueba con el flujo real y acoplaría este cambio al prototipo).

### Decisión 2 -- Resolución del destinatario sin webservice nuevo de lectura

`PROC_GET_INFO_TICKET_PORTAL` (ya usado por los tres formularios) devuelve `COD_USUARIO_ASIGNADO` y
`COD_CLIENTE_TICKET` en la misma fila que hoy se usa para pintar la UI. En vez de agregar un
webservice de lectura nuevo:

- En `detalleTicket` y `detalleTicketInterno`, `cargarInformacionTicket(datos)` agrega dos líneas:
  `estadoActual.codUsuarioAsignado = datos.COD_USUARIO_ASIGNADO ?? null;` y
  `estadoActual.codClienteTicket = datos.COD_CLIENTE_TICKET ?? null;`.
- `enviarMensaje()` en `detalleTicket`, tras un `OK === 1` de `PROC_INS_MEN_TICKET_PORTAL`: si
  `estadoActual.codUsuarioAsignado` es `null`, no notifica (cumple el criterio de "ticket sin
  asignar"); si no, llama a `PROC_INS_NOTIF_MSJ_TICKET` y luego `ControlesChat.Send` dirigido a ese
  usuario.
- `enviarMensaje()` en `detalleTicketInterno` (el de `BUTTON_ENVIAR_CLICK`, nunca
  `enviarMensajeInterno()`), tras el mismo `OK === 1`: usa `estadoActual.codClienteTicket` como
  destinatario (siempre presente -- un ticket siempre tiene cliente dueño).

**Alternativa descartada**: pedir `COD_USUARIO_ASIGNADO`/`COD_CLIENTE_TICKET` con una llamada propia
al momento de enviar el mensaje -- innecesario, el dato ya está en memoria desde la carga del
formulario/última recarga de info, y agregar una llamada extra ahí contradice el pedido de mantener
la lógica simple en estos dos formularios.

### Decisión 3 -- `COD_MENSAJE_CLIENTE` para `PROC_INS_NOTIF_MSJ_TICKET`

Verificado con `extract_ddl` sobre `PROC_INS_MEN_TICKET_PORTAL` (no se modifica ese SP, solo se lee su
salida): su `RETURNS` ya incluye `COD_MENSAJE_CLIENTE` (junto a `OK`, `ERROR_MSG`,
`COD_RESULTADO_RECLAMO`), poblado con `GEN_ID(GEN_MENSAJES_CLIENTES, 1)` en el `INSERT INTO
MENSAJES_CLIENTES` real del mensaje. `enviarMensaje()` en ambos formularios ya recibe ese valor en
`resultados[0].COD_MENSAJE_CLIENTE` -- se usa tal cual como `P_COD_MENSAJE_CLIENTE` al llamar a
`PROC_INS_NOTIF_MSJ_TICKET`, sin necesidad de tocar `PROC_INS_MEN_TICKET_PORTAL` ni de correr
`JKMT_DONDE_SE_USA` (no se modifica ningún objeto existente en este change).

### Decisión 4 -- Identidades de socket con prefijo para evitar choque `COD_USUARIO`/`COD_CLIENTE`

`COD_USUARIO` y `COD_CLIENTE` son dos secuencias numéricas independientes -- nada impide que un
`COD_USUARIO_ASIGNADO = 34` y un `COD_CLIENTE_TICKET = 34` coexistan. Para que `Conectar`/`Send` no
entreguen un mensaje al destinatario equivocado, las identidades de esta tarea llevan un prefijo de
una letra:

- Lado usuario/admin: `Conectar("U" + _usuario.COD_USUARIO)`; destino de un `Send` dirigido a un
  usuario: `"U" + codUsuarioDestino`.
- Lado cliente: `Conectar("C" + COD_CLIENTE_LOGIN)` (global ya existente en `plantilla.js`) o, dentro
  de `detalleTicket`, `"C" + estadoActual.codClienteTicket`/el `COD_CLIENTE` del cliente logueado
  (confirmar en el formulario cuál variable expone ese valor en ese contexto); destino de un `Send`
  dirigido a un cliente: `"C" + codClienteDestino`.

Nombre de canal (evento `ReSend`/`Send`), un canal por dirección, no por ticket (a diferencia del
chat de `pruebaAdjuntos`, acá el destinatario es fijo independientemente de qué ticket originó el
mensaje):
- `"onNotifMsjTicketRecibido_U" + codUsuarioDestino` (cliente → usuario).
- `"onNotifMsjTicketRecibido_C" + codClienteDestino` (usuario → cliente).

La campana de "Portal de Tickets" (sesión con `_usuario.COD_USUARIO === 34`) hace `Conectar("U" + 34)`
al cargar la plantilla y escucha `onNotifMsjTicketRecibido_U34`.

**Alternativa descartada**: usar el `COD_USUARIO`/`COD_CLIENTE` crudo sin prefijo, como hace hoy
`pruebaAdjuntos` -- válido ahí porque el prototipo nunca mezcla ambos tipos de id en el mismo canal,
pero esta tarea sí lo necesita en las dos direcciones.

### Decisión 5 -- Webservice de conteo acepta ambos parámetros, nullable

`PROC_GET_CANT_NOTIF_MSJ_TICKET(P_COD_USUARIO, P_COD_CLIENTE)`: la plantilla "Portal de Tickets" lo
llama siempre con `P_COD_USUARIO: _usuario.COD_USUARIO`, y además con `P_COD_CLIENTE:
COD_CLIENTE_LOGIN` únicamente cuando esa sesión es de cliente (`COD_CLIENTE_LOGIN` distinto de 0/
`undefined` -- ver `plantilla.js`). El SP cuenta por el que venga informado. Evita tener que resolver
en el design si `COD_USUARIO=34` de la prueba es una sesión de cliente o de admin -- el mismo
webservice sirve para ambos casos sin ramas nuevas en el JS de la plantilla más allá de armar el
parámetro opcional.

### Decisión 6 -- Parámetro de URL en `pruebaAdjuntos`

`?testNotificacion` (sugerido en la tarea original), para no pisar el `?notificaciones=1` ya usado
por el prototipo de `CHAT_PRUEBA`. Al detectarlo en `FORM_onLoad.js`, se agrega un bloque nuevo
análogo al de `?notificaciones=1` pero que llama a `PROC_LIST_NOTIF_MSJ_TICKET`/
`PROC_MARCAR_VISTA_NOTIF_TICKET`/`PROC_MARCAR_TODAS_NOTIF_TICKET` en vez de los `*_CHAT_PRUEBA` --
sin tocar el bloque existente.

## Risks / Trade-offs

- [El choque de namespace `COD_USUARIO`/`COD_CLIENTE` en el hub de sockets es un problema latente del
  mecanismo `ControlesChat` en general, no solo de esta tarea] → Mitigado acá con el prefijo `U`/`C`
  (Decisión 4); queda documentado como señal para generalizar el prefijo al resto del sistema el día
  que se saque esto de "prueba acotada a un usuario".
- [La prueba queda hardcodeada a `COD_USUARIO=34` en el JS de la plantilla, igual que el prototipo de
  `pruebaAdjuntos` ya hardcodea el mismo valor] → Aceptado, es el alcance pedido; generalizar es
  trabajo futuro explícitamente fuera de alcance.
