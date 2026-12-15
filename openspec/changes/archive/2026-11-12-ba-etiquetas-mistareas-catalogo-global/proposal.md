**Tarea JKmate:** #6773 -- Reestructurar etiquetas de misTareas: catalogo global, relacion 1-a-muchas y validacion de borrado

## Why

Hoy las etiquetas de `abm/misTareas` son "personales" (una por usuario, tabla `ETIQUETAS_PERSONALES`
con `COD_USUARIO`) y de relación 1-a-1 con la tarea (columna única `COD_ETIQUETAS_PERSONALES` en
`ASIGNACION_JK3`). Esto impide que dos desarrolladores compartan la misma etiqueta y que una tarea
tenga más de una etiqueta a la vez, y el borrado de una etiqueta hoy no avisa si tiene tareas
asociadas (las deja huérfanas en silencio vía `ON DELETE SET NULL`). Se pide convertir el catálogo en
global y la relación en 1-a-muchas, simplificar el flujo de borrado (sin modal, con bloqueo explícito
si hay tareas asociadas) y ajustar el Kanban para mostrar varias etiquetas por tarea sin romper el
layout de la card.

## What Changes

- El catálogo de etiquetas pasa de "personal" (por `COD_USUARIO`) a **GLOBAL**: todos los usuarios ven
  y pueden usar las mismas etiquetas. **BREAKING**: dejan de filtrar por `P_COD_USUARIO` y, para sacar
  "PERSONAL(ES)" del nombre (ya no tiene sentido en un catálogo global), se **recrean** (DROP + CREATE,
  no `CREATE OR ALTER`) como `ETIQUETAS_TAREAS` (tabla, antes `ETIQUETAS_PERSONALES`),
  `GEN_ETIQUETAS_TAREAS` (generador), `PROC_LIST_ETIQUETAS_TAREAS`/`PROC_INS_ETIQUETA_TAREAS`/
  `PROC_DEL_ETIQUETA_TAREAS` (antes `PROC_LIST_ETIQUETAS_PERSONALES`/`PROC_INS_ETIQUETA_PERSONAL`/
  `PROC_DEL_ETIQUETA_PERSONAL`) y `BRW_ETIQUETAS_TAREAS` (antes `BRW_ETIQUETAS_PERSONALES`), migrando
  los datos existentes a la tabla nueva. La columna PK/FK `COD_ETIQUETAS_PERSONALES` **no** cambia de
  nombre (ver Decisión 3 de `design.md`).
- La relación etiqueta-tarea pasa de 1-a-1 (columna `ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES`) a
  **1-a-muchas**, vía una tabla puente nueva N a N, `ASIGNACION_ETIQUETAS_TAREA` (nombre elegido para
  no colisionar con `ETIQUETAS_TAREAS`, el catálogo recreado más arriba). **BREAKING**: se elimina la
  columna `COD_ETIQUETAS_PERSONALES` de `ASIGNACION_JK3` y su FK `FK_ASIGNACION_JK3_ETIQUETA`.
- El picker de etiqueta en el modal de alta/edición de tarea pasa de selección única a selección
  múltiple.
- En el Kanban, la card de cada tarea muestra solo la PRIMERA etiqueta asociada + un indicador "+N"
  con la cantidad de etiquetas restantes (si tiene más de una).
- Se elimina el modal de confirmación (`BSConfirm`) al hacer click en "eliminar" sobre una etiqueta.
- Se agrega una validación antes de borrar una etiqueta: si tiene alguna tarea asociada, se bloquea el
  borrado y se muestra un `BSNotify` de error; si no tiene ninguna, se borra directo (sin modal).
- Migración de datos: etiquetas duplicadas por `NOMBRE` entre distintos usuarios se mantienen todas
  (no se fusionan), renombrando duplicados con sufijo `(2)`, `(3)`, etc. según orden de aparición.
- Se rehace la suite de tests E2E existente de etiquetas (`playwright/specs/misTareas.spec.js` o el
  spec que corresponda) para cubrir catálogo global, relación 1-a-muchas, render "primera + +N" en
  Kanban y el nuevo flujo de borrado.

## Capabilities

### New Capabilities

(ninguna — este change reestructura el comportamiento de capabilities ya existentes, no introduce un
concepto de negocio nuevo)

### Modified Capabilities

- `misTareas/etiquetas-personales-usuario`: el catálogo deja de ser personal (filtrado por
  `COD_USUARIO`) y pasa a ser global; se elimina el modal de confirmación al borrar; se agrega
  bloqueo con `BSNotify` si la etiqueta tiene tareas asociadas (ya no se limpian en silencio); el
  render de la etiqueta en la `kanban-card` pasa a mostrar la primera + contador `+N` en vez de una
  sola.
- `misTareas/asignacion-etiquetas-tarea`: el picker del modal de alta/edición de tarea pasa de
  selección única a selección múltiple; la persistencia deja de escribir una columna en
  `ASIGNACION_JK3` y pasa a administrar filas de la tabla puente nueva.
- `misTareas/etiquetas-en-listados-tarea`: `GET_ACTUAL_HORARIOS_DES` y
  `GET_ASIGNACION_DESARROLLADORES` dejan de devolver una sola etiqueta por tarea (`ETIQUETA_NOMBRE`/
  `ETIQUETA_COLOR`/`COD_ETIQUETAS_PERSONALES`) y pasan a devolver la primera etiqueta asociada más la
  cantidad total, para soportar el render "primera + +N".
- `misTareas/filtro-etiquetas-listado`: el filtro por etiqueta(s) del panel de filtros deja de
  compararse contra una columna única (`ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES`) y pasa a evaluar la
  tabla puente nueva (una tarea matchea si CUALQUIERA de sus etiquetas asociadas está entre las
  seleccionadas); el catálogo que alimenta el selector múltiple deja de filtrarse por usuario.

## Impact

- **Formulario**: `JK3-ADA/Forms/170421183-misTareas/`.
- **Código/eventos**: `eventos/170421183-FORM_SCRIPTS.js` — funciones `abrirModalEtiquetas`,
  `listarEtiquetasPersonales`, `renderizarEtiquetasPersonales`, `crearEtiquetaPersonal`,
  `eliminarEtiquetaPersonal`, el handler `click` de `.btn-eliminar-etiqueta` (líneas ~3191-3299), el
  picker de selección de etiqueta del modal de tarea (`#txtEtiquetaAEA`/`grillaSelEtiqueta`, función
  `inicializarGrillaSelEtiqueta`/equivalente, líneas ~3001-3070), el render de la etiqueta en la
  `kanban-card` (líneas ~937-942) y en el modal de detalle (`#etiqueta-ticket`, líneas ~728-735 y
  ~770-771).
- **Código/eventos (detectado al implementar, no visto en el análisis original)**:
  `eventos/170421183-170422472-CONTROL_FORM_170422472_CLICK.js` — funciones `guardarNuevaTarea()` y
  `editarTarea()`, que son las que efectivamente invocan `SET_ASIGNACION_JK3`/`UDP_ASIGNACION_JK3` al
  guardar el alta/edición de una tarea (la persistencia real de la etiqueta vive acá, no en
  `FORM_SCRIPTS.js`). Ambas funciones leen hoy `codEtiquetaAEA` (una sola etiqueta) y lo envían como
  `P_COD_ETIQUETAS_PERSONALES`; pasan a leer el array de etiquetas seleccionadas en el picker y, tras
  el guardado exitoso, invocar `PROC_INS_ASIGNACION_ETIQUETA`/`PROC_DEL_ASIGNACION_ETIQUETA` según el
  diff correspondiente (alta: todas las seleccionadas; edición: diff contra la precarga, usando
  `COD_ASIGNACION`/`COD_ASIGNACION_JK3` ya conocido).
- **`PROC_LIST_ETIQUETAS_TAREAS` — parámetro de orden** (detectado al probar en la instancia real,
  no estaba en el alcance original): la grilla del picker no pagina pero sí tiene buscador/scroll,
  y una etiqueta ya asignada podía quedar fuera de la vista inicial sin notarse que está
  seleccionada. A pedido del desarrollador, el orden "seleccionadas primero" se resuelve en el
  propio proc (no ordenando en JS): se agrega `P_COD_ETIQUETAS_SELECCIONADAS VARCHAR(500)` (CSV,
  mismo patrón que `IN_COD_ETIQUETAS` de `GET_ASIGNACION_DESARROLLADORES`), usado solo para
  `ORDER BY`, nunca para filtrar. El JS marca además visualmente cada fila ya seleccionada
  agregándole la clase `selected` al `<tr>` (el estado de selección de la grilla ES esa clase en el
  DOM, confirmado por el desarrollador — no hay un método de la plataforma para "preseleccionar").
- **Procedures `SET_ASIGNACION_JK3`/`UDP_ASIGNACION_JK3`** (detectados al implementar, no estaban en
  el alcance original): ambos escriben hoy `P_COD_ETIQUETAS_PERSONALES` directo en la columna
  `ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES` que este change elimina (ver Decisión 4 de `design.md`).
  Se les saca ese parámetro de la firma (a diferencia de `P_COD_USUARIO` en el catálogo recreado —
  Decisión 6 — este no tiene ningún consumidor que lo siga necesitando). Además, `SET_ASIGNACION_JK3`
  (alta) no devuelve hoy `COD_ASIGNACION_JK3` en su `RETURNS` (solo `RESULTADO, MENSAJE`) — se le
  agrega esa columna (ya calculada internamente como `V_COD_NUEVO`) para que `guardarNuevaTarea()`
  pueda asociar las etiquetas seleccionadas a la tarea recién creada.
- **Tools MCP para el cambio estructural**: ninguna — el formulario `misTareas` no cambia su
  estructura de controles/columnas de grilla para este change (el picker ya existe; pasa de single a
  multi-select vía JS/propiedades del control existente, a confirmar en diseño si requiere
  `modificar_control`).
- **Cambios de BD** (quedan como script SQL en `db-scripts/misTareas/etiquetas/pendientes/`, no se ejecutan
  directo):
  - Catálogo recreado (DROP + CREATE, no `ALTER`): tabla `ETIQUETAS_TAREAS` (antes
    `ETIQUETAS_PERSONALES`, ya sin `COD_USUARIO` ni la FK `FK_ETIQ_PERSONALES_USUARIOS` hacia
    `USUARIOS`) y generador `GEN_ETIQUETAS_TAREAS` (antes `GEN_ETIQUETAS_PERSONALES`), migrando las
    filas existentes (conservando el valor de `COD_ETIQUETAS_PERSONALES` de cada una) antes de borrar
    la tabla vieja.
  - Tabla puente nueva N a N tarea-etiqueta: `ASIGNACION_ETIQUETAS_TAREA` (ver Decisión 1 de
    `design.md` — nombre elegido para no colisionar con el catálogo renombrado).
  - `ALTER TABLE ASIGNACION_JK3 DROP COD_ETIQUETAS_PERSONALES` (y su FK
    `FK_ASIGNACION_JK3_ETIQUETA`, `ON DELETE SET NULL`) una vez migrados los datos a la tabla puente.
  - Script de migración de datos: por cada etiqueta existente, insertar la fila correspondiente en la
    tabla puente a partir de `ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES`, y renombrar duplicados por
    `NOMBRE` entre usuarios distintos con sufijo `(2)`, `(3)`, etc.
  - Catálogo recreado: `PROC_LIST_ETIQUETAS_TAREAS` (antes `PROC_LIST_ETIQUETAS_PERSONALES`, sin el
    filtro `WHERE EP.COD_USUARIO = :P_COD_USUARIO`), `PROC_INS_ETIQUETA_TAREAS` (antes
    `PROC_INS_ETIQUETA_PERSONAL`) y `PROC_DEL_ETIQUETA_TAREAS` (antes `PROC_DEL_ETIQUETA_PERSONAL`,
    agrega la validación de tareas asociadas vía la tabla puente antes del `DELETE`, devolviendo
    `RESULTADO = 0` + `MENSAJE_ERROR` si tiene alguna).
  - Procedures nuevos para asociar/desasociar una etiqueta de una tarea:
    `PROC_LIST_ASIGNACION_ETIQUETAS`/`PROC_INS_ASIGNACION_ETIQUETA`/`PROC_DEL_ASIGNACION_ETIQUETA`
    (alta/baja/listado de filas en la tabla puente).
  - `CREATE OR ALTER PROCEDURE GET_ACTUAL_HORARIOS_DES` y
    `CREATE OR ALTER PROCEDURE GET_ASIGNACION_DESARROLLADORES` — reemplazar el `LEFT JOIN` directo
    contra `ETIQUETAS_TAREAS` por `COD_ETIQUETAS_PERSONALES` con una subconsulta correlacionada
    contra la tabla puente que traiga la primera etiqueta (nombre/color) y el conteo total.
  - Catálogo recreado: browser/webservice `BRW_ETIQUETAS_TAREAS` (antes `BRW_ETIQUETAS_PERSONALES`),
    objeto JK3 nuevo vía MCP (`crear_browser`) sobre `PROC_LIST_ETIQUETAS_TAREAS`, sin el filtro por
    `P_COD_USUARIO`.
- **Dependencias en `dependencias.json`**: los procedures nuevos de asociar/desasociar etiqueta-tarea
  y el catálogo recreado (`PROC_LIST_ETIQUETAS_TAREAS`, `PROC_INS_ETIQUETA_TAREAS`,
  `PROC_DEL_ETIQUETA_TAREAS`, `BRW_ETIQUETAS_TAREAS`, `PROC_LIST_ASIGNACION_ETIQUETAS`,
  `PROC_INS_ASIGNACION_ETIQUETA`, `PROC_DEL_ASIGNACION_ETIQUETA`) deberán linkearse como
  webservices/browser nuevos del formulario antes de usarse desde JS — se muestra tabla y se pide
  confirmación antes de linkear, por regla del repo. Desvincular y sacar del formulario los objetos
  viejos (`PROC_LIST_ETIQUETAS_PERSONALES`, `PROC_INS_ETIQUETA_PERSONAL`,
  `PROC_DEL_ETIQUETA_PERSONAL`, `BRW_ETIQUETAS_PERSONALES`) queda a cargo del desarrollador, manual,
  fuera de este change.
- **Tests**: suite E2E de etiquetas en `playwright/` (archivo exacto a confirmar al implementar).

### Consumidores externos detectados (`JKMT_DONDE_SE_USA`)

Los siguientes procedures que este change modifica ya son consumidos por formularios distintos de
`misTareas` — evidencia de texto (`CONTAINING`), no dependencia estructural garantizada, pero a tener
en cuenta en diseño/implementación:

- **`GET_ASIGNACION_DESARROLLADORES`** (riesgo **BAJO** — se decidió en diseño mantener
  `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR`/`COD_ETIQUETAS_PERSONALES` con su mismo significado de "una
  etiqueta" -- ahora la primera por fecha de asociación -- y solo AGREGAR una columna nueva
  `CANT_ETIQUETAS`, sin quitar ni renombrar nada existente): usado también por
  `abm/agendaEventoTickets` (FORM_SCRIPTS), `abm/control_horarios_desarrolladores` (FORM_SCRIPTS) y
  `abm/detalleTicketInterno` (FORM_ONLOAD) — ninguno de los tres queda afectado por una columna
  agregada al final.
- **`GET_ACTUAL_HORARIOS_DES`** (riesgo **BAJO**, mismo motivo): usado también por
  `abm/control_horarios_desarrolladores` (FORM_SCRIPTS) — sin impacto.
- **`PROC_LIST_ETIQUETAS_PERSONALES`** (se recrea como `PROC_LIST_ETIQUETAS_TAREAS` — riesgo **BAJO**
  para el único consumidor existente: se saca el filtro `WHERE EP.COD_USUARIO`, sin cambiar
  parámetros ni columnas de salida, pero al recrearse con nombre nuevo el consumidor debe actualizar
  la llamada): únicamente usado por `abm/misTareas` (`selEtiquetaAEA`, `FORM_ONLOAD`/`FORM_SCRIPTS`)
  — sin impacto en formularios externos, pero el propio `misTareas` SHALL actualizar la llamada al
  nombre nuevo.
- **`PROC_DEL_ETIQUETA_PERSONAL`** (se recrea como `PROC_DEL_ETIQUETA_TAREAS` — riesgo **MEDIO**:
  cambia lógica interna, misma firma de parámetros/salida, puede devolver `RESULTADO = 0` en un caso
  donde antes siempre borraba, y además cambia de nombre): únicamente usado por `abm/misTareas`
  (FORM_SCRIPTS) — sin impacto en formularios externos, pero `misTareas` SHALL actualizar la llamada.
- **`BRW_ETIQUETAS_PERSONALES`** (se recrea como `BRW_ETIQUETAS_TAREAS` — riesgo **BAJO**, mismo
  motivo que `PROC_LIST_ETIQUETAS_PERSONALES`): únicamente usado por `abm/misTareas`
  (FORM_SCRIPTS) — sin impacto en formularios externos, pero `misTareas` SHALL actualizar la
  referencia.
