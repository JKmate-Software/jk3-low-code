# articulo-markdown-versionado Specification

## Purpose

Permitir que el portal público de ayuda (formulario `helpDesk`) muestre el contenido de un artículo
en Markdown y deje elegir, para artículos con más de una versión, cuál versión mirar.

## Requirements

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

### Requirement: Selector de versión del artículo
El sistema SHALL mostrar un selector de versión (`#versionSelector`) en `#articuloView` cuando
`HD_GET_VERSIONES_xART(I_SLUG, I_AUDIENCIA)` devuelve más de una fila, y SHALL ocultarlo por
completo cuando devuelve una sola fila. Cada opción del selector SHALL mostrar al menos el número de
versión y la fecha, y la nota de versión (`NOTAS_VERSION`) cuando esté presente.

Además, el sistema SHALL mostrar, en un recuadro informativo separado (`#versionNotaWrapper`, con
ícono, visualmente distinguible del resto del contenido — mismo patrón visual que el callout de
advertencia ya usado en el contenido del artículo) debajo de `#versionSelectorWrapper`, la
`NOTAS_VERSION` completa de la versión actualmente seleccionada, sin truncarla ni depender del wrap
de un `<option>`. Ese recuadro SHALL actualizarse cada vez que cambia la versión seleccionada
(incluida la carga inicial del artículo) y SHALL ocultarse por completo cuando la versión
seleccionada no tiene `NOTAS_VERSION`.

#### Scenario: Artículo con una sola versión
- **WHEN** se abre un artículo cuyo `HD_GET_VERSIONES_xART` devuelve exactamente una fila
- **THEN** `#versionSelector` no se muestra en la página

#### Scenario: Artículo con múltiples versiones
- **WHEN** se abre un artículo cuyo `HD_GET_VERSIONES_xART` devuelve más de una fila
- **THEN** `#versionSelector` se muestra con una opción por cada versión devuelta, incluyendo número
  de versión, fecha y `NOTAS_VERSION` si no es null

#### Scenario: Versión seleccionada con nota de versión
- **WHEN** la versión actualmente seleccionada en `#versionSelector` tiene `NOTAS_VERSION` no nula
- **THEN** `#versionNotaWrapper` se muestra como recuadro informativo con ícono y contiene el texto
  completo de esa `NOTAS_VERSION`, legible sin truncarse sin importar su longitud

#### Scenario: Versión seleccionada sin nota de versión
- **WHEN** la versión actualmente seleccionada en `#versionSelector` tiene `NOTAS_VERSION` nula
- **THEN** `#versionNotaWrapper` no se muestra (queda oculto, sin placeholder ni área vacía visible)

#### Scenario: Cambio de versión desde el selector
- **WHEN** el usuario elige una versión distinta en `#versionSelector`
- **THEN** `#versionNotaWrapper` se actualiza para reflejar la `NOTAS_VERSION` (o la ausencia de
  ella) de la nueva versión seleccionada

### Requirement: Visibilidad de versiones según audiencia
El sistema SHALL resolver `I_AUDIENCIA` según `usuarioAudiencia` (0 = Cliente, 1 = Dev) al llamar
`HD_GET_VERSIONES_xART` y `HD_GET_ARTICULO_xSLUG`. Para audiencia Cliente, el selector SHALL listar
únicamente versiones con `ESTADO = 'Publicado'` y el sistema SHALL rechazar/no exponer una versión no
publicada aunque se fuerce el parámetro por URL. Para audiencia Dev, el selector SHALL incluir además
versiones en `Borrador`/`En Revisión`, marcadas visualmente para distinguirlas de una publicada.

#### Scenario: Audiencia Cliente no ve versión en Borrador
- **WHEN** un artículo tiene una versión `Publicado` y otra `Borrador`, y `usuarioAudiencia` es
  `AUDIENCIA_CLIENTE`
- **THEN** `#versionSelector` solo lista la versión `Publicado`, y solicitar por URL la versión
  `Borrador` no la muestra: el portal responde "Artículo no encontrado" para esa combinación
  (el procedure `HD_GET_ARTICULO_xSLUG` ya desplegado no hace fallback automático a la última
  `Publicado` cuando se fuerza una versión no visible para la audiencia; corregir ese fallback
  en el procedure queda fuera de alcance de este change)

#### Scenario: Audiencia Dev ve versión en Borrador con indicador
- **WHEN** un artículo tiene una versión `Publicado` y otra `Borrador`, y `usuarioAudiencia` es
  `AUDIENCIA_DEV`
- **THEN** `#versionSelector` lista ambas versiones, y al seleccionar la `Borrador` la página muestra
  un indicador visual de que no es la versión publicada

### Requirement: Navegación por versión en la URL
El sistema SHALL leer un parámetro `version` de la querystring en `initRouter` y SHALL propagarlo al
llamado a `HD_GET_ARTICULO_xSLUG` como `I_NRO_VERSION`, omitiendo la clave del parámetro cuando no
hay versión explícita (nunca enviar `null`). Cambiar de versión desde `#versionSelector` SHALL
actualizar la URL visible (`&version=N`) mediante `pushState`, de forma que los botones
atrás/adelante del navegador naveguen entre versiones ya vistas.

#### Scenario: Cambiar de versión actualiza la URL y el historial
- **WHEN** el usuario selecciona una versión distinta en `#versionSelector` estando en
  `?view=articulo&slug=<slug>`
- **THEN** la URL pasa a incluir `&version=<N>` sin recargar la página, y presionar "atrás" en el
  navegador vuelve a la versión mostrada previamente

#### Scenario: Abrir un artículo sin parámetro de versión
- **WHEN** se navega a `?view=articulo&slug=<slug>` sin `version` en la querystring
- **THEN** `HD_GET_ARTICULO_xSLUG` se llama sin la clave `I_NRO_VERSION` y se muestra la última
  versión `Publicado` para la audiencia resuelta
