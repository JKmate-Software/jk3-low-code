# articulo-markdown-versionado Specification

## Purpose

Permitir que el portal público de ayuda (formulario `helpDesk`) muestre el contenido de un artículo
en Markdown y deje elegir, para artículos con más de una versión, cuál versión mirar.

## Requirements

### Requirement: Render de contenido en Markdown
El sistema SHALL renderizar el `CONTENIDO` devuelto por `HD_GET_ARTICULO_xSLUG` como Markdown
(ya no como JSON de bloques de Editor.js) dentro de `#articulo-container`, incluyendo el mapeo de la
convención de admonition `> [!WARNING]` a la clase visual `.edjs-warning` ya existente.

#### Scenario: Artículo con contenido Markdown simple
- **WHEN** se abre `?view=articulo&slug=<slug>` de un artículo cuyo `CONTENIDO` es Markdown plano sin
  bloques especiales
- **THEN** el HTML resultante dentro de `#articulo-container` refleja el contenido (encabezados,
  párrafos, listas, tablas) sin errores de parseo ni residuos de sintaxis Markdown sin procesar

#### Scenario: Admonition de advertencia
- **WHEN** el Markdown del artículo contiene un bloque `> [!WARNING]` al inicio de una blockquote
- **THEN** ese bloque se renderiza envuelto en la clase `.edjs-warning` (mismo estilo visual que
  usaba el bloque `warning` de Editor.js)

### Requirement: Selector de versión del artículo
El sistema SHALL mostrar un selector de versión (`#versionSelector`) en `#articuloView` cuando
`HD_GET_VERSIONES_xART(I_SLUG, I_AUDIENCIA)` devuelve más de una fila, y SHALL ocultarlo por
completo cuando devuelve una sola fila. Cada opción del selector SHALL mostrar al menos el número de
versión y la fecha, y la nota de versión (`NOTAS_VERSION`) cuando esté presente.

#### Scenario: Artículo con una sola versión
- **WHEN** se abre un artículo cuyo `HD_GET_VERSIONES_xART` devuelve exactamente una fila
- **THEN** `#versionSelector` no se muestra en la página

#### Scenario: Artículo con múltiples versiones
- **WHEN** se abre un artículo cuyo `HD_GET_VERSIONES_xART` devuelve más de una fila
- **THEN** `#versionSelector` se muestra con una opción por cada versión devuelta, incluyendo número
  de versión, fecha y `NOTAS_VERSION` si no es null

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
