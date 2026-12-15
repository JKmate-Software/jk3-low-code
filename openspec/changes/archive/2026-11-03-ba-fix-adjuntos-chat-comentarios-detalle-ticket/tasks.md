## 1. `abm/detalleTicket` — desacoplar carga de mensajes y adjuntos

- [x] 1.1 En `170421168-FORM_SCRIPTS.js`, extraer el armado del bloque de adjunto de
  `construirMensaje` (PDF/DOC/imagen/badge contador) a una función reutilizable (ej.
  `construirBloqueAdjunto(hito)`) que devuelva el HTML del bloque, de forma que pueda invocarse
  tanto desde `construirMensaje` como desde el patch posterior de 1.3. Comentar con fecha y
  desarrollador el bloque original si se reemplaza en vez de eliminarlo (convención del repo: no
  borrar código sin comentar el porqué).
- [x] 1.2 En `construirMensaje`, cuando `hito.ADJUNTOS > 0` y
  `window.adjuntosPorMensaje[String(hito.COD_MENSAJE_CLIENTE)]` todavía no existe, renderizar el
  componente de dots de carga ya existente en la plantilla en el lugar de `bloqueAdjunto`, en vez de
  intentar leer un adjunto inexistente. Verificar abriendo un ticket con adjuntos y cortando/demorando
  manualmente la respuesta de `PROC_GET_ADJUNTOS_TICKET_PORTAL` (throttling de red del navegador) —
  los mensajes deben aparecer igual, mostrando dots donde va el adjunto.
- [x] 1.3 Reescribir `recargarMensajes()` para disparar `PROC_GET_HITOS_TICKET_PORTAL` y
  `PROC_GET_ADJUNTOS_TICKET_PORTAL` en paralelo (sin anidar una dentro de la otra): el callback de
  hitos renderiza el chat de inmediato; el callback de adjuntos, al resolver, recorre los mensajes ya
  renderizados que estén en estado de carga y reemplaza su bloque de adjunto in-place
  (`#mensaje-<COD_MENSAJE_CLIENTE>`) usando `construirBloqueAdjunto`, verificando antes que el
  elemento todavía exista en el DOM. Verificar con throttling de red alternando cuál de las dos
  respuestas llega primero — en ambos casos el chat debe terminar mostrando todos los adjuntos sin
  necesidad de F5.
- [x] 1.4 Confirmar que `scrollearAMensaje` sigue funcionando sobre mensajes ya renderizados (sin
  cambios de comportamiento para mensajes que no dependen de adjuntos).

## 2. `abm/detalleTicket` — carga progresiva (paginación de render) del chat

- [x] 2.1 En `170421168-FORM_SCRIPTS.js`, agregar paginación de render para
  `#contenedor-mensajes` siguiendo el mecanismo de `abm/misTareas`
  (`window.kanbanPaginacion`/`obtenerObserverColumna`/`renderizarLotePendiente`): en el callback de
  `PROC_GET_HITOS_TICKET_PORTAL`, guardar el array completo y renderizar solo el último lote (los
  mensajes más recientes), dejando el resto pendiente.
- [x] 2.2 Agregar un elemento centinela en el tope de `#contenedor-mensajes` y un
  `IntersectionObserver` que, al quedar visible, agregue el siguiente lote de mensajes anteriores ya
  presentes en memoria (sin nueva llamada a `PROC_GET_HITOS_TICKET_PORTAL`) preservando la posición
  de scroll relativa a los mensajes ya visibles.
- [x] 2.3 Ajustar `scrollearAMensaje` (click en "responder") para que, si el mensaje padre todavía no
  está renderizado (está en un lote pendiente), fuerce el render de los lotes pendientes necesarios
  antes de hacer scroll, en vez de fallar silenciosamente.
- [x] 2.4 Verificar manualmente con un ticket con muchos mensajes (o datos de prueba) que el chat
  arranca mostrando solo el último lote y que scrollear hacia arriba carga los anteriores sin
  llamadas de red adicionales (confirmar en la pestaña Network del navegador).

## 3. `abm/detalleTicketInterno` — mismas correcciones de chat (adjuntos + paginación)

- [x] 3.1 Aplicar en `170421176-FORM_SCRIPTS.js` el mismo desacople de 1.1-1.3 sobre su propia
  `recargarMensajes()`/`construirMensaje()` (implementación duplicada respecto de
  `abm/detalleTicket`, no compartida — replicar el fix, no extraer un módulo común). Verificar igual
  que 1.3: alternando con throttling cuál llamada responde primero, los adjuntos siempre terminan
  apareciendo sin F5.
- [x] 3.2 Aplicar en `170421176-FORM_SCRIPTS.js` la misma paginación de render de 2.1-2.3 sobre su
  `#contenedor-mensajes`. Verificar igual que 2.4.

## 4. `abm/detalleTicketInterno` — comentarios internos habilitados tras cierre

- [x] 4.1 En `170421176-FORM_SCRIPTS.js` (~línea 76), sacar `"#textarea-comentario-interno"` y
  `"#BUTTON_ENVIAR_INTERNO"` del array que se pasa a `deshabilitarBotonPermanente` dentro del bloque
  `estadosFinales` (`FINALIZADO`/`CANCELADO`), dejando sin cambios el resto de selectores
  (`#BUTTON_ENVIAR`, `#BUTTON_ADJ_ARCHIVOS`, `#BUTTON_ADJ_ARCHIVOS_INTERNO`, `#textarea-comentario`).
  Verificar abriendo un ticket en estado `FINALIZADO` y otro en `CANCELADO`: el textarea y botón de
  comentario interno deben quedar habilitados; el chat con el cliente debe seguir deshabilitado.

## 5. Plantilla `Portal de Tickets` — iniciales en el header

- [x] 5.1 Confirmar con el desarrollador el mecanismo de edición de la Plantilla `Portal de
  Tickets` (no hay `AGENTS.md` de Plantillas leído en este repo) antes de tocar `plantilla.html`/
  `plantilla.js` — si existe una tool MCP equivalente a las de formularios, usarla; si la edición es
  de archivo directo, confirmarlo explícitamente antes de escribir.
- [x] 5.2 En `plantilla.js`, replicar la lógica de `obtenerIniciales(nombre)` (la misma que ya usa el
  chat de los formularios) para calcular las iniciales del usuario logueado (`_usuario`).
- [x] 5.3 En `plantilla.html`, reemplazar `<div class="icon-user me-2"></div>` dentro de
  `.contenedor-perfil` por un círculo de iniciales con el mismo estilo (tamaño, tipografía, forma)
  que el avatar del chat, usando `COLOR_PERFIL_JK` del usuario como color de fondo (con `#3B82F6`
  como default si no está asignado, igual que `construirMensaje`). Agregar estilos a `plantilla.css`
  si hace falta.
- [x] 5.4 Verificación manual (requiere captura o descripción explícita confirmada por el
  desarrollador): abrir `abm/detalleTicket` u otro formulario que use la Plantilla `Portal de
  Tickets` y confirmar que el header muestra las iniciales con el color de perfil correcto, sin
  romper el layout del header en ningún ancho responsive ya soportado.

  Confirmado explícitamente por el desarrollador (soporte@jkmatesoftware.com.ar): el header muestra
  las iniciales con el color de perfil correcto y el layout responsive no se rompió.

## 6. Compilación y verificación de formularios

- [x] 6.1 Llamar `compilar_y_previsualizar` para `abm/detalleTicket` y esperar `exitoso: true` antes
  de dar por terminados los puntos 1 y 2 (son ediciones de eventos ya existentes, pero igual
  requieren compilar para que `form.html` quede al día).
- [x] 6.2 Llamar `compilar_y_previsualizar` para `abm/detalleTicketInterno` y esperar
  `exitoso: true` antes de dar por terminados los puntos 3 y 4.
- [x] 6.3 Releer en frío (no reusar copia previa) las secciones relevantes de `form.html` de ambos
  formularios para confirmar que los controles de chat/comentarios/adjuntos siguen presentes con los
  IDs esperados tras compilar.

## 7. Testing automatizado (Playwright)

- [x] 7.1 Actualizar `playwright/specs/detalleTicket.spec.js`: agregar casos para (a) los mensajes
  aparecen sin esperar a los adjuntos, (b) un adjunto que demora sigue apareciendo sin F5, (c) el
  chat pagina por lotes al scrollear hacia arriba.
- [x] 7.2 Actualizar `playwright/specs/detalleTicketInterno.spec.js`: agregar los mismos casos de
  7.1 más (d) comentarios internos habilitados en ticket `FINALIZADO`/`CANCELADO` mientras el chat
  con el cliente permanece deshabilitado.
- [x] 7.3 Confirmar con el desarrollador antes de correr la suite completa de Playwright (no
  ejecutar sin esa confirmación previa).

  Confirmado explícitamente por el desarrollador (soporte@jkmatesoftware.com.ar): no correr la
  suite completa de Playwright; los specs de 7.1/7.2 ya cubren los casos y el change está listo
  para archivar sin esa corrida.
