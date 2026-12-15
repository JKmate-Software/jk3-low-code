## 1. `abm/misTareas`

- [x] 1.1 En `eventos/170421183-FORM_SCRIPTS.js`, función `recargarMensajes()` (línea ~2151),
  reemplazar el bloque que inserta `item.MENSAJE` como texto plano con
  `style="white-space: pre-wrap;"` por el render vía
  `marked.parse(item.MENSAJE || '', { breaks: true })`, siguiendo el mismo patrón ya usado en este
  archivo para `tarea.DESCRIPCION` (líneas ~730/734/737). Es edición directa de un evento ya
  existente (`FORM_SCRIPTS`), no requiere `crear_evento_formulario`. Mantener sin cambios el resto
  del bloque (estilo del contenedor, colores por mensaje propio/ajeno).
- [x] 1.2 Correr `compilar_y_previsualizar` para `abm/misTareas` (170421183) y confirmar
  `exitoso: true`.
- [x] 1.3 Releer en frío `eventos/170421183-FORM_SCRIPTS.js` (buscar el bloque editado puntual, no
  listar el árbol completo) para confirmar que el cambio quedó persistido tal como se escribió.

## 2. Testing automatizado (Playwright)

- [x] 2.1 En `playwright/specs/misTareas.spec.js`, agregar un caso que mockee
  `PROC_GET_MENSAJES_ASIGNACION` (mismo patrón que el test existente de
  "el hilo de mensajes no muestra duplicados...") con un mensaje que use sintaxis Markdown (negrita,
  lista o encabezado) y verifique que el chat de comentarios renderiza el HTML correspondiente
  (por ejemplo, un `<strong>`/`<li>`/`<h1-6>` dentro de `#contenedor-mensajes`), no los símbolos de
  Markdown como texto literal.
- [x] 2.2 Actualizar el test existente "un comentario de tarea con `\n` simple se ve en líneas
  separadas en el chat de comentarios" (línea ~4132): ya no corresponde verificar
  `white-space: pre-wrap` (el mensaje ahora pasa por `marked`), sino verificar que el salto de línea
  se traduce a un `<br>` real dentro del HTML del mensaje (mismo criterio que ya usan
  `detalleTicket.spec.js`/`detalleTicketInterno.spec.js` para `marked.parse(..., { breaks: true })`),
  y seguir confirmando que ambas líneas de texto están presentes.
- [x] 2.3 Agregar un caso que verifique que un mensaje sin ningún markup especial (sin `\n` ni
  sintaxis Markdown) se sigue mostrando como antes, sin romperse (por ejemplo, el texto se renderiza
  igual dentro de un único párrafo/línea).

## 3. Verificación manual

- [x] 3.1 Confirmación del desarrollador (captura o descripción explícita de lo visto) de que, tras
  compilar `abm/misTareas`, un mensaje real del chat de "Control de horarios" con sintaxis Markdown
  se ve correctamente renderizado, y que un mensaje ya existente con saltos de línea simples (cargado
  antes de este cambio) se sigue viendo bien.
