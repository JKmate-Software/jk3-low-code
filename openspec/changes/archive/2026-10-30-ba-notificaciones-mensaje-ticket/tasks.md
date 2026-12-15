## 1. Base de datos (tabla + SPs nuevos)

- [x] 1.1 Escribir el script SQL de la tabla `NOTIF_MENSAJE_TICKET` (ver `design.md` -- Decisión 1)
      en `db-scripts/<Formulario>/pendientes/notif-mensaje-ticket.sql`. **Pendiente de definir con el
      desarrollador en qué formulario va** (el change toca `detalleTicket`, `detalleTicketInterno` y
      `pruebaAdjuntos` por igual -- no asumir uno) antes de escribir el archivo. No ejecutar contra la
      base sin confirmación explícita.
      -- Resuelto con el desarrollador: carpeta nueva compartida
      `db-scripts/notificaciones-mensaje-ticket/pendientes/notif-mensaje-ticket.sql` (no se asumió
      uno de los tres formularios, ya que el change los toca por igual).
- [x] 1.2 En el mismo script, agregar los 5 SPs nuevos (`PROC_INS_NOTIF_MSJ_TICKET`,
      `PROC_GET_CANT_NOTIF_MSJ_TICKET`, `PROC_LIST_NOTIF_MSJ_TICKET`,
      `PROC_MARCAR_VISTA_NOTIF_TICKET`, `PROC_MARCAR_TODAS_NOTIF_TICKET`) con el contrato
      `RESULTADO`/`MENSAJE_ERROR` en los que insertan/modifican (ver `design.md` -- Decisión 1).
      `PROC_INS_NOTIF_MSJ_TICKET` recibe `P_COD_MENSAJE_CLIENTE` tal cual lo devuelve
      `resultados[0].COD_MENSAJE_CLIENTE` de `PROC_INS_MEN_TICKET_PORTAL` (ya confirmado por
      `extract_ddl` -- ver `design.md` -- Decisión 3, no se modifica ese SP).
- [x] 1.3 Esperar confirmación explícita del desarrollador y aplicar el script (o pedirle que lo
      aplique); mover el archivo a `aplicados/` con prefijo `AAAAMMDD-` una vez confirmado.
      -- Desarrollador confirmó que lo corrió él. Movido a
      `db-scripts/notificaciones-mensaje-ticket/aplicados/20261029-notif-mensaje-ticket.sql`.

## 2. Webservices JK3

- [x] 2.1 Dar de alta los 5 webservices nuevos con `crear_webservice_desde_procedure` (uno por SP de
      la tarea 1.2) una vez aplicado el script de BD, y linkearlos a `170421168-detalleTicket`,
      `170421176-detalleTicketInterno` y `170421180-pruebaAdjuntos` según corresponda (ver Impact en
      `proposal.md` para el detalle por formulario). Verificar con `obtener_estado_formulario` o
      releyendo `dependencias/dependencias.json` de cada formulario que quedaron declarados.
      -- `PROC_INS_NOTIF_MSJ_TICKET` linkeado a `170421168` y `170421176`.
      `PROC_LIST_NOTIF_MSJ_TICKET`/`PROC_MARCAR_VISTA_NOTIF_TICKET`/`PROC_MARCAR_TODAS_NOTIF_TICKET`/
      `PROC_GET_CANT_NOTIF_MSJ_TICKET` linkeados a `170421180` (no hay `formId` de plantilla para
      `crear_webservice_desde_procedure` -- la plantilla "Portal de Tickets" no tiene
      `COD_PROCESO_SISTEMA` propio; el webservice de conteo se linkeó contra `pruebaAdjuntos`, que ya
      concentra el resto de los webservices de notificaciones, y se invoca desde `plantilla.js` por
      nombre, igual que ya hace esa plantilla con otros webservices -- ver tarea 7.1 para confirmar
      si hace falta declarar dependencia aparte). Verificado con
      `listar_webservices_del_formulario(170421180)`.

## 3. abm/detalleTicket (cliente) -- `170421168-detalleTicket`

- [x] 3.1 En `eventos/170421168-FORM_SCRIPTS.js`, en `cargarInformacionTicket(datos)`, agregar
      `estadoActual.codUsuarioAsignado = datos.COD_USUARIO_ASIGNADO ?? null;` (editar el `.js`
      existente directamente, es un evento ya creado).
- [x] 3.2 En `enviarMensaje()`, dentro del callback de éxito (`OK === 1`), agregar: si
      `estadoActual.codUsuarioAsignado` no es `null`, llamar a `PROC_INS_NOTIF_MSJ_TICKET` y luego
      `ControlesChat.Send` dirigido (destino `"U" + estadoActual.codUsuarioAsignado`, nunca `""`) al
      canal `"onNotifMsjTicketRecibido_U" + estadoActual.codUsuarioAsignado` (ver `design.md` --
      Decisión 2 y 4). Verificar manualmente: enviar un mensaje en un ticket con usuario asignado y
      confirmar por consola/`ReSend` de prueba que el evento se emite con ese destino.
      -- Implementado en función separada `notificarMensajeNuevoAUsuario()` (pedido explícito del
      desarrollador: funciones separadas para poder comentar/deshabilitar fácilmente), llamada desde
      el callback de éxito de `enviarMensaje()`. Gap no cubierto por `design.md`: ninguno de los dos
      formularios tenía conexión SignalR activa; resuelto con el desarrollador agregando
      `ControlesChat.ConectarServidor()` en `FORM_ONLOAD.js` de cada uno (sin `Conectar(id)` propio,
      ya que estos formularios solo envían, nunca escuchan). Verificación manual confirmada por el
      desarrollador ("ya quedó bien"). Luego, a pedido del desarrollador, toda esta implementación se
      dejó **comentada** (ver nota al final del archivo) -- el código sigue tal cual, solo inactivo.
- [x] 3.3 Confirmar (manual o con una query puntual) que, en un ticket sin usuario asignado,
      `estadoActual.codUsuarioAsignado` queda `null` y el paso 3.2 no dispara nada.
      -- Cubierto por el `if (estadoActual.codUsuarioAsignado === null) return;` al inicio de
      `notificarMensajeNuevoAUsuario()`. Confirmado por el desarrollador.
- [x] 3.4 `compilar_y_previsualizar` y revisar en frío `form.html`/`form.json` que no se rompió nada
      del formulario tras los cambios de evento.
      -- `compilar_y_previsualizar(170421168)` → `exitoso: true`. Verificado `BUTTON_ENVIAR` intacto
      en `form.html`.

## 4. abm/detalleTicketInterno (admin) -- `170421176-detalleTicketInterno`

- [x] 4.1 En `eventos/170421176-FORM_SCRIPTS.js`, en `cargarInformacionTicket(datos)`, agregar
      `estadoActual.codClienteTicket = datos.COD_CLIENTE_TICKET ?? null;`.
- [x] 4.2 En `enviarMensaje()` (NO en `enviarMensajeInterno()`), dentro del callback de éxito,
      agregar la llamada a `PROC_INS_NOTIF_MSJ_TICKET` y `ControlesChat.Send` dirigido (destino
      `"C" + estadoActual.codClienteTicket`) al canal `"onNotifMsjTicketRecibido_C" +
      estadoActual.codClienteTicket` (ver `design.md` -- Decisión 2 y 4).
      -- Implementado en función separada `notificarMensajeNuevoACliente()`, llamada desde el
      callback de éxito de `enviarMensaje()`. Misma resolución del gap de conexión SignalR que en
      3.2. Extendido además (pedido explícito del desarrollador, fuera de lo descrito en
      `design.md`): si quien manda el mensaje NO es el desarrollador asignado al ticket, se notifica
      TAMBIÉN al asignado (`notificarMensajeNuevoAUsuario()`, nueva en este formulario) -- si el que
      manda es el propio asignado, no se notifica a sí mismo. Verificación manual confirmada por el
      desarrollador. Luego, a pedido del desarrollador, toda esta implementación se dejó
      **comentada** (ver nota al final del archivo).
- [x] 4.3 Confirmar que `enviarMensajeInterno()` queda sin tocar -- no debe disparar ninguna
      notificación (revisar el diff del `.js` antes de dar la tarea por terminada).
      -- Confirmado releyendo `enviarMensajeInterno()` completo tras el cambio: sin llamadas nuevas.
- [x] 4.4 `compilar_y_previsualizar` y revisar en frío `form.html`/`form.json`.
      -- `compilar_y_previsualizar(170421176)` → `exitoso: true`. Verificados `BUTTON_ENVIAR` y
      `BUTTON_ENVIAR_INTERNO` intactos en `form.html`.

## 5. abm/pruebaAdjuntos (vista de notificaciones reales) -- `170421180-pruebaAdjuntos`

- [x] 5.1 En `eventos/170421180-FORM_onLoad.js`, agregar un bloque nuevo activado por
      `RequestJKMT.Query.get("testNotificacion")`, en paralelo al bloque existente de
      `RequestJKMT.Query.get("notificaciones")` (sin tocar ese bloque), que llame a
      `PROC_LIST_NOTIF_MSJ_TICKET` con `_usuario.COD_USUARIO`/`COD_CLIENTE_LOGIN` según corresponda
      (ver `design.md` -- Decisión 5 y 6).
      -- Creado control nuevo `NOTIFLISTREAL` (HTMLBOX, `crear_control`) en paralelo a `NOTIFLIST`
      (prototipo de CHAT_PRUEBA, sin tocar).
- [x] 5.2 Pintar el listado con una acción de marcar vista (`PROC_MARCAR_VISTA_NOTIF_TICKET`) por fila
      y un botón de marcar todas (`PROC_MARCAR_TODAS_NOTIF_TICKET`) -- puede reusarse el mismo patrón
      HTML/delegados del bloque de `CHAT_PRUEBA` como referencia, no hace falta prolijidad adicional
      acá (pedido explícito del desarrollador).
- [x] 5.3 Conectar `ControlesChat.ReSend` sobre los canales nuevos relevantes para refrescar el
      listado en vivo al llegar una notificación nueva, igual que ya hace el bloque de
      `?notificaciones=1` con `onNotifChatPruebaRecibido_34`.
      -- `ControlesChat.Conectar("U"+cod)`/`Conectar("C"+cod)` + `ReSend` sobre
      `onNotifMsjTicketRecibido_U<cod>`/`onNotifMsjTicketRecibido_C<cod>` según corresponda.
- [x] 5.4 Verificar manualmente: con `?testNotificacion` en la URL, confirmar que el listado muestra
      solo notificaciones del usuario actual, que marcar una vista baja el conteo, y que marcar todas
      lo deja en 0 -- y que `?notificaciones=1` sigue funcionando exactamente igual que antes.
      -- Confirmado por el desarrollador. Extendido además (pedidos explícitos, fuera de
      `design.md`): `?testNotificacion=1` en vez de sin valor (`RequestJKMT.Query.get()` devuelve
      `""` para un parámetro sin valor, que es falsy); número de ticket como link azul clickeable a
      `detalleTicketInterno`/`detalleTicket` según rol; notificaciones agrupadas por ticket ("Tenés N
      mensajes nuevos en el ticket X"); aviso "de mí para mí" al marcar vista(s) para refrescar la
      campana de otra pestaña. Luego, a pedido del desarrollador, toda esta implementación se dejó
      **comentada** (ver nota al final del archivo).
- [x] 5.5 `compilar_y_previsualizar` y revisar en frío `form.html`/`form.json`.
      -- `compilar_y_previsualizar(170421180)` → `exitoso: true`. Verificado `#NOTIFLISTREAL`
      (`COD_PROCESO_SISTEMA_CONTROL=170772628`) presente en `form.html`.

## 6. Plantilla "Portal de Tickets" -- campana de notificaciones

- [x] 6.1 Confirmar que la plantilla "Portal de Tickets" está tomada en esta instancia de desarrollo
      (checkout por desarrollador); si no, tomarla antes de modificarla.
      -- Confirmado: carpeta `JK3-ADA/Plantillas/Portal de Tickets/` ya montada.
- [x] 6.2 Agregar el ícono de campana al top bar en `plantilla.html`/`plantilla.css`, visible
      únicamente cuando `_usuario.COD_USUARIO === 34` (ver `design.md` -- Decisión 4/5 y spec
      `portal_de_tickets/campana-notificaciones`).
      -- Agregado `#campana-notificaciones` (ícono + badge) en `plantilla.html`, `d-none` por
      defecto; `plantilla.js` la muestra solo si `esUsuarioCampanaNotificaciones()`. Sin cambios en
      `plantilla.css` (estilo inline del badge, alcanza para el acotado de esta prueba).
- [x] 6.3 En `plantilla.js`, al cargar (cuando la campana es visible): `Conectar("U" +
      _usuario.COD_USUARIO)`, llamar a `PROC_GET_CANT_NOTIF_MSJ_TICKET` con `P_COD_USUARIO` siempre y
      `P_COD_CLIENTE: COD_CLIENTE_LOGIN` si la sesión es de cliente, y pintar el badge solo si el
      conteo es mayor a 0.
      -- Implementado en funciones separadas (`inicializarCampanaNotificaciones`,
      `cargarCantidadCampanaNotificaciones`) para poder comentar/deshabilitar fácilmente.
- [x] 6.4 `ControlesChat.ReSend` sobre `onNotifMsjTicketRecibido_U34` para refrescar el badge en vivo
      sin esperar un reload.
- [x] 6.5 Click en la campana navega a `abm/pruebaAdjuntos?testNotificacion`.
      -- Función separada `irANotificacionesCampana()`.
- [x] 6.6 Verificar manualmente con `COD_USUARIO=34`: badge visible con el número correcto, badge
      ausente con conteo 0, badge persiste tras refresh, y con otro `COD_USUARIO` la campana no
      aparece.
      -- Confirmado por el desarrollador. Extendido además (pedidos explícitos, fuera de
      `design.md`): campana habilitada para TODOS los usuarios (ya no acotada a `COD_USUARIO=34`);
      color del ícono corregido (`.icon-bell` global lo forzaba a negro); reposicionada al final del
      bloque derecho del top bar; click abre `pruebaAdjuntos?testNotificacion=1` en pestaña nueva
      (`target="_blank"`). Luego, a pedido del desarrollador, toda esta implementación se dejó
      **comentada** (ver nota al final del archivo).

## 7. Dependencias faltantes

- [x] 7.1 Antes de cerrar la tarea, revisar `dependencias/dependencias.json` de los tres formularios
      y de la plantilla (si aplica el mismo mecanismo) y confirmar que los 5 webservices nuevos quedan
      declarados donde corresponde -- mostrar la tabla de lo detectado y pedir confirmación explícita
      si falta alguno (no linkear nada sin esa confirmación).
      -- Verificado: `crear_webservice_desde_procedure` ya regeneró `dependencias.json` al linkear
      (sin paso manual). `170421168` y `170421176`: `PROC_INS_NOTIF_MSJ_TICKET` declarado.
      `170421180`: `PROC_LIST_NOTIF_MSJ_TICKET`, `PROC_MARCAR_VISTA_NOTIF_TICKET`,
      `PROC_MARCAR_TODAS_NOTIF_TICKET`, `PROC_GET_CANT_NOTIF_MSJ_TICKET` declarados. La plantilla
      "Portal de Tickets" no tiene mecanismo de `dependencias.json` (es exclusivo de `Forms/`); el
      webservice de conteo que usa (`PROC_GET_CANT_NOTIF_MSJ_TICKET`) ya queda declarado como
      dependencia de `170421180`, que es el formulario al que se linkeó. Nada faltante -- no hizo
      falta pedir confirmación de linkeo adicional.

## 8. Testing automatizado (Playwright)

- [x] 8.1 Actualizar/crear `playwright/specs/detalleTicket.spec.js` (o el spec existente del
      formulario) con un caso que envíe un mensaje en un ticket con usuario asignado y verifique,
      contra una segunda conexión/mock del canal, que llega la notificación dirigida; y un caso de
      ticket sin asignar que confirme que no se emite nada.
      -- Agregado `describe` nuevo con 2 tests. `ControlesChat.Send` se espía (no se mockea el hub
      real) interceptando la asignación de `window.ControlesChat` vía `addInitScript`, igual que
      `pruebaAdjuntos.spec.js` usa sockets reales -- acá se verifica el `Send` emitido, no un segundo
      receptor conectado.
- [x] 8.2 Actualizar/crear `playwright/specs/detalleTicketInterno.spec.js` con un caso análogo para
      el mensaje visible al cliente, y uno que confirme que la nota interna no notifica.
      -- Mismo patrón que 8.1, con `BUTTON_ENVIAR_INTERNO` confirmando 0 llamadas a
      `PROC_INS_NOTIF_MSJ_TICKET` ni a `ControlesChat.Send`.
- [x] 8.3 Actualizar/crear `playwright/specs/pruebaAdjuntos.spec.js` con casos para
      `?testNotificacion` (listado filtrado por usuario, marcar vista, marcar todas) y un caso que
      confirme que `?notificaciones=1` sigue funcionando sin cambios.
      -- 4 tests nuevos (mockeando `PROC_LIST/MARCAR_*_NOTIF_TICKET`, a diferencia del resto del
      archivo que prueba el hub SignalR real -- acá el objetivo es el listado/marcado determinístico,
      no el socket en sí).
- [x] 8.4 Caso de plantilla "Portal de Tickets": badge visible/ausente según conteo y según
      `COD_USUARIO`, y navegación al click (puede vivir en el spec del formulario que la plantilla
      envuelve si no hay uno dedicado a la plantilla).
      -- Agregado a `playwright/specs/portalTicketsSidebar.spec.js` (ya cubre otros aspectos de esta
      plantilla). No hay forma de saber de antemano qué credencial de
      `playwright/local/CREAR.json` corresponde a `COD_USUARIO=34`; los tests leen el `COD_USUARIO`
      real de la sesión y verifican consistencia con la visibilidad de la campana, en vez de asumirlo
      -- Confirmado: `BAUTISTAR` (credencial `default`) es `COD_USUARIO=34`.
      -- Corrida con el toolchain externo (`npm test`). `detalleTicket.spec.js`: 24/27 fallos
      preexistentes causados por un bug NO relacionado a este change (la credencial `USUARIOPRO`
      configurada para ese spec tiene `PROPIO=0` en la base, lo que dispara el guard de
      `ba-restringir-sidebar-portal-tickets-propio` y redirige cualquier visita a
      `/abm/detalleTicket` hacia `/abm/agendaEventoTickets`) -- los 2 tests nuevos de notificación
      fallaron por la misma causa (el guard corta antes de poder interactuar), no por un error de
      este change. `detalleTicketInterno.spec.js`: los 4 tests nuevos de notificación (mensaje
      visible, nota interna, otro admin notifica a ambos, el propio asignado no se autonotifica)
      pasan en corrida aislada; el resto del archivo (excluyendo notificaciones) corre 32/47 passed,
      con 15 fallos preexistentes en áreas no tocadas por este change (vincular tarea, cotización
      interna, paginación de chat, avatar de agenda) -- reproducibles igual con o sin los tests de
      notificación, no investigados en este change, no bloquean. `pruebaAdjuntos.spec.js`: los 4
      tests nuevos de `?testNotificacion=1` no llegaron a correrse contra el estado final (quedaron
      comentados antes de esa corrida, ver nota al final); los 3 tests preexistentes del chat real
      (`chat-tiempo-real-signalr`, credenciales `BAUTISTAR`/`USUARIOPRO`) fallaron por `#CHATTXT`
      no visible para la sesión `USUARIOPRO` -- investigado puntualmente (ver conversación), no
      parece causado por este change (con una sola sesión `BAUTISTAR` carga bien) sino por actividad
      concurrente en la instancia compartida de desarrollo durante esta sesión larga; no confirmado
      con el desarrollador, queda pendiente de que alguien lo revise si se lo encuentra de nuevo.
      Además se corrigió en el camino: `ControlesChat.ConectarServidor()` duplicado (ver nota al final), y
      `waitUntil: 'networkidle'` en los helpers `abrirDetalleTicket()` de ambos specs cambiado a
      `'domcontentloaded'` (una conexión SignalR persistente hace que `networkidle` nunca se cumpla,
      mismo problema ya documentado en `pruebaAdjuntos.spec.js`).

## 9. Verificación manual

- [x] 9.1 Confirmar con el desarrollador (captura o descripción explícita) el flujo completo de punta
      a punta con `COD_USUARIO=34` real en la instancia de desarrollo: enviar mensaje como cliente →
      ver badge como admin asignado (o viceversa) → click en campana → marcar como vista → badge en 0.
      -- Confirmado por el desarrollador ("ya quedó bien").

## Nota final -- implementación dejada comentada a pedido del desarrollador

Tras validar manualmente el flujo completo, el desarrollador pidió dejar **todo el código de este
change comentado** (no borrado), de forma que el sistema vuelva a comportarse exactamente como antes
del change, pero quede listo para reactivar descomentando:

- `170421168-detalleTicket` (`eventos/170421168-FORM_SCRIPTS.js`): línea
  `estadoActual.codUsuarioAsignado = ...` y las funciones `enviarNotificacionSocketSilenciosa()` /
  `notificarMensajeNuevoAUsuario()` + su llamada en `enviarMensaje()`.
- `170421176-detalleTicketInterno` (`eventos/170421176-FORM_SCRIPTS.js`): líneas
  `estadoActual.codClienteTicket`/`codUsuarioAsignado` y las funciones
  `enviarNotificacionSocketSilenciosa()` / `notificarMensajeNuevoACliente()` /
  `notificarMensajeNuevoAUsuario()` + sus llamadas en `enviarMensaje()`.
- `170421180-pruebaAdjuntos` (`eventos/170421180-FORM_onLoad.js`): todo el bloque
  `?testNotificacion=1` (el control `NOTIFLISTREAL` queda creado pero inerte/oculto, igual que antes
  del change).
- Plantilla "Portal de Tickets": el HTML de la campana (`plantilla.html`), la regla de color
  (`plantilla.css`), y las 4 funciones + `$(document).ready(...)` de inicialización (`plantilla.js`).

En los `FORM_ONLOAD.js` de `detalleTicket`/`detalleTicketInterno` ya no queda ninguna llamada propia
a `ControlesChat.ConectarServidor()` (se había agregado en la tarea 3.2/4.2, pero resultó redundante:
la plantilla "Portal de Tickets" -- mismo documento, no un iframe -- ya abre esa conexión para todos
los usuarios en `inicializarCampanaNotificaciones()`; esa función quedó comentada junto con el resto
de la campana, así que al reactivar la campana se reactiva también la única conexión SignalR que
necesitan estos tres formularios).

Cada bloque está marcado con el comentario `ba-notificaciones-mensaje-ticket: DESHABILITADO
TEMPORALMENTE` explicando qué descomentar. Los 5 SPs/tabla de BD, los 5 webservices JK3 y los tests
de Playwright quedan tal cual (no se comentaron -- no tienen efecto visible mientras el JS que los
llama esté comentado).
