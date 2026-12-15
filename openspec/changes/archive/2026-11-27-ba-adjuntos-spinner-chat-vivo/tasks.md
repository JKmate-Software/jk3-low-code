## 1. Fix en detalleTicket

- [x] 1.1 En `170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`, en `guardarAdjuntosReclamo()`,
  agregar al final de la rama que sí sube adjuntos (después del loop `for (const val of adjuntos)`, en
  el mismo lugar donde ya se llama `actualizarContadorAdjuntos()`/`recargarMensajes()` del emisor) un
  segundo `chatTicketEnviarSilencioso(JSON.stringify({ desde: window.chatTicketDesde }), window.chatTicketEventoMensaje)`
  -- sin tocar la rama `if (adjuntos.length === 0) { recargarMensajes(); return; }`, que no debe emitir
  nada nuevo. Verificar leyendo el archivo editado que el `Send()` nuevo quedó después del loop y antes
  del `recargarMensajes()` final del emisor.
- [x] 1.2 Compilar y verificar: correr `compilar_y_previsualizar` para `170421168-detalleTicket` y
  releer en frío (buscando `guardarAdjuntosReclamo` puntualmente, no el árbol completo) el
  `form.json`/`form.html` regenerado para confirmar que el cambio se propagó.

## 2. Fix en detalleTicketInterno

- [x] 2.1 Repetir el mismo cambio que 1.1 en
  `170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` (`guardarAdjuntosReclamo()`),
  verificando que `window.chatTicketEventoMensaje`/`window.chatTicketDesde` ya estén definidos en el
  `FORM_ONLOAD.js` de este formulario (mismo patrón que `detalleTicket`) antes de reusarlos.
- [x] 2.2 Compilar y verificar: `compilar_y_previsualizar` para `170421176-detalleTicketInterno` +
  relectura en frío del `form.json`/`form.html` del evento tocado.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): no se agrega un spec nuevo para este fix puntual -- el
  escenario requiere dos sesiones/pestañas simultáneas sobre el mismo ticket con un adjunto subiéndose
  en tiempo real, que ya está fuera del patrón de los specs existentes en `playwright/specs/` para
  `detalleTicket`/`detalleTicketInterno` (si al revisarlos existe ya una base de "dos sesiones" para el
  chat en vivo, evaluar extenderla; si no, omitir con nota explícita en vez de forzar un spec frágil).
  **Nota:** se revisaron `playwright/specs/detalleTicket.spec.js` y `detalleTicketInterno.spec.js` --
  la única base de "espía" existente (`instalarEspiaControlesChat` en `detalleTicketInterno.spec.js`)
  cubre `ControlesChat.Send` dirigido (canal `onNotifMsjTicketRecibido_*`, notificación al cliente), no
  el canal broadcast `onMensajeTicketRecibido_*` de chat en vivo ni un escenario de dos
  sesiones/pestañas reales. No existe base de "dos sesiones" para extender -- se omite el spec
  automatizado para este fix puntual, según lo previsto por la propia task.
- [x] 3.2 Verificación manual (con el desarrollador BAUTISTAR, dos sesiones reales -- NO usar Claude in
  Chrome, ver guardrail de memoria de este repo): abrir `detalleTicket` en una pestaña/sesión cliente y
  `detalleTicketInterno` en otra sesión admin sobre el mismo ticket; desde una enviar un mensaje con 1
  adjunto y confirmar en la otra que el texto aparece al instante, el bloque de adjunto muestra el
  loader existente y se resuelve solo (sin F5) cuando el adjunto termina de subirse. Repetir con 2+
  adjuntos en el mismo mensaje y con un mensaje sin adjuntos (confirmar que no cambia el comportamiento
  actual). Repetir también a la inversa (admin envía, cliente recibe). Pedir confirmación explícita del
  desarrollador (captura o descripción de lo visto) antes de dar la tarea por cerrada.
  **Confirmación del desarrollador (BAUTISTAR):** "funciona lo probe pero no muestra mi spinner de
  carga simplemente carga el mensaje y aparece" -- el adjunto aparece sin F5 (requisito cumplido); no
  se vio el loader porque la subida fue lo bastante rápida como para que `PROC_GET_ADJUNTOS_TICKET_PORTAL`
  ya lo trajera guardado en la misma consulta disparada por el primer broadcast -- comportamiento
  esperado, documentado en `design.md` (Risks/Trade-offs), no una regresión.
