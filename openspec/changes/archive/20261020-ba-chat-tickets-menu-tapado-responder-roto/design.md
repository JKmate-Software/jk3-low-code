## Context

Ver `proposal.md` - Why. El patrón de chat (función `construirMensaje`, handlers
`responderMensaje`/`abrirModalControlesMsj`/`scrollearAMensaje`) está duplicado entre
`170421176-detalleTicketInterno` y `170421168-detalleTicket` — mismo bug, mismo fix, dos archivos
distintos (`eventos/<form>-FORM_SCRIPTS.js` de cada uno).

## Goals / Non-Goals

**Goals:**
- Resolver el overlap del menú de acciones y el handler roto de "Responder" en ambos formularios,
  con el mismo criterio técnico en los dos.
- No introducir una dependencia o librería nueva.

**Non-Goals:**
- Unificar el código duplicado entre los dos formularios en un único lugar compartido (fuera de
  alcance de este bug fix; JK3 no tiene un mecanismo de módulo compartido entre `FORM_SCRIPTS` de
  formularios distintos sin pasar por una nueva entidad del IDE, lo cual excede este fix puntual).
- Sanitizar/escapar el Markdown ya renderizado por `marked.parse` (ver proposal.md - Fuera de
  alcance).

## Decisions

### 1. Overlap del menú: `z-index` explícito, no reordenar el DOM
Se agrega `z-index` explícito al `.dropdown-menu`/`.controles-mensaje` (mayor que el de
`.burbuja-chat`) en vez de mover `.controles-mensaje` después de `.burbuja-chat` en el DOM.
Alternativa descartada: reordenar el HTML generado por `construirMensaje` para que
`.controles-mensaje` quede después de `.burbuja-chat` — funcionaría por orden de pintado sin
`z-index`, pero es más frágil (vuelve a romperse si se reordena el HTML en el futuro) y no dejaría
explícita la intención (que el menú siempre vaya arriba). `z-index` explícito es la señal
correcta: cualquiera que lea el CSS/HTML entiende por qué el menú gana.

**Addendum (confirmado durante la implementación):** `abm/detalleTicket` (lado cliente) no tiene
`.dropdown-menu`/`.controles-mensaje` — solo el ícono de "Responder" (`flechaRespuesta`) como
hermano flex de `.burbuja-chat` — y el desarrollador confirmó que el mismo "tapado" ocurre ahí
también. La causa real en ambos formularios no es solo de stacking (`z-index`): la fila
`d-flex ... gap-2` que contiene `.controles-mensaje`/el ícono de Responder junto a `.burbuja-chat`
no fijaba `flex-shrink: 0` en el ícono/menú, así que un mensaje muy largo (una palabra/URL sin
espacios, no necesariamente muchas líneas) podía hacer crecer `.burbuja-chat` lo suficiente como
para encoger el ícono/menú hasta un ancho casi nulo, dejándolo invisible o fuera del área visible
— sin que haga falta ningún conflicto de `z-index` para que esto pase. El fix final aplica
`flex-shrink: 0` al ícono de Responder y a `.controles-mensaje` en ambos formularios, además del
`z-index` explícito (que sigue siendo correcto para el caso en que sí hay overlap real entre el
dropdown abierto y la burbuja).

**Segundo addendum (regresión detectada por el desarrollador durante la implementación):** el CSS
real de `.controles-mensaje`/`.dropdown-menu`/`.icon-corner-down-left` no vive en ningún form — está
en `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (compartido por los dos formularios vía la
plantilla "Portal de Tickets"). Ese CSS ya ocultaba los "..." por defecto con un truco de
`transform: translateX(18px)` + orden de pintado normal del DOM (sin `z-index` propio, así que
`.burbuja-chat`, pintada después en el HTML, lo tapa visualmente) y lo revelaba al hacer
`:hover` sobre `[id^="mensaje-"]`. El primer intento de este fix agregaba `z-index: 2` fijo
(siempre, no solo en hover) a `.controles-mensaje` vía estilo inline en el JS — esto rompía el
truco de ocultamiento: los "..." quedaban siempre por encima de la burbuja, es decir, siempre
visibles, nunca escondidos. Fix corregido en `plantilla.css`:
- El `z-index` elevado de `.controles-mensaje` pasa a aplicarse **solo** en
  `[id^="mensaje-"]:hover .controles-mensaje` o cuando el dropdown ya está abierto
  (`.controles-mensaje:has(.dropdown-menu.show)`, para que no se oculte si el mouse sale del hover
  mientras el menú sigue abierto) — nunca como regla base siempre activa.
- `.dropdown-menu` recibe `z-index: 1060` fijo (no afecta su visibilidad, que sigue controlada por
  `.show` de Bootstrap) y una regla `.dropdown-menu.show { transform: translate(0, -21px) !important; }`
  para que, una vez abierto, no seo requiera el `:hover` del mensaje para mantenerse en la posición
  "desplegada" (evita que el menú parezca "saltar" si el mouse sale del hover con el menú abierto).
- `flex-shrink: 0` del primer addendum se movió también a la regla base de `.controles-mensaje` en
  `plantilla.css` (no hace falta en estilo inline del JS).

### 2. Responder roto: `data-*` + delegación de eventos jQuery, no un escape manual del `onclick`
Se reemplazan los `onclick="responderMensaje('${texto}', ...)"` inline por atributos `data-*`
(ej. `data-cod-mensaje`, `data-texto-hito`) sobre el elemento, leídos con delegación de eventos
jQuery (`$(document).on('click', '.selector', function() { var texto = $(this).data('texto-hito'); ... })`),
consistente con la convención del repo de manejar el DOM solo vía jQuery
(`convenciones-jkmate:jk3-javascript-conventions`). jQuery `.data()` lee el valor del atributo sin
pasar por el parser de atributos `onclick`, así que un texto con comillas, saltos de línea o `<`/`>`
no corta nada.

Alternativa descartada: escapar manualmente el texto antes de interpolarlo en el `onclick` (ej.
reemplazar comillas por `&quot;`/`&#39;`). Resuelve el caso reportado pero es frágil — cualquier
caso de escaping no contemplado (comillas anidadas, saltos de línea, unicode) puede volver a
romper el atributo; además mezcla datos de negocio directamente en un atributo de evento inline,
que es justamente el patrón que causó el bug. `data-*` + delegación lo evita de raíz.

### 3. Aplicar el mismo fix en los dos formularios por separado
No se crea ninguna abstracción nueva para compartir el fix entre `detalleTicketInterno` y
`detalleTicket` — se edita cada `eventos/<form>-FORM_SCRIPTS.js` por separado, siguiendo el mismo
criterio de las decisiones 1 y 2. Es consistente con cómo ya está duplicado el código hoy (ver
`AGENTS.md` de cada formulario) y evita introducir una entidad compartida nueva del IDE JK3 solo
para este bug fix.

## Risks / Trade-offs

- [Cambiar `onclick` inline por delegación de eventos puede no cubrir algún listener relacionado
  que no se identificó en el análisis de la tarea] → revisar, al editar cada `FORM_SCRIPTS.js`,
  que no quede ningún otro `onclick="...Mensaje(...)"` suelto sobre el mismo bloque de acciones del
  chat antes de dar el fix por completo en ese formulario.
- [El `z-index` del menú puede necesitar ajustarse si el chat ya usa `z-index` en otros elementos
  cercanos (modales, tooltips nativos del navegador)] → revisar el CSS existente del formulario
  antes de fijar el valor numérico, para no taparlo detrás de otro elemento con `z-index` mayor.
