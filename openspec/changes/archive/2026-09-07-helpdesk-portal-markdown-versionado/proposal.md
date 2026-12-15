## Why

El portal de ayuda (formulario `helpDesk`) guarda cada artículo como un blob de JSON de Editor.js y
lo renderiza con `edjsHTML` (CDN), sin ningún versionado: cada edición pisa el contenido anterior. La
tarea de desarrollo #5912 ya definió (y otra tarea, ya terminada, dejó lista en base) el nuevo
esquema de versionado (`ARTICULOS_HELPDESK_VERSIONES` + procedures `HD_*`), con contenido en
Markdown puro en vez de JSON de bloques. Falta consumir ese contrato desde el portal público y
ajustar el ABM (`articulosHelpdesk`) para que deje de depender de columnas que el nuevo esquema ya
no expone en el header.

## What Changes

- El portal (`helpDesk`) deja de parsear JSON de Editor.js con `edjsHTML` y pasa a renderizar
  Markdown crudo (nueva librería de renderer vía CDN, ej. `marked`, dentro del mismo HTMLBOX que ya
  arma todo el HTML del portal).
- Se agrega un combo de selección de versión en la vista de artículo (`#articuloView`), poblado con
  `HD_GET_VERSIONES_xART`, oculto automáticamente cuando el artículo tiene una sola versión.
- El router del portal (`initRouter`/`construirUrl`) pasa a soportar un parámetro `version` en la
  querystring, navegable con atrás/adelante del navegador.
- La carga de artículo (`cargarArticulo`) pasa a pedir una versión puntual vía
  `I_NRO_VERSION` a `HD_GET_ARTICULO_xSLUG`, mostrando un indicador de "Borrador" para audiencia dev
  cuando la versión mostrada no está publicada.
- Se define una convención de admonitions en Markdown (`> [!WARNING]`) mapeada al estilo visual
  `.edjs-warning` ya existente.
- **BREAKING** (interno, no de datos): el ABM `articulosHelpdesk` deja de tener un editor de
  contenido enriquecido (se elimina Editor.js y su herramienta de imágenes `CustomImageTool`) y el
  campo de estado del artículo — el header pasa a editar solo metadata (título, slug, categoría,
  audiencia, video, proceso). Gestionar contenido/versiones desde el ABM queda fuera de alcance;
  publicar sigue siendo correr `HD_PUBLICAR_VERSION` a mano.

## Capabilities

### New Capabilities
- `help_desk/articulo-markdown-versionado`: el portal público renderiza el contenido del artículo
  como Markdown y permite elegir entre versiones existentes (según audiencia) sin perder navegación
  por URL.
- `articulos_helpdesk/edicion-metadata-articulo`: el ABM de artículos edita únicamente los metadatos
  del artículo (título, slug, categoría, audiencia, video, proceso), sin editor de contenido ni
  campo de estado en el header.

### Modified Capabilities
(ninguna — no hay specs previas para estos formularios en `openspec/specs/`)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/1125813947-helpDesk/eventos/1125813947-FORM_SCRIPTS.js` (evento ya existente,
    edición directa de archivo): `parsearContenido`, `cargarArticulo`, `mostrarArticulo`,
    `initRouter`, `construirUrl`.
  - `JK3-ADA/Forms/1125813947-helpDesk`, control `CONTROL_FORM_1125891` ("HTMLBOX 1",
    `COD_TIPO_CONTROL: 29`): markup del esqueleto del portal — requiere `modificar_control` (no
    editar `form.html`, es de solo lectura) para reemplazar el `<script>` CDN de `edjsHTML` por el
    de un renderer Markdown y agregar el `<select id="versionSelector">`.
  - `JK3-ADA/Forms/1125813945-articulosHelpdesk/eventos/1125813945-FORM_SCRIPTS.js` y
    `1125813945-FORM_ONLOAD.js` (eventos ya existentes, edición directa): eliminar la instancia de
    `EditorJS`, la clase `CustomImageTool` completa y su lógica de upload.
  - `JK3-ADA/Forms/1125813945-articulosHelpdesk`: eliminar el/los control(es) del editor visual
    (`editorContenidojs`) y el campo de estado del header — requiere `eliminar_control` vía MCP.
- **Tools MCP para el cambio estructural**: `modificar_control` (HTMLBOX del portal),
  `eliminar_control` (editor de contenido y campo estado en el ABM), `compilar_y_previsualizar`
  sobre ambos formularios al final de cada tanda de cambios.
- **Cambios de BD**: sin cambios de esquema en este change — el esquema (`ARTICULOS_HELPDESK_VERSIONES`,
  procedures `HD_GET_VERSIONES_xART`/`HD_GET_ARTICULO_xSLUG` actualizado/`HD_PUBLICAR_VERSION`) ya
  fue entregado por una tarea previa y se asume disponible en la base contra la que se implementa.
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`**: en `helpDesk`, agregar
  `HD_GET_ARTICULO_xSLUG` (ya se usa en el código actual, pero no aparece en `dependencias.json` —
  confirmar y linkear con el flujo de dependencias faltantes) y `HD_GET_VERSIONES_xART` (nuevo).
  Ninguna dependencia nueva en `articulosHelpdesk` (solo se elimina código, no se agregan llamadas).
