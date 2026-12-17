## 1. Investigación previa (persistencia de la preferencia)

- [x] 1.1 Tomar/inspeccionar `abm/perfil_usuario_tickets` (`jkmate-form-checkout`/`jkmate-form-catalogo`) y leer su `AGENTS.md`; revisar `obtener_estado_formulario` y `get_dependencies` para confirmar si ya existe una columna de preferencia de usuario reutilizable para "habilitado/deshabilitado", o si hace falta una nueva en la tabla de usuario del portal — verificar mostrando al desarrollador la conclusión (columna existente vs. nueva) antes de continuar.
  - Formulario tomado (COD_PROCESO_SISTEMA 170771190). Revisado `USUARIOS` (fuente de
    `PROC_GET_DATOS_PERFIL_USUARIO`): no hay columna reutilizable. Conclusión confirmada por el
    desarrollador: columna nueva `USUARIOS.HABILITA_NOTIF_ESCRITORIO`.
- [x] 1.2 Si hace falta columna nueva: escribir el DDL (`ALTER TABLE ... ADD`, con default `NULL`/0) en `db-scripts/perfil_usuario_tickets/pendientes/agrega-preferencia-notif-escritorio.sql`, con el `DROP`/revert inverso en el encabezado, y verificar que el archivo quedó escrito y referenciado desde la task 2.1.
  - Escrito. De paso (necesario para 2.2/2.3) también quedaron en `pendientes/`:
    `amplia-proc-get-datos-perfil-usuario-notif-escritorio.sql` (agrega el campo al SELECT de
    `PROC_GET_DATOS_PERFIL_USUARIO`) y `crea-proc-set-notif-escritorio-usuario.sql`
    (`PROC_SET_NOTIF_ESCRITORIO_USUARIO`, contrato RESULTADO/MENSAJE_ERROR, para persistir desde el
    checkbox).

## 2. Checkbox y persistencia en `abm/perfil_usuario_tickets`

- [x] 2.1 Crear el control checkbox "Habilitar notificaciones de escritorio" con `crear_control`, ubicado debajo del panel "Datos del usuario" (layout vía `RESPONSIVE`, sin anchos fijos), y verificar con una lectura fresca de `form.json`/`form.html` tras `compilar_y_previsualizar` que el control aparece en la posición esperada.
  - Control `NOTIF_ESCRITORIO_CHECK` (COD_PROCESO_SISTEMA_CONTROL 170772793), `col-md-6`, raíz del
    formulario. Quedó antes del panel en la primera compilación (ORDEN empatado en 3 con
    `DATOS_PERSONALES_PANEL`); corregido con `modificar_control` (`ORDEN: 4` panel, `ORDEN: 5`
    checkbox) y verificado en `form.html` que ahora aparece debajo.
- [x] 2.2 Ampliar (o reusar) el webservice de carga del panel "Datos del usuario" para que su `onLoad` también traiga el estado persistido de la preferencia y lo pinte en el checkbox; verificar abriendo el formulario con un usuario de prueba con la preferencia ya guardada como habilitada y confirmando que el checkbox carga tildado.
  - `PROC_GET_DATOS_PERFIL_USUARIO` ampliado (script aplicado) y `FORM_ONLOAD.js` pinta
    `$('#NOTIF_ESCRITORIO_CHECK').prop('checked', ...)`. Pendiente la verificación visual con un
    usuario de prueba (se hace junto con la task 4.2, verificación manual).
- [x] 2.3 Crear el evento `change`/`onClick` del checkbox (`crear_evento_control`, confirmando antes el tipo de evento soportado en `relaciones_controles` de `skills/esquema-eventos.json` para ese tipo de control) que: si se tilda y `Notification.permission === "default"`, llama `Notification.requestPermission()`; si el resultado (o el permiso ya existente) es `"granted"`, dispara una `Notification` de prueba con `icon: "/images/isotipoJakemate.png"` y persiste la preferencia habilitada vía `WebserviceJKMT.Ejecutar()`; si es `"denied"`, destilda el checkbox en pantalla sin persistir como habilitado.
  - Evento `change` (COD_TIPO_EVENTO 17, confirmado soportado para COD_TIPO_CONTROL 2) creado,
    delega en `PerfilUsuarioTickets.notifEscritorioCambio()` (`FORM_SCRIPTS.js`). Webservice
    `PROC_SET_NOTIF_ESC_USUARIO` creado y linkeado (nombre acortado por el límite de 31 caracteres
    de Firebird, ver `db-scripts/`).
- [x] 2.4 En el mismo evento, al destildar el checkbox, persistir la preferencia como deshabilitada vía `WebserviceJKMT.Ejecutar()` sin tocar el permiso del navegador.
- [x] 2.5 `compilar_y_previsualizar` tras 2.1-2.4 y releer en frío `form.json`/`form.html` buscando el ID del control y su evento, confirmando que la compilación resultó `exitoso: true`.
  - Compilado 2 veces (control+evento, y después el ajuste de ORDEN), ambas `exitoso: true`,
    verificado en `form.json`/`form.html`.

## 3. Notificación de escritorio en "Portal de Tickets"

- [x] 3.1 Tomar la plantilla "Portal de Tickets" si no está ya montada, y en `plantilla.js` editar el `forEach` existente de `revisarNotificacionesParaToast` (línea ~468) agregando, en paralelo a `dispararToastNotif(n)`, el disparo de `new Notification(textoToastNotif(n), { icon: "/images/isotipoJakemate.png" })` cuando se cumplen las tres condiciones (preferencia habilitada, `Notification.permission === "granted"`, `document.visibilityState === "hidden" || !document.hasFocus()`) — reescribiendo el archivo completo y releyéndolo en frío contra el original para confirmar que no se perdió código.
  - Ya estaba montada. Implementado como `dispararNotifEscritorio(n)` (no el `new Notification(...)`
    inline literal de la task): a pedido del desarrollador, en vez de pasar el HTML crudo de
    `textoToastNotif(n)` (la Notification nativa no renderiza HTML) se despoja a texto plano
    (`textoPlanoNotifEscritorio`) y se arma un ícono con el avatar real (iniciales+color vía canvas,
    `iconoAvatarNotifEscritorio`, mismo criterio que `datosAvatarToastNotif` del toast) en vez del
    isotipo fijo cuando el tipo de notificación tiene remitente; fallback al isotipo si no. Clickear
    la notificación enfoca la pestaña y navega al ticket. El toast (`dispararToastNotif`) no se tocó.
  - Verificado con `node --check` (sin errores de sintaxis) y releyendo el archivo: funciones nuevas
    sin duplicar, sin perder código existente.
- [x] 3.2 Confirmar que la condición de disparo no depende de la supresión de línea 472-474 (`TIPO_NOTIF === 1` + `ticketAbiertoEnVivoCodReclamo`): verificar con lectura del archivo que ese bloque sigue intacto y que el nuevo disparo está fuera de su rama condicional.
  - Confirmado: `suprimirToast` solo controla `dispararToastNotif`; el `if` de
    `dispararNotifEscritorio` es un bloque `if` hermano, no anidado dentro de esa condición.
- [x] 3.3 Cachear/leer el estado de la preferencia del usuario logueado en la plantilla (mismo webservice de 2.2 u otro de solo lectura) al cargar `plantilla.js`, para no consultar la BD en cada notificación entrante.
  - `cargarPreferenciaNotifEscritorio()` (mismo `PROC_GET_DATOS_PERFIL_USUARIO`), llamada una sola
    vez desde `inicializarCampanaNotificaciones()` (ya tenía guard anti doble-init).

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): si `abm/perfil_usuario_tickets` ya está en `playwright/formularios.json`, el smoke genérico (`playwright/specs/_smoke.spec.js`) ya cubre que el formulario abre y el checkbox nuevo responde — no hace falta spec puntual; si no está en el manifiesto, agregarlo. Correr con `npm test -- -g "perfil_usuario_tickets"`.
  - No estaba en el manifiesto: agregado (ya existía `specs/perfil_usuario_tickets.spec.js` como
    puntual sin declarar — corregido también `specPuntual` en la entrada).
  - **Falla conocida, no resuelta por este change**: el smoke genérico falla al ejercitar el check
    nuevo (`helpers/smoke.js` lo tilda/destilda para volver al estado original). Causa raíz: el
    entorno de pruebas (`playwright/local/CREAR.json`) sirve por HTTP plano
    (`http://telemedicina.jakemate.net:19090`), no HTTPS/localhost — la `Notification` API del
    navegador queda bloqueada por contexto inseguro (spec W3C), así que `Notification.permission`
    nunca llega a `"granted"` sin importar el código ni la config de Playwright. Se agregó
    `permissions: ['notifications']` en `playwright.config.js` (inerte para el resto de los
    formularios, y necesario para cuando el entorno sirva por HTTPS) pero no alcanza mientras sea
    HTTP. Confirmado con el desarrollador: es un tema de infraestructura a resolver aparte (migrar
    DESARROLLO a HTTPS), no bloquea este change. El resto de los controles del formulario (campos,
    breadcrumb, sección admin) pasa: 17 passed, 2 failed (el del check, por lo de arriba, y uno
    preexistente no relacionado — `#PERFIL_FOTO` visible para no-admin — no tocado por este change).
- [x] 4.2 Verificación manual (no automatizable: permisos del navegador y foco/visibilidad de pestaña): con el desarrollador, probar en un navegador real los 3 flujos de permiso (conceder, rechazar, ya concedido de antes) desde `abm/perfil_usuario_tickets`, y el disparo/no disparo de la `Notification` en "Portal de Tickets" alternando pestaña en foco/fuera de foco y con el ticket abierto en vivo — pedir confirmación explícita del desarrollador (captura o descripción de lo visto) antes de dar la tarea por verificada.
  - Probado en Chrome por el desarrollador: carga del checkbox con preferencia persistida (tras
    corregir el orden de columnas del RETURNS, ver sección 2), guardado al tildar/destildar, y el
    disparo de la `Notification` probado en vivo desde un ticket de prueba en
    `detalleTicket`/`detalleTicketInterno` (captura adjunta en el chat del change). Confirmación
    explícita del desarrollador: "ya probé, quedó todo".
  - **Pendiente, fuera de este change**: Firefox sigue sin dejar usar el check (mismo origen HTTP
    plano, ver 4.1 — contexto inseguro bloquea la Notification API ahí de forma más estricta que en
    Chrome). El desarrollador lo deja para cuando se resuelva la migración a HTTPS.
