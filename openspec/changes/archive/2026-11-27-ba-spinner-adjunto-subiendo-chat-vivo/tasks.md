## 1. Fix en detalleTicket

- [x] 1.1 En `170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`, en `enviarMensaje()`, antes de
  llamar a `guardarAdjuntosReclamo(resultados)`, contar los adjuntos de la grilla de carga
  (`obtenerAdjuntosGrilla().length`) y ampliar el payload del primer
  `chatTicketEnviarSilencioso(JSON.stringify({ desde: window.chatTicketDesde }), window.chatTicketEventoMensaje)`
  para incluir `codMensaje: resultados[0].COD_MENSAJE_CLIENTE` y `adjuntosPendientes: <cantidad>` **solo**
  cuando esa cantidad es mayor a 0 (mensaje sin adjuntos: payload sin cambios, `{ desde }`). Verificar
  leyendo el archivo editado que el conteo se toma antes de limpiar la grilla (`FuncionesGrillas.limpiarFilas`
  ocurre recién dentro de `guardarAdjuntosReclamo()`, después de subir).
- [x] 1.2 En `170421168-detalleTicket/eventos/170421168-FORM_ONLOAD.js`, en el listener de
  `ControlesChat.ReSend` sobre `window.chatTicketEventoMensaje`, antes de llamar a `recargarMensajes()`:
  si el payload trae `adjuntosPendientes > 0`, guardar
  `window.adjuntosPendientesPorMensaje[String(payload.codMensaje)] = payload.adjuntosPendientes`
  (inicializando `window.adjuntosPendientesPorMensaje = window.adjuntosPendientesPorMensaje || {}` junto
  al resto de las variables globales del chat en vivo, cerca de `window.adjuntosPorMensaje = {}`).
  Verificar que el listener del canal `chatTicketEventoEscribiendo` no se vea afectado (es un listener
  separado).
- [x] 1.3 En `170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`, en `construirBloqueAdjunto(hito)`,
  cambiar la guarda inicial `if (!(hito.ADJUNTOS > 0)) return '';` para que también entre al bloque del
  spinner cuando `window.adjuntosPendientesPorMensaje` tiene una entrada para
  `String(hito.COD_MENSAJE_CLIENTE)` y `window.adjuntosPorMensaje` todavía no trae esa clave resuelta (ver
  `tieneAdjuntosCargados` ya existente, líneas 474-475) -- en ese caso renderizar el mismo bloque de
  spinner que ya devuelve la rama `!tieneAdjuntosCargados` de más abajo, sin agregar un bloque nuevo.
  Cuando `window.adjuntosPorMensaje` ya trae la clave resuelta (segundo broadcast ya procesado), borrar
  la entrada de `window.adjuntosPendientesPorMensaje` para ese mensaje (limpieza, ver `design.md` -
  Decisión 3). Verificar con una lectura del archivo que un mensaje sin adjuntos reales y sin entrada en
  `adjuntosPendientesPorMensaje` sigue devolviendo `''` (sin cambios en ese caso).
- [x] 1.4 Compilar y verificar: correr `compilar_y_previsualizar` para `170421168-detalleTicket` y releer
  en frío (buscando `enviarMensaje`, el listener de `chatTicketEventoMensaje` y `construirBloqueAdjunto`
  puntualmente, no el árbol completo) el `form.json`/`form.html` regenerado para confirmar que los tres
  cambios se propagaron.

## 2. Fix en detalleTicketInterno

- [x] 2.1 Repetir el cambio de 1.1 en
  `170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` (`enviarMensaje()`, no
  `enviarMensajeInterno()` -- esa función no emite broadcast de chat en vivo y queda fuera de alcance).
- [x] 2.2 Repetir el cambio de 1.2 en
  `170421176-detalleTicketInterno/eventos/170421176-FORM_ONLOAD.js` (listener de
  `window.chatTicketEventoMensaje`).
- [x] 2.3 Repetir el cambio de 1.3 en
  `170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` (`construirBloqueAdjunto()`).
- [x] 2.4 Compilar y verificar: `compilar_y_previsualizar` para `170421176-detalleTicketInterno` +
  relectura en frío del `form.json`/`form.html` de los tres eventos tocados.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): no se agrega un spec nuevo -- mismo criterio que
  `ba-adjuntos-spinner-chat-vivo` (ver su `tasks.md` 3.1): el escenario requiere dos sesiones/pestañas
  simultáneas sobre el mismo ticket con un adjunto subiéndose en tiempo real, y `playwright/specs/`
  (`detalleTicket.spec.js`, `detalleTicketInterno.spec.js`) no tiene base de "dos sesiones" para el canal
  broadcast `onMensajeTicketRecibido_*` -- antes de omitir, releer ambos specs por si esa base se agregó
  en algún change posterior a `ba-adjuntos-spinner-chat-vivo`; si sigue sin existir, omitir con esta
  misma nota.
- [x] 3.2 Verificación manual (con el desarrollador BAUTISTAR, dos sesiones reales -- NO usar Claude in
  Chrome, ver guardrail de memoria de este repo): simular una subida lenta (throttlear red en devtools o
  usar un adjunto grande) para poder observar la ventana de carga, abrir `detalleTicket` en una
  pestaña/sesión cliente y `detalleTicketInterno` en otra sesión admin sobre el mismo ticket; desde una
  enviar un mensaje con 1 adjunto y confirmar en la otra que el spinner aparece apenas llega el texto del
  mensaje (no después) y se reemplaza por el adjunto resuelto sin F5 cuando termina de subirse. Repetir
  con 2+ adjuntos en el mismo mensaje y con un mensaje sin adjuntos (confirmar que no se muestra ningún
  bloque). Repetir también a la inversa (admin envía, cliente recibe). Pedir confirmación explícita del
  desarrollador (captura o descripción de lo visto) antes de dar la tarea por cerrada.
