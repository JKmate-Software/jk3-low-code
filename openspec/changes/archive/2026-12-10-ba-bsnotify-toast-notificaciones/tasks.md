## 1. Preparación

- [x] 1.1 Confirmar que `JK3-ADA/Plantillas/Portal de Tickets/` está montada (checkout tomado en esta
      instancia) y leer su `AGENTS.md` (o el documento canónico que tenga) antes de tocar
      `plantilla.js`/`plantilla.html` — en particular confirmar si el protocolo de
      `compilar_y_previsualizar` aplica a una Plantilla igual que a un Formulario, o si el flujo de
      publicación de una Plantilla es otro.
      **Resultado:** montada, confirmado. No existe `AGENTS.md` para esta Plantilla (no es una
      convención documentada para `Plantillas/`). No existe ninguna tool MCP de compilación para
      Plantillas en todo el catálogo `jk3-CREAR` — `compilar_y_previsualizar` solo toma `formId` y es
      específica de Formularios. El protocolo de compilación NO aplica: editar `plantilla.js`
      directamente es el flujo completo, sin paso de build intermedio.
- [x] 1.2 Releer en frío (archivo actual, no lo visto en esta conversación)
      `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` y
      `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` para confirmar
      la firma y el valor de retorno actual de `window.alRecibirNotificacionPropia` en cada uno
      (ver riesgo de design.md sobre retorno implícito truthy).
      **Resultado:** en `170421168-detalleTicket`, `170421168-FORM_ONLOAD.js:78` asigna
      `window.alRecibirNotificacionPropia = autoMarcarNotificacionesPropiasDelTicket;` (referencia
      directa a la función, sin wrapper). `autoMarcarNotificacionesPropiasDelTicket()`
      (`FORM_SCRIPTS.js:1062-1097`) no declara parámetros y no tiene ningún `return` con valor en
      ninguna rama (el único `return;` temprano, por la guarda de concurrencia, es sin valor) — hoy
      siempre retorna `undefined`, no hay riesgo de truthy implícito que corregir. **Hallazgo
      adicional no cubierto por el riesgo documentado:** el hook se invoca hoy sin ningún argumento
      (`window.alRecibirNotificacionPropia()`, ver `plantilla.js:362`/`:369`) — no existe ningún
      "payload" que viaje hoy. Esto es más amplio que el riesgo de design.md y bloqueaba las tasks de
      la sección 2/3 tal como estaban redactadas — reportado al desarrollador y resuelto actualizando
      design.md (Decisión 0 nueva, Decisión 4 corregida) y esta misma tasks.md antes de continuar.
      Pendiente repetir esta misma lectura para `170421176-detalleTicketInterno` al llegar a la task
      3.2.

## 2. Toast en `plantilla.js`

- [x] 2.0 Implementar el mecanismo de Decisión 0 de design.md: un `Set` en memoria de página
      (variable de módulo plana en `plantilla.js`, sin prefijo `window.` — no es un contrato cruzado
      con otro script) con los `COD_NOTIF_MENSAJE_TICKET` ya procesados. Al conectar (`reconectarCampanaNotificaciones()`, antes de suscribir `ReSend`),
      poblar ese set con el resultado de `PROC_LIST_NOTIF_MSJ_TICKET` (mismos parámetros que
      `cargarListadoDropdownCampana()`) SIN disparar ningún toast (solo semilla inicial). En cada
      ping del canal `onNotifMsjTicketRecibido_*` (el callback de `ControlesChat.ReSend` no trae
      contenido — ver Decisión 0), volver a pedir `PROC_LIST_NOTIF_MSJ_TICKET` y quedarse con las
      filas cuyo `COD_NOTIF_MENSAJE_TICKET` no estaba en el set — esas son las "nuevas" de este
      ping — y actualizar el set con el resultado completo. Verificar manualmente: al conectar con
      notificaciones ya pendientes de antes, no dispara ningún toast; al llegar una nueva después,
      sí.
      **Código implementado** (`plantilla.js`: `notifCampanaVistasEnSesion`, `revisarNotificacionesParaToast()`,
      enganchado en `reconectarCampanaNotificaciones()`). **Confirmado por el desarrollador** ("perfecto
      ya funciona todo", tras probar en vivo durante la conversación) que el toast dispara
      correctamente al llegar notificaciones nuevas.
- [x] 2.1 Por cada notificación nueva detectada en 2.0, disparar un `BSNotify` reusando el texto por
      `TIPO_NOTIF` ya armado por `agruparNotifMensajeNuevoPorTicket()`/`cargarListadoDropdownCampana()`
      — verificar manualmente que al llegar una notificación de "cambio de estado" se ve el toast con
      el mismo texto que tendría la fila del dropdown.
      **Corrección sobre cómo se renderiza (confirmado con captura real + código real de BSNotify
      pegado por el desarrollador):** `BSNotify` arma su contenido con
      `$('#bs-toast .bsnotify-titulo').text(mensaje)` — SIEMPRE texto plano, nunca interpreta HTML
      (`.bsnotify-msg` queda vacío y oculto por CSS). Se llama `BSNotify(texto, tipo, 3500)` igual
      (para que aplique color/ícono/timeout reales) y, inmediatamente después, se fuerza
      `$('#bs-toast .bsnotify-titulo').html(htmlToast)` con el HTML real del layout completo — sin
      esto se ven los tags literales como texto (reproducido).
      **Código implementado** (`textoToastNotif()`/`dispararToastNotif()` en `plantilla.js`).
      **Confirmado por el desarrollador** tras varias idas y vueltas en vivo (el HTML ahora se
      renderiza correctamente, ya no se ven los tags literales).
- [x] 2.2 Para notificaciones de "presupuesto aprobado"/"rechazado", reflejar el mismo color que usa
      el dropdown (verde/rojo). **Corrección final sobre la redacción original (y sobre un intento
      intermedio de embeber clases Bootstrap a mano):** el desarrollador agregó soporte real de
      variantes de color a `BSNotify` (3er parámetro `timeout` además) — `tipo: "success"`/`"error"`/
      `"warning"`/`"info"`/`"wait"`, cada uno aplicando una clase `jk-toast--*` a TODO el contenedor
      del toast (no hay `"danger"`, la variante roja se llama `"error"`). "Presupuesto aprobado" (3)
      usa `tipo: "success"`, "rechazado" (4) usa `tipo: "error"`, cualquier otro `TIPO_NOTIF` usa el
      toast neutro `.jk-toast` liso (NO `.jk-toast--info` celeste, a pedido del desarrollador —
      `BSNotify` siempre aplica alguna variante, así que se le pasa `"info"` solo para que corra y se
      le saca esa clase manualmente después) — verificar manualmente ambos casos coloreados y que el
      resto de tipos quede neutro (ni celeste ni otro color).
      **Código implementado** (`tipoBSNotifyParaNotif()` retorna `null` para el caso neutro +
      `dispararToastNotif()` agrega/saca `jk-toast`/`jk-toast--info` cuando corresponde, corrigiendo
      un bug intermedio donde el toast neutro quedaba transparente). **Confirmado por el
      desarrollador** que el toast neutro ya no queda transparente.
- [x] 2.3 Agregar en `plantilla.js` las funciones de avatar (`iniciales` + color `COLOR_REMITENTE`/
      `#3B82F6` por defecto — campo confirmado al releer `170771189-notificaciones/eventos/
      170771189-FORM_SCRIPTS.js:448`, no `COLOR_PERFIL_JK` que es el nombre de columna de origen en
      `USUARIOS`), copiando el patrón de `notifIniciales()`/`notifAvatarRemitente()`, e incluir el
      avatar en el `BSNotify` cuando `TIPO_NOTIF` sea "mensaje nuevo", "ticket asignado" o "evento
      agendado" (para estos dos últimos, iniciales del nombre ya parseado por
      `notifParsearAsignacionAgendamientoCampana()`) — sin avatar ni nombre de usuario para "cambio
      de estado"/"presupuesto aprobado"/"rechazado" — verificar manualmente con un remitente con
      color de perfil asignado y uno sin asignar (debe caer a `#3B82F6`), y con un "ticket asignado"
      (confirmar que `PROC_LIST_NOTIF_MSJ_TICKET` efectivamente devuelve `COLOR_REMITENTE` también
      para tipo 5/6, no solo para tipo 1 — el formulario `notificaciones` solo lo usa hoy para tipo 1).
      **Código implementado** (`toastNotifIniciales()`/`toastNotifAvatarHtml()`/`datosAvatarToastNotif()`).
      **Confirmado por el desarrollador**, incluido el caso 5/6 (avatar en "ticket asignado"/"evento
      agendado").
- [x] 2.4 Antes de disparar el toast de una notificación nueva (de 2.0) de tipo "mensaje nuevo",
      comparar su `COD_RECLAMO` contra `window.ticketAbiertoEnVivoCodReclamo` (si está definido) y,
      si coinciden, omitir el `BSNotify` de esa notificación puntual sin afectar la actualización del
      badge ni el auto-marcado (`window.alRecibirNotificacionPropia` sigue invocándose sin cambios,
      una vez por ping) — ver Decisión 4 (revisada) de design.md. NO extender
      `window.alRecibirNotificacionPropia` ni su valor de retorno — se descartó por una condición de
      carrera con su propia guarda de concurrencia.
      **Código implementado** en `revisarNotificacionesParaToast()`. **Confirmado por el
      desarrollador** que la supresión funciona correctamente al tener el mismo ticket abierto.
- [x] 2.5 Agregar en todo `BSNotify` disparado por este change (cualquier `TIPO_NOTIF`) un botón, a
      la DERECHA del contenido (revisado — ver decisión 7 de design.md), con ícono
      `icon-corner-down-left` que navegue al ticket, reusando `urlTicketNotifCampana(codReclamo)`
      para resolver la ruta (`detalleTicket`/`detalleTicketInterno`) — ver decisión 5 de design.md —
      verificar manualmente el click desde al menos un toast con avatar y uno sin avatar.
      **Código implementado** (`dispararToastNotif()`, `botonHtml`). **Confirmado por el desarrollador**
      (posición/ícono ajustados en vivo hasta quedar conformes).
- [x] 2.6 Maquetar el layout del toast (ver decisión 7 de design.md, revisada 2 veces a pedido del
      desarrollador): botón a la DERECHA; todo el resto del contenido (avatar + texto en la misma
      fila cuando hay avatar, o solo texto) a la IZQUIERDA — verificar manualmente ambos casos
      (con avatar / sin avatar) visualmente.
      **Código implementado** (`dispararToastNotif()`, `contenidoHtml`). **Confirmado por el
      desarrollador** ("perfecto ya funciona todo") tras ajustar posición de botón/avatar en vivo.

## 3. Global de ticket abierto en los formularios de detalle de ticket

- [x] 3.1 En `170421168-detalleTicket/eventos/170421168-FORM_ONLOAD.js` (junto a donde ya se asigna
      `window.alRecibirNotificacionPropia`, sin modificar esa línea ni la función que referencia),
      agregar `window.ticketAbiertoEnVivoCodReclamo = parseInt(codReclamo, 10);` — valor plano, sin
      función ni guarda — para que `plantilla.js` pueda comparar contra `COD_RECLAMO` de cada
      notificación nueva de "mensaje nuevo" (ver Decisión 4 revisada de design.md). Editar
      directamente el `.js` del evento ya existente, sin pasar por `crear_evento_*`.
      **Implementado.**
- [x] 3.2 Repetir 3.1 en `170421176-detalleTicketInterno/eventos/170421176-FORM_ONLOAD.js` (releer en
      frío ese archivo primero, igual que se hizo con `detalleTicket` en la task 1.2, para confirmar
      el nombre real de la variable de ticket en scope ahí).
      **Resultado:** mismo patrón y mismo nombre de variable (`codReclamo`) que `detalleTicket` —
      `170421176-FORM_ONLOAD.js:95` ya asigna `window.alRecibirNotificacionPropia =
      autoMarcarNotificacionesPropiasDelTicket;` igual que en el otro formulario. Implementado.
- [x] 3.3 Compilar y previsualizar ambos formularios (`compilar_y_previsualizar`) tras la edición,
      esperar `exitoso: true` en cada uno, y releer en frío el `.js` resultante para confirmar que el
      cambio quedó persistido — aplica aunque se haya editado un evento ya existente (ver feedback
      del repo: compilar sigue siendo obligatorio incluso en ese caso).
      **Resultado:** `compilar_y_previsualizar` devolvió `exitoso: true`/`compiladoExitosamente: true`
      para `170421168` y `170421176`. Releído en frío `170421168-FORM_ONLOAD.js:86` y
      `170421176-FORM_ONLOAD.js:103` — `window.ticketAbiertoEnVivoCodReclamo` persistido en ambos.

## 4. Verificación integral

- [x] 4.1 Verificación manual: con dos sesiones (o dos pestañas con identidades distintas), enviar un
      mensaje nuevo a un usuario que NO tiene `detalleTicket`/`detalleTicketInterno` de ese ticket
      abierto — confirmar que ve el toast con avatar del remitente, y que el badge se actualiza.
      **Confirmado por el desarrollador.**
- [x] 4.2 Verificación manual: repetir 4.1 con el destinatario viendo en ese momento
      `detalleTicket`/`detalleTicketInterno` del mismo ticket — confirmar que el badge se actualiza
      pero el toast NO aparece.
      **Confirmado por el desarrollador.**
- [x] 4.3 Verificación manual: con el destinatario viendo ese mismo ticket, disparar una notificación
      de otro tipo (ej. cambio de estado) para ese ticket — confirmar que el toast SÍ aparece (la
      supresión es solo para "mensaje nuevo").
      **Confirmado por el desarrollador.**
- [x] 4.3.1 Verificación manual: en el toast de "mensaje nuevo" del punto 4.1, confirmar el layout
      (botón con ícono `icon-corner-down-left` a la DERECHA, avatar y mensaje en la misma fila a la
      izquierda) y que el click en el botón navega al ticket correcto.
      **Confirmado por el desarrollador.**
- [x] 4.3.2 Verificación manual: disparar un toast de "cambio de estado" (o "presupuesto aprobado/
      rechazado") y confirmar que NO muestra avatar ni nombre de usuario, que el toast queda neutro
      (ni celeste `.jk-toast--info` ni otro color) salvo aprobado=verde/rechazado=rojo, que el botón
      de la derecha sigue presente, y que el click navega al ticket correcto.
      **Confirmado por el desarrollador.**
- [x] 4.3.3 Verificación manual: disparar un toast de "ticket asignado" o "evento agendado" y
      confirmar que SÍ muestra avatar (iniciales de quien asignó/agendó) con el mismo layout que
      "mensaje nuevo".
      **Confirmado por el desarrollador.**
- [x] 4.4 Testing con Claude in Chrome: **no usar** — el repo tiene bloqueado el uso de browser
      automation para este tipo de validación; las verificaciones de este change quedaron como
      manuales (4.1-4.3.3), con confirmación explícita del desarrollador.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Evaluar si `playwright/specs/` ya tiene un spec que ejercite notificaciones en vivo entre
      dos sesiones (dos contextos de browser) para `detalleTicket`/`detalleTicketInterno`; si no
      existe ese tipo de caso multi-sesión en el repo, dejarlo señalado como fuera de alcance de
      Playwright para este change (requiere dos sesiones simultáneas con SignalR, no solo un
      flujo de un usuario) y apoyarse en la verificación manual de la sección 4.
      **Resultado:** revisados los 39 specs de `playwright/specs/` (incluido
      `portal-de-tickets-campana-dropdown.spec.js`, el más cercano por tema). Los únicos 3 archivos
      que usan `browser.newContext()`/`newPage()` (`detalleTicketInterno`, `misTareas`,
      `pruebaAdjuntos`) lo hacen como patrón estándar de login de UN solo usuario por test, nunca dos
      contextos simultáneos dentro del mismo test para ejercitar SignalR entre dos identidades. No
      existe ese caso multi-sesión en el repo — confirmado fuera de alcance de Playwright para este
      change; la cobertura queda en la verificación manual de la sección 4.
