## Context

Ver `proposal.md` — Why/What Changes. El mecanismo de notificación dirigida ya existe y funciona
(`NOTIF_MENSAJE_TICKET`, `PROC_INS_NOTIF_MSJ_TICKET`, `PROC_GET_CANT_NOTIF_MSJ_TICKET`,
`PROC_LIST_NOTIF_MSJ_TICKET`, `PROC_MARCAR_VISTA_NOTIF_TICKET`, `PROC_MARCAR_TODAS_NOTIF_TICKET`,
canales `onNotifMsjTicketRecibido_U<COD_USUARIO>`/`onNotifMsjTicketRecibido_C<COD_CLIENTE>` vía
`ControlesChat`). La tabla real es:

```
NOTIF_MENSAJE_TICKET (
    COD_NOTIF_MENSAJE_TICKET INTEGER NOT NULL,
    COD_RECLAMO INTEGER NOT NULL,
    COD_MENSAJE_CLIENTE INTEGER NOT NULL,   -- FK a MENSAJES_CLIENTES, NOT NULL
    COD_USUARIO_DESTINO INTEGER,
    COD_CLIENTE_DESTINO INTEGER,
    VISTA SMALLINT DEFAULT 0 NOT NULL,
    FECHA_HORA TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL
)
```

`COD_MENSAJE_CLIENTE` es FK `NOT NULL` a `MENSAJES_CLIENTES` — una notificación de "cambio de
estado" no tiene un mensaje de cliente asociado, así que la tabla tal cual no admite ese caso sin
modificarla.

## Goals / Non-Goals

**Goals:**
- Permitir que `NOTIF_MENSAJE_TICKET` represente tanto "mensaje nuevo" como "cambio de estado",
  distinguibles por el listado de la campana.
- Mantener compatibilidad binaria con los procedures ya linkeados (no romper la firma que ya
  consumen `plantilla.js` y `pruebaAdjuntos`).

**Non-Goals:**
- No se rediseña el mecanismo de canales SignalR/`ControlesChat` existente.
- No se migra `pruebaAdjuntos` del prototipo `CHAT_PRUEBA` a `ControlesChat` real (fuera de alcance,
  ver proposal.md).
- No se normaliza el envío de "descripción" de la notificación en una tabla de catálogo — el texto
  se arma en el cliente a partir del tipo + datos del reclamo, igual que hace hoy el prototipo.

## Decisions

### 1. Reusar `NOTIF_MENSAJE_TICKET` agregando `TIPO_NOTIF` y haciendo `COD_MENSAJE_CLIENTE` nullable

En vez de crear una tabla nueva (`NOTIF_CAMBIO_ESTADO_TICKET`), se agrega a `NOTIF_MENSAJE_TICKET`:
- `TIPO_NOTIF SMALLINT DEFAULT 1 NOT NULL` (`1` = mensaje nuevo, `2` = cambio de estado). Se elige
  `SMALLINT` con default `1` para que las filas existentes (todas "mensaje nuevo" hoy) no requieran
  backfill explícito más allá del default.
- `COD_MENSAJE_CLIENTE` pasa a ser nullable (se quita el `NOT NULL`, se mantiene la FK) — queda
  `NULL` para notificaciones de tipo cambio de estado.
- `ESTADO_NUEVO VARCHAR(50)` (nullable): texto del nuevo ESTADO del reclamo, para que el listado
  arme "El ticket #<nro> cambió de estado a <ESTADO_NUEVO>" sin tener que resolverlo con un JOIN
  extra en cada consulta.

**Alternativas consideradas:**
- *Tabla nueva `NOTIF_CAMBIO_ESTADO_TICKET`*: evita tocar una tabla con filas existentes, pero
  obliga a `PROC_LIST_NOTIF_MSJ_TICKET`/`PROC_GET_CANT_NOTIF_MSJ_TICKET`/
  `PROC_MARCAR_VISTA_NOTIF_TICKET`/`PROC_MARCAR_TODAS_NOTIF_TICKET` a hacer `UNION` contra dos
  tablas en cada consulta, duplicando lógica de marcado/conteo. Se descarta por mayor complejidad
  para un caso que la tabla existente ya puede representar con dos columnas nuevas.
- *Reusar `COD_MENSAJE_CLIENTE` apuntando a un mensaje de sistema sintético*: evitaría el cambio de
  esquema, pero obligaría a insertar un registro falso en `MENSAJES_CLIENTES` por cada cambio de
  estado, contaminando el historial de mensajes del ticket. Descartado.

Este ALTER TABLE y los ALTER de los procedures afectados se escriben como script en
`db-scripts/detalleTicketInterno/pendientes/` (ver `CLAUDE.md` — ningún DDL corre directo), a la
espera de confirmación explícita del desarrollador.

### 2. Procedures a modificar (ampliar firma, no romper contrato)
- `PROC_INS_NOTIF_MSJ_TICKET`: agregar parámetros opcionales `P_TIPO_NOTIF` (default `1`) y
  `P_ESTADO_NUEVO` (default `NULL`); `P_COD_MENSAJE_CLIENTE` pasa a aceptar `NULL`.
- `PROC_LIST_NOTIF_MSJ_TICKET`: agregar `TIPO_NOTIF` y `ESTADO_NUEVO` a las columnas de salida, para
  que el cliente arme el texto de cada fila sin heurísticas adicionales.
- `PROC_GET_CANT_NOTIF_MSJ_TICKET`/`PROC_MARCAR_VISTA_NOTIF_TICKET`/`PROC_MARCAR_TODAS_NOTIF_TICKET`:
  sin cambio de firma — ya operan por `COD_USUARIO_DESTINO`/`COD_CLIENTE_DESTINO`/`VISTA`, válidos
  para ambos tipos.

Agregar un parámetro con default cuenta como riesgo BAJO en la tabla de `JKMT_DONDE_SE_USA` del
skill `jkmate-propose` (agregar columna de salida / parámetro con default), no ALTO, porque ningún
consumidor existente deja de funcionar.

### 3. Detección de "chat en vivo abierto" para suprimir notificación
Se reutiliza conceptualmente el patrón ya existente en `pruebaAdjuntos`
(`chatPruebaEsDestinatarioNotif`/`PROC_MARCAR_LEIDO_CHAT_PRUEBA`, que marca como leído al toque si
el destinatario tiene el chat de prueba abierto) pero resuelto del lado del emisor: antes de llamar
a `PROC_INS_NOTIF_MSJ_TICKET`, `detalleTicket`/`detalleTicketInterno` consultan (o reciben por el
mismo socket) si el destinatario tiene activa la suscripción del chat en vivo
(`ba-chat-vivo-detalle-ticket`) para ESE `COD_RECLAMO` puntual, y si es así, omiten la llamada.
Se prefiere resolverlo en el emisor (no insertar) antes que insertar y marcar como vista al toque,
para no generar una fila que de todos modos nunca se muestra — evita un INSERT/UPDATE innecesario
por cada mensaje cuando el destinatario está activo en el ticket.

**Alternativa considerada**: marcar como vista automáticamente apenas se genera (mismo patrón que
`chatPruebaEsDestinatarioNotif`). Se descarta como estrategia principal por el costo de escritura
extra, pero queda como fallback si el mecanismo de detección en el emisor no cubre un caso (p. ej.
condición de carrera entre el envío del mensaje y la suscripción del chat en vivo).

### 4. Auto-marcado como vista al entrar al ticket (complementa la supresión de Decisión 3)

Además de suprimir el alta cuando el chat en vivo ya está abierto, `FORM_onLoad` de
`detalleTicket`/`detalleTicketInterno` consulta `PROC_LIST_NOTIF_MSJ_TICKET` filtrando del lado del
cliente las notificaciones `TIPO_NOTIF = 1` ("mensaje nuevo") pendientes del `COD_RECLAMO` actual para
el usuario/cliente logueado, y llama `PROC_MARCAR_VISTA_NOTIF_TICKET` por cada
`COD_NOTIF_MENSAJE_TICKET` encontrado. No requiere un procedure nuevo: reusa el listado ya ampliado
(Decisión 1/2) y el procedure de marcado existente.

Esto no reemplaza la supresión de Decisión 3 (que sigue siendo la vía principal, evita el
INSERT/UPDATE innecesario) sino que actúa como red de seguridad para el caso documentado como riesgo
en esa decisión: una condición de carrera entre el envío del mensaje y la suscripción del chat en
vivo podría dejar pasar una notificación que el destinatario, de hecho, ya está viendo porque entró al
ticket. Con este auto-marcado, aunque la notificación llegue a insertarse, queda marcada como vista
apenas el destinatario abre el ticket — nunca se la ve como pendiente en el dropdown de la campana.

**Alcance**: solo notificaciones del `COD_RECLAMO` del ticket que se está abriendo, nunca todas las
pendientes del usuario (eso ya lo cubre "Marcar todas" en el dropdown, acción explícita del usuario).

## Risks / Trade-offs

- [Riesgo] El `ALTER TABLE NOTIF_MENSAJE_TICKET` con columna `NOT NULL DEFAULT` sobre una tabla con
  filas existentes requiere que Firebird aplique el default a las filas ya insertadas — confirmar en
  el script de `db-scripts/` que el `ALTER` usa `DEFAULT` antes del `NOT NULL` para que no falle por
  filas preexistentes. → Mitigación: el script se revisa y confirma manualmente antes de aplicarse
  (protocolo estándar del repo).
- [Riesgo] Ampliar `PROC_LIST_NOTIF_MSJ_TICKET` con columnas nuevas de salida es riesgo BAJO per se,
  pero si algún consumidor no contemplado hace `SELECT *` posicional en vez de por nombre de columna
  podría romperse. → Mitigación: correr `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN := 'PROC_LIST_NOTIF_MSJ_TICKET', ...)`
  en la fase de apply antes de modificar el procedure, y revisar cada consumidor encontrado.
- [Riesgo] La detección de "chat en vivo abierto" del lado del emisor depende de un estado en
  memoria/socket del destinatario (no hay tabla de presencia persistida) — una desconexión abrupta
  del destinatario podría dejar al emisor creyendo que sigue "viendo" el ticket y suprimir una
  notificación legítima. → Mitigación: usar el mismo evento de desconexión/cleanup que ya maneja
  `ba-chat-vivo-detalle-ticket` para dar de baja la suscripción; documentar el caso límite en
  `tasks.md` para que el desarrollador lo verifique al implementar.

## Migration Plan

1. Escribir el script de `ALTER TABLE NOTIF_MENSAJE_TICKET` (agregar `TIPO_NOTIF`, `ESTADO_NUEVO`,
   quitar `NOT NULL` de `COD_MENSAJE_CLIENTE`) en `db-scripts/detalleTicketInterno/pendientes/`.
2. Modificar los procedures afectados (ver Decisión 2) y confirmar con el desarrollador antes de
   aplicar el script de alteración de tabla.
3. Implementar la UI de dropdown en la plantilla, el alta de notificación de cambio de estado en
   `detalleTicketInterno`, y la supresión por chat en vivo en `detalleTicket`/`detalleTicketInterno`.
4. No hay rollback de datos necesario: las columnas nuevas son nullable/con default, por lo que un
   rollback de código no requiere revertir el `ALTER TABLE` (las columnas simplemente dejan de
   usarse).

## Revisión post-implementación (sesión de apply + pruebas en vivo con el desarrollador)

Varias decisiones de este documento cambiaron durante la implementación, a partir de pruebas en
vivo reales (no solo tests automatizados). Se documentan acá para que `openspec-archive-change`
sincronice los specs finales correctamente.

### Decisión 1 revisada: catálogo `TIPO_NOTIF_TICKET` en vez de SMALLINT suelto

Pedido explícito del desarrollador al confirmar el script de BD: "va a haber muchos [tipos], de
momento son dos nomás pero dejá la puerta abierta a más posibilidades". En vez de `TIPO_NOTIF
SMALLINT` suelto, se creó una tabla catálogo `TIPO_NOTIF_TICKET (COD_TIPO_NOTIF, DESCRIPCION)` con
FK desde `NOTIF_MENSAJE_TICKET.TIPO_NOTIF`, y `PROC_LIST_NOTIF_MSJ_TICKET` ahora también devuelve
`DESCRIPCION_TIPO_NOTIF` (JOIN contra el catálogo) para que el cliente no tenga que hardcodear el
texto de cada tipo. Agregar un tipo nuevo a futuro es un `INSERT` en el catálogo, no un cambio de
esquema. Terminó con 4 filas: 1=Mensaje nuevo, 2=Cambio de estado, 3=Presupuesto aprobado,
4=Presupuesto rechazado (ver más abajo).

**Bug encontrado y corregido durante la implementación**: el webservice JK3 que expone
`PROC_INS_NOTIF_MSJ_TICKET` manda SIEMPRE un valor para cada parámetro declarado -- un caller que no
informa `P_TIPO_NOTIF` recibe `NULL` explícito, no el `DEFAULT 1` de la firma del procedure (el
`DEFAULT` de Firebird solo aplica cuando el caller pasa MENOS argumentos posicionales, nunca cuando
pasa `NULL` explícito). Esto rompía la notificación de "mensaje nuevo" común (no solo la de cambio
de estado). Se corrigió agregando `P_TIPO_NOTIF = COALESCE(:P_TIPO_NOTIF, 1);` al entrar al
procedure (script `fix-tipo-notif-null-webservice.sql`).

### Decisión 3 revisada: se descartó el "ping/pong" de presencia, vuelve el fallback como estrategia principal

El mecanismo de ping/pong por socket (propuesto y aprobado inicialmente para esta decisión) resultó
poco confiable en pruebas en vivo reales: timeout insuficiente, condición de carrera en el primer
mensaje de una sesión de chat, y riesgo de interferir con otros `ReSend()` del mismo canal. Tras
varias iteraciones fallidas, se decidió en conjunto con el desarrollador **descartarlo por completo**
y adoptar la alternativa que este mismo documento ya había descartado originalmente como fallback:
`notificarMensajeNuevoACliente`/`notificarMensajeNuevoAUsuario` SIEMPRE insertan/emiten, sin
chequeo de presencia previo. Lo que evita que quede una notificación pendiente mientras el
destinatario ya está viendo el ticket es el auto-marcado (Decisión 4), ahora reforzado para correr
no solo en `FORM_onLoad` sino también cada vez que llega un mensaje en vivo de ese ticket (el mismo
broadcast `chatTicketEventoMensaje` que ya refresca el chat) y cada vez que llega CUALQUIER
notificación nueva por el socket propio mientras la página sigue abierta (`window.alRecibirNotificacionPropia`,
enganchado en `reconectarCampanaNotificaciones()` de `plantilla.js`). Puede quedar un parpadeo breve
del badge (notificación insertada y casi inmediatamente marcada vista) en vez de nunca aparecer,
pero es mucho más simple y confiable que el ping/pong.

### Ampliación de alcance: más acciones disparan "cambio de estado", y un tipo nuevo de notificación

Pedido explícito del desarrollador durante las pruebas en vivo (fuera del alcance original del
proposal, que solo cubría el modal "Editar información"):

- **Finalizar ticket** (`PROC_CERRAR_TICKET_PORTAL`) y **agendar un evento** (`PROC_GRABAR_EVT_TICKETS`)
  también cambian el `RESULTADO`/categoría de `ESTADO` del ticket, y ahora también notifican al
  cliente. Para "guardar info"/"finalizar" se reusa el mecanismo centralizado en
  `cargarInformacionTicket()` (compara `estadoActual.estadoAnteriorParaNotifCliente`, marcado por el
  handler que dispara la acción, contra el `ESTADO` que resuelve `recargarInfoTicket()` después).
  Para "agendar", como corre en un formulario separado (`agendaEventoTickets`, sin acceso a
  `estadoActual` de `detalleTicketInterno`), se extendió directamente `PROC_GRABAR_EVT_TICKETS`
  (que YA calculaba el cruce de categoría internamente, para su propio mensaje de sistema) para que
  además inserte la notificación (reusando `PROC_INS_NOTIF_MSJ_TICKET` desde el propio procedure,
  misma transacción) y exponga `HUBO_CAMBIO_ESTADO`/`COD_CLIENTE_NOTIF` en el `RETURNS` para que el
  JS sepa si corresponde emitir el aviso por socket.
- **Asociar un presupuesto nuevo** (`emisioncomprobantev2`, corre en un iframe sin callback directo a
  `detalleTicketInterno`) y **asociar una factura** (`PROC_ASOCIAR_FACTURA_TICKET`, sí tiene handler
  directo) también pueden cruzar de categoría de ESTADO. Para la factura, se marca
  `estadoActual.estadoAnteriorParaNotifCliente` antes del webservice, igual que "guardar info". Para
  el presupuesto, al no haber callback de guardado, se usa un `MutationObserver` sobre el atributo
  `style`/`class` del modal `#MODAL_PRESU`: cuando el modal pasa de visible a oculto (cualquiera sea
  el motivo -- el iframe lo cierra programáticamente al guardar, no dispara un click real sobre el
  botón `.close`), se llama `recargarInfoTicket()`, que dispara la misma comparación.
- **Presupuesto aprobado/rechazado** (`PROC_APR_PRES_TICKET_PORTAL`/`PROC_RECH_PRES_TICKET_PORTAL`,
  tanto desde `detalleTicket` como desde `detalleTicketInterno`) ahora notifican al usuario
  ASIGNADO del ticket (no al cliente) con un tipo de notificación nuevo (3 = aprobado, 4 =
  rechazado), coloreado verde/rojo en el dropdown de la campana.
- El dropdown de la campana se simplificó a **solo lectura + navegación**: se sacaron los botones
  "Marcar todas como vistas" y "marcar vista" individual (pedido explícito del desarrollador) porque
  el auto-marcado al entrar al ticket + el hook en vivo ya cubren limpiar las notificaciones sin
  necesidad de una acción manual -- el único botón que queda es el placeholder "Ver todas las
  notificaciones" ya previsto en el proposal original.
- `inicializarCampanaNotificaciones()` se agregó al `FORM_onLoad` de todos los formularios del
  Portal de Tickets que el desarrollador tenía tomados en esta instancia (pedido explícito), no solo
  `detalleTicket`/`detalleTicketInterno`. **Riesgo a tener en cuenta a futuro**: esto cubre
  únicamente los formularios tomados en ESTA instancia al momento de implementar -- un formulario
  del Portal de Tickets tomado más adelante (en esta instancia u otra) necesita el mismo agregado a
  mano, no hay forma automática de detectar "usa esta plantilla" desde este repo.

### Bug de plataforma preexistente encontrado (no introducido por este change, pero bloqueaba probarlo)

`ControlesChat` (código de la plataforma JK3, fuera de este repo) dispara un `alert()` NATIVO del
browser con el texto "No existe destinatario de SignalR" cada vez que un `Send()` apunta a un
destinatario sin conexión activa -- un estado esperado (la notificación queda igual insertada), no
un error real. No hay forma de tocar el código de `ControlesChat` desde este repo, y los intentos de
neutralizarlo por el lado "correcto" (pisar `BSAlert`/`BSNotify`, re-registrar el evento SignalR vía
`ControlesChat.ReSend`) no funcionaron porque el `alert()` en cuestión es la función nativa del
browser, no pasa por ninguna de esas capas. Se resolvió sobrescribiendo `window.alert` al principio
de `plantilla.js`, filtrando únicamente ese mensaje puntual -- cualquier otro uso legítimo de
`alert()` en la página sigue funcionando sin cambios.

### Deadlock encontrado y corregido: múltiples triggers concurrentes del auto-marcado

`autoMarcarNotificacionesPropiasDelTicket()` termina teniendo tres disparadores independientes
(`FORM_onLoad`, el broadcast de mensaje en vivo `chatTicketEventoMensaje`, y el hook
`window.alRecibirNotificacionPropia` sobre el socket de notificaciones) -- un mismo mensaje enviado
puede disparar dos de ellos casi simultáneos en la misma pestaña, cada uno iniciando su propia
transacción contra `PROC_MARCAR_VISTA_NOTIF_TICKET` sobre la MISMA fila, lo que Firebird resuelve
con un deadlock ("concurrent transaction... concurrent update", reproducido en vivo). Se agregó una
guarda de reentrancia (`window.__autoMarcadoNotifEnCurso`) en ambos formularios: un trigger que
llega mientras ya hay una pasada en curso se descarta pero agenda un reintento único para cuando
la pasada actual termine (no se pierde el pedido, solo se evita el solapamiento).

### Limitación conocida, aceptada por el desarrollador: adjunto de un mensaje no aparece en vivo en otra pestaña

Al enviar un mensaje con adjunto, el broadcast que refresca el chat en otra pestaña/sesión sale
ANTES de que termine de subirse el adjunto (`guardarAdjuntosReclamo()` es asincrónica) -- la otra
pestaña ve el mensaje de texto pero no el adjunto hasta un F5 posterior. Se intentó corregir
reordenando el broadcast para que saliera después de `guardarAdjuntosReclamo()`, pero esto rompió el
caso general (el broadcast dejó de llegar para mensajes sin adjunto en algunos casos) -- revertido.
Queda como limitación conocida, aceptada explícitamente por el desarrollador, fuera del alcance de
este change (ya era así antes de empezar a tocar notificaciones).
