## 1. Repro y confirmación de causa

- [x] 1.1 Confirmar el caso real del admonition `[!WARNING]` que falla. El repro en vivo contra
  jk3-PLENITEST (`?view=articulo&slug=egreso-de-stock-funeraria&version=2`,
  `?view=articulo&slug=bug-en-grillas-paginadas`) NO reproduce ningún bug: en ambos, el bloque ya se
  renderiza envuelto en `.edjs-warning`, estilizado, sin texto crudo. El caso real es el que reporta
  el desarrollador desde su entorno productivo, con este HTML resultante para contenido equivalente:
  `<p>&gt; [!WARNING]<br>&gt; <strong><b>Atención</b></strong><br>&gt;<br>&gt; El usuario debe tener
  los permisos necesarios.&nbsp;</p>` — el bloque queda aplanado dentro de un único `<p>` sin
  `<blockquote>`, con los marcadores `>` de cada línea como texto literal o entidad `&gt;`. Antes de
  tocar código, reproducir este caso armando un `<p>` de prueba con ese HTML exacto (o adelantando el
  fixture de la tarea 3) para poder iterar sobre `parsearContenido` sin depender de artículos ya
  publicados en jk3-PLENITEST, que no lo disparan (Testing con Claude in Chrome / DOM de prueba).

_(La task de repro del título duplicado se descartó: error de redacción del reporte original,
confirmado por el desarrollador — no hay bug real que reproducir.)_

## 2. Fix del render de la admonition `[!WARNING]` y nuevo estilo visual

- [x] 2.1 Agregar, vía `modificar_control` sobre `CONTROL_FORM_1125890` (CSSBOX 1), una nueva clase
  CSS `.articulo-warning` (ícono de advertencia + título "Advertencia" + texto), con un estilo más
  prolijo e independiente de `.edjs-warning` (clase heredada del viejo renderer de Editor.js, sin
  otro uso en el formulario). No eliminar el CSS de `.edjs-warning`/`.edjs-warning-title`/
  `.edjs-warning p` en este change (queda como CSS sin uso, fuera de alcance). Cerrar la tanda con
  `compilar_y_previsualizar` y una lectura en frío de `form.html`.
- [x] 2.2 Editar `parsearContenido` en
  `JK3-ADA/Forms/1125813947-helpDesk/eventos/1125813947-FORM_SCRIPTS.js` para que el marcador
  `[!WARNING]` se detecte y limpie en ambos casos reales confirmados:
  (a) blockquote con línea `>` vacía intermedia y texto en negrita con HTML embebido
  (`**<b>...</b>**`) — ya funciona hoy, no romper; y
  (b) bloque aplanado sin `<blockquote>`, con los marcadores `>` de cada línea presentes como texto
  literal o entidad `&gt;` separados por `<br>` — caso confirmado en producción. Para (b), limpiar
  también los marcadores `>`/`&gt;` de inicio de cada línea del bloque completo, no solo el del
  `[!WARNING]`. En ambos casos, envolver el resultado en `.articulo-warning` en vez de
  `.edjs-warning`.
- [x] 2.3 Verificar manualmente que el caso (a) sigue funcionando contra los artículos publicados
  reales que ya usan `[!WARNING]` (`egreso-de-stock-funeraria`, `bug-en-grillas-paginadas`, y
  cualquier otro que aparezca al revisar `ARTICULOS_HELPDESK_VERSIONES`), y que el caso (b) se cubre
  contra el fixture de la tarea 3 (o el HTML de prueba de la tarea 1.1) — en ambos, el bloque se
  renderiza envuelto en `.articulo-warning` sin dejar `[!WARNING]` ni marcadores `>`/`&gt;` sueltos
  visibles (Verificación manual, con captura). Confirmado por el desarrollador contra los 4 artículos
  publicados reales (`egreso-de-stock-funeraria`, `bug-en-grillas-paginadas` — con sus 2 warnings,
  `test-articulo-multiples-versiones`, `perfiles-de-facturacion-de-compras`) y contra el fixture v4
  de la tarea 3.1.

## 3. Fixture de testing para el caso real del admonition

- [x] 3.1 Escribir el script en `db-scripts/helpDesk/pendientes/actualizar-fixture-warning-caso-real.sql`
  que actualice el `CONTENIDO` del artículo de prueba `test-articulo-multiples-versiones` (o agregue
  una versión nueva) para incluir el caso real confirmado en producción — el bloque `[!WARNING]`
  aplanado sin `<blockquote>`, con marcadores `>`/`&gt;` de línea (contenido equivalente al que
  produce el HTML pegado en la tarea 1.1) — de forma que quede cubierto por un test automatizado. No
  ejecutar el script directo contra la base — queda pendiente de confirmación explícita del
  desarrollador; una vez confirmado y aplicado, mover el archivo a `db-scripts/helpDesk/aplicados/`
  con prefijo de fecha. Hecho: se agregó `NRO_VERSION = 4` (Publicado) al artículo existente
  `test-articulo-multiples-versiones` (`COD_ARTICULO_HELPDESK = 16`), sin tocar la v3 (Borrador, de
  otro test). Confirmado por el desarrollador y ejecutado; script movido a
  `db-scripts/helpDesk/aplicados/20260909-actualizar-fixture-warning-caso-real.sql`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar el test existente
  `helpDesk - render de Markdown > una advertencia ">[!WARNING]" se renderiza con la clase
  edjs-warning...` en `playwright/specs/helpDesk.spec.js` (incluyendo su nombre, que hoy menciona
  `edjs-warning`) para que, sobre la versión de fixture de la tarea 3.1, verifique que
  `.articulo-warning` es visible y que `#articulo-container` no contiene el texto crudo
  `[!WARNING]` ni marcadores `>`/`&gt;` sueltos, cubriendo el caso aplanado sin `<blockquote>`.
  Hecho: se renombró el test existente (clase `edjs-warning` → `articulo-warning`) y se agregó un
  test nuevo contra `test-articulo-multiples-versiones` v4 para el caso aplanado. Como efecto
  necesario de agregar v4 como versión Publicada del mismo artículo compartido, también se
  actualizaron las aserciones de `helpDesk - selector de version` que dependían del conteo/contenido
  de versiones Publicadas (2→3 para audiencia Cliente, 3→4 para audiencia Dev, y la versión que se
  muestra por defecto pasó de v2 a v4) — sin este ajuste esos tests hubieran quedado rotos por el
  fixture nuevo. Los 6 tests del spec pasan (`npm test -- specs/helpDesk.spec.js`).
