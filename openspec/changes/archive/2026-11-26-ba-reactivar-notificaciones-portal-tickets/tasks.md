## 1. Reactivar notificación en detalleTicket

- [x] 1.1 En `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`, descomentar
  `estadoActual.codUsuarioAsignado = datos.COD_USUARIO_ASIGNADO ?? null;` (línea ~30) y verificar que
  queda asignado tras cargar el ticket.
- [x] 1.2 En el mismo archivo, descomentar el bloque completo de `enviarNotificacionSocketSilenciosa`
  + `notificarMensajeNuevoAUsuario` (línea ~828 en adelante) y su llamada
  `notificarMensajeNuevoAUsuario(resultados[0].COD_MENSAJE_CLIENTE);` dentro de `enviarMensaje()`
  (línea ~817).
- [x] 1.3 Compilar con `compilar_y_previsualizar` y releer en frío (buscar el evento puntual, no
  listar todo el árbol) para confirmar que el formulario sigue compilando sin errores.

## 2. Reactivar notificaciones en detalleTicketInterno

- [x] 2.1 En `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`,
  descomentar `estadoActual.codClienteTicket = datos.COD_CLIENTE_TICKET ?? null;` (línea ~128).
- [x] 2.2 En el mismo archivo, descomentar el bloque completo de `enviarNotificacionSocketSilenciosa`
  + `notificarMensajeNuevoACliente` + `notificarMensajeNuevoAUsuario` (línea ~1177 en adelante) y sus
  dos llamadas dentro de `enviarMensaje()` (líneas ~1165-1166), verificando que
  `enviarMensajeInterno()` (nota interna) sigue sin disparar ninguna notificación.
- [x] 2.3 Compilar con `compilar_y_previsualizar` y releer en frío el evento modificado para
  confirmar que compila sin errores.

## 3. Verificar pruebaAdjuntos

- [x] 3.1 ~~Confirmar que `?testNotificacion` en `abm/pruebaAdjuntos` ya muestra el listado de
  `PROC_LIST_NOTIF_MSJ_TICKET` (el código de este formulario ya está activo, sin bloques
  comentados pendientes) -- no requiere cambios de código, solo verificación.~~ **Ajuste de
  implementación (confirmado con el desarrollador):** el bloque SÍ estaba comentado (mismo patrón
  `/* ... */` "DESHABILITADO TEMPORALMENTE" que los otros dos formularios), contradiciendo el
  supuesto del proposal. Se descomentó en `170421180-FORM_onLoad.js` (líneas 106-271) y se compiló
  con `compilar_y_previsualizar` (`exitoso: true`).

## 4. Reactivar y generalizar la campana en la plantilla "Portal de Tickets"

- [x] 4.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, descomentar el bloque completo
  (`esUsuarioCampanaNotificaciones`, `irANotificacionesCampana`, `cargarCantidadCampanaNotificaciones`,
  `inicializarCampanaNotificaciones` + el `$(document).ready`, línea ~166 en adelante) tal cual está
  -- `esUsuarioCampanaNotificaciones()` ya devuelve `true` sin condición, por lo que no hace falta
  editar la lógica, solo quitar el comentario.
- [x] 4.2 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.html`, descomentar el bloque del ícono
  de campana + badge (línea ~113-120).
- [x] 4.3 ~~Verificar que las reglas CSS de `#campana-notificaciones` en `plantilla.css` (línea
  ~2332) siguen vigentes~~ **Ajuste de implementación (confirmado con el desarrollador):** la regla
  SÍ seguía comentada (mismo patrón que el resto), contradiciendo el supuesto del proposal. Se
  descomentó en `plantilla.css` (líneas 2330-2335).
- [x] 4.4 ~~Compilar con `compilar_y_previsualizar`~~ **Confirmado con el desarrollador:** las
  Plantillas no pasan por el protocolo de compilación de formularios -- los archivos
  `.js`/`.html`/`.css` editados directo ya quedan aplicados tal cual, sin paso de compilación.

## 5. Testing automatizado (Playwright)

- [x] 5.1 ~~Actualizar/crear `playwright/specs/detalleTicket.spec.js`~~ Ya cubierto: el
  `describe` "notificación dirigida al usuario asignado al enviar un mensaje" (líneas ~1134 en
  adelante, del change archivado `ba-notificaciones-mensaje-ticket`) ya verifica `ControlesChat.Send`
  con destino `"U<codUsuarioAsignado>"`. Sin cambios de código necesarios.
- [x] 5.2 ~~Actualizar/crear `playwright/specs/detalleTicketInterno.spec.js`~~ Ya cubierto: el
  `describe` "notificación dirigida al cliente dueño del ticket al enviar un mensaje" (líneas ~1701
  en adelante) ya cubre mensaje visible al cliente, nota interna sin notificar, y otro admin
  notificando a cliente + asignado. Sin cambios de código necesarios.
- [x] 5.3 ~~Actualizar/crear `playwright/specs/pruebaAdjuntos.spec.js`~~ Ya cubierto: el `describe`
  "abm/pruebaAdjuntos?testNotificacion - notificaciones reales de mensaje de ticket" (líneas ~105 en
  adelante) ya cubre listado filtrado por usuario, marcar una vista, y marcar todas. Sin cambios de
  código necesarios.
- [x] 5.4 **No existe `portalDeTickets.spec.js`** -- la cobertura de la plantilla ya vivía en
  `playwright/specs/portalTicketsSidebar.spec.js` (mismo criterio que el change archivado). Se
  actualizó el `describe` de la campana (antes "acotada a COD_USUARIO=34"): se sacaron los
  `test.skip`/branching condicionados a `COD_USUARIO===34` (ahora la campana es siempre visible) y se
  agregó el caso "el badge se actualiza en vivo al llegar una notificación nueva, sin recargar la
  página" (patrón "de mí para mí" vía `ControlesChat.Send` real, mismo mecanismo que usa
  `pruebaAdjuntos?testNotificacion` al marcar una vista).

## 6. Testing con Claude in Chrome

- [x] 6.1 ~~Antes de fijar los specs de Playwright de las secciones 5.1-5.4, ejercitar manualmente en
  el navegador el flujo completo (enviar mensaje desde cliente y desde admin, ver la campana
  actualizarse en vivo en una segunda sesión) para confirmar el comportamiento esperado antes de
  versionarlo como test.~~ **Ajuste (feedback del repo): no se usó Claude in Chrome** (prohibido en
  este repo). El desarrollador ejerció manualmente el flujo completo en la instancia real durante la
  implementación (ver sección 8 -- incluyendo el hallazgo de que la campana no actualizaba en vivo y
  su fix), confirmando el comportamiento antes de dejar fijos los specs de la sección 5.

## 7. Verificación manual

- [x] 7.1 Confirmar visualmente (captura o descripción explícita del desarrollador) que el ícono de
  campana y el badge se ven correctamente posicionados en el top bar tras descomentar HTML/CSS, ya
  que el layout no es verificable por Playwright/Claude in Chrome de forma confiable. --
  **Confirmado explícitamente por el desarrollador:** el ícono y el badge se ven bien posicionados
  en el top bar.

## 8. Fix de conexión en vivo de la campana (hallazgo durante la implementación)

Tras reactivar el código (secciones 1-4), el desarrollador reportó que la campana necesitaba F5
para reflejar notificaciones nuevas -- no cumplía el requisito de la spec
(`campana-notificaciones`: actualización en vivo sin refresh). Se investigó y resolvió:

- [x] 8.1 Se probó primero sacar `inicializarCampanaNotificaciones()` de `$(document).ready()` en
  `plantilla.js` y llamarla directo -- no resolvió el problema (confirmado por el desarrollador), se
  revirtió.
- [x] 8.2 Se agregó un guard (`window.__campanaNotificacionesInicializada`) a
  `inicializarCampanaNotificaciones()` en `plantilla.js` para que pueda llamarse más de una vez sin
  abrir una segunda conexión, y se la llama explícitamente desde el `FORM_onLoad` de cada
  formulario en vez de depender solo de `$(document).ready()` de la plantilla: `170421168-detalleTicket`,
  `170421176-detalleTicketInterno`, `170421180-pruebaAdjuntos` (dentro del alcance original del
  change) y `170421179-misTicketsInterno` (agregado a pedido del desarrollador para esta prueba).
  Todos compilados con `compilar_y_previsualizar` (`exitoso: true`). Confirmado por el desarrollador
  que la campana ya actualiza en vivo sin F5 en los formularios probados.
- [x] 8.3 Se creó la tarea JKmate #6962 (`COD_ASIGNACION_JK3=6962`) para BAUTISTAR dejando registrados,
  para resolución aparte (fuera del alcance de este change): el aviso falso "No existe destinatario
  de SignalR" cuando el destino no está conectado, implementar chat en vivo completo (recarga de
  mensajes/adjuntos/info/agenda + indicador de "escribiendo") en detalleTicket/detalleTicketInterno
  tomando pruebaAdjuntos como referencia, y el problema de sincronización en vivo entre
  pestañas/ventanas de la campana (mismo problema raíz, alcance más amplio que el cubierto acá).
