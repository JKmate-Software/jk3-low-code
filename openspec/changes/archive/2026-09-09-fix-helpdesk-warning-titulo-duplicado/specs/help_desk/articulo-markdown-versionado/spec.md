## MODIFIED Requirements

### Requirement: Render de contenido en Markdown
El sistema SHALL renderizar el `CONTENIDO` devuelto por `HD_GET_ARTICULO_xSLUG` como Markdown
(ya no como JSON de bloques de Editor.js) dentro de `#articulo-container`, incluyendo el mapeo de la
convención de admonition `> [!WARNING]` a un bloque de advertencia visualmente distinguido con la
clase `.articulo-warning` (ícono + título "Advertencia" + texto), reemplazando el estilo heredado
`.edjs-warning` del viejo renderer de Editor.js. Ese mapeo SHALL aplicarse aunque el bloque
`> [!WARNING]` tenga una línea `>` vacía entre el marcador y el resto del contenido de la
advertencia, y aunque ese contenido combine énfasis Markdown con etiquetas HTML embebidas (por
ejemplo `**<b>Atención</b>**`). Ese mapeo SHALL aplicarse también cuando el bloque `> [!WARNING]` no
llega a convertirse en un `<blockquote>` (por ejemplo porque el renderer de Markdown lo trata como
texto plano) y los marcadores `>` de cada línea sobreviven como texto literal o como entidad HTML
`&gt;`, separados por saltos de línea o `<br>`.

#### Scenario: Artículo con contenido Markdown simple
- **WHEN** se abre `?view=articulo&slug=<slug>` de un artículo cuyo `CONTENIDO` es Markdown plano sin
  bloques especiales
- **THEN** el HTML resultante dentro de `#articulo-container` refleja el contenido (encabezados,
  párrafos, listas, tablas) sin errores de parseo ni residuos de sintaxis Markdown sin procesar

#### Scenario: Admonition de advertencia
- **WHEN** el Markdown del artículo contiene un bloque `> [!WARNING]` al inicio de una blockquote
- **THEN** ese bloque se renderiza envuelto en la clase `.articulo-warning`, con un ícono de
  advertencia y el título "Advertencia" distinguibles visualmente del resto del contenido

#### Scenario: Admonition de advertencia con línea vacía y HTML embebido
- **WHEN** el Markdown del artículo contiene un bloque como
  `> [!WARNING]\n> **<b>Atención</b>**\n>\n> El usuario debe tener los permisos necesarios.` (línea
  `>` vacía entre el marcador y el resto del texto, con negrita combinada con una etiqueta HTML
  embebida) — caso real presente en el artículo publicado `egreso-de-stock-funeraria`
- **THEN** el bloque completo se renderiza envuelto en la clase `.articulo-warning`, sin dejar el
  texto literal `[!WARNING]` visible en pantalla

#### Scenario: Admonition de advertencia sin blockquote (bloque aplanado)
- **WHEN** el renderizado del bloque `> [!WARNING]` no produce un `<blockquote>` — el markdown queda
  aplanado dentro de un único `<p>`, con los marcadores `>` de cada línea presentes como texto
  literal o como entidad `&gt;`, separados por `<br>` (caso confirmado en el entorno productivo del
  desarrollador para contenido equivalente al de `egreso-de-stock-funeraria`)
- **THEN** el bloque completo se renderiza igual envuelto en la clase `.articulo-warning`, sin dejar
  visible el texto `[!WARNING]` ni los marcadores `>`/`&gt;` de inicio de línea
