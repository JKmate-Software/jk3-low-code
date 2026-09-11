## 1. Relevar datos reales

- [x] 1.1 Vía `query_database`, traer `COD_ARTICULO_HELPDESK`, `CONTENIDO`, `COD_USUARIO_CREADOR` de
      las filas `ARTICULOS_HELPDESK_VERSIONES` con `NRO_VERSION = 1` para `COD_ARTICULO_HELPDESK` 1 a
      15 (los que existan), y confirmar que efectivamente están en JSON de bloques Editor.js.
      **Hallazgo**: los artículos 6 y 7 tienen `CONTENIDO` NULL en `NRO_VERSION=1` (no hay JSON que
      convertir) -- discrepancia con la premisa del proposal. Confirmado con el desarrollador:
      se excluyen del script (quedan tal cual, sin v2 nueva). Los 13 restantes (1-5, 8-15) sí
      tienen JSON de bloques Editor.js válido.
- [x] 1.2 Confirmar que ningún bloque de esos 15 `CONTENIDO` usa un `type` fuera de los 6 ya
      relevados (`header`, `paragraph`, `list`, `image`, `warning`, `delimiter`); si aparece uno
      nuevo, definir su mapeo antes de seguir (no asumirlo).
      Confirmado sobre los 13 artículos con contenido real: solo aparecen los 6 tipos ya mapeados.

## 2. Generar el script de conversión

- [x] 2.1 Escribir un script Node de una sola corrida (no versionado, en el working directory del
      agente) que aplique el mapeo de bloques definido en `design.md` — Decisions (header→`#`×level,
      paragraph con HTML inline embebido tal cual, list con indentación de 2 espacios por nivel,
      delimiter→`---`, image→`![caption](url)`, warning→`> [!WARNING]` fusionando `title`/`message`)
      y escape los caracteres especiales de Markdown (`*`, `_`, `#`, `-`, `[`, `]`) en los tramos de
      texto plano, sin escapar el HTML inline.
- [x] 2.2 El script debe fallar explícitamente (no generar `INSERT` para esa fila) si encuentra un
      tipo de bloque no contemplado en el mapeo, en vez de omitirlo en silencio.
- [x] 2.3 Con la salida del script, escribir
      `db-scripts/helpDesk/pendientes/convertir-contenido-json-a-markdown.sql`: para cada artículo
      (siguiendo el estilo ya usado en
      `db-scripts/helpDesk/aplicados/20260907-fixtures-testing-versionado.sql`, con
      `ASCII_CHAR(13)||ASCII_CHAR(10)` para saltos de línea en el literal), un comentario SQL con el
      `CONTENIDO` JSON original de esa fila (referencia de revisión — la v1 nunca se toca, así que no
      hace falta como backup), seguido de:
      - `INSERT INTO ARTICULOS_HELPDESK_VERSIONES (COD_ARTICULO_HELPDESK, NRO_VERSION, CONTENIDO,
        ESTADO, ORIGEN_VERSION, NOTAS_VERSION, COD_USUARIO_CREADOR, FECHA_CREACION,
        FECHA_PUBLICACION) VALUES (<n>, 2, '<markdown>', 'Publicado', 'Manual', 'Correccion de
        formato: contenido migrado a Markdown (tarea JKmate #5934)', <mismo COD_USUARIO_CREADOR que
        la v1 de ese artículo>, CURRENT_DATE, CURRENT_DATE)`.
      - `UPDATE ARTICULOS_HELPDESK_VERSIONES SET ESTADO = 'Borrador' WHERE COD_ARTICULO_HELPDESK =
        <n> AND NRO_VERSION = 1` (solo `ESTADO`; `CONTENIDO` de la v1 no se toca).
      Es DML directo sobre una tabla real sin pasar por un SP (tampoco por `HD_PUBLICAR_VERSION`, que
      no completa `FECHA_PUBLICACION` ni despublica la v1) — excepción ya usada para esta misma tabla
      en el script de fixtures citado (backfill de datos de una sola vez, no lógica de negocio en
      runtime).

## 3. Aplicar el script (ejecución manual del desarrollador)

- [x] 3.1 Mostrarle `db-scripts/helpDesk/pendientes/convertir-contenido-json-a-markdown.sql` completo
      al desarrollador para que lo ejecute manualmente contra la base: `query_database` (único acceso
      a Firebird del agente) es de solo lectura (`SELECT`) — el agente no tiene forma de correr este
      `UPDATE` él mismo, ni siquiera con confirmación previa.
      Confirmado por el desarrollador (2026-09-08): lo revisa y lo ejecuta él. Queda pendiente 3.2
      hasta que confirme que ya lo aplicó.
- [x] 3.2 Cuando el desarrollador confirme que lo aplicó, mover el archivo a
      `db-scripts/helpDesk/aplicados/<AAAAMMDD>-convertir-contenido-json-a-markdown.sql` con el
      prefijo de fecha de aplicación.
      Confirmado por el desarrollador (2026-09-08): "ya corri el sql y se ven bien los articulos
      migrados". Movido a `db-scripts/helpDesk/aplicados/20260908-convertir-contenido-json-a-markdown.sql`.

## 4. Verificación manual

- [x] 4.1 Abrir en el portal (`helpDesk`), sin `?version=` en la URL (vista default), cada uno de los
      15 artículos convertidos y confirmar: se muestra la v2 (Markdown) — contenido legible
      (encabezados, párrafos, listas) sin residuos de JSON crudo; todas las imágenes y links del
      contenido original presentes; el bloque de advertencia (si el artículo tenía uno) se ve con el
      estilo `.edjs-warning`. Requiere confirmación del desarrollador (preferentemente con captura
      por artículo, o descripción explícita de lo visto) — no se marca completa sin esa confirmación.
      Confirmado por el desarrollador (2026-09-08): "se ven bien los articulos migrados" (13
      artículos: 1-5, 8-15; 6 y 7 excluidos, ver 1.1).
- [x] 4.2 Con un usuario de audiencia Dev, confirmar que `#versionSelector` ahora aparece en estos 15
      artículos con 2 opciones (v1 `Borrador`, v2 `Publicado`), y que seleccionar v2 explícitamente
      (`&version=2`) muestra el mismo contenido que la vista default. No hace falta validar el
      render de la v1 (JSON) — es la consecuencia conocida y aceptada documentada en `proposal.md`.

## 5. Testing automatizado (Playwright)

No aplica: este change no modifica código del portal ni del ABM (`helpDesk`/`articulosHelpdesk`) —
es una corrección de datos puntual sobre registros ya existentes. El comportamiento de render
Markdown/selector de versión que este change ejercita ya está cubierto por
`playwright/specs/helpDesk.spec.js` (change `help_desk/articulo-markdown-versionado`), sobre datos de
fixtures propios, no sobre los 15 artículos migrados — no hace falta un spec nuevo ni actualizar el
existente.
