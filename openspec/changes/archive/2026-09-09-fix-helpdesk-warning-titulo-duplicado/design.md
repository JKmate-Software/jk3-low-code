## Context

Ver `proposal.md` para la motivación. Contexto técnico relevante para el cómo:

- `parsearContenido` (`eventos/1125813947-FORM_SCRIPTS.js:88-113`) usa `marked.parse` y luego busca,
  por cada `<blockquote>` generado, el primer `<p>` hijo; si su `innerHTML` matchea
  `/^\s*\[!WARNING\]\s*(<br\s*\/?>|\r?\n)?\s*/i`, recorta ese prefijo y envuelve el resto (todos los
  `<p>` hijos de la blockquote, no solo el primero) en `.edjs-warning`.
- El `CONTENIDO` real de `egreso-de-stock-funeraria` v2 (consultado directo en la tabla
  `ARTICULOS_HELPDESK_VERSIONES` de jk3-PLENITEST) tiene el bloque:
  ```
  > [!WARNING]
  > **<b>Atención</b>**
  >
  > El usuario debe tener los permisos necesarios.&nbsp;
  ```
  **Repro en vivo confirmado**: contra jk3-PLENITEST (`egreso-de-stock-funeraria` v2 y
  `bug-en-grillas-paginadas`), este bloque SÍ se renderiza correctamente hoy — `marked` arma el
  `<blockquote>`, y como el código actual mueve todos los `<p>` hijos (no solo el primero) al nuevo
  `div.edjs-warning`, la línea `>` vacía intermedia no rompe nada. La hipótesis original de este
  documento (que este caso fallaba por la regex acoplada al primer `<p>`) queda **invalidada** por
  el repro.
- **El bug real está en el entorno productivo del desarrollador**, para contenido equivalente. El
  desarrollador pegó el HTML real que se renderiza ahí para ese mismo bloque:
  ```html
  <p>&gt; [!WARNING]<br>&gt; <strong><b>Atención</b></strong><br>&gt;<br>&gt; El usuario debe tener
  los permisos necesarios.&nbsp;</p>
  ```
  Esto muestra que en producción **no se forma ningún `<blockquote>`**: las 4 líneas quedan
  aplanadas dentro de un único `<p>`, con los marcadores `>` de cada línea sobreviviendo como texto
  literal o entidad `&gt;` separados por `<br>`, mientras que el markdown inline
  (`**<b>Atención</b>**` → `<strong><b>Atención</b></strong>`) sí se procesó. Causa de fondo probable
  (no confirmable sin acceso a la base de producción): el `CONTENIDO` guardado ahí probablemente
  tiene el carácter `>` ya escapado como entidad HTML en vez de un `>` real al inicio de línea, por
  lo que el tokenizer de bloques de `marked` nunca lo reconoce como blockquote. El fix no depende de
  confirmar esa causa exacta — debe ser robusto para el caso "aplanado" tal cual se observa.
- `mostrarArticulo` (línea 319-334) arma `html = '<h1>${TITULO}</h1><p>Publicado: ...</p>' + parsearContenido(...)`
  y lo asigna una sola vez a `#articulo-container`. **Título duplicado descartado**: el repro en vivo
  contra jk3-PLENITEST no mostró duplicación (un solo `<h1>` más la aparición esperada como último
  ítem de `#articuloBreadcrumb`), y el desarrollador confirmó que el reporte original tenía un error
  de redacción — no hay bug real de título. Fuera de alcance de este change.
- El CSS del portal (incluido `.edjs-warning`) vive en un control **distinto** al HTMLBOX de la
  estructura: `form.json` confirma que es el control `CONTROL_FORM_1125890` ("CSSBOX 1", un bloque
  `<style>`), mientras que `#articulo-container` y el resto del markup viven en
  `CONTROL_FORM_1125891` ("HTMLBOX 1"). `.edjs-warning`/`.edjs-warning-title`/`.edjs-warning p` no
  se usan en ningún otro lado del formulario más que en `parsearContenido` (`.edjs-image` y
  `.edjs-delimiter` son otras clases heredadas de Editor.js, ya sin generador que las emita, pero
  fuera de alcance de este change) — es seguro dejar de referenciarlas sin romper nada más.

## Goals / Non-Goals

**Goals:**
- Que `parsearContenido` reconozca y limpie el bloque `> [!WARNING]` en ambos casos reales
  confirmados: (a) blockquote con línea `>` vacía intermedia y negrita con HTML embebido (ya
  funciona hoy, no romper), y (b) bloque aplanado sin `<blockquote>`, con marcadores `>` literales o
  como entidad `&gt;` al inicio de cada línea/`<br>` (caso confirmado en producción).
- Que ese bloque se renderice con un estilo nuevo y más prolijo (`.articulo-warning`, con ícono),
  en vez de forzar compatibilidad con `.edjs-warning` (heredada del viejo renderer de Editor.js).

**Non-Goals:**
- No se rediseña `parsearContenido` para soportar otros tipos de admonition (`[!NOTE]`, `[!TIP]`,
  etc.) — solo `[!WARNING]`, que es la única convención definida hasta ahora.
- No se tocan otras clases heredadas de Editor.js que quedan en el CSS del portal (`.edjs-image`,
  `.edjs-delimiter`) ni se elimina el CSS de `.edjs-warning` que queda sin uso tras este change —
  limpieza de CSS muerto fuera de alcance.
- No se corrige el dato del artículo `egreso-de-stock-funeraria` que tiene el texto "8. Recomendaciones..."
  duplicado/concatenado dentro de `CONTENIDO` (ver sección 7→8 de ese artículo) — es un defecto de
  contenido, no de render, y queda fuera de alcance de este change.
- No se corrige ningún título duplicado — descartado, ver Context (error de redacción del reporte
  original, no reproducible en vivo).

## Decisions

- **Admonition — parsing**: en vez de matchear sobre el primer `<p>` de la blockquote con una regex
  frágil acoplada a la forma exacta del HTML generado por `marked`, la corrección debe operar sobre
  el **texto visible** del bloque de advertencia completo, cubriendo dos formas reales:
  1. Si `marked` armó un `<blockquote>`: recorrer todos los `<p>` hijos (no solo el primero, dado que
     una línea `>` vacía intermedia puede partir el contenido en más de un `<p>`), remover el
     marcador `[!WARNING]` de la primera línea de forma tolerante a marcado inline (negrita, HTML
     embebido). *(Este caso ya funciona con el código actual en jk3-PLENITEST — no romperlo.)*
  2. Si `marked` NO armó un `<blockquote>` (el bloque quedó aplanado dentro de un `<p>` normal, con
     los marcadores `>` de cada línea presentes como texto literal o como entidad `&gt;` separados
     por `<br>`): detectar este patrón buscando, dentro de cada `<p>` de nivel superior del
     contenido, un `[!WARNING]` precedido por un marcador `>`/`&gt;` al inicio de línea/`<br>`, y
     limpiar el marcador `[!WARNING]` **y** los marcadores `>`/`&gt;` de inicio de cada línea/`<br>`
     del bloque completo antes de envolverlo en `.articulo-warning`.
  Alternativa descartada: agregar más variantes a la regex actual sobre un único `<p>` de blockquote
  — no cubre el caso sin blockquote en absoluto, que es el que reportó el desarrollador desde
  producción.
- **Admonition — estilo visual**: se introduce una clase nueva `.articulo-warning` (ícono de
  advertencia + título "Advertencia" + texto, en la línea del patrón ícono+texto que ya usa
  `.articulo-video-header` en este mismo formulario) agregada al bloque `<style>` del control
  `CONTROL_FORM_1125890` vía `modificar_control` — no se edita `form.html` a mano. `.edjs-warning`
  dejará de generarse pero su CSS no se borra en este change (ver Non-Goals). Alternativa
  descartada: sumar un plugin de "GitHub Alerts" a `marked` (que sí define `[!WARNING]`/`[!NOTE]`/etc.
  como estándar) — se descarta porque implicaría cargar una librería adicional desde CDN, prohibido
  por las reglas de red de este repo, para resolver un caso de uso que el parseo manual actual ya
  cubre (un solo tipo de admonition soportado).

## Risks / Trade-offs

- [Cambiar la heurística de detección del admonition podría dejar de reconocer un `[!WARNING]` que
  hoy sí funciona en algún artículo publicado] → validar manualmente, tras el fix, los tres artículos
  publicados que hoy contienen `[!WARNING]` (`egreso-de-stock-funeraria`, `bug-en-grillas-paginadas`,
  y cualquier otro que aparezca al revisar `ARTICULOS_HELPDESK_VERSIONES`), no solo el caso de repro
  sugerido por la tarea.
- [El caso "bloque aplanado sin `<blockquote>`" no se pudo reproducir en vivo contra los artículos ya
  publicados en jk3-PLENITEST — solo se confirmó con el HTML pegado por el desarrollador desde
  producción] → el testing de este caso depende del fixture de la tarea 3 (o de un caso de prueba
  armado directamente con ese HTML como referencia), no de repro en vivo contra datos ya publicados
  en esta instancia. Antes de dar por buena la corrección, replicar ese HTML exacto (o contenido que
  lo produzca) en un entorno controlado y verificar que `parsearContenido` lo limpia correctamente.
- [Agregar `.articulo-warning` al `<style>` embebido de `CONTROL_FORM_1125890` es una edición manual
  de un bloque de CSS largo, con riesgo de romper otra regla existente por error de tipeo] →
  aplicar el cambio vía `modificar_control` (no como bloque nuevo suelto sino integrado prolijamente
  al `<style>` existente), cerrar con `compilar_y_previsualizar` y una lectura en frío de
  `form.html` antes de dar la tarea por terminada.

## Open Questions

- Ninguna que no se resuelva con el fixture previsto en la tarea 3 (no cambia specs ni enfoque). El
  título duplicado fue descartado — ver Context.
