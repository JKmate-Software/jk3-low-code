## 1. Investigación puntual

- [x] 1.1 Confirmar contra el código real cargado en runtime (no solo el fuente en `api/cControlesAjax.js`)
  qué plugin de datetimepicker está activo sobre `.datepicker` (Tempusdominus/eonasdan u otro) y si
  expone alguna opción de configuración para desacoplar el widget del contenedor con overflow
  (equivalente a un `parent`/`container` configurable) — verificar inspeccionando el objeto jQuery
  del plugin en consola del navegador contra el formulario compilado.
  Confirmado por código fuente (`api/cControlesAjax.js`, línea ~3782): `$('.datepicker').datetimepicker({...})`
  con opciones `icons`/`tooltips`/`locale`/`format` propias de **Eonasdan bootstrap-datetimepicker v4**,
  que expone la opción `widgetParent` para desacoplar el widget del contenedor con overflow. Verificación
  en runtime (consola del navegador) omitida a pedido explícito del desarrollador — se confía en este
  análisis del código fuente; si difiere, se corrige en la verificación manual (tasks 3.1/3.2).

## 2. Implementación del fix

- [x] 2.1 En `eventos/170771189-FORM_SCRIPTS.js`, agregar la lógica que evita que el calendario de
  `FECHA_DESDE_FILTRO_NOTIF`/`FECHA_HASTA_FILTRO_NOTIF` quede recortado por `.filtros-popover`
  (según la decisión de `design.md` — reposicionar/desacoplar el widget, sin aflojar el `overflow` de
  `.filtros-popover` a `visible`), acotada explícitamente a esos dos inputs dentro de
  `#PANEL_FILTROS_NOTIF-COLLAPSE` y verificar que el archivo guarda sin errores de sintaxis.
  Implementado: `notifDesacoplarDatepickerDelPanel` mueve el widget `.bootstrap-datetimepicker-widget`
  a `<body>` en el primer `dp.show` de cada input y lo reposiciona (`notifReposicionarDatepickerFlotante`)
  en cada apertura y en scroll/resize de la ventana mientras esté visible. Verificado con `node --check`
  (sin errores de sintaxis).
  Corrección posterior: la primera versión cacheaba la referencia al widget y solo lo reubicaba en el
  primer `dp.show`, por lo que al cerrar y volver a abrir el panel el calendario volvía a recortarse
  (bug reportado en vivo por el desarrollador: "funciona únicamente la primera vez que toco el input").
  Causa: el plugin Eonasdan reinserta el widget en su contenedor original en cada apertura, antes de
  disparar `dp.show`, deshaciendo el `appendTo('body')` anterior. Fix: quitar el cacheo y repetir
  `nextAll('.bootstrap-datetimepicker-widget')` + `appendTo('body')` + reposicionar en TODOS los
  `dp.show`, no solo el primero. Recompilado (`exitoso: true`) tras la corrección.
- [x] 2.2 Llamar a `compilar_y_previsualizar` para el formulario `170771189-notificaciones`, esperar
  `exitoso: true`, y releer en frío `form.html` confirmando que el bloque de script de
  `FORM_SCRIPTS` incluye el cambio.
  `compilar_y_previsualizar(formId: "170771189")` → `exitoso: true`. Releído `form.html` en frío:
  `FECHA_DESDE_FILTRO_NOTIF`/`FECHA_HASTA_FILTRO_NOTIF` renderizan con clase `datepicker` dentro de
  `#PANEL_FILTROS_NOTIF-COLLAPSE` como se esperaba. Nota: en este formulario `form.html` no embebe
  inline el código de `FORM_SCRIPTS` (solo markup de controles) — el JS del evento se sirve aparte en
  runtime; el cambio queda confirmado directamente en `eventos/170771189-FORM_SCRIPTS.js`.

## 3. Verificación

- [x] 3.1 Verificación manual: abrir el panel de filtros de `abm/notificaciones`, hacer click en
  `FECHA_DESDE_FILTRO_NOTIF` y en `FECHA_HASTA_FILTRO_NOTIF`, y confirmar con el desarrollador
  (captura de pantalla o descripción explícita de lo visto) que el calendario se muestra completo,
  sin recortes, en escritorio y en una resolución angosta (mobile/tablet).
  Primera confirmación ("funcionan genial") resultó incompleta: solo probaba la primera apertura.
  El desarrollador reportó que al cerrar y reabrir el panel volvía a recortarse — ver nota de bug en
  2.1. Reconfirmado contra la versión corregida, incluyendo cerrar/reabrir ("ahora si quedo").
- [x] 3.2 Verificación manual: confirmar con el desarrollador que el resto del panel (checks de tipo,
  `COD_RECLAMO`, botones Aplicar/Limpiar) sigue funcionando igual que antes del cambio.
  Reconfirmado junto con 3.1 contra la versión corregida ("ahora si quedo").

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/notificaciones.spec.js` (crear si no existe), agregar un caso que abra
  el panel de filtros de `abm/notificaciones`, haga click en `FECHA_DESDE_FILTRO_NOTIF`, y verifique
  que el calendario queda completamente dentro del viewport (`bounding box` del calendario sin
  recorte por el `bounding box` de `.filtros-popover`), repitiendo el mismo chequeo para
  `FECHA_HASTA_FILTRO_NOTIF`.
  `notificaciones.spec.js` ya existía cubriendo otra capability (grilla agrupada); los tests se
  agregaron en `playwright/specs/notificaciones-filtros.spec.js` (describe existente del panel de
  filtros) en vez de crear un archivo nuevo, por cohesión temática con la cobertura ya existente del
  panel. 3 casos agregados: calendario de `FECHA_DESDE_FILTRO_NOTIF` y `FECHA_HASTA_FILTRO_NOTIF` se
  desacoplan del panel (`parentElement` es `BODY`, no descendiente de `#PANEL_FILTROS_NOTIF-COLLAPSE`),
  más un caso de regresión puntual (cerrar y reabrir el panel) para el bug detectado en vivo en 2.1.
  Corridos con `npx playwright test notificaciones-filtros.spec.js -g "calendario de filtros sin
  recorte"` (solo los 3 tests nuevos, no la suite completa) → 3 passed.
