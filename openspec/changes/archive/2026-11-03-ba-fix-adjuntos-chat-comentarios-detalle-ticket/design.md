## Context

Ver `proposal.md` - Why. Estado actual relevante (confirmado leyendo el código real, no supuesto):

- **`abm/detalleTicket`** (`170421168-FORM_SCRIPTS.js`, `recargarMensajes`): hoy anida las llamadas
  — `PROC_GET_ADJUNTOS_TICKET_PORTAL` primero, y recién en su callback de éxito dispara
  `PROC_GET_HITOS_TICKET_PORTAL` y renderiza. Es "seguro" (los adjuntos siempre están cuando se
  renderiza) pero más lento de lo necesario: el usuario espera dos round-trips secuenciales para
  ver cualquier mensaje.
- **`abm/detalleTicketInterno`** (`170421176-FORM_SCRIPTS.js`, `recargarMensajes`): hoy dispara
  ambas llamadas en paralelo, sin coordinación. Si `PROC_GET_HITOS_TICKET_PORTAL` resuelve antes,
  `construirMensaje` lee `window.adjuntosPorMensaje` todavía vacío/desactualizado para ese render,
  y el adjunto directamente no aparece hasta un F5 — esta es la causa raíz confirmada del bug "a
  veces no aparecen los adjuntos".
- En ambos formularios, `construirMensaje(hito)` arma el bloque de adjunto (`bloqueAdjunto`) leyendo
  `window.adjuntosPorMensaje[String(hito.COD_MENSAJE_CLIENTE)]` de forma síncrona en el momento del
  render — no hay ningún mecanismo de "placeholder + actualizar después".
- `abm/misTareas` ya resuelve un problema análogo de volumen (muchas cards) con
  `window.kanbanPaginacion` + `IntersectionObserver` + `TAMANO_LOTE_KANBAN` — paginación de
  **render**, no de datos (el array completo ya está en memoria, solo se posterga pintar el DOM).
  Ver capability `misTareas/carga-progresiva-tablero-kanban`.
- El header con el ícono de usuario (`.contenedor-perfil`, `#lblusuariologue`) vive en
  `JK3-ADA/Plantillas/Portal de Tickets/plantilla.html`/`plantilla.js` — una Plantilla compartida,
  no un control de `abm/detalleTicket`. No se encontró el equivalente para
  `abm/detalleTicketInterno` (no está en su Plantilla "Sistema de Tickets" ni en su `form.html`
  compilado) — queda fuera de alcance de este change (ver proposal.md - What Changes).

## Goals / Non-Goals

**Goals:**
- Eliminar la dependencia de orden entre la carga de mensajes y la de adjuntos en ambos
  formularios, sin introducir una nueva condición de carrera.
- Mostrar el chat de forma progresiva (por lotes) en vez de volcar todo el array de una sola vez.
- Reusar el componente de "dots" de carga y el patrón de paginación de `abm/misTareas` ya
  existentes, no crear ninguno nuevo (nota de la tarea 6246: "priorizar reutilizar los componentes
  de plantilla ya existentes").

**Non-Goals:**
- No se cambia el contrato de `PROC_GET_HITOS_TICKET_PORTAL` ni `PROC_GET_ADJUNTOS_TICKET_PORTAL`
  (mismos parámetros, misma forma de respuesta) — es un cambio de orquestación en el cliente, no de
  backend.
- No se implementa paginación a nivel de base de datos (`LIMIT`/`OFFSET` en el SP) — el volumen de
  mensajes de un ticket no lo justifica todavía; la paginación es solo de render sobre el array ya
  traído completo, igual que en `abm/misTareas`.
- No se toca el header de `abm/detalleTicketInterno` (ubicación sin identificar, ver Context) ni
  ningún otro formulario que use la Plantilla `Portal de Tickets` más allá de validar que el cambio
  no rompe su apariencia.

## Decisions

### 1. Desacoplar hitos/adjuntos con dos llamadas independientes + placeholder, no con `Promise.all`
Se descarta tanto el anidado actual de `abm/detalleTicket` (lento) como dejar el paralelo sin
coordinar de `abm/detalleTicketInterno` (racy) o esperar ambas con `Promise.all` antes de pintar
(sigue atado a la más lenta de las dos). En cambio: disparar ambas llamadas en paralelo, pintar
`#contenedor-mensajes` apenas resuelve `PROC_GET_HITOS_TICKET_PORTAL` (usando placeholder de dots
de carga para mensajes con `ADJUNTOS > 0` sin entrada todavía en `window.adjuntosPorMensaje`), y
cuando resuelve `PROC_GET_ADJUNTOS_TICKET_PORTAL`, parchear in-place el bloque de adjunto de cada
mensaje afectado (no re-render completo). Esto cubre los dos escenarios (cuál responde primero) sin
esperar a la más lenta.

### 2. Patch in-place del bloque de adjunto, no recarga completa del chat
Alternativa descartada: al llegar los adjuntos, volver a llamar `recargarMensajes()` completo. Se
descarta porque reintroduce el costo de reconstruir todo `#contenedor-mensajes` (pierde scroll,
parpadeo) solo para actualizar 1-N bloques puntuales. En cambio, localizar cada mensaje por su id
(`#mensaje-<COD_MENSAJE_CLIENTE>`) y reemplazar solo su `bloqueAdjunto` con el HTML ya generado por
la lógica existente de `construirMensaje` (extraída a una función reutilizable para no duplicar el
armado de PDF/DOC/imagen).

### 3. Paginación de render hacia arriba (mensajes antiguos), no hacia abajo
`abm/misTareas` pagina "hacia abajo" (el usuario scrollea buscando más tarjetas más allá de las ya
visibles, en una lista sin orden temporal estricto). El chat es cronológico con el mensaje más
reciente al final (igual que cualquier chat), así que el lote inicial visible SHALL ser el final del
array (los últimos N mensajes) y el sentinel de `IntersectionObserver` va en el **tope** de
`#contenedor-mensajes`, cargando lotes anteriores al scrollear hacia arriba — mismo mecanismo
(`IntersectionObserver` + sentinel + lote fijo) que `obtenerObserverColumna`/
`renderizarLotePendiente` de `abm/misTareas`, pero invertido en dirección.

### 4. Comentarios internos: sacar 2 selectores de un array existente, no agregar una excepción nueva
El fix del punto 2 es acotado a nivel de código: en el bloque `estadosFinales` de
`170421176-FORM_SCRIPTS.js` (~línea 76), sacar `"#textarea-comentario-interno"` y
`"#BUTTON_ENVIAR_INTERNO"` del array que se pasa a `deshabilitarBotonPermanente`. No se toca
`deshabilitarBotonPermanente` en sí ni el resto de controles que sí deben seguir deshabilitándose
(`#BUTTON_ENVIAR`, `#BUTTON_ADJ_ARCHIVOS`, `#BUTTON_ADJ_ARCHIVOS_INTERNO`, `#textarea-comentario`).

### 5. Avatar del header: reusar `obtenerIniciales` + `COLOR_PERFIL_JK`, no un cálculo nuevo
`obtenerIniciales(nombre)` ya existe en el `FORM_SCRIPTS.js` de cada formulario para el avatar del
chat. Para el header de la Plantilla `Portal de Tickets` (fuera del alcance de un formulario
puntual), se replica esa misma lógica en `plantilla.js` en vez de intentar compartir la función
entre Plantilla y formulario (no hay un mecanismo de módulo compartido entre ambos en este
proyecto Low-Code) — duplicación puntual y acotada, documentada con comentario explicando el origen
(mismo criterio que ya existen capabilities duplicadas por formulario, ej.
`detalle_ticket/acciones-adjuntos-pdf-docx` y `detalle_ticket_interno/acciones-adjuntos-pdf-docx`).

## Risks / Trade-offs

- **[Riesgo] Parchear in-place el DOM del adjunto puede desincronizarse si el usuario borra/edita el
  mensaje antes de que llegue su adjunto** → Mitigación: antes de parchear, verificar que
  `#mensaje-<id>` todavía exista en el DOM (pudo haberse quitado por eliminación); si no existe,
  descartar el patch silenciosamente.
- **[Riesgo] La paginación de render hacia arriba puede interactuar mal con `scrollearAMensaje` (el
  click en "responder" que hace scroll a un mensaje padre) si ese mensaje padre todavía no fue
  renderizado por estar en un lote anterior** → Mitigación: si el mensaje objetivo no está en el
  DOM, renderizar de una vez todos los lotes pendientes hasta incluirlo antes de hacer scroll (en
  vez de ampliar el alcance de este change con una carga "a demanda" por id).
- **[Trade-off] Duplicar `obtenerIniciales` en `plantilla.js` en vez de centralizarla** → aceptado
  explícitamente (ver Decisión 5): no existe hoy un mecanismo de módulo compartido entre Plantilla y
  formulario en este proyecto, y crearlo está fuera del alcance de esta tarea puntual.

## Open Questions

- Dónde vive exactamente el header de `abm/detalleTicketInterno` (no está en su Plantilla "Sistema
  de Tickets" ni en su `form.html`) — no bloquea este change porque quedó explícitamente fuera de
  alcance (ver proposal.md), pero sí bloquea cualquier change futuro que quiera llevarle el mismo
  fix de iniciales.
