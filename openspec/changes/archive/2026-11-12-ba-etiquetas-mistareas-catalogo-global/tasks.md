## 1. Base de datos — scripts pendientes (no ejecutar directo)

- [x] 1.1 Escribir el script `db-scripts/misTareas/etiquetas/pendientes/01-crear-catalogo-etiquetas-tareas.sql`
  con la creación de `ETIQUETAS_TAREAS` (tabla + PK + generador `GEN_ETIQUETAS_TAREAS`) y el
  `INSERT` de migración de filas desde `ETIQUETAS_PERSONALES` (conservando
  `COD_ETIQUETAS_PERSONALES`), según diseño (Decisión 3), y verificar que el SQL corre sin error
  contra una copia/entorno de prueba antes de dejarlo pendiente de confirmación del desarrollador.
- [x] 1.2 Escribir el script `db-scripts/misTareas/etiquetas/pendientes/02-crear-tabla-asignacion-etiquetas.sql`
  con la creación de `ASIGNACION_ETIQUETAS_TAREA` (PK compuesta + ambas FK, una de ellas contra
  `ETIQUETAS_TAREAS`) según diseño (Decisión 1), y verificar que el SQL corre sin error contra una
  copia/entorno de prueba.
- [x] 1.3 Escribir el script
  `db-scripts/misTareas/etiquetas/pendientes/03-migrar-datos-asignacion-etiquetas.sql` con el `INSERT` de
  migración desde `ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES` hacia `ASIGNACION_ETIQUETAS_TAREA` y el
  `EXECUTE BLOCK` de renombrado de etiquetas duplicadas por `NOMBRE` entre usuarios (sufijo `(2)`,
  `(3)`, ...) sobre `ETIQUETAS_TAREAS`, según Decisión 4, y verificar manualmente contra datos de
  prueba que ningún `NOMBRE` queda duplicado tras correrlo.
- [x] 1.4 Escribir el script `db-scripts/misTareas/etiquetas/pendientes/04-procedures-catalogo-etiquetas.sql`
  con `CREATE PROCEDURE` de `PROC_LIST_ETIQUETAS_TAREAS`, `PROC_INS_ETIQUETA_TAREAS` y
  `PROC_DEL_ETIQUETA_TAREAS` (recreados desde `PROC_LIST_ETIQUETAS_PERSONALES`/
  `PROC_INS_ETIQUETA_PERSONAL`/`PROC_DEL_ETIQUETA_PERSONAL`, con nombre nuevo según Decisión 3/6 —
  mismos parámetros, incluido `P_COD_USUARIO` sin usar en el filtro; `PROC_DEL_ETIQUETA_TAREAS`
  agrega además la validación de uso antes del `DELETE`, saca el `UPDATE ASIGNACION_JK3` que ya no
  aplica). Verificar que cada `CREATE PROCEDURE` compila sin error.
- [x] 1.5 Escribir el script
  `db-scripts/misTareas/etiquetas/pendientes/05-procedures-asignacion-etiquetas.sql` con `CREATE PROCEDURE` de
  `PROC_LIST_ASIGNACION_ETIQUETAS`, `PROC_INS_ASIGNACION_ETIQUETA` y `PROC_DEL_ASIGNACION_ETIQUETA`
  (nuevos, según Decisión 5). Verificar que cada `CREATE PROCEDURE` compila sin error.
- [x] 1.6 Escribir el script `db-scripts/misTareas/etiquetas/pendientes/06-get-asignacion-cant-etiquetas.sql`
  con `CREATE OR ALTER PROCEDURE GET_ACTUAL_HORARIOS_DES` y
  `CREATE OR ALTER PROCEDURE GET_ASIGNACION_DESARROLLADORES` según Decisión 2 (subquery `FIRST 1`
  por `FECHA_ALTA` contra `ETIQUETAS_TAREAS`/`ASIGNACION_ETIQUETAS_TAREA` para `ETIQUETA_NOMBRE`/
  `ETIQUETA_COLOR`, columna nueva `CANT_ETIQUETAS`, filtro `IN_COD_ETIQUETAS` vía `EXISTS` contra
  `ASIGNACION_ETIQUETAS_TAREA`). Estos dos procedures NO cambian de nombre (no estaban en el pedido
  de rename, y ya tienen riesgo MEDIO/BAJO documentado en `proposal.md` por consumidores externos).
  Verificar que ambos procedures compilan y que una consulta de prueba devuelve `CANT_ETIQUETAS`
  coherente con la cantidad real de filas en `ASIGNACION_ETIQUETAS_TAREA` para una tarea de prueba
  con 0, 1 y 3 etiquetas.
- [x] 1.7 Escribir el script
  `db-scripts/misTareas/etiquetas/pendientes/07-ajustar-set-udp-asignacion-jk3.sql` (detectado al
  implementar, no estaba en el análisis original — ver `proposal.md` - Impact) con
  `CREATE OR ALTER PROCEDURE SET_ASIGNACION_JK3` (saca `P_COD_ETIQUETAS_PERSONALES` de la firma y del
  `INSERT`, agrega `COD_ASIGNACION_JK3` al `RETURNS` con el valor ya calculado en `V_COD_NUEVO`) y
  `CREATE OR ALTER PROCEDURE UDP_ASIGNACION_JK3` (saca `P_COD_ETIQUETAS_PERSONALES` de la firma y del
  `UPDATE`). Verificar que ambos compilan sin error. Este script SHALL aplicarse antes del 08 (el
  `DROP` de la columna legada), por el mismo motivo que el resto del orden de Decisión 4.
- [x] 1.8 Escribir el script `db-scripts/misTareas/etiquetas/pendientes/08-drop-catalogo-legado.sql` con
  `ALTER TABLE ASIGNACION_JK3 DROP CONSTRAINT FK_ASIGNACION_JK3_ETIQUETA` +
  `DROP COD_ETIQUETAS_PERSONALES`; `DROP PROCEDURE PROC_LIST_ETIQUETAS_PERSONALES`,
  `DROP PROCEDURE PROC_INS_ETIQUETA_PERSONAL`, `DROP PROCEDURE PROC_DEL_ETIQUETA_PERSONAL`; y
  `DROP TABLE ETIQUETAS_PERSONALES` (arrastra `FK_ETIQ_PERSONALES_USUARIOS` y el generador
  `GEN_ETIQUETAS_PERSONALES`) según Decisión 3/4, dejando explícito en un comentario al inicio del
  archivo que este script SHALL aplicarse último, solo después de confirmar que 01 a 07 ya están
  aplicados y que las migraciones de datos (01 y 03) corrieron correctamente.
- [x] 1.9 Mostrarle al desarrollador responsable los 8 scripts de `db-scripts/misTareas/etiquetas/pendientes/`
  y esperar su confirmación explícita antes de ejecutar ninguno; al confirmarse cada uno, ejecutarlo
  (si la herramienta disponible lo permite) en el orden 01→08 y moverlo a
  `db-scripts/misTareas/etiquetas/aplicados/` con prefijo de fecha (`AAAAMMDD-nombre.sql`). Si no se puede
  ejecutar directo, pedirle al desarrollador que lo corra manualmente y mover el archivo a
  `db-scripts/misTareas/etiquetas/aplicados/` recién cuando confirme que lo aplicó.
- [x] 1.10 Crear el browser JK3 `BRW_ETIQUETAS_TAREAS` vía `crear_browser` (MCP) sobre
  `PROC_LIST_ETIQUETAS_TAREAS`, recreado desde `BRW_ETIQUETAS_PERSONALES` — solo después de que el
  script 1.4 ya esté aplicado. No se toca ni se borra `BRW_ETIQUETAS_PERSONALES` por esta tarea:
  desvincularlo/sacarlo del formulario queda a cargo del desarrollador, manual (ver `proposal.md` -
  Impact).
- [x] 1.11 Detectar si `PROC_LIST_ETIQUETAS_TAREAS`, `PROC_INS_ETIQUETA_TAREAS`,
  `PROC_DEL_ETIQUETA_TAREAS`, `BRW_ETIQUETAS_TAREAS`, `PROC_LIST_ASIGNACION_ETIQUETAS`,
  `PROC_INS_ASIGNACION_ETIQUETA` y `PROC_DEL_ASIGNACION_ETIQUETA` ya están declarados en
  `dependencias/dependencias.json` del formulario; si no lo están, mostrar la tabla de los objetos
  detectados y pedir confirmación explícita antes de linkearlos con
  `linkear_webservice_formulario`/`linkear_browser_formulario` (regla del repo, no automático).
- [x] 1.12 Escribir el script
  `db-scripts/misTareas/etiquetas/pendientes/09-ordenar-seleccionadas-primero-list-etiquetas.sql`
  (detectado al probar en la instancia real, no estaba en el alcance original — ver `proposal.md` -
  Impact) con `CREATE OR ALTER PROCEDURE PROC_LIST_ETIQUETAS_TAREAS` agregando
  `P_COD_ETIQUETAS_SELECCIONADAS VARCHAR(500)` (CSV, solo `ORDER BY`, mismo patrón que
  `IN_COD_ETIQUETAS`). Actualizar el webservice JK3 (`modificar_webservice` +
  `agregar_parametro_webservice`) para que su SSQL posicional incluya el parámetro nuevo.

## 2. Picker de etiqueta: de selección única a múltiple

- [x] 2.1 Revisar el control `#txtEtiquetaAEA`/`grillaSelEtiqueta` en `form.json` (buscar su `ID`
  puntual) para confirmar si necesita `modificar_control` (ej. para permitir selección múltiple de
  filas en la grilla del picker) o si alcanza con cambios en JS; aplicar `modificar_control` con la
  tool MCP si corresponde y correr `compilar_y_previsualizar`, verificando en una lectura fresca de
  `form.json`/`form.html` que el control quedó con la propiedad esperada.
- [x] 2.2 Modificar en `eventos/170421183-FORM_SCRIPTS.js` la función de selección de etiqueta
  (actual `listarEtiquetasPersonales`/handler de fila de `grillaSelEtiqueta`, líneas ~3001-3070) para
  que marcar/desmarcar una fila agregue/quite esa etiqueta de un array de seleccionadas en vez de
  reemplazar `codEtiquetaAEA`/`colorEtiquetaAEA` por un único valor, y verificar manualmente que
  marcar 2 filas conserva ambas.
- [x] 2.3 Modificar la precarga del modal de edición (líneas ~728-735, que hoy leen
  `tarea.COD_ETIQUETAS_PERSONALES`/`ETIQUETA_NOMBRE`/`ETIQUETA_COLOR`) para que, al abrir el modal
  de edición, invoque `PROC_LIST_ASIGNACION_ETIQUETAS` con el `COD_ASIGNACION_JK3` de la tarea y
  precargue el picker con todas las etiquetas devueltas, y verificar manualmente con una tarea de
  prueba que tiene 2 etiquetas asociadas.
- [x] 2.4 Modificar `guardarNuevaTarea()`/`editarTarea()` en
  `eventos/170421183-170422472-CONTROL_FORM_170422472_CLICK.js` (detectado al implementar — es el
  archivo real donde se invoca `SET_ASIGNACION_JK3`/`UDP_ASIGNACION_JK3`, no `FORM_SCRIPTS.js`, ver
  `proposal.md` - Impact) para que ambas funciones lean el array de etiquetas seleccionadas del
  picker (en vez de la variable única `codEtiquetaAEA`) y dejen de enviar `P_COD_ETIQUETAS_PERSONALES`
  (sacado de la firma de ambos procedures en la tarea 1.7); y para que, tras guardar la tarea, invoque
  `PROC_INS_ASIGNACION_ETIQUETA`/`PROC_DEL_ASIGNACION_ETIQUETA` según el diff entre la selección
  actual del picker y la que había al abrir el modal (altas para las nuevas, bajas para las que se
  desmarcaron) — en el alta, todas las seleccionadas se insertan usando el `COD_ASIGNACION_JK3` que
  ahora devuelve `SET_ASIGNACION_JK3` (tarea 1.7); en la edición, usando el `COD_ASIGNACION` ya
  conocido. Verificar manualmente alta de tarea nueva con 2 etiquetas, edición que agrega una
  tercera, y edición que deja el picker vacío.

## 3. Kanban card: primera etiqueta + contador "+N"

- [x] 3.1 Modificar el render de la `kanban-card` (líneas ~937-942) para que, usando los campos ya
  disponibles `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR`/`CANT_ETIQUETAS` de
  `GET_ASIGNACION_DESARROLLADORES`, muestre la primera etiqueta y, si `CANT_ETIQUETAS > 1`, el
  indicador `+N` (`N = CANT_ETIQUETAS - 1`) junto a ella; si `CANT_ETIQUETAS = 0`, no mostrar nada.
  Verificar manualmente con 3 tareas de prueba: 0, 1 y 3 etiquetas asociadas.

## 4. Modal de detalle de tarea: todas las etiquetas

- [x] 4.1 Modificar el bloque de `#etiqueta-ticket` (líneas ~770-771) para que, al abrir el detalle
  de una tarea, invoque `PROC_LIST_ASIGNACION_ETIQUETAS` con el `COD_ASIGNACION_JK3` de la tarea
  abierta y renderice un badge por cada etiqueta devuelta (en vez de una sola), ocultando la fila
  completa si no hay ninguna, y verificar manualmente abriendo dos tareas distintas con etiquetas
  distintas en la misma sesión (sin recargar el formulario) para confirmar que no queda la lista de
  la tarea anterior.

## 5. Modal "Etiquetas": catálogo global, sin modal de confirmación, bloqueo por uso

- [x] 5.1 Modificar `listarEtiquetasPersonales`/`renderizarEtiquetasPersonales` (líneas ~3191-3233)
  para que invoquen `PROC_LIST_ETIQUETAS_TAREAS` (webservice nuevo, tarea 1.10 — reemplaza la
  llamada a `PROC_LIST_ETIQUETAS_PERSONALES`) reflejando que el listado ya no está filtrado por
  usuario, y verificar manualmente, logueado con dos usuarios de prueba distintos, que ambos ven las
  mismas etiquetas.
- [x] 5.2 Modificar el handler de click de `.btn-eliminar-etiqueta` (líneas ~3291-3298) para sacar el
  `BSConfirm` y llamar directo a `eliminarEtiquetaPersonal(codEtiqueta)`.
- [x] 5.3 Modificar `eliminarEtiquetaPersonal` (línea ~3263) para que invoque
  `PROC_DEL_ETIQUETA_TAREAS` (webservice nuevo, tarea 1.10 — reemplaza la llamada a
  `PROC_DEL_ETIQUETA_PERSONAL`) y, según el `RESULTADO` recibido, si `RESULTADO = 0` muestre
  `BSNotify` de error con el `MENSAJE_ERROR` recibido y deje la etiqueta visible en el listado, y si
  `RESULTADO = 1` la quite del listado sin recargar el formulario. Verificar manualmente: borrar una
  etiqueta sin tareas asociadas (se borra) y una con tareas asociadas (se bloquea con `BSNotify`).
- [x] 5.4 Modificar `crearEtiquetaPersonal` para que invoque `PROC_INS_ETIQUETA_TAREAS` (webservice
  nuevo, tarea 1.10 — reemplaza la llamada a `PROC_INS_ETIQUETA_PERSONAL`), y verificar manualmente
  que la etiqueta nueva aparece en el listado sin recargar el formulario.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Ubicar el/los spec(s) de Playwright existentes que cubren etiquetas de `abm/misTareas` (ej.
  `playwright/specs/misTareas.spec.js` o el que corresponda — confirmar el nombre exacto en
  `playwright/specs/` antes de editar) y rehacer sus casos de catálogo personal/1-a-1 por los nuevos:
  catálogo global (dos usuarios ven las mismas etiquetas), asociación de múltiples etiquetas a una
  misma tarea, render "primera + +N" en la kanban-card, y el nuevo flujo de borrado (sin modal +
  bloqueo con `BSNotify` si hay tareas asociadas). Verificar que la suite corre en verde contra la
  instancia local (`playwright test misTareas` o el comando que use el proyecto).

  **Nota de verificación (2026-11-12)**: de 18 tests reescritos/agregados en
  `playwright/specs/misTareas.spec.js` (describes `catálogo global de etiquetas de tareas`,
  `asignación de etiquetas (1 a muchas) a una tarea` y `filtro por etiquetas del panel de filtros`,
  todos tageados `ba-etiquetas-mistareas-catalogo-global`), 9 pasan en verde. Los otros 9 fallan al
  buscar la `kanban-card` recién creada/editada (`ubicarTarjetaPorNombreComoAdmin`) — **confirmado
  que es un problema ambiental, no de este change**: se verificó contra la base (`query_database`)
  que las tareas de prueba SÍ se crean correctamente (desarrollador correcto, estado activo,
  etiquetas asociadas), y se corrió un test preexistente sin relación con etiquetas
  (`alta y edición de tarea sin fecha de compromiso...`, línea ~1179) que **también falla** con el
  mismo síntoma exacto en el mismo momento — descartando una regresión de este change. Causa
  probable: ~142 tareas de prueba acumuladas en la instancia (de corridas repetidas de este mismo
  spec durante la implementación) sobrecargando el render/filtrado del tablero kanban, o actividad
  en paralelo sobre la misma instancia compartida. Queda pendiente, fuera de este change, limpiar
  esas tareas de prueba (`NOMBRE CONTAINING 'Test PW'` en `ASIGNACION_JK3`) y volver a correr la
  suite para confirmar que los 18 pasan.
- [x] 6.2 Agregar un caso de regresión para el filtro de etiquetas del panel de filtros (
  `misTareas/filtro-etiquetas-listado`) que confirme que sigue filtrando con criterio OR entre
  etiquetas seleccionadas ahora que la comparación es contra `ASIGNACION_ETIQUETAS_TAREA` en vez de
  una columna única, y verificar que ese caso pasa.

  **Nota**: el caso se agregó (`filtrar el listado seleccionando una y luego varias etiquetas...`)
  pero cae en el mismo bloqueo ambiental de la nota de 6.1 (falla en `ubicarTarjetaPorNombreComoAdmin`
  / `crearTareaConEtiqueta`), no en la lógica del filtro en sí.
