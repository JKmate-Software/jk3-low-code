## MODIFIED Requirements

### Requirement: Render de contenido en Markdown
El sistema SHALL renderizar el `CONTENIDO` devuelto por `HD_GET_ARTICULO_xSLUG` como Markdown
(ya no como JSON de bloques de Editor.js) dentro de `#articulo-container`, incluyendo el mapeo de la
convención de admonition `> [!WARNING]` a la clase visual `.edjs-warning` ya existente. Ese mapeo
SHALL aplicarse aunque el bloque `> [!WARNING]` tenga una línea `>` vacía entre el marcador y el
resto del contenido de la advertencia, y aunque ese contenido combine énfasis Markdown con etiquetas
HTML embebidas (por ejemplo `**<b>Atención</b>**`).

#### Scenario: Artículo con contenido Markdown simple
- **WHEN** se abre `?view=articulo&slug=<slug>` de un artículo cuyo `CONTENIDO` es Markdown plano sin
  bloques especiales
- **THEN** el HTML resultante dentro de `#articulo-container` refleja el contenido (encabezados,
  párrafos, listas, tablas) sin errores de parseo ni residuos de sintaxis Markdown sin procesar

#### Scenario: Admonition de advertencia
- **WHEN** el Markdown del artículo contiene un bloque `> [!WARNING]` al inicio de una blockquote
- **THEN** ese bloque se renderiza envuelto en la clase `.edjs-warning` (mismo estilo visual que
  usaba el bloque `warning` de Editor.js)

#### Scenario: Admonition de advertencia con línea vacía y HTML embebido
- **WHEN** el Markdown del artículo contiene un bloque como
  `> [!WARNING]\n> **<b>Atención</b>**\n>\n> El usuario debe tener los permisos necesarios.` (línea
  `>` vacía entre el marcador y el resto del texto, con negrita combinada con una etiqueta HTML
  embebida) — caso real presente en el artículo publicado `egreso-de-stock-funeraria`
- **THEN** el bloque completo se renderiza envuelto en la clase `.edjs-warning`, sin dejar el texto
  literal `[!WARNING]` visible en pantalla

## ADDED Requirements

### Requirement: Título único del artículo
El sistema SHALL mostrar el título del artículo (`TITULO`) una única vez dentro de `#articuloView`
al renderizar la vista de detalle de un artículo.

#### Scenario: Vista de detalle sin título duplicado
- **WHEN** se abre `?view=articulo&slug=<slug>` de cualquier artículo publicado
- **THEN** el texto de `TITULO` aparece una sola vez como encabezado principal dentro de
  `#articulo-container` (sin contar su aparición, distinta en propósito, como último ítem de
  `#articuloBreadcrumb`)
