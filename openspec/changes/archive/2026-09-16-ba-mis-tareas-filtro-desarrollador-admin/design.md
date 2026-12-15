## Context

`abm/misTareas` (`JK3-ADA/Forms/170421183-misTareas`) ya tiene:
- `BTN_FILTROS` (control `17042366`, tipo BUTTON) con evento `CLICK` que hace
  `$('#COLLAPSE_FILTROS').collapse('toggle')` — sin ninguna lógica de permisos.
- `COLLAPSE_FILTROS` (control `17042367`), con varios SELECT de filtro ya declarados, entre ellos
  `CONTROL_FORM_17042370` ("Desarrollador").
- `recargarTareas()` (en `170421183-FORM_SCRIPTS.js`), que ya arma el tablero llamando a
  `WebserviceJKMT.Ejecutar('GET_ASIGNACION_DESARROLLADORES', { FECHA_INICIO_D, FECHA_INICIO_H,
  IN_COD_DESARROLLADOR: codDesarrollador, IN_ORDEN_DESC })` — es decir, el webservice YA soporta
  filtrar por desarrollador vía `IN_COD_DESARROLLADOR`; no hace falta tocar el SP.
- `codDesarrollador` es un `const` de módulo (`const codDesarrollador = parseInt(_cod_desarrollador);`
  en `170421183-FORM_SCRIPTS.js`) — no se puede reasignar para cambiar el desarrollador consultado.
- Ver proposal.md - Why / What Changes para la motivación.
- El procedure `GET_ASIGNACION_DESARROLLADORES` (confirmado con `extract_ddl` contra la instancia
  `jk3-CREAR`) ya declara `IN_PRIORIDAD` e `IN_COD_ASIGNACION_JK3` como parámetros — ninguno de los
  dos se envía hoy desde `recargarTareas()`. `IN_COD_ASIGNACION_JK3` ya filtra por coincidencia exacta
  (`A.COD_ASIGNACION_JK3 = :IN_COD_ASIGNACION_JK3`), así que el filtro nuevo de "Código de tarea" no
  requiere ningún cambio de BD.
- Ninguno de los selects del panel (`CONTROL_FORM_17042368` Prioridad, `17042369` Desarrollador
  responsable, `17042370` Desarrollador, `17042371` Estado, `17042372` Tipo, `17042373` Empresa) tiene
  hoy opciones pobladas: no hay ninguna lógica de fill (ajax ni estática) en `FORM_ONLOAD.js` ni en
  `FORM_SCRIPTS.js` para ninguno de los seis.
- Fuentes de datos disponibles para cada select, verificadas contra la BD:
  - **Desarrollador** / **Desarrollador responsable**: la tabla real detrás de
    `IN_COD_DESARROLLADOR`/`IN_COD_DESARROLLADOR_RESP` es `DESARROLLADORES` (no `USUARIOS` — el
    procedure `PROC_GET_DESARROLLADORES` sí hace un `LEFT JOIN USUARIOS` para traer el `ALIAS`, de ahí
    la confusión, pero la clave de filtro sigue siendo `COD_DESARROLLADOR` de `DESARROLLADORES`). Ya
    existe un webservice `PROC_GET_DESARROLLADORES` (`COD_METODO_WEBSERVICE 1123566`, tipo
    `DATASET_PROCEDURE`) que envuelve ese procedure y devuelve `COD_DESARROLLADOR, NOMBRE, ALIAS,
    FECHA_INGRESO` ordenado por nombre — no filtra `ACTIVO`, así que la lista puede incluir
    desarrolladores inactivos (ver Risks).
  - **Tipo**: `TIPO_ASIGNACION_JK3` (`COD_TIPO_ASIGNACION_JK3`, `NOMBRE`) ya está linkeado al
    formulario (`dependencias/dependencias.json`) y ya lo consume `GET_ASIGNACION_DESARROLLADORES`
    para `NOMBRE_TIPO_ASIGNACION` — se reutiliza tal cual, sin nueva dependencia.
  - **Empresa**: se reutiliza el webservice ya existente `listar_empresas`
    (`COD_METODO_WEBSERVICE 1008491`, `SELECT * FROM PROC_GET_EMPRESAS`) — decisión confirmada con el
    desarrollador. Trae todas las empresas del sistema, no solo las que tienen tareas JK3 (hoy, en la
    práctica, solo `COD_EMPRESA = 4`, Jakemate S.A.).
  - **Prioridad**: `ASIGNACION_JK3.PRIORIDAD` es un `INTEGER` simple, sin tabla de referencia — no hay
    fuente ajax posible.
  - **Estado**: `ASIGNACION_JK3.ESTADO_ASIGNACION` es un `VARCHAR(35)` libre, sin tabla de referencia;
    el propio `GET_ASIGNACION_DESARROLLADORES` usa un `CASE` fijo con seis valores literales (`POR
    INICIAR`, `INICIADA`, `FINALIZADA`, `FINALIZA DESARROLLO`, `REABIERTO`, `ARCHIVADO`).

## Goals / Non-Goals

**Goals:**
- Ocultar `BTN_FILTROS` (y por lo tanto el acceso a `COLLAPSE_FILTROS`) para todo usuario cuyo
  `_usuario.ES_ADMIN` no sea `1`.
- Permitir que un admin dispare una recarga del tablero usando el desarrollador elegido en
  `CONTROL_FORM_17042370`, vía un botón "Buscar" nuevo dentro de `COLLAPSE_FILTROS`.
- Preseleccionar el desarrollador logueado en `CONTROL_FORM_17042370` al abrir el panel de filtros, y
  permitir traer las tareas de todos los desarrolladores cuando el admin deselecciona ese filtro y
  busca.
- Poblar dinámicamente contra la base los selects Desarrollador, Desarrollador responsable, Tipo y
  Empresa; precargar Prioridad y Estado con sus listas fijas de valores.
- Agregar los parámetros de filtro que le faltan a `GET_ASIGNACION_DESARROLLADORES`
  (`IN_COD_DESARROLLADOR_RESP`, `IN_ESTADO_ASIGNACION`, `IN_COD_TIPO_ASIGNACION_JK3`,
  `IN_COD_EMPRESA`) y empezar a enviar los dos que ya existían sin usar (`IN_PRIORIDAD`,
  `IN_COD_ASIGNACION_JK3`), este último para el nuevo filtro de código de tarea.
- Agregar un filtro nuevo de "Código de tarea" (input de texto) que busca por coincidencia exacta de
  número.
- Reubicar el botón "Buscar" al final del panel de filtros (abajo a la derecha).

**Non-Goals:**
- No se rediseña el layout general del menú de filtros más allá de poblar los selects existentes,
  agregar el input de código de tarea y reposicionar el botón Buscar.
- No se modifica ningún objeto de BD más allá de los 4 parámetros nuevos de
  `GET_ASIGNACION_DESARROLLADORES` (ver script SQL pendiente) — no hay cambios de esquema (tablas,
  índices, triggers).
- No se cambia la carga automática al abrir el formulario para usuarios no admin.

## Decisions

### 1. Cómo resolver el desarrollador a consultar sin romper `codDesarrollador`
`codDesarrollador` es `const` y se usa en varios lugares del formulario (timers, pausas, etc.) como
"el desarrollador logueado" — no conviene reasignarlo ni convertirlo en `let` global, porque otras
partes del código asumen que siempre representa a la sesión actual (ej. `GET_ASIGNACION_DESC` para
pausar tareas activas).

Decisión: introducir una variable nueva de módulo, `codDesarrolladorFiltro` (inicializada en
`codDesarrollador`), que representa el desarrollador actualmente consultado en el tablero.
`recargarTareas()` pasa a usar `codDesarrolladorFiltro` en vez de `codDesarrollador` para
`IN_COD_DESARROLLADOR`. El botón "Buscar" nuevo, en su evento `CLICK`, actualiza
`codDesarrolladorFiltro` con el valor seleccionado en `CONTROL_FORM_17042370` y llama a
`recargarTareas()`.

**Actualización (deseleccionar el filtro trae todos los desarrolladores):** el comportamiento del
evento `CLICK` de "Buscar" cambia respecto a la versión original de esta decisión. Antes: si el select
no tenía valor, `codDesarrolladorFiltro` quedaba sin cambios (conservaba el último valor). Ahora, si el
select está vacío, se asigna explícitamente un valor que representa "sin filtro". Esto es seguro
porque el propio SP ya trata `IN_COD_DESARROLLADOR IS NULL` como "sin filtro" (`(:IN_COD_DESARROLLADOR
IS NULL OR A.COD_DESARROLLADOR = :IN_COD_DESARROLLADOR)`), confirmado contra la BD — no requiere ningún
cambio de procedure. Como al abrir el formulario el select ya viene preseleccionado en `codDesarrollador`
(ver Decisión 4), este "traer todos" solo ocurre si el admin deselecciona el filtro a propósito.

**Corrección en vivo (`null` → `undefined`):** la primera implementación usó
`codDesarrolladorFiltro = valorDesarrollador ? parseInt(valorDesarrollador) : null;`. Probando contra
la instancia real, el desarrollador corrigió que el valor "sin filtro" debe ser `undefined`, nunca
`null` — aunque el SP acepta `NULL` a nivel SQL puro, la capa intermedia que arma la llamada al
webservice desde `WebserviceJKMT.Ejecutar` no acepta `null` para parámetros tipados (produce `The
input string '' was not in a correct format`); `undefined` sí se resuelve correctamente. Esto aplica
a **todos** los parámetros "sin filtro" enviados a un webservice desde JS de eventos JK3 en este
formulario (y, por lo ya visto en código existente como `FECHA_HORA_CREO: undefined` en
`PROC_INSERT_MENSAJES_ASIGNACION`, es la convención general de la plataforma, no algo puntual de este
change). Además, al migrar Desarrollador/Desarrollador responsable/Estado a `DATASET` nativo (ver
Decisión 6 actualizada), su `.val()` al quedar sin selección puede devolver `""` o el string literal
`"null"` en vez de `undefined` — se agregó el helper `limpiarValorFiltro(valor)` en
`FORM_SCRIPTS.js` para normalizar cualquiera de esos casos a `undefined` antes de armar los parámetros
del webservice.

Alternativa descartada: pasar el desarrollador como parámetro explícito a `recargarTareas(cod)` en
vez de una variable de módulo. Se descarta porque `recargarTareas()` ya se invoca sin argumentos
desde múltiples lugares (polling, tras pausar/reanudar, tras desarchivar) que deben seguir
consultando al último desarrollador filtrado, no siempre al logueado — una variable de módulo evita
tener que propagar el parámetro a cada uno de esos call sites.

### 2. Dónde resolver la visibilidad de `BTN_FILTROS`
Se agrega la condición al final de `170421183-FORM_ONLOAD.js` (evento ya existente, se edita
directo el `.js`): si `_usuario.ES_ADMIN !== 1`, ocultar `BTN_FILTROS` con
`$('#BTN_FILTROS').parent().addClass('d-none')` (mismo patrón ya usado en ese archivo para otros
controles, ej. `$("#CONTROL_FORM_17042425").parent().addClass("d-none")`). No se toca
`modificar_control` para una propiedad de visibilidad estática porque la condición depende de datos
de sesión (`_usuario`), no de una propiedad fija del control.

### 3. Botón "Buscar"
Se crea con `crear_control` (tipo BUTTON) como hijo de `COLLAPSE_FILTROS`, y un evento `CLICK` nuevo
con `crear_evento_control` que:
1. Lee el valor de `CONTROL_FORM_17042370` (`$('#CONTROL_FORM_17042370').val()`).
2. Lo parsea a entero y lo asigna a `codDesarrolladorFiltro`, o `null` si no hay valor seleccionado
   (ver actualización de la Decisión 1).
3. Lee y asigna también Prioridad, Desarrollador responsable, Estado, Tipo, Empresa y el nuevo input
   "Código de tarea" (ver Decisión 5).
4. Llama a `recargarTareas()`.

**Posición**: hoy el botón tiene `ORDEN: 10` dentro de `COLLAPSE_FILTROS`, empatado con "Fecha desde"
y antes de "Fecha hasta" (`ORDEN: 11`) — no queda al final del panel. Se reposiciona con
`modificar_control` a `ORDEN: 12` (después de "Fecha hasta"), manteniendo su `RESPONSIVE` actual
(`col-auto ms-auto`, que ya lo alinea a la derecha).

**Ampliado en vivo**: el desarrollador pidió no solo reposicionar "Buscar" sino reordenar TODOS los
controles del panel para que el conjunto tenga un orden lógico. Orden final confirmado (`ORDEN`
final entre paréntesis): contenedor de chips (`1`) → Código de tarea (`2`) → Desarrollador (`3`) →
Desarrollador responsable (`4`) → Estado (`5`) → Tipo (`6`) → Prioridad (`7`) → Empresa (`8`) →
Fecha desde (`9`) → Fecha hasta (`10`) → Buscar (`11`).

### 4. Preselección del desarrollador logueado
En `FORM_ONLOAD.js`, después de poblar `CONTROL_FORM_17042370` (ver Decisión 6), se fija su valor
inicial con `$('#CONTROL_FORM_17042370').val(codDesarrollador)` — así el select arranca mostrando al
desarrollador de la sesión actual, sin que el admin tenga que elegirlo.

### 5. Filtro nuevo "Código de tarea"
Se crea un control `INPUT_TEXT` (tipo `crear_control`) dentro de `COLLAPSE_FILTROS`, siguiendo el
mismo patrón que `INPUT_NRO_TICKET` de `misTicketsInterno` (control `170421179-17042320`): el evento
`CLICK` de "Buscar" lee su valor, lo recorta y valida con la misma regex ya usada ahí
(`/^\d+$/.test(valor)`); si es puramente numérico lo parsea a entero y lo asigna a una variable nueva
`codAsignacionFiltro` que se envía como `IN_COD_ASIGNACION_JK3` en `recargarTareas()`; si no matchea
(vacío o no numérico), se envía `undefined` (sin filtrar por código; corregido de `null` a
`undefined`, ver actualización de la Decisión 1). No se reutiliza el mecanismo de
`filtrosActivos`/`filtros:changed` de `misTicketsInterno` porque ese filtra client-side sobre datos ya
cargados, mientras que `misTareas` ya resuelve todos sus filtros server-side vía
`GET_ASIGNACION_DESARROLLADORES` — mantener un único mecanismo de filtrado (server-side) evita
duplicar lógica.

### 6. Poblar los selects ajax del panel

**Corregido en vivo** — versión original de esta decisión (llenar todo a mano vía
`WebserviceJKMT.Ejecutar` + `.html('<option>...')`, con Prioridad/Estado como listas hardcodeadas en
JS) reemplazada, a pedido del desarrollador, por el mecanismo nativo `DATASET`/`CAMPO_CLAVE_DATASET`/
`CAMPO_DESC_DATASET` del propio control SELECT AJAX vía `modificar_control` — el mismo que ya usa el
modal de alta/edición de tarea de este formulario (`selDesAEA`, `selPrioridadAEA`, `selTipoAEA`) — sin
código JS de por medio:
- `CONTROL_FORM_17042370` (Desarrollador) y `CONTROL_FORM_17042369` (Desarrollador responsable):
  `DATASET: "SELECT * FROM PROC_GET_DESARROLLADORES"` (el procedure no toma parámetros — verificado
  con `extract_ddl`/`query_database`; el modal usa `PROC_GET_DESARROLLADORES(0)` pero ese `(0)` no
  aplica a la firma real del procedure), `CAMPO_CLAVE_DATASET: COD_DESARROLLADOR`,
  `CAMPO_DESC_DATASET: NOMBRE`.
- `CONTROL_FORM_17042372` (Tipo): `DATASET: "select COD_TIPO_ASIGNACION_JK3, NOMBRE from
  TIPO_ASIGNACION_JK3"` (igual que `selTipoAEA` del modal).
- `CONTROL_FORM_17042368` (Prioridad): mismo `DATASET` literal que `selPrioridadAEA`
  (`SELECT 1 AS VALOR, 'Baja' AS NOMBRE FROM RDB$DATABASE UNION ALL ...` hasta `5, 'Crítica'`),
  `CAMPO_CLAVE_DATASET: VALOR`, `CAMPO_DESC_DATASET: NOMBRE`.
- `CONTROL_FORM_17042371` (Estado): no hay un control equivalente en el modal (no hay tabla de
  referencia) — se armó un `DATASET` literal propio con el mismo patrón `UNION ALL ... FROM
  RDB$DATABASE`, con los 6 valores que usa `GET_ASIGNACION_DESARROLLADORES` (`POR INICIAR`,
  `INICIADA`, `FINALIZADA`, `FINALIZA DESARROLLO`, `REABIERTO`, `ARCHIVADO`), `CAMPO_CLAVE_DATASET:
  VALOR`, `CAMPO_DESC_DATASET: NOMBRE`.
- `CONTROL_FORM_17042373` (Empresa): es el único que sigue con la versión original de esta decisión —
  se llena vía `WebserviceJKMT.Ejecutar('listar_empresas', {}, ...)` (`COD_EMPRESA` como value,
  `RAZON_SOCIAL` como texto) en `FORM_ONLOAD.js` (nueva dependencia linkeada con
  `linkear_webservice_formulario`, confirmación explícita previa). No se pidió migrarlo a `DATASET`
  nativo.

La dependencia `PROC_GET_DESARROLLADORES` linkeada al formulario (`linkear_webservice_formulario`)
queda igual sin uso funcional directo tras esta corrección (el `DATASET` nativo no pasa por el
mecanismo de webservices), pero no se deslinkea — no hay pedido de limpiarla y no genera ningún
efecto negativo.

**Preselección visible (`_JKSEARCH`)**: un control SELECT AJAX con `DATASET` tiene, además del
`<select>` real, un input de texto visible aparte con id `<ID>_JKSEARCH` que muestra la etiqueta
elegida — hay que setear ambos (mismo patrón que usa el modal en `verDetalleTarea()`, ej.
`$("#selDesAEA_JKSEARCH").val(...)`). La preselección del desarrollador logueado pasa a setear
`$('#CONTROL_FORM_17042370_JKSEARCH').val(_usuario.ALIAS)` junto al `.val(codDesarrollador)`.

### 7. Badges de acceso rápido y filtros persistidos en la URL

**Corregido/ampliado en vivo**, no estaba en el alcance original de este change:

- Los badges `CONTROL_FORM_17042399`/`17042401`/`17042402` ("Sin horario cargado"/"Sobre
  estimado"/"Reabiertas") no tenían ninguna lógica de filtrado implementada en ningún lado del
  formulario — eliminados con `eliminar_control`. Quedan solo `17042398` ("Mis tareas") y `17042400`
  ("Todo el equipo"), con un click handler nuevo en `FORM_ONLOAD.js` que replica/limpia la
  preselección de Desarrollador (`.val()` + `_JKSEARCH`), sin disparar `recargarTareas()`.
- Los filtros del panel se reflejan en la URL, replicando el patrón ya usado por
  `misTicketsInterno` (`actualizarURL`/`obtenerFiltrosDesdeURL`/`filtrosActivos`), con claves
  propias de tareas (`desarrollador`, `desarrolladorNombre`, `desarrolladorResp`,
  `desarrolladorRespNombre`, `prioridad`, `estado`, `tipo`, `tipoNombre`, `empresa`,
  `empresaNombre`, `codigoTarea`, `fechaDesde`, `fechaHasta`) — no se reutilizan las claves de
  tickets (`responsable`/`cliente`/etc.) porque son conceptos distintos. Los helpers
  (`actualizarURLTareas`, `obtenerFiltrosTareasDesdeURL`, `limpiarFiltrosTareasDeURL`,
  `actualizarURLDesdeFiltrosTareas`) viven en `FORM_SCRIPTS.js`; la resolución inicial de los
  filtros de módulo desde la URL ocurre ahí mismo, antes de que `FORM_ONLOAD.js` dispare el primer
  `recargarTareas()` (igual orden que `filtrosActivos` en `misTicketsInterno`).
- Validación adicional pedida explícitamente (no existe en `misTicketsInterno`, que no tiene este
  concepto de admin/no-admin): si `_usuario.ES_ADMIN !== 1` y la URL trae cualquiera de esos
  parámetros, se resetean con `limpiarFiltrosTareasDeURL()` antes de aplicarlos — un desarrollador
  normal no tiene ningún filtro disponible.

### 8. Filtro de Fecha desde/Fecha hasta — hallazgo de diseño

El rango `FECHA_INICIO_D`/`FECHA_INICIO_H` en `GET_ASIGNACION_DESARROLLADORES` solo se evaluaba
dentro de la rama `IN_TERMINADAS = 1 AND ESTADO_ASIGNACION IN ('FINALIZADA','FINALIZA
DESARROLLO')`. El panel nunca envía `IN_TERMINADAS`, así que el filtro de fecha no tenía ningún
efecto real, sin importar el valor cargado en los inputs — no era un bug de la implementación de
este change sino una limitación preexistente del procedure para este uso nuevo. Consultado con el
desarrollador: se decidió modificar el procedure para que el rango filtre por `A.FECHA_HORA_CREA`
de forma independiente del estado/`IN_TERMINADAS` (agregando la condición como un `AND` más al
mismo nivel que el resto de los filtros opcionales del `WHERE`, en vez de solo dentro de la rama de
"terminadas"). Script en
`db-scripts/misTareas/pendientes/fecha-desde-hasta-independiente-terminadas.sql`, pendiente de
confirmación/ejecución del desarrollador.

## Risks / Trade-offs

- [`_usuario.ES_ADMIN` llega mal tipado o ausente para un rol intermedio no contemplado] → tratar
  cualquier valor distinto de `1` (incluido `undefined`) como no-admin (fail-closed), tal como lo
  fija el requirement de la spec.
- [Reutilizar `codDesarrolladorFiltro` en vez de un parámetro explícito podría confundir a quien lea
  el código si no ve el comentario] → nombre explícito (`codDesarrolladorFiltro` vs
  `codDesarrollador`) y ambas declaraciones quedan juntas al inicio de `FORM_SCRIPTS.js`.
- [`PROC_GET_DESARROLLADORES` no filtra `ACTIVO = 1`] → los selects Desarrollador/Desarrollador
  responsable pueden listar desarrolladores inactivos. Aceptado por ahora (no bloquea el alcance de
  este change); si molesta en la práctica, se filtra client-side por `FECHA_INGRESO`/`ALIAS` o se pide
  agregar el filtro al procedure en un change aparte.
- [`listar_empresas` trae todas las empresas del sistema, no solo las que tienen tareas JK3] → el
  select puede mostrar opciones que nunca traen resultados. Aceptado (decisión confirmada con el
  desarrollador) para no agregar un objeto de BD nuevo solo para acotar esa lista.

## Migration Plan

Sin migración de datos. Deploy estándar: cambios de control/evento vía tools MCP +
`compilar_y_previsualizar`, sin pasos de rollback especiales (revertir es repetir el flujo con los
controles/eventos anteriores, ya versionado en JK3 como cualquier otro cambio de formulario).
