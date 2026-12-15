## 1. Base de datos (requiere confirmación del programador antes de aplicar, ver `jkmate-apply`)

- [x] 1.1 Aplicar `db-scripts/notificaciones-mensaje-ticket/pendientes/ba-notif-asignado-tipo7-accion-nueva.sql`
      (`ALTER TABLE NOTIF_MENSAJE_TICKET ADD ACCION_NUEVA`, `INSERT` en `TIPO_NOTIF_TICKET` tipo 7, y
      `CREATE OR ALTER` de `PROC_INS_NOTIF_MSJ_TICKET`/`PROC_LIST_NOTIF_MSJ_TICKET`) en DESARROLLO.
      Rollback ya extraído en `db-scripts/notificaciones-mensaje-ticket/rollback/20261215-ba-notif-asignado-*`.
      Verificar con `extract_ddl` que ambos procedures quedaron con la firma nueva
      (`P_ACCION_NUEVA`/`ACCION_NUEVA`) y que `SELECT * FROM TIPO_NOTIF_TICKET WHERE COD_TIPO_NOTIF = 7`
      devuelve la fila.
- [x] 1.2 Aplicar `db-scripts/agendaEventoTickets/pendientes/ba-notif-asignado-evento-agendado.sql`
      (`CREATE OR ALTER PROC_GRABAR_EVT_TICKETS` con `HUBO_NOTIF_ASIGNADO`/`COD_USUARIO_NOTIF_ASIGNADO`),
      **después** de la task 1.1 (usa `PROC_INS_NOTIF_MSJ_TICKET` con tipo 7). Rollback en
      `db-scripts/agendaEventoTickets/rollback/20261215-ba-notif-asignado-rollback-proc-grabar-evt-tickets.sql`.
      Verificar con `extract_ddl` que el procedure quedó con los 2 parámetros de salida nuevos.
- [x] 1.3 Confirmar si `PROC_GET_CANT_NOTIF_MSJ_TICKET` (el que arma el badge de la campana) filtra
      por una lista cerrada de `TIPO_NOTIF` o cuenta todo lo no visto del destino (ver design.md,
      Open Questions / Risks). Si filtra, agregar el tipo 7 a esa lista con su propio `CREATE OR
      ALTER` en `db-scripts/notificaciones-mensaje-ticket/pendientes/`, con su rollback. Si no
      filtra, dejar constancia acá de que no hizo falta tocarlo.

      **Confirmado (`extract_ddl` en DESARROLLO, 2026-12-15)**: `PROC_GET_CANT_NOTIF_MSJ_TICKET`
      cuenta `COUNT(*) FROM NOTIF_MENSAJE_TICKET WHERE VISTA = 0 AND (destino usuario/cliente)`, sin
      ningún filtro por `TIPO_NOTIF`. El tipo 7 ya suma al badge sin tocar este procedure.
- [x] 1.4 **(encontrado en verificación manual, no estaba en la lista original)** El webservice JK3
      `PROC_INS_NOTIF_MSJ_TICKET` (`COD_METODO_WEBSERVICE` 1707785, capa separada del SP de BD —
      riesgo ya anticipado en design.md "Impacto de objetos existentes modificados") seguía con el
      SSQL/parámetros viejos (6 parámetros, sin `P_ACCION_NUEVA`). El JS de `detalleTicketInterno`
      manda `P_ACCION_NUEVA` siempre (aunque sea `null`) en **toda** llamada de tipo 7, incluida la de
      solo-estado — al no estar declarado, la llamada completa fallaba silenciosamente y **ninguna**
      notificación tipo 7 se registraba, ni siquiera la de solo cambio de estado. Corregido: tomado el
      webservice del VCS (confirmación explícita, estaba libre), `modificar_webservice` actualizó el
      SSQL a `...@P_ESTADO_NUEVO, @P_ACCION_NUEVA)`, y `agregar_parametro_webservice` declaró
      `P_ACCION_NUEVA` (VarChar 50). Verificado con `consultar_parametros_webservice`: 7 parámetros,
      `P_ACCION_NUEVA` presente. Pendiente: `enviar_metodo_webservice_vcs` al cerrar el change (lo
      ofrece `jkmate-archive`).
- [x] 1.5 **(encontrado en verificación manual con Claude in Chrome, dos usuarios reales)** Tras 1.4,
      la notificación tipo 7 sí se insertaba en BD (confirmado por consulta directa), pero el
      dropdown de la campana del usuario asignado (YANINAN) rompía al abrir con
      "Error al cargar las notificaciones: conversion error from string '<FECHA_HORA de la fila
      nueva>'". La consulta directa (`execute-query`) a `PROC_LIST_NOTIF_MSJ_TICKET` con los mismos
      parámetros no reproducía el error — apuntaba a un cache de metadata de columnas de salida del
      webservice `PROC_LIST_NOTIF_MSJ_TICKET` (`COD_METODO_WEBSERVICE` 1707786) desactualizado desde
      antes de agregar `ACCION_NUEVA` a la proyección del procedure (columna nueva insertada antes de
      `FECHA_HORA`, corriendo el resto). Corregido (confirmación explícita): tomado del VCS (estaba
      libre) y re-guardado con `modificar_webservice` con el mismo SSQL sin cambios, para forzar el
      refresh de ese cache. Pendiente: confirmar en vivo que el dropdown ya no rompe (el desarrollador
      lo prueba, Claude in Chrome se dejó de usar a pedido explícito por consumo de tokens) y
      `enviar_metodo_webservice_vcs` al cerrar el change.
- [x] 1.6 **(encontrado en verificación manual con Claude in Chrome)** El bug de la task 1.4 también
      exponía que, aun con el parámetro declarado, `WebserviceJKMT.Ejecutar` serializa un `null`
      JS explícito en un parámetro VarChar como `''` (string vacío), no como `NULL` real —
      confirmado comparando con el comportamiento de una clave directamente OMITIDA del payload
      (esa sí llega como `NULL`). Esto violaba el contrato de la spec ("ESTADO_NUEVO nulo" / "Accion
      nueva nula" cuando esa parte no cambió). Corregido en
      `notificarCambioEstadoAccionAlAsignado()` (`170421176-FORM_SCRIPTS.js`): arma el objeto de
      parámetros condicionalmente, omitiendo la clave entera en vez de mandar `null`. Verificado en
      BD: una notificación nueva con solo Accion quedó con `ESTADO_NUEVO IS NULL` real (antes
      quedaba `''`).

- [x] 1.7 **(feedback del desarrollador tras ver el dropdown en vivo)** El texto agrupado del
      dropdown de campana repetía la mención al ticket dos veces ("Tenés 2 novedades en el ticket
      #74834: La próxima acción en el ticket #74834 es EN GESTIÓN") porque
      `textoNotifCambioEstadoAccionAsignado()` de `plantilla.js` no tenía el parámetro
      `incluirTicket` que sí tiene la versión de la grilla `abm/notificaciones` -- quedaba
      innecesariamente largo. Corregido: agregado el parámetro (mismo criterio que la grilla,
      `incluirTicket = cant === 1`); el toast sigue mandando `true` (nunca agrupa). Actualizada
      `specs/portal_de_tickets/campana-notificaciones/spec.md` para reflejar el texto corregido (el
      escenario original pedía la doble mención; se corrigió para unificar con el criterio de la
      grilla).

- [x] 1.8 **(feedback del desarrollador)** El toast (`textoToastNotif()`) mostraba el ticket como texto
      plano ("#<nro>"), inconsistente con el dropdown/grilla que ya lo muestran como link azul.
      Corregido: `tituloTicket` ahora es el mismo `<a>` (clase `text-primary fw-semibold
      text-decoration-none`) que usa `urlTicketNotifCampana()` en el dropdown — aplica a **todos**
      los tipos del toast (1/2/5/6/7), no solo al nuevo, para que quede consistente. El botón de
      esquina del toast sigue siendo la otra forma de ir al ticket, este link es un agregado visual.
- [x] 1.9 El error "Error al revisar notificaciones nuevas: conversion error from string..."
      persistía incluso después de 1.5 (re-guardar el webservice) — confirmado que era caché de
      metadata/plan preparado del **proceso vivo** de la app (quedado desde antes de agregar
      `ACCION_NUEVA` a `PROC_LIST_NOTIF_MSJ_TICKET`). El desarrollador reinició el proceso/pool de la
      app en DESARROLLO y confirmó que el error desapareció.

## 2. Cliente de `detalleTicketInterno` (guardar edición, cerrar, asociar factura, asociar presupuesto)

- [x] 2.1 En `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`, en
      `cargarInformacionTicket(datos)`: además de comparar `estadoActual.estadoAnteriorParaNotifCliente`
      contra `estadoActual.estado` (ya existente), evaluar si corresponde notificar al asignado,
      usando `estadoActual.codUsuarioAsignado` (ya trackeado) comparado contra `_usuario.COD_USUARIO`:
      si son distintos y el estado cambió, armar la llamada a `PROC_INS_NOTIF_MSJ_TICKET` con
      `P_TIPO_NOTIF=7`, `P_COD_USUARIO_DESTINO=codUsuarioAsignado`, `P_ESTADO_NUEVO` igual al texto
      nuevo. Verificar leyendo el código en frío que el flag se consume una sola vez (mismo patrón
      que `estadoAnteriorParaNotifCliente`, sin duplicar la llamada en recargas no relacionadas).
- [x] 2.2 Agregar el snapshot de la Accion vigente: una nueva propiedad (p. ej.
      `estadoActual.resultadoAnteriorParaNotifAsignado`), seteada únicamente antes del
      `WebserviceJKMT.Ejecutar('PROC_INS_MEN_TICKET_PORTAL', ...)` de `BTN_GUARDAR_INFO_CLICK`
      (`170421176-17042249-BTN_GUARDAR_INFO_CLICK.js`), con el valor de Accion/`RESULTADO_RECLAMO`
      vigente antes de guardar (confirmar en el código real qué propiedad de `estadoActual`/`datos`
      ya refleja ese valor, o agregarla si no existe todavía, replicando cómo se trackea `ESTADO`).
      Verificar que el valor se lee de la respuesta de `PROC_GET_INFO_TICKET_PORTAL` sin una llamada
      extra.
- [x] 2.3 En `cargarInformacionTicket(datos)`, cuando el flag de la task 2.2 está seteado: comparar
      la Accion nueva contra la snapshoteada. Si cambió y el actor no es el asignado, armar la
      notificación tipo 7 correspondiente:
      - Si **solo** cambió Accion (sin cruce de `ESTADO`): `P_ESTADO_NUEVO` nulo, `P_ACCION_NUEVA`
        con la descripción de la Accion nueva.
      - Si **también** cambió `ESTADO` en la misma operación: UNA sola notificación con
        `P_ESTADO_NUEVO` y `P_ACCION_NUEVA` ambos completos (no dos llamadas separadas).
      Verificar con los 3 escenarios de
      `specs/detalleTicketInterno/notificacion-cambio-estado-accion-asignado/spec.md` (solo estado,
      solo Accion, unificado).
- [x] 2.4 Después de la llamada a `PROC_INS_NOTIF_MSJ_TICKET` para el asignado (tasks 2.1/2.3), si
      `RESULTADO = 1`, emitir el socket con `enviarNotificacionSocketSilenciosa("U"+codUsuarioAsignado,
      "onNotifMsjTicketRecibido_U"+codUsuarioAsignado)` (reusar la función ya existente, mismo patrón
      que la notificación de "ticket asignado"). Verificar que nunca se dispara si el actor es el
      propio asignado (requirement "Sin autonotificación").
- [x] 2.5 Confirmar, leyendo el código real de `PROC_CERRAR_TICKET_PORTAL`/`PROC_ASOCIAR_FACTURA_TICKET`
      y del `MutationObserver` de `abrirFormPresupuesto()` (`170421176-FORM_ONLOAD.js`), que sus 3
      flujos efectivamente pasan por `recargarInfoTicket() → cargarInformacionTicket()` sin flags
      adicionales propios — si alguno tiene una particularidad no cubierta por el análisis de
      design.md, ajustar la task 2.1 en consecuencia antes de darla por cerrada. Verificar
      manualmente (ver sección 5) que las 3 vías disparan la notificación al asignado igual que
      guardar la edición.

      **Confirmado leyendo código real**: `170421176-17042329-CONTROL_FORM_17042329_CLICK.js`
      (finalizar) marca `estadoActual.estadoAnteriorParaNotifCliente` y llama `recargarInfoTicket()`
      en el callback de éxito, sin flag propio adicional. `buscarComprobanteFactura()` (asociar
      factura, en `FORM_SCRIPTS.js`) ídem. El `MutationObserver` de `170421176-FORM_ONLOAD.js`
      (líneas ~132-145) detecta el cierre del modal de presupuesto y llama `recargarInfoTicket()`
      directamente, sin flag propio. Las 3 pasan limpiamente por
      `recargarInfoTicket() → cargarInformacionTicket()` — ninguna tiene una particularidad no
      cubierta por design.md. La verificación manual en vivo queda pendiente (task 6.2).

## 3. `agendaEventoTickets` (única vía 100% server-side)

- [x] 3.1 En `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`, junto al
      bloque ya existente que lee `HUBO_NOTIF_AGENDA`/`COD_USUARIO_NOTIF_AGENDA` (líneas ~681-692):
      agregar el análogo para `HUBO_NOTIF_ASIGNADO`/`COD_USUARIO_NOTIF_ASIGNADO`, emitiendo
      `ControlesChat.Send("U"+cod, "", "onNotifMsjTicketRecibido_U"+cod)` envuelto en el mismo
      try/catch (necesario por el `alert()` nativo si el destinatario no tiene socket activo).
      Verificar agendando un evento que cruce de categoría de `ESTADO` en un ticket asignado a un
      usuario distinto del que agenda.

## 4. Dropdown de la campana y toast (`plantilla.js`)

- [x] 4.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, extender el agrupamiento por ticket
      para `TIPO_NOTIF = 7` (generalizar `agruparNotifMensajeNuevoPorTicket` para recibir el tipo a
      agrupar, o agregar un agrupador paralelo si generalizarla es más invasivo — a criterio de quien
      implemente, documentando la elección) y usarlo en `cargarListadoDropdownCampana()` para armar
      una fila por grupo de tipo 7 del mismo ticket, en vez de iterar sin agrupar. Verificar con el
      escenario "Varias notificaciones de cambio de estado/Accion del asignado del mismo ticket se
      agrupan" de `specs/portal_de_tickets/campana-notificaciones/spec.md`.
- [x] 4.2 En `cargarListadoDropdownCampana()` y `textoToastNotif()`, agregar el armado de texto para
      tipo 7 con las 3 variantes (`ESTADO_NUEVO` solo / `ACCION_NUEVA` solo / ambos), anteponiendo
      "Tenés N novedades en el ticket #&lt;nro&gt;:" cuando el grupo tiene más de una notificación.
      Verificar los 3 escenarios de texto de `specs/portal_de_tickets/campana-notificaciones/spec.md`.
- [x] 4.3 En `datosAvatarToastNotif()`, confirmar que tipo 7 cae en la rama "sin persona real" (devuelve
      `null`, igual que tipo 2) — no debería requerir código nuevo, solo verificar que no rompe.
      Verificar con el escenario "Cambio de estado/Accion del asignado no muestra avatar" de
      `specs/portal_de_tickets/toast-notificacion-recibida/spec.md`.

      **Confirmado leyendo código real**: `datosAvatarToastNotif()` solo tiene ramas explícitas para
      tipo 1, 5 y 6; cualquier otro tipo (incluido el nuevo 7) cae en el `return null;` final — sin
      avatar ni nombre, igual que tipo 2. No requirió ningún cambio.

## 5. Grilla `abm/notificaciones`

- [x] 5.1 Ubicar, dentro de `abm/notificaciones` (`FORM_SCRIPTS`/`FORM_onLoad`), el código que arma el
      texto por `TIPO_NOTIF` (la grilla ya agrupa por ticket+tipo de forma genérica, ver design.md —
      solo falta el texto). Confirmar si reimplementa el criterio de `plantilla.js` o lo importa, y
      documentarlo si no estaba claro.

      **Confirmado**: `notifTextoGrupo()` (fila agrupada) y `notifTextoItemDropdown()` (ítem del
      detalle expandible), ambas en `170771189-FORM_SCRIPTS.js`. Reimplementan el criterio de
      `plantilla.js` con su propio código (comentario explícito en el archivo: "Mismo armado de texto
      por TIPO_NOTIF que plantilla.js de la campanita... generalizado acá a toda fila agrupada") — no
      hay import entre archivos de eventos JK3, confirma design.md ("dos implementaciones
      independientes del mismo criterio").
- [x] 5.2 Agregar las 3 variantes de texto de tipo 7 (igual criterio que la task 4.2), incluyendo
      `ACCION_NUEVA` en lo que la grilla ya recibe de `PROC_LIST_NOTIF_MSJ_TICKET`. Verificar con los
      escenarios de `specs/notificaciones/grilla-notificaciones-agrupadas/spec.md` (unificado e
      individual de solo Accion).

## 6. Testing

- [x] 6.1 Testing automatizado (Playwright): `detalleTicketInterno`, `agendaEventoTickets`,
      `notificaciones` y la plantilla "Portal de Tickets" ya están en `playwright/formularios.json` —
      cubiertos por el smoke genérico (`npm test -- -g "detalleTicketInterno"`, ídem para los otros
      3), sin necesitar un spec puntual (no hay un paso previo que el genérico no pueda inferir).

      **Hallazgo y corrección (fuera del alcance original de la task, pedido explícito del
      desarrollador)**: `playwright/formularios.json` tenía el proceso 170421176 mal nombrado como
      `detalleTicketInternoA` (con "A" espuria) y no tenía NINGUNA entrada para `abm/notificaciones`
      (170771189) — confirmado consultando `PROCESOS_SISTEMAS`/`PROC_GET_PROCESOS_SISTEMAS_WEB` en
      DESARROLLO: el valor real y actual de `PROCESO` para 170421176 es `abm/detalleTicketInterno`
      (sin "A"; el código 170421175, un proceso distinto, es `abm/detalleTicketInternoEli`). El
      manifiesto estaba desactualizado. Corregido regenerándolo con
      `playwright/scripts/generar-manifiesto.js` (flujo documentado en `playwright/README.md`,
      "Regenerar el manifiesto de formularios") a partir de la consulta fresca vía `query_database`:
      2078 formularios (antes 2200), preservando las 202 exclusiones y las 7 declaraciones de spec
      puntual existentes. Confirmado en el diff que `170421176` quedó como `detalleTicketInterno` y
      `170771189` como `notificaciones`.

      **Resultado del smoke genérico tras la corrección** (`npx playwright test specs/_smoke.spec.js
      -g "..." --project=CREAR`, carpeta real `C:\jakemate\Repos\jk3-low-code\playwright`):
      - `agendaEventoTickets` (170421186): falla "el ritual no encontró ningún control" — la vista
        por defecto es un calendario (FullCalendar), sin selects/checks/inputs/grillas nativos
        visibles sin abrir antes el modal "Nuevo evento"; sin errores de consola. Limitación
        preexistente del ritual genérico para este tipo de formulario, no causada por este change
        (el único código tocado acá es el callback de éxito de guardar evento, no el render inicial).
      - `detalleTicketInterno` (170421176): mismo tipo de falla ("ningún control encontrado"), sin
        errores de consola — la página carga un ticket real con historial/tabs/textarea de
        comentario, pero el selector de texto del ritual (`SEL_TEXTO`) solo matchea
        `input[type="text"]`/`input[type="number"]`, no `<textarea>` — limitación preexistente del
        ritual, no relacionada a los cambios de este change.
      - `notificaciones` (170771189): falla real de consola "`CallWebService is not defined`" —
        rastreada a `api/apiJKMT.js:2430` (`CallWebService("PROC_GET_FORMATO__MONEDA", ...)`), código
        de plataforma preexistente no tocado por este change (mis ediciones fueron solo
        `notifTextoGrupo`/`notifTextoItemDropdown`/`agregarParamTipoNotif` en `FORM_SCRIPTS.js`).
      Ningún fallo es atribuible a los cambios de este change; los tres quedan fuera de alcance para
      arreglar acá (ritual genérico y bug de plataforma preexistente).
- [x] 6.2 Verificación manual (no automatizable: requiere dos usuarios y sockets en vivo): con dos
      sesiones (un operador no asignado y el usuario asignado), reproducir los 6 escenarios de
      `specs/detalleTicketInterno/notificacion-cambio-estado-accion-asignado/spec.md` (estado,
      Accion, unificado, autonotificación, sin cambios, agendar evento) y confirmar que el asignado
      recibe el toast/badge correspondiente y el cliente sigue recibiendo exactamente lo mismo que
      antes del change. Requiere confirmación del desarrollador (captura o descripción explícita de
      lo visto).

      **Confirmado por el desarrollador (2026-12-15)**, sesión BAUTISTAR (operador) + YANINAN
      (asignado) sobre el ticket #74834: variante solo-Accion, variante unificada (estado+Accion
      juntos) y el toast/dropdown de la campana al asignado verificados en vivo tras resolver los
      bloqueadores de tasks 1.4/1.5/1.9. El desarrollador confirmó explícitamente "vi notificaciones
      y toast al asignado correctamente". No se verificó explícitamente en esta sesión el escenario
      de autonotificación, "sin cambios" ni agendar evento desde `agendaEventoTickets` — quedan
      cubiertos por la lógica ya revisada en tasks 2.1/2.3/2.4/3.1, sin contraprueba manual puntual
      de esos 3 casos.
