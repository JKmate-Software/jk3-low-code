## 1. Verificación previa

- [x] 1.1 Confirmar contra la base de trabajo (`search_objects`/`extract_ddl`) que
      `ARTICULOS_HELPDESK_VERSIONES`, `HD_GET_VERSIONES_xART`, `HD_GET_ARTICULO_xSLUG` (con
      `I_NRO_VERSION`) y `HD_PUBLICAR_VERSION` ya existen antes de tocar cualquier formulario.
- [x] 1.2 Revisar si el sistema ya usa alguna librería de renderer Markdown en otro
      formulario/portal (evitar sumar una segunda dependencia para lo mismo); si no hay ninguna,
      usar `marked` por CDN.
- [x] 1.3 Mostrarle al usuario la tabla de dependencias faltantes detectadas en `helpDesk`
      (`HD_GET_ARTICULO_xSLUG`, `HD_GET_ARTICULOS_REL_xCOD` no están en `dependencias.json`) más la
      nueva (`HD_GET_VERSIONES_xART`), y pedir confirmación explícita antes de linkear cualquiera
      con `linkear_webservice_formulario`.

## 2. Portal (`helpDesk`) — HTMLBOX y renderer Markdown

- [x] 2.1 Con `modificar_control` sobre `CONTROL_FORM_1125891` ("HTMLBOX 1"), reemplazar el
      `<script src=".../editorjs-html/.../edjsHTML.browser.js">` por el CDN del renderer Markdown
      elegido en 1.2.
- [x] 2.2 En `eventos/1125813947-FORM_SCRIPTS.js`, reemplazar `parsearContenido(data)` para que
      reciba el Markdown crudo de `articulo.CONTENIDO` (ya no `JSON.parse`) y lo renderice con la
      librería nueva, incluyendo el post-procesamiento que mapea `> [!WARNING]` a la clase
      `.edjs-warning` existente.
- [x] 2.3 Ajustar `mostrarArticulo(articulo)` para que ya no intente `JSON.parse(articulo.CONTENIDO)`
      y pase el string Markdown directo a `parsearContenido`.

## 3. Portal (`helpDesk`) — combo de versiones y router

- [x] 3.1 Con `modificar_control` sobre `CONTROL_FORM_1125891`, agregar
      `<select id="versionSelector">` dentro de `#articuloView`, arriba del título/junto al
      breadcrumb.
- [x] 3.2 En `eventos/1125813947-FORM_SCRIPTS.js`, agregar `cargarVersiones(slug, nroVersionActual)`
      que llama `HD_GET_VERSIONES_xART({ I_SLUG: slug, I_AUDIENCIA: usuarioAudiencia }, ...)`, llena
      `#versionSelector` (oculto si devuelve 1 fila) y marca seleccionada la versión actual.
- [x] 3.3 Agregar el listener `change` de `#versionSelector` que navega reusando el mecanismo de
      `pushState` + `initRouter` ya usado por los links `?view=` (sin reinventar routing).
- [x] 3.4 En `initRouter`, leer también `version` de la querystring y pasarlo a `cargarArticulo`.
- [x] 3.5 En `cargarArticulo(slug, nroVersion)`, agregar `I_NRO_VERSION: nroVersion` al llamado a
      `HD_GET_ARTICULO_xSLUG`, omitiendo la clave cuando `nroVersion` es `undefined` (nunca `null`
      explícito).
- [x] 3.6 En `mostrarArticulo`, guardar `NRO_VERSION`/`ORIGEN_VERSION`/`NOTAS_VERSION` del artículo
      resuelto y mostrar un indicador visual ("Borrador") cuando `usuarioAudiencia === AUDIENCIA_DEV`
      y la versión mostrada no está `Publicado`.
- [x] 3.7 Confirmar que los links que arma `construirUrl` incluyen `&version=N` cuando corresponde,
      reusando la función existente (no concatenar strings a mano en otro lugar).

## 4. ABM (`articulosHelpdesk`) — retirar editor de contenido

- [x] 4.1 Identificar en `form.json` el/los control(es) del editor visual
      (`editorContenidojs`/contenedor de Editor.js) y el campo de estado del header.
- [x] 4.2 Eliminarlos con `eliminar_control`.
- [x] 4.3 En `eventos/1125813945-FORM_SCRIPTS.js`, borrar la instancia `editorContenido = new
      EditorJS(...)` y la clase completa `CustomImageTool` (incluida su lógica `$.ajax` de upload y
      sus `alert()`).
- [x] 4.4 En `eventos/1125813945-FORM_ONLOAD.js`, limpiar cualquier referencia muerta al editor
      comentado/removido.
- [x] 4.5 Revisar `eventos/1125813945-FORM_ONBEFOREINSERTRECORD.js`,
      `1125813945-FORM_ONBEFORENEWRECORD.js`, `1125813945-FORM_ONAFTERNEWRECORD.js` y
      `1125813945-1125880-TITULO_CHANGE.js` por si referencian `contenido`/`estado` del header, y
      ajustar si corresponde (sin tocar la lógica de autogeneración de `SLUG` en blur, que no
      cambia).

## 5. Compilación y verificación en frío

- [x] 5.1 Correr `compilar_y_previsualizar` sobre `helpDesk` y confirmar `exitoso: true`.
- [x] 5.2 Releer en frío `form.json`/`form.html` de `helpDesk` buscando `CONTROL_FORM_1125891` y
      confirmar que el `<select id="versionSelector">` y el nuevo `<script>` del renderer Markdown
      quedaron como se esperaba.
- [x] 5.3 Correr `compilar_y_previsualizar` sobre `articulosHelpdesk` y confirmar `exitoso: true`.
- [x] 5.4 Releer en frío `form.json`/`form.html` de `articulosHelpdesk` y confirmar que ya no
      aparece ningún control del editor de contenido ni del campo de estado.
- [ ] 5.5 Usar `capturar_vista_previa_formulario` sobre ambos formularios para verificación visual
      antes de dar la tarea por terminada.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Actualizar/crear `playwright/specs/helpDesk.spec.js`: abrir un artículo con 2+ versiones
      `Publicado` y confirmar que `#versionSelector` aparece, que cambiar de versión actualiza el
      contenido renderizado y agrega `&version=N` a la URL, y que "atrás" del navegador vuelve a la
      versión previa.
- [x] 6.2 En el mismo spec, cubrir un artículo con una sola versión (el combo no debe aparecer) y,
      con audiencia dev, un artículo con una versión en `Borrador` (debe listarse en el combo con
      indicador, y no debe listarse para audiencia cliente).
- [x] 6.3 Cubrir un artículo con una admonition `> [!WARNING]` y confirmar que el HTML resultante
      tiene la clase `.edjs-warning`, y que el TOC se arma igual que antes para un artículo con
      `h2`/`h3`.
- [x] 6.4 Actualizar/crear `playwright/specs/articulosHelpdesk.spec.js`: abrir un registro existente
      de `ARTICULOS_HELPDESK` y confirmar que el formulario carga sin error y sin ningún control de
      contenido/estado visible.

## 7. Verificación manual

- [x] 7.1 Con el desarrollador: confirmar visualmente (captura) que el portal se ve correcto en un
      artículo real migrado por la Tarea 1 (SQL), antes de dar el change por aplicado.
      **Salvedad confirmada con el desarrollador**: el portal (selector de versión, render
      Markdown, admonition, TOC, ABM sin editor/estado) funciona correctamente — verificado en
      vivo con Claude in Chrome y con los tests de Playwright sobre datos de fixture. Los
      artículos migrados reales (Tarea #5911) todavía muestran su `CONTENIDO` como JSON crudo de
      Editor.js sin convertir a Markdown — problema de datos de una tarea anterior, no de este
      change, ya registrado como tarea aparte ("Convertir CONTENIDO migrado de JSON Editor.js a
      Markdown en ARTICULOS_HELPDESK_VERSIONES", asignada a FLEHMANN).
