## 1. Checkout y relevamiento de archivos reales

- [x] 1.1 Tomar (`jkmate-form-checkout`) `170421168-detalleTicket`, `170421176-detalleTicketInterno`,
  `170421183-misTareas`, `1126613961-emisioncomprobantev2` y `170421186-agendaEventoTickets`, y
  confirmar contra el VFS montado los nombres exactos de los `.js` de `eventos/` que la tarea #7221
  cita truncados o que surgieron al explorar (`BTN_CONFIRMAR_VINCULAR_TAREA_CLICK`,
  `#modal-agregar-tarea` de `misTareas`, el callback de guardado exitoso de `emisioncomprobantev2` y
  de `agendaEventoTickets`, y cómo cada uno de estos dos últimos lee `cod_reclamo`/`nroTicket` de la
  querystring) — verificar abriendo `obtener_estado_formulario`/lectura fresca de `eventos/` de cada
  formulario.

## 2. Canal de broadcast genérico (receptor) en detalleTicketInterno

- [x] 2.1 En `170421176-FORM_ONLOAD.js`, agregar `window.ticketActualizadoEvento =
  "onTicketActualizadoRecibido_" + codReclamo` y una suscripción `ControlesChat.ReSend(...)` (mismo
  patrón `setTimeout(..., 2000)` que las suscripciones de chat existentes) que parsee el payload
  JSON, ignore `desde === window.chatTicketDesde` (eco propio) y despache por `tipo` a
  `recargarInfoTicket()` / `recargarTareas()` / recarga de cotizaciones internas /
  `recargarPresupuesto()` / `recargarInformacionAgenda()`. Verificar leyendo el `.js` en frío tras
  guardarlo (releer contra el original, ver "Escritura sobre el VFS" de `CLAUDE.md`).
- [x] 2.2 Agregar la función de despacho (`ticketActualizadoRecibirYDespachar(payload)` o similar)
  en `170421176-FORM_SCRIPTS.js`, que ignore silenciosamente un `tipo` no reconocido. Verificar
  releyendo el archivo.

## 3. Disparo del broadcast en cada punto de entrada (detalleTicketInterno)

- [x] 3.1 En `170421176-17042249-BTN_GUARDAR_INFO_CLICK.js`, agregar el disparo
  `chatTicketEnviarSilencioso(JSON.stringify({ desde: window.chatTicketDesde, tipo: "INFO" }),
  window.ticketActualizadoEvento)` tras el guardado exitoso (junto a `recargarInfoTicket()` local
  ya existente). Verificar con dos sesiones del mismo ticket: editar info en una y confirmar que la
  otra refresca sin F5 (Testing con Claude in Chrome o verificación manual, ver sección 7).
- [x] 3.2 Ídem con `tipo: "TAREA"` en `170421176-170772560-BTN_CONFIRMAR_VINCULAR_TAREA_CLICK.js` y
  `170421176-170772572-BTN_GUARDAR_VINCULAR_TAREA_NUEVA_CLICK.js` (vincular/crear tarea asociada).
- [x] 3.3 Ídem con `tipo: "COTIZACION_INTERNA"` en el flujo de alta de cotización interna de
  `170421176-FORM_SCRIPTS.js` (~línea 2639).
- [x] 3.4 En `abm/emisioncomprobantev2` (archivo exacto a confirmar en tarea 1.1), en el callback de
  guardado exitoso del comprobante/presupuesto, agregar el disparo con `tipo: "PRESUPUESTO"`,
  construyendo `onTicketActualizadoRecibido_<codReclamo>` a partir del `cod_reclamo` recibido por
  querystring (wrapper silencioso duplicado en este formulario, igual que `abm/misTareas` — ver
  design.md). Verificar con `detalleTicketInterno`/`detalleTicket` abiertos sobre ese ticket en otra
  sesión.
- [x] 3.5 En `abm/agendaEventoTickets` (archivo exacto a confirmar en tarea 1.1), en el callback de
  guardado exitoso del evento de agenda, agregar el disparo con `tipo: "AGENDA"`, construyendo
  `onTicketActualizadoRecibido_<codReclamo>` a partir del `nroTicket` recibido por querystring
  (wrapper silencioso duplicado). Verificar con `detalleTicketInterno`/`detalleTicket` abiertos sobre
  ese ticket en otra sesión.

## 4. Suscripción en detalleTicket (vista cliente)

- [x] 4.1 En `170421168-FORM_ONLOAD.js`, agregar la misma suscripción que 2.1 pero despachando
  solo `INFO`/`PRESUPUESTO`/`AGENDA` (ignorar `TAREA`/`COTIZACION_INTERNA` sin error). Verificar
  releyendo el archivo en frío.
- [x] 4.2 Agregar la función de despacho correspondiente en `170421168-FORM_SCRIPTS.js`. Verificar
  releyendo el archivo.

## 5. Disparo desde abm/misTareas

- [x] 5.1 En el handler de vincular/asignar una tarea desde `#modal-agregar-tarea` de
  `170421183-misTareas` (archivo exacto a confirmar en tarea 1.1), construir
  `"onTicketActualizadoRecibido_" + codReclamo` a partir del `codReclamo` de la tarea vinculada y
  emitir el broadcast (`tipo: "TAREA"`) con el mismo wrapper silencioso (duplicado en este
  formulario, ver design.md - Decisions). Verificar con `detalleTicketInterno` abierto sobre ese
  ticket en otra sesión: confirmar que refresca `recargarTareas()` sin F5.

## 6. Verificación de no regresión del canal de chat

- [x] 6.1 Con dos sesiones abiertas sobre el mismo ticket, enviar un mensaje de chat y confirmar
  que el comportamiento existente (recarga de mensajes/info/presupuesto/adjuntos/agenda/tareas vía
  `onMensajeTicketRecibido_<codReclamo>`) sigue funcionando sin cambios. Confirmado por el
  desarrollador.

## 7. Testing

- [ ] 7.1 Testing automatizado (Playwright): `detalleTicket`, `detalleTicketInterno`, `misTareas`,
  `emisioncomprobantev2` y `agendaEventoTickets` ya están en `playwright/formularios.json` —
  cubiertos por el smoke genérico (`playwright/specs/_smoke.spec.js`), sin spec puntual que escribir
  (el change no agrega controles ni cambia que el formulario abra). Correr `npm test -- -g
  "detalleTicket"`, `npm test -- -g "detalleTicketInterno"`, `npm test -- -g "misTareas"`, `npm test
  -- -g "emisioncomprobantev2"` y `npm test -- -g "agendaEventoTickets"`. **Pendiente**: durante el
  intento se encontró que 26 specs del repo (no solo de este change) usaban `loadConfig()`, eliminado
  de `helpers/login.js` y reemplazado por `entornoActivo()` — se migraron mecánicamente los 26, pero
  la corrida real de los 5 filtros de este change quedó sin terminar (corridas duplicadas/en loop
  consumiendo recursos). El desarrollador decidió dejarla pendiente por ahora; la validación en vivo
  (ver 7.2) ya cubre el comportamiento funcional.
- [x] 7.2 Verificación manual (dos sesiones reales, roles cruzados: dos admins, admin+cliente):
  ejecutar cada escenario de `specs/detalle_ticket_interno/broadcast-acciones-ticket-sin-chat/spec.md`
  y `specs/detalle_ticket/broadcast-acciones-ticket-sin-chat/spec.md` (editar info, vincular tarea
  desde detalleTicketInterno, vincular tarea desde misTareas, cotización interna, presupuesto,
  agenda), confirmando con el desarrollador que cada refresco ocurre sin F5 y sin disparar
  recargadores de otros tipos. Documentar con captura o descripción explícita de lo observado.
  **Confirmado por el desarrollador** (en vivo, dos sesiones reales sobre el ticket #74831):
  editar info, agendar y cotización interna — incluyendo el fix de `recargarInfoTicket()`/
  `recargarMensajes()` para `COTIZACION_INTERNA`/`PRESUPUESTO`/`AGENDA`, y el hallazgo de que hacía
  falta `compilar_y_previsualizar` para que el servidor sirviera el JS actualizado. Vincular tarea desde `detalleTicketInterno` y desde `abm/misTareas` también probado y confirmado
  por el desarrollador.
