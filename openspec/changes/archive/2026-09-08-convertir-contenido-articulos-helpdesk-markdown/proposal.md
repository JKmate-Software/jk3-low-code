**Tarea JKmate:** #5934 -- Convertir CONTENIDO migrado de JSON Editor.js a Markdown en ARTICULOS_HELPDESK_VERSIONES

## Why

Los 15 artículos migrados a `ARTICULOS_HELPDESK_VERSIONES` (tarea #5911) quedaron con `CONTENIDO`
en el JSON de bloques de Editor.js original, sin convertir a Markdown. El portal (`helpDesk`) ya fue
migrado (change `help_desk/articulo-markdown-versionado`) para renderizar `CONTENIDO` como Markdown
puro con `marked`, así que hoy esos 15 artículos se muestran con el JSON crudo sin procesar en vez
del contenido real. El comportamiento del portal ya está bien especificado y no cambia — lo que falta
es que los datos existentes cumplan el contrato que ese comportamiento asume.

## What Changes

- Para cada uno de los 15 `COD_ARTICULO_HELPDESK` (1 a 15, los que existan): se crea una **versión
  nueva** (`NRO_VERSION=2`, `ESTADO='Publicado'`) con el Markdown convertido, y la versión existente
  (`NRO_VERSION=1`) pasa a `ESTADO='Borrador'` sin tocar su `CONTENIDO` (el JSON original queda
  preservado tal cual, no se sobrescribe). `HD_GET_ARTICULO_xSLUG` sin `I_NRO_VERSION` explícito ya
  trae la versión de mayor número que esté `Publicado`, así que el portal muestra la v2 por defecto
  sin ningún cambio de código.
  - **Consecuencia conocida y aceptada**: estos 15 artículos, que hoy no muestran `#versionSelector`
    (una sola versión), van a mostrarlo a partir de este change (2 versiones). Audiencia Cliente solo
    ve la v2 (`Publicado`); audiencia Dev ve ambas y puede seleccionar la v1 — que, al no existir ya
    ningún renderer de JSON de Editor.js en el portal, se muestra con el mismo contenido sin procesar
    que este change corrige en la v2. Es la contrapartida de preservar el dato original en vez de
    sobrescribirlo con un `UPDATE` en la versión ya publicada.
- El mapeo de bloques JSON de Editor.js → Markdown para construir el `CONTENIDO` de cada v2, bloque
  por bloque:
  - `header` (`data.text`, `data.level`) → `#` repetido según `level` + el texto.
  - `paragraph` (`data.text`) → el texto del párrafo, dejando el HTML inline (`<b>`, `<i>`, `<a>`)
    embebido tal cual (el renderer `marked` ya usado por el portal soporta HTML inline dentro de
    Markdown).
  - `list` (`data.style` unordered/ordered, `data.items` anidados) → `-` o `1.` según corresponda,
    con indentación por nivel de anidamiento.
  - `delimiter` → una línea `---`.
  - `image` (`data.url` o `data.file.url`, `data.caption`) → `![caption](url)`.
  - `warning` (`data.title`, `data.message`) → blockquote `> [!WARNING]` (misma convención que ya usa
    el portal), fusionando `data.title` y `data.message` en un único bloque de texto (título en
    negrita seguido del mensaje, ya que la convención nueva no tiene un campo de título separado).
  - No hay bloques `table`, `quote`, `embed`, `code`, `checklist` ni `linkTool` en los datos reales
    (confirmado por el relevamiento de la tarea #5934) — no hace falta mapeo para ellos.
- No se agrega ninguna pantalla ni herramienta reutilizable de conversión: es un script de
  conversión de una sola vez sobre los registros ya existentes.
- No se toca el esquema de `ARTICULOS_HELPDESK_VERSIONES` ni `ARTICULOS_HELPDESK` (ya entregado por
  la tarea #5911), ni el código del portal/ABM (ya entregado por el change
  `help_desk/articulo-markdown-versionado`).

## Capabilities

Sin capabilities nuevas ni modificadas: el comportamiento del portal (render de Markdown, selector de
versión) ya está especificado en `help_desk/articulo-markdown-versionado` y no cambia — este change
solo corrige datos existentes para que cumplan ese contrato ya vigente. `skip_specs: true` en
`.openspec.yaml`.

## Impact

- **Código/formulario afectado**: ninguno. No se edita ningún control, evento, webservice, browser ni
  reporte de `helpDesk` ni de `articulosHelpdesk` — es una corrección de datos, no de código.
- **Tools MCP para el cambio estructural**: ninguna (no hay cambio estructural de formulario).
- **Cambios de BD**: sí — por cada `COD_ARTICULO_HELPDESK` (1 a 15 que exista): un `INSERT` en
  `ARTICULOS_HELPDESK_VERSIONES` (`NRO_VERSION=2`, `CONTENIDO` con el Markdown convertido,
  `ESTADO='Publicado'`) y un `UPDATE` sobre la fila `NRO_VERSION=1` existente (solo `ESTADO`, a
  `'Borrador'` — `CONTENIDO` no se toca). Sin cambios de esquema (tabla/procedure/vista/trigger/
  índice). El script va a `db-scripts/helpDesk/pendientes/` esperando confirmación explícita del
  desarrollador antes de aplicarse.
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`**: ninguna.
