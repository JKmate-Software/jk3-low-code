## Context

Ver `proposal.md` - Why/What Changes. Piezas ya existentes relevantes:

- `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`: `reconectarCampanaNotificaciones()` recibe el
  ping en vivo por `ControlesChat.ReSend` (canal `onNotifMsjTicketRecibido_U<COD_USUARIO>` /
  `_C<COD_CLIENTE>`), refresca el badge (`cargarCantidadCampanaNotificaciones()`), y ya invoca
  `window.alRecibirNotificacionPropia && window.alRecibirNotificacionPropia()` como hook de
  extensión — hoy usado solo para que cada formulario de detalle de ticket dispare su propio
  auto-marcado (`notificacion-mensaje-nuevo` en `detalle_ticket`/`detalle_ticket_interno`).
  **Corrección tras releer en frío el código (no asumir el estado descrito más abajo en versiones
  previas de este documento):** ese canal es un *ping vacío*, no un payload. Los tres puntos que lo
  disparan (`enviarNotificacionSocketSilenciosa`, en `plantilla.js` y en
  `170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`) llaman
  `ControlesChat.Send(destino, "", evento)` — mensaje literalmente vacío — y el callback de
  `ControlesChat.ReSend` en `reconectarCampanaNotificaciones()` se declara sin parámetro. No viaja
  `TIPO_NOTIF`/`COD_RECLAMO`/remitente por SignalR en ningún punto de este canal. El hook hoy también
  se invoca sin argumentos (`window.alRecibirNotificacionPropia()`), no con un `payload`.
- `cargarListadoDropdownCampana()`/`agruparNotifMensajeNuevoPorTicket()` (mismo archivo) ya arman el
  texto por `TIPO_NOTIF` para cada fila del dropdown — es la misma fuente de texto que el toast debe
  reusar, no reimplementar.
- `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` y
  `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` ya definen
  `window.alRecibirNotificacionPropia` en su `FORM_onLoad`, y tienen en scope el `COD_RECLAMO` del
  ticket que están mostrando (`estadoActual.codReclamo`/equivalente).
- No existe mecanismo de import/módulo entre archivos de eventos JK3 — cada archivo es
  autocontenido; el patrón ya observado dos veces en el repo (`misTareas`, `notificaciones`) para el
  avatar de iniciales es "copiar la función", no un require compartido.
- El SP `notificacion-mensaje-nuevo` ya descartó explícitamente, por poco confiable en pruebas en
  vivo, un chequeo de *presencia de destinatario por SignalR* antes de insertar/enviar la
  notificación. Este change no reintroduce eso: la supresión del toast es una comparación puramente
  client-side (ticket ya cargado en la página vs. `COD_RECLAMO` de la notificación entrante), sin
  tocar `ControlesChat`/SignalR ni el momento del insert.

## Goals / Non-Goals

**Goals:**
- Disparar el toast desde un único punto (`plantilla.js`), reusando el texto/color ya armado para el
  dropdown.
- Resolver la supresión sin introducir un nuevo global ad-hoc ni acoplar `plantilla.js` al
  conocimiento de qué ticket tiene abierto cada formulario — reusar el hook que ya existe para ese
  propósito.

**Non-Goals:**
- No se toca la lógica de envío/inserción de notificaciones (`PROC_INS_NOTIF_MSJ_TICKET`,
  `ControlesChat.Send`) ni el auto-marcado ya implementado — este change solo agrega la reacción
  visual del lado de quien recibe.
- No se centraliza el avatar de iniciales en un único archivo compartido (no hay mecanismo para
  eso en JK3) — se sigue el patrón ya existente de copiar la función donde se necesita.
- No cubre notificaciones de otros tipos con avatar (solo "mensaje nuevo" lleva avatar, por pedido
  explícito de la tarea).

## Decisions

### 0. Cómo obtener el contenido de la notificación: fetch + diff contra lo ya visto, no un payload de socket
Como el canal es un ping vacío (ver Context), `plantilla.js` no puede leer `TIPO_NOTIF`/`COD_RECLAMO`/
remitente directamente del evento de `ControlesChat.ReSend`. Al recibir el ping, además de refrescar
el badge, vuelve a pedir `PROC_LIST_NOTIF_MSJ_TICKET` con el mismo criterio ya usado por
`cargarListadoDropdownCampana()` (`armarParametrosDestinoNotifCampana()`, que ya trae solo no vistas
vía `P_INCLUIR_VISTAS: 0`) y compara el resultado contra un `Set` de `COD_NOTIF_MENSAJE_TICKET` ya
procesados en esta carga de página (variable de módulo plana en `plantilla.js`, ej.
`notifCampanaVistasEnSesion` — sin prefijo `window.`: la usa únicamente este archivo, no es un
contrato cruzado con otro script como sí lo es `window.alRecibirNotificacionPropia`; vive solo en
memoria del browser, se reinicia en cada F5). Las filas cuyo `COD_NOTIF_MENSAJE_TICKET` no estaba en
ese set son las "nuevas" de este ping — son las únicas que disparan toast; el set se actualiza con el
resultado completo después de procesarlas (no solo con las nuevas, para no reprocesar persistentes).
En la primera carga/conexión (dentro de `reconectarCampanaNotificaciones()`, antes de suscribir
`ReSend`) se población inicial de ese set con el resultado de ese mismo fetch pero SIN disparar ningún
toast — evita bombardear con toasts de notificaciones que ya estaban pendientes antes de que el
usuario abriera esta pestaña. El `payload` que se le pasa a `window.alRecibirNotificacionPropia` (y
que arma el texto/avatar del toast) es la fila devuelta por este fetch (`TIPO_NOTIF`, `COD_RECLAMO`,
`NOMBRE_REMITENTE`, `ESTADO_NUEVO`, etc.), no un payload recibido del socket.
Alternativa descartada: pasar el contenido real por el mensaje del socket (cambiar
`enviarNotificacionSocketSilenciosa` para que mande el payload) — se descarta porque
`ControlesChat`/`Send` es código de plataforma fuera de este repo y cambiar el contrato del mensaje
tocaría los 3 puntos que ya lo usan como ping silencioso (badge de campana, auto-marcado), con riesgo
de romper ese comportamiento ya en producción, por un beneficio que el fetch ya cubre sin tocar nada
de eso.

### 1. Punto de disparo: dentro de `reconectarCampanaNotificaciones()`, después de refrescar el badge
Mismo evento en vivo que ya dispara el refresco del badge — no se agrega un segundo listener ni una
segunda suscripción a `ControlesChat.ReSend`. Alternativa descartada: enganchar el toast en
`cargarListadoDropdownCampana()` — se descarta porque esa función solo corre cuando el usuario abre
el dropdown, no cuando llega la notificación.

### 2. Contenido del toast: reusar las funciones de texto ya existentes en `plantilla.js`
El toast arma su texto con la misma lógica de `agruparNotifMensajeNuevoPorTicket()`/
`cargarListadoDropdownCampana()` para evitar que el texto del toast diverja del texto del dropdown.
Alternativa descartada: texto genérico distinto para el toast — se descarta porque duplicaría el
mapeo de `TIPO_NOTIF` → texto ya resuelto en ese archivo.

**Corrección sobre el contrato real de `BSNotify` (código de plataforma, fuera de este repo, no
editable desde acá) — versión final, confirmada con el código real pegado por el desarrollador:**

```js
function BSNotify(mensaje, tipo = "info", timeout = 2500) {
    const map = {
        info:    { icono: "icon-info", cls: "jk-toast--info" },
        success: { icono: "icon-circle-check", cls: "jk-toast--success" },
        warning: { icono: "icon-triangle-alert", cls: "jk-toast--warning" },
        error:   { icono: "icon-circle-x", cls: "jk-toast--error" },
        wait:    { icono: "icon-loader", cls: "jk-toast--info" }
    };
    // ... aplica conf.cls a #bs-toast (jk-toast--*), conf.icono a #bs-toast-icon ...
    $('#bs-toast .bsnotify-titulo').text(mensaje);   // SIEMPRE .text() -- nunca interpreta HTML
    $('#bs-toast .bsnotify-msg').html('');           // siempre queda vacío (y además oculto por CSS)
    $('#bs-toast').show();
    $('#bs-toast').toast({ delay: timeout });
    setTimeout(() => { $('#bs-toast').hide(); }, timeout);
}
```

Dos consecuencias para este change:

1. **`mensaje` SIEMPRE se escapa** (`.text()`, nunca `.html()`) sobre `.bsnotify-titulo` — el único nodo
   visible (`.bsnotify-msg` queda vacío y además oculto por CSS en esta Plantilla). El HTML del toast
   (botón/avatar/layout) no puede pasarse como `mensaje` y esperar que se interprete. Workaround:
   llamar `BSNotify(texto, tipo, 3500)` igual (para que aplique color/ícono/timeout reales de
   plataforma) y, inmediatamente después (misma pasada síncrona, sin `setTimeout`), forzar
   `$('#bs-toast .bsnotify-titulo').html(htmlToast)` con el HTML real — sin esto, el toast muestra los
   tags literales como texto (reproducido y confirmado con captura).
2. **`tipo` ahora sí tiene variantes reales de color** (`info`/`success`/`warning`/`error`/`wait`), cada
   una aplicando una clase `jk-toast--*` a TODO el contenedor `#bs-toast` (fondo/borde/texto vía CSS
   vars) — no hay que armar el color a mano embebiendo clases en el HTML del mensaje. No existe
   variante `"danger"` — la variante roja se llama `"error"`. "Presupuesto aprobado" (3) usa
   `tipo: "success"`, "rechazado" (4) usa `tipo: "error"`, cualquier otro `TIPO_NOTIF` usa
   `"info"` (sin color). `timeout` se pasa en `3500` (1s más que el default) para que el toast de
   notificación quede visible un poco más que el resto de los usos genéricos de `BSNotify`.
**Precisión pedida por el desarrollador:** el color no va solo en el texto (`text-success`/
`text-danger`) sino en todo el contenedor del toast (fondo + borde), mismo patrón visual que ya usa
`cargarPresupuesto()` de `detalleTicket` para sus tarjetas de presupuesto
(`border-${color} bg-${color} bg-opacity-10`) — "presupuesto aprobado" (3) queda verde
(`border-success bg-success bg-opacity-10`), "rechazado" (4) rojo (`border-danger bg-danger
bg-opacity-10`), y cualquier otro `TIPO_NOTIF` (incluido el texto genérico de cualquier tipo futuro)
queda sin color (contenedor por defecto, sin esas clases).

### 3. Avatar del remitente: copiar el patrón `notifIniciales()`/`notifAvatarRemitente()` dentro de `plantilla.js`
Se replica la misma función ya usada en `170771189-notificaciones/eventos/170771189-FORM_SCRIPTS.js`
(iniciales de hasta 2 palabras, fondo `COLOR_PERFIL_JK` o `#3B82F6` por defecto), adaptada al HTML del
toast. Alternativa descartada: extraer un archivo JS compartido - no existe mecanismo de include
entre archivos de eventos JK3 (confirmado en `jk3-javascript-conventions`), así que no es viable sin
tocar la plataforma.

### 4. Supresión por ticket abierto: un global de solo lectura (`window.ticketAbiertoEnVivoCodReclamo`), NO sobrecargar el hook existente
**Revisión de esta decisión** (la versión original de este documento proponía extender
`window.alRecibirNotificacionPropia` para que aceptara un `payload` y devolviera `true`/`false` —
descartado al detectar, durante la implementación, una condición de carrera): ese hook sigue siendo
`autoMarcarNotificacionesPropiasDelTicket` (ver Decisión 0/riesgo de design.md previo), que tiene su
propia guarda de concurrencia (`window.__autoMarcadoNotifEnCurso`) y ya se invoca una vez por ping,
sin argumentos, para disparar el auto-marcado de CUALQUIER tipo de notificación (no solo "mensaje
nuevo") — ese llamado NO debe tocarse. Si además se lo invocara una segunda vez en el mismo ping con
un `payload` (para la decisión de supresión del toast), esa segunda invocación podría chocar con la
guarda de concurrencia ya activada por la primera y retornar `false` por la rama de guarda — haciendo
que la supresión falle silenciosamente por una condición de carrera, no por la lógica de negocio.

En su lugar: `detalleTicket`/`detalleTicketInterno` exponen un valor plano, no una función —
`window.ticketAbiertoEnVivoCodReclamo = codReclamo` (número, asignado una vez en su propio
`FORM_onLoad`, sin guarda ni efecto secundario) — y `plantilla.js` lo lee directo para comparar contra
`COD_RECLAMO` de cada notificación nueva de `TIPO_NOTIF` "mensaje nuevo" detectada por el fetch+diff
de Decisión 0, sin pasar por ninguna función ni guarda de concurrencia: si coinciden, esa notificación
puntual no dispara el toast (pero el badge y el auto-marcado —vía `window.alRecibirNotificacionPropia`,
sin cambios— siguen funcionando igual). `window.alRecibirNotificacionPropia` queda intacto, sin
extender su firma ni su valor de retorno.
Alternativa descartada (versión original de esta decisión): extender el hook existente para que
acepte `payload` y retorne `true`/`false` — descartada por la condición de carrera explicada arriba.
Alternativa descartada: que la comparación viva en una función (`window.esTicketAbiertoEnVivo(cod)`)
en vez de un valor plano — se descarta porque no hay ninguna lógica que justifique una función (sin
guarda, sin efecto secundario, una sola comparación numérica) y un valor plano es más simple de leer
y de testear manualmente.

### 5. Botón de acceso al ticket: reusar `urlTicketNotifCampana()`
El `href`/handler de click del botón (`icon-corner-down-right`) del toast llama a la misma función
`urlTicketNotifCampana(codReclamo)` que ya arma el link del dropdown (resuelve `detalleTicket` vs.
`detalleTicketInterno` según `_usuario.DE_CREAR`, línea ~210 de `plantilla.js`). Alternativa
descartada: reimplementar la resolución de ruta dentro de la función del toast — se descarta porque
duplicaría una decisión de ruteo que ya vive en un solo lugar y podría divergir si cambia a futuro.

### 6. Avatar extendido a "ticket asignado"/"evento agendado", nunca genérico
Se extiende el criterio de avatar (decisión 3) a los tipos 5/6, usando el nombre ya parseado por
`notifParsearAsignacionAgendamientoCampana(estadoNuevo).nombre` (mismo patrón de iniciales/color que
mensaje nuevo). Para "cambio de estado" y "presupuesto aprobado/rechazado" (sin ninguna persona real
en el payload actual) el toast NO muestra avatar ni nombre de usuario — pedido explícito del
desarrollador. Alternativa descartada: mostrar un avatar genérico (ej. iniciales "JK" o un ícono de
sistema) para esos tipos sin persona — se descarta porque el pedido fue explícitamente no mostrar
usuario ni avatar cuando el dato no es real.

### 7. Layout del toast (revisado 2 veces a pedido del desarrollador tras ver el resultado real)
Versión original (descartada): botón izquierda / avatar arriba-derecha / mensaje centrado debajo.
Primera revisión (descartada): botón a la izquierda (ícono invertido apuntando a la izquierda, sin
subrayado) / avatar+texto en la misma fila a la izquierda.
**Versión final:** el botón de acceso al ticket pasa a la DERECHA, pero conserva el ícono
`icon-corner-down-left` (pedido explícito del desarrollador — no se invierte otra vez pese a estar
ahora del lado derecho), sin subrayado `text-decoration-none`, ya que `btn-link` lo subraya por
defecto; todo el resto del contenido
(avatar + texto, o solo texto si no hay avatar) va a la IZQUIERDA. Con avatar, avatar y texto
(nombre/mensaje) van en la misma fila (`d-flex align-items-center`); sin avatar, el texto también
queda alineado a la izquierda (ya no centrado, a diferencia de versiones previas de esta decisión).
Reusa las clases utilitarias ya usadas en el repo para avatares circulares
(`avatarConNombre()`/`notifAvatarRemitente()`) en vez de definir un componente de avatar nuevo.

## Risks / Trade-offs

- [`#bs-toast` es un único elemento compartido en el DOM (confirmado en `api/site.js:104`) — si el
  fetch+diff de Decisión 0 detecta más de una notificación nueva en el mismo ping, cada llamada a
  `BSNotify()` pisa el contenido de la anterior antes de que el usuario llegue a leerla, y solo la
  última queda visible] → limitación preexistente de la plataforma (afecta a los 15+ usos actuales de
  `BSNotify` por igual, no es nueva de este change) — no se resuelve acá (requeriría tocar código de
  plataforma fuera de este repo); el caso más común (una notificación por ping) no la sufre.


- [El hook `alRecibirNotificacionPropia` hoy no retorna nada (su valor de retorno se ignora); al
  darle significado al valor de retorno, un formulario que ya lo define hoy y por error retorna `true`
  implícitamente (ej. una función que termina en una expresión truthy) empezaría a suprimir el toast
  sin querer] → al modificar `detalleTicket`/`detalleTicketInterno`, revisar explícitamente qué
  retornan hoy sus `alRecibirNotificacionPropia` antes de agregarles el nuevo `return`, y dejar
  explícito `return false;`/sin `return` en cualquier rama que no sea la de supresión.
- [Si en el futuro se agrega un tercer formulario con un chat en vivo propio sin este hook, el toast
  de mensaje nuevo se disparará igual estando el chat abierto] → documentado como comportamiento
  esperado (fallback seguro: mostrar de más, no de menos), no requiere acción ahora.

## Migration Plan

No aplica migración de datos. Rollout es solo deploy de JS de eventos/plantilla vía
`compilar_y_previsualizar` de cada pieza tocada (plantilla + los dos formularios de detalle de
ticket) — ver tasks.md.
