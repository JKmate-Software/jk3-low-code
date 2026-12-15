## Context

`ARTICULOS_HELPDESK_VERSIONES.CONTENIDO` (`BLOB SUB_TYPE TEXT`, nullable) guarda, para las 15 filas
`NRO_VERSION=1` migradas por la tarea #5911, el JSON de bloques de Editor.js original en vez del
Markdown que el portal (`helpDesk`) ya espera desde el change `help_desk/articulo-markdown-versionado`.
Ver `proposal.md` — Why para el problema y el relevamiento de tipos de bloque presentes
(`header`, `paragraph`, `list`, `image`, `warning`, `delimiter`; ningún `table`/`quote`/`embed`/
`code`/`checklist`/`linkTool`).

Estructura real de la tabla (confirmada con `extract_ddl`/`get_constraints`):

```
COD_ARTICULO_HELPDESK  INTEGER NOT NULL       -- PK (con NRO_VERSION), FK -> ARTICULOS_HELPDESK
NRO_VERSION            INTEGER NOT NULL       -- PK
CONTENIDO              BLOB SUB_TYPE TEXT     -- nullable
ESTADO                 VARCHAR(50) NOT NULL   -- default 'Borrador', sin CHECK (texto libre)
ORIGEN_VERSION         VARCHAR(20) NOT NULL   -- default 'Manual', sin CHECK; único valor usado hoy: 'Manual'
NOTAS_VERSION          VARCHAR(500)           -- nullable
COD_USUARIO_CREADOR    INTEGER NOT NULL       -- FK -> USUARIOS
FECHA_CREACION         DATE                   -- nullable
FECHA_PUBLICACION      DATE                   -- nullable
```

Las 15 filas `NRO_VERSION=1` reales tienen hoy: `ESTADO='Publicado'`, `ORIGEN_VERSION='Manual'`,
`NOTAS_VERSION='Version inicial (migracion desde ARTICULOS_HELPDESK)'`, `COD_USUARIO_CREADOR` 2231
(artículos 1–7) o 246 (artículos 8–15), `FECHA_CREACION` variable (2026-04-20 a 2026-06-29) y
`FECHA_PUBLICACION` solo cargada en los artículos 1–2 (el resto `NULL` pese a `Publicado`).

`HD_PUBLICAR_VERSION(P_COD_ARTICULO_HELPDESK, P_NRO_VERSION)` solo hace
`UPDATE ... SET ESTADO='Publicado'` sobre esa fila puntual — no toca `FECHA_PUBLICACION` ni
despublica ninguna otra versión del mismo artículo (eso queda a cargo de quien invoque el flujo).
`HD_GET_ARTICULO_xSLUG`, sin `I_NRO_VERSION` explícito, siempre trae la de mayor `NRO_VERSION` con
`ESTADO='Publicado'`. `HD_GET_VERSIONES_xART` filtra por `ESTADO='Publicado'` solo para audiencia
Cliente; audiencia Dev ve todas las versiones sin importar su `ESTADO`.

## Goals / Non-Goals

**Goals:**
- Que el portal muestre, por defecto, el contenido real (Markdown) de los 15 artículos, sin pérdida
  de información (texto, imágenes, links, advertencias) respecto al JSON original.
- Preservar el `CONTENIDO` JSON original de cada artículo en la base (no sobrescribirlo), tal como
  decidió el desarrollador: se resuelve creando una versión nueva en vez de corregir la existente in
  situ.

**Non-Goals:**
- No se construye ningún conversor reutilizable ni pantalla de migración — el script de conversión
  vive fuera del repo de código del formulario (working directory del agente) y se descarta después
  de generar el `.sql`.
- No se resuelve el `TODO` ya conocido de `HD_GET_ARTICULO_xSLUG` (fallback de audiencia a última
  versión publicada) — fuera de alcance, ya documentado en el spec de `articulo-markdown-versionado`.
- No se corrige/oculta la v1 (JSON) para audiencia Dev — queda intencionalmente visible como
  `Borrador` vía `#versionSelector` (ver Risks / Trade-offs).

## Decisions

- **Versión nueva en vez de corrección in situ**: por cada artículo, se inserta `NRO_VERSION=2`
  (`CONTENIDO` en Markdown, `ESTADO='Publicado'`) y se actualiza `NRO_VERSION=1` a
  `ESTADO='Borrador'`, sin tocar su `CONTENIDO`. Decisión explícita del desarrollador (no del agente):
  prioriza preservar el dato original sobre evitar que aparezca `#versionSelector` en estos 15
  artículos. `HD_GET_ARTICULO_xSLUG` ya trae la de mayor `NRO_VERSION` publicada por defecto, así que
  el portal muestra la v2 sin cambios de código.
- **Mapeo de bloques**: el detallado en `proposal.md` — What Changes (header→`#`×level,
  paragraph→texto, list→`-`/`1.` con indentación de 2 espacios por nivel anidado siguiendo
  CommonMark/lo que ya parsea `marked`, delimiter→`---`, image→`![caption](url)`,
  warning→blockquote `> [!WARNING]`).
- **Fusión de `warning.data.title` + `data.message`**: `> [!WARNING]\n> **<title>**\n>\n> <message>`
  cuando `title` no está vacío; si `title` es vacío/null, solo `> [!WARNING]\n> <message>` (sin línea
  de negrita vacía). Alternativa descartada: convertir `title` en un encabezado antes de la
  blockquote — rompería la convención ya vigente en el portal, que exige que `> [!WARNING]` sea la
  primera línea de la blockquote para aplicar la clase `.edjs-warning` (ver spec
  `help_desk/articulo-markdown-versionado`, Requirement "Render de contenido en Markdown").
- **HTML inline dentro de `paragraph.data.text`** (`<b>`, `<i>`, `<a>`, etc., si el artículo lo
  trae): se deja embebido tal cual, sin convertir a sintaxis Markdown (`**`, `_`, `[]()`). `marked`
  ya renderiza HTML inline dentro de Markdown, y es la opción de menor riesgo de pérdida/alteración
  de contenido frente a parsear y traducir HTML arbitrario a mano.
- **Escapado de caracteres especiales de Markdown en texto plano**: el texto de Editor.js
  (`header.data.text`, `paragraph.data.text` fuera de sus tags HTML, `list` items, `warning.message`)
  puede contener literalmente caracteres como `*`, `_`, `#`, `-`, `[`, `]` que en Editor.js eran texto
  plano pero en Markdown se interpretan como sintaxis. El script de conversión escapa esos caracteres
  (`\*`, `\_`, etc.) en los tramos de texto plano, sin tocar los tags HTML inline que sí se dejan sin
  escapar (decisión anterior). Evita que, por ejemplo, un artículo que mencione "*IMPORTANTE*" como
  texto literal termine renderizado en cursiva de forma no intencional.
- **Valores del resto de columnas en la fila v2 nueva**: `ORIGEN_VERSION='Manual'` (único valor
  usado hoy en la tabla, sin `CHECK` que valide un valor tipo `'Sistema'`/`'Migracion'` — no se
  inventa uno nuevo sin precedente). `COD_USUARIO_CREADOR` = el mismo que ya tiene la v1 de ese
  artículo (2231 o 246 según el artículo) — el contenido no cambia en sustancia, solo se re-codifica,
  así que se conserva la autoría original en vez de atribuírsela a quien corre el script.
  `NOTAS_VERSION='Correccion de formato: contenido migrado a Markdown (tarea JKmate #5934)'`.
  `FECHA_CREACION`/`FECHA_PUBLICACION` = `CURRENT_DATE` (fecha real de aplicación del script, ya que
  se inserta directo sin pasar por `HD_PUBLICAR_VERSION`, que de todos modos no completa
  `FECHA_PUBLICACION`).
- **Generación del `.sql`**: un script Node de una sola corrida (no versionado, en el working
  directory del agente) lee las 15 filas vía `query_database` (`SELECT COD_ARTICULO_HELPDESK,
  CONTENIDO, COD_USUARIO_CREADOR FROM ARTICULOS_HELPDESK_VERSIONES WHERE NRO_VERSION = 1`), aplica el
  mapeo anterior en memoria, y emite un único archivo
  `db-scripts/helpDesk/pendientes/<nombre>.sql` con, por artículo: el `CONTENIDO` JSON original como
  comentario (referencia para que el desarrollador compare al revisar, no como backup — el original
  quedaría preservado igual en la fila v1 sin tocar), el `INSERT` de la v2 y el `UPDATE` de la v1 a
  `Borrador`. Nunca una función SQL de conversión corriendo en el servidor: mantiene el cambio final
  auditable/legible por el desarrollador antes de confirmarlo.
- **DML directo sobre `ARTICULOS_HELPDESK_VERSIONES` sin pasar por un SP** (ni siquiera
  `HD_PUBLICAR_VERSION` para el `ESTADO='Publicado'` de la v2): la convención general de Firebird de
  este repo pide siempre pasar por un stored procedure para `SELECT`/`INSERT`/`UPDATE`/`DELETE` de
  una tabla real, documentando la excepción cuando no aplica. Acá no aplica: no es lógica de negocio
  en runtime sino un backfill de datos de una sola vez, mismo tipo de excepción ya usada para esta
  misma tabla en `db-scripts/helpDesk/aplicados/20260907-fixtures-testing-versionado.sql` (`INSERT`
  directo de fixtures de testing). Se sigue ese precedente en vez de crear un `PROC_*` de un solo uso
  o depender de `HD_PUBLICAR_VERSION` (que igual no alcanza: no completa `FECHA_PUBLICACION` ni
  despublica la v1).

## Risks / Trade-offs

- **[Riesgo/trade-off aceptado] `#versionSelector` nuevo en 15 artículos, v1 muestra contenido roto
  si se selecciona** (audiencia Dev): decisión explícita del desarrollador (ver Decisions) — se
  prioriza no perder el dato original. No requiere mitigación adicional del lado de este change; ver
  `proposal.md` — What Changes para el detalle de la consecuencia.
- **[Riesgo] Pérdida silenciosa de un bloque no contemplado en el mapeo** (si algún artículo tuviera
  un tipo de bloque fuera de los 6 relevados) → **Mitigación**: el script de conversión falla
  explícitamente (no genera `INSERT` para esa fila) si encuentra un `type` de bloque no mapeado, en
  vez de omitirlo silenciosamente; se revisa a mano antes de continuar.
- **[Riesgo] Falso positivo/negativo en el escapado de caracteres especiales** (texto plano con
  intención real de usar un carácter Markdown, o HTML inline mal delimitado) → **Mitigación**:
  criterio de aceptación ya exige revisión visual de los 15 artículos en el portal tras aplicar el
  script (ver `proposal.md` y `tasks.md` — Testing/Verificación manual), no solo revisión del SQL
  generado.

## Migration Plan

1. Correr el script de conversión (agente, fuera del repo) contra los datos reales vía
   `query_database` (solo `SELECT`, sin escribir todavía) — trae `CONTENIDO` y `COD_USUARIO_CREADOR`
   de las 15 filas `NRO_VERSION=1`.
2. Generar `db-scripts/helpDesk/pendientes/convertir-contenido-json-a-markdown.sql` con, por
   artículo: comentario con el `CONTENIDO` JSON original (referencia de revisión), el `INSERT` de
   `NRO_VERSION=2` (Markdown convertido, `ESTADO='Publicado'`, valores de columna según Decisions) y
   el `UPDATE` de `NRO_VERSION=1` a `ESTADO='Borrador'`.
3. Mostrarle el archivo al desarrollador para que lo ejecute manualmente: `query_database` (el
   único acceso a Firebird disponible para el agente) es de solo lectura (`SELECT`) — el agente
   nunca puede correr el `INSERT`/`UPDATE`, con o sin confirmación previa.
4. Cuando el desarrollador confirme que lo aplicó, mover el archivo a
   `db-scripts/helpDesk/aplicados/<fecha>-convertir-contenido-json-a-markdown.sql`.
5. Verificar en el portal (`helpDesk`) los 15 artículos: la vista default (sin `?version=`) muestra
   la v2 con contenido visible, sin JSON crudo, sin imágenes/links perdidos, advertencias con el
   estilo `.edjs-warning`; y (audiencia Dev) que `#versionSelector` ahora lista v1 (`Borrador`) y v2
   (`Publicado`).

Rollback: como la v1 nunca se toca en su `CONTENIDO`, revertir es simple —
`DELETE FROM ARTICULOS_HELPDESK_VERSIONES WHERE COD_ARTICULO_HELPDESK = <n> AND NRO_VERSION = 2` +
`UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Publicado' WHERE COD_ARTICULO_HELPDESK = <n> AND
NRO_VERSION = 1`, sin depender de ningún backup externo.
