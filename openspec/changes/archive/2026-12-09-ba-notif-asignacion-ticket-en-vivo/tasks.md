## 1. Aviso en vivo al asignar desde el modal "Editar información"

- [x] 1.1 En `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-17042249-BTN_GUARDAR_INFO_CLICK.js`,
      dentro del callback de éxito de `PROC_INS_MEN_TICKET_PORTAL` (`datos.OK === 1`... actualmente
      `if (datos.OK === 0) { ...; return; }`), agregar el disparo de
      `enviarNotificacionSocketSilenciosa("U" + usuarioAsignado, "onNotifMsjTicketRecibido_U" +
      usuarioAsignado)` cuando `usuarioAsignado` esté informado, sea distinto de
      `_usuario.COD_USUARIO` y distinto del valor previo (`estadoActual.codUsuarioAsignado` leído
      antes de guardar) -- ver `design.md`, Decisión 1. Verificar releyendo el archivo tras guardar
      que la línea nueva quedó dentro del callback de éxito, no del de error.
- [x] 1.2 Compilar con `compilar_y_previsualizar` del formulario `170421176-detalleTicketInterno` y
      confirmar `exitoso: true`.

## 2. Aviso en vivo al asignar desde "Enviar cotización interna"

- [x] 2.1 En `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`,
      función `enviarCotizacionInterna()`, dentro del callback de éxito (`resultados[0].OK === 1`),
      agregar el mismo disparo de `enviarNotificacionSocketSilenciosa("U" + codUsuarioDestino,
      "onNotifMsjTicketRecibido_U" + codUsuarioDestino)` cuando `codUsuarioDestino` sea distinto de
      `_usuario.COD_USUARIO` -- sin comparar contra un "destino anterior" (la cotización interna
      siempre es una asignación nueva, ver `design.md`, Decisión 1).
- [x] 2.2 Compilar con `compilar_y_previsualizar` del mismo formulario y confirmar `exitoso: true`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregar en `playwright/specs/detalleTicketInterno.spec.js` (crear el archivo si no existe
      todavía para este formulario) un caso que, con dos sesiones logueadas (usuario que asigna y
      usuario asignado, distinto del primero), guarde el modal "Editar información" asignando el
      ticket al segundo usuario y verifique que la fila de la campana de notificaciones del segundo
      usuario se actualiza sin recargar la página (sin F5) dentro de un timeout razonable.
- [x] 3.2 Agregar un caso equivalente para "Enviar cotización interna" (misma mecánica de dos
      sesiones, verificar actualización en vivo de la campana del usuario destino).
- [x] 3.3 Agregar un caso que autoasigne el ticket (usuario asignador = usuario destino) en ambos
      flujos y verifique que NO se dispara ninguna notificación nueva en la campana propia.

## 4. Verificación manual

- [x] 4.1 Con dos pestañas/sesiones reales (una por cada usuario), confirmar visualmente que al
      asignar el ticket desde "Editar información" aparece el BSNotify de alarma en la sesión del
      usuario asignado (si está fuera del ticket) y que la fila nueva en el dropdown de la campana
      muestra el número de ticket en azul y es clickeable -- requiere confirmación del desarrollador
      (captura o descripción explícita de lo visto), ver `CLAUDE.md`.
      **Confirmado por el desarrollador**: el aviso en vivo llega (BSNotify + fila nueva en la
      campana), pero sin el formato bold+link esperado -- causa raíz identificada (bug de tildes en
      `PROC_GRABAR_EVT_TICKETS`/`plantilla.js`, no relacionado al disparo en vivo de este change) y
      cargada como tarea dev aparte (asignada a BAUTISTAR, tipo Defecto). Confirmado además con los
      tests Playwright de la sección 3 (dos sesiones reales): el push en vivo funciona correctamente
      de punta a punta.
- [x] 4.2 Repetir la misma verificación manual para "Enviar cotización interna".
      **Confirmado por el desarrollador** junto con 4.1 (mismo bug de formato, misma tarea dev).
