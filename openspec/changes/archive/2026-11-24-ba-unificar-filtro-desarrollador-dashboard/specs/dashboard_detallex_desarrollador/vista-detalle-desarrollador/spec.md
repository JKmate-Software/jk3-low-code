## MODIFIED Requirements

### Requirement: Encabezado y selector de desarrollador
El formulario `abm/dashboardDetallexDesarrollador` SHALL mostrar un breadcrumb y el título
"Dashboard Detalle Por Desarrollador" siguiendo el mismo patrón visual que el resto de los ABM. El
formulario SHALL incluir un combo `COMBO_DESARROLLADOR` pegado a la derecha, a la altura
del título, que SOLO SHALL renderizarse (sin ocupar espacio en el layout) cuando
`_usuario.ES_ADMIN = 1`. Cuando el combo se renderiza, SHALL poblarse con el listado real de
desarrolladores, SHALL quedar preseleccionado por defecto el desarrollador correspondiente al
usuario actual de la sesión, y su `value` (`CAMPO_CLAVE_DATASET`) SHALL ser el `COD_DESARROLLADOR`
del item, no el `COD_USUARIO`.

#### Scenario: Usuario admin ve el combo de desarrollador
- **WHEN** un usuario con `_usuario.ES_ADMIN = 1` abre el formulario
- **THEN** el combo `COMBO_DESARROLLADOR` se muestra pegado a la derecha, a la altura del
  título, poblado con el listado de desarrolladores, y con el desarrollador del usuario actual
  preseleccionado

#### Scenario: Usuario no admin no ve el combo
- **WHEN** un usuario con `_usuario.ES_ADMIN = 0` abre el formulario
- **THEN** el combo `COMBO_DESARROLLADOR` no se renderiza y no ocupa espacio en el layout

#### Scenario: Cambio de selección en el combo actualiza las stat cards
- **WHEN** un usuario admin selecciona otro desarrollador en `COMBO_DESARROLLADOR`
- **THEN** se dispara una llamada a `WebserviceJKMT.Ejecutar()` con el `cod_desarrollador` elegido
  (valor `COD_DESARROLLADOR` del item seleccionado) y las stat cards de
  `HTMLBOX_STAT_CARDS_RESUMEN` se repintan con los datos devueltos para ese desarrollador

### Requirement: Stat cards de resumen
El formulario SHALL mostrar 5 stat cards con el estilo estándar del sistema —"Tickets atendidos"
(esta semana), "Tareas del backlog cerradas" (esta semana), "Tiempo de ciclo", "Reaperturas (30
días)" y "Horas cargadas" (horas trabajadas / horas esperadas)— con los valores reales del
desarrollador seleccionado, obtenidos invocando el webservice del stored procedure
`PROC_GET_RESUMEN_DASH_X_DES` (recibe `cod_desarrollador` como parámetro). Las horas
mostradas (de tickets y de tareas) SHALL calcularse únicamente en base a los registros de agenda
del desarrollador, nunca de otro campo de horas. Cada stat card SHALL mostrarse con un color propio
según lo que representa (no todas con el mismo color).

#### Scenario: Carga inicial del formulario
- **WHEN** el formulario termina de cargar
- **THEN** se invoca `WebserviceJKMT.Ejecutar()` sobre el webservice `PROC_GET_RESUMEN_DASH_X_DES`
  con el `cod_desarrollador` preseleccionado, y las 5 stat cards se pintan con los valores
  reales devueltos, cada una con su color distintivo

#### Scenario: Horas cargadas calculadas desde la agenda
- **WHEN** el stored procedure `PROC_GET_RESUMEN_DASH_X_DES` calcula la stat card "Horas cargadas"
  para un desarrollador
- **THEN** el cálculo usa únicamente los registros de agenda de tickets y de tareas de ese
  desarrollador, sin leer ningún otro campo de horas

### Requirement: Panel "En que se fue el tiempo"
El formulario SHALL mostrar, en una columna `col-md-5`, un panel titulado "En que se fue el tiempo"
con el texto auxiliar "por tipo de tarea, últimos 30 días" y una lista de detalle con una fila por
categoría, con los valores reales del desarrollador seleccionado por tipo de tarea
(`TIPO_ASIGNACION_JK3`), obtenidos invocando `WebserviceJKMT.Ejecutar()` sobre el webservice
`PROC_GET_TIPOS_TAREA_DASH_X_DES` (recibe `P_COD_DESARROLLADOR` como parámetro). El
procedure SHALL devolver una fila por cada tipo de tarea existente en `TIPO_ASIGNACION_JK3`,
incluyendo los que no tengan horas cargadas para ese desarrollador en los últimos 30 días (horas =
0 en ese caso). El porcentaje de cada categoría SHALL calcularse en el cliente (JavaScript), en
base a las horas devueltas por el procedure, nunca hardcodeado ni precalculado en el servidor. Al
cambiar el desarrollador seleccionado en `COMBO_DESARROLLADOR`, el panel SHALL recalcularse con los
datos reales de ese desarrollador. El control `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` SHALL tener la
clase Bootstrap `pt-2` aplicada.

Cada fila de detalle SHALL mostrar, en una misma línea, el nombre del tipo de tarea a la izquierda
y, a la derecha, las horas en negrita seguidas del porcentaje en texto gris (clase `text-muted`).
Debajo de esa línea, cada fila SHALL mostrar una barra de progreso horizontal individual — propia
de esa categoría, no segmentada ni compartida con las demás filas — rellena hasta el porcentaje
calculado para esa categoría, en el color propio de ese tipo de tarea (`COLORES_TIPO_TAREA` /
`COLOR_TIPO_TAREA_FALLBACK`). El panel SHALL NOT mostrar ninguna barra horizontal segmentada
compartida entre categorías por encima de la lista de detalle.

#### Scenario: Render del detalle de tiempo por categoría
- **WHEN** el formulario termina de cargar
- **THEN** se invoca `WebserviceJKMT.Ejecutar()` sobre el webservice `PROC_GET_TIPOS_TAREA_DASH_X_DES`
  con el `P_COD_DESARROLLADOR` preseleccionado, y el panel "En que se fue el tiempo" muestra, para
  cada tipo de tarea de `TIPO_ASIGNACION_JK3`, una fila con el nombre a la izquierda, horas en
  negrita y porcentaje en gris a la derecha en la misma línea, y debajo una barra de progreso
  individual rellena hasta ese porcentaje en el color propio de la categoría

#### Scenario: Tipo de tarea sin horas cargadas igual aparece
- **WHEN** el stored procedure `PROC_GET_TIPOS_TAREA_DASH_X_DES` calcula las horas por tipo de
  tarea para un desarrollador que no tiene horas cargadas en un tipo determinado (por ejemplo
  "UX/UI") en los últimos 30 días
- **THEN** ese tipo de tarea igual aparece en la respuesta del procedure y en el panel, con 0 horas,
  0% y su barra de progreso individual vacía

#### Scenario: Cambio de desarrollador recalcula el panel
- **WHEN** el usuario (con `_usuario.ES_ADMIN = 1`) cambia el valor de `COMBO_DESARROLLADOR`
- **THEN** el panel "En que se fue el tiempo" vuelve a invocar `WebserviceJKMT.Ejecutar()` sobre
  `PROC_GET_TIPOS_TAREA_DASH_X_DES` y repinta cada fila (nombre, horas, porcentaje y barra de
  progreso individual) con los valores reales del desarrollador recién seleccionado

#### Scenario: Cada tipo de tarea tiene un color propio
- **WHEN** el panel "En que se fue el tiempo" se renderiza con más de un tipo de tarea con horas
  cargadas
- **THEN** la barra de progreso individual de cada fila usa un color distinto por tipo de tarea, sin
  repetirse entre las categorías visibles simultáneamente

### Requirement: Panel "Tickets donde es responsable"
El formulario SHALL mostrar un panel titulado "Tickets donde es responsable" con el texto auxiliar
"X abiertos hoy", y, en su cuerpo, los valores reales del desarrollador seleccionado para "Esperan
su respuesta", "Con tarea en curso", "Esperan al cliente" y "Tiempo promedio de primera respuesta"
(este último con comparativo contra el promedio histórico del desarrollador), obtenidos invocando
`WebserviceJKMT.Ejecutar()` sobre el webservice `PROC_GET_TICK_RESP_DASH_X_DES` (recibe
`cod_desarrollador` como parámetro). Al cambiar el desarrollador seleccionado en
`COMBO_DESARROLLADOR`, el panel SHALL recalcularse con los datos reales de ese desarrollador.

Las 3 stat-cards de este panel ("Esperan su respuesta", "Con tarea en curso", "Esperan al cliente")
SHALL obtener su color mediante `data-stat-metrica` + `COLORES_METRICA_STATCARD` /
`aplicarColoresStatCardsDesdeDataAttrs()` (mismo mecanismo centralizado que las stat-cards de
`HTMLBOX_STAT_CARDS_RESUMEN`), en vez de un estilo `border-top` inline.

#### Scenario: Render del panel de tickets responsable
- **WHEN** el formulario termina de cargar
- **THEN** se invoca `WebserviceJKMT.Ejecutar()` sobre el webservice `PROC_GET_TICK_RESP_DASH_X_DES`
  con el `cod_desarrollador` preseleccionado, y el panel "Tickets donde es responsable"
  muestra los 4 indicadores (abiertos hoy, esperan su respuesta, con tarea en curso, esperan al
  cliente, tiempo promedio de primera respuesta y su comparativo) con los valores reales devueltos

#### Scenario: Cambio de desarrollador recalcula el panel
- **WHEN** el usuario (con `_usuario.ES_ADMIN = 1`) cambia el valor de `COMBO_DESARROLLADOR`
- **THEN** el panel "Tickets donde es responsable" vuelve a invocar `WebserviceJKMT.Ejecutar()` sobre
  `PROC_GET_TICK_RESP_DASH_X_DES` y repinta sus indicadores con los valores reales del desarrollador
  recién seleccionado

#### Scenario: Color de las stat-cards vía mecanismo centralizado
- **WHEN** el panel "Tickets donde es responsable" se renderiza
- **THEN** cada una de sus 3 stat-cards obtiene su color mediante `data-stat-metrica` +
  `aplicarColoresStatCardsDesdeDataAttrs()`, sin ningún `style="border-top: ..."` inline en el HTML

### Requirement: Panel "Sus tareas del backlog"
El formulario SHALL mostrar un panel titulado "Sus tareas del backlog" con el texto auxiliar
"`N` tareas - límite de 4 en curso", donde `N` es la cantidad real de asignaciones del desarrollador
seleccionado como responsable que NO estén en estado `FINALIZADA` ni `FINALIZA DESARROLLO`
(obtenida del mismo `PROC_GET_BACKLOG_DASH_X_DES`, columna `TOTAL_TAREAS`); "límite de 4 en curso"
sigue siendo un valor de ejemplo, fuera de alcance. El panel muestra además 3 stat-cards con los
valores reales del desarrollador seleccionado para los estados "Pendiente por iniciar", "Iniciado"
y "Reabierta" (este último contando asignaciones con `ESTADO_ASIGNACION = 'REABIERTO'`), obtenidos
invocando `WebserviceJKMT.Ejecutar()` sobre el webservice del stored procedure
`PROC_GET_BACKLOG_DASH_X_DES` (recibe `cod_desarrollador` como parámetro). Las 3 stat-cards y `N`
cuentan TODAS las asignaciones del desarrollador como responsable en el estado correspondiente,
tengan o no un ticket asociado (`NRO_TICKET`) — una tarea de backlog ligada a un ticket sigue
contando como backlog. Mientras el webservice todavía no respondió, o no hay dato para un estado
puntual, el valor mostrado para ese estado (o para `N`) SHALL ser `"-"`, nunca un número ficticio.
Al cambiar el desarrollador seleccionado en `COMBO_DESARROLLADOR`, el panel SHALL recalcularse con
los datos reales de ese desarrollador.

El `<span>` auxiliar del panel SHALL usar la clase Bootstrap `my-2` (no `mb-3`), y el `<p>` de título
de cada una de las 3 stat-cards SHALL usar la clase Bootstrap `my-2` (no `mb-1`).

Las 3 stat-cards SHALL obtener su color mediante `data-stat-metrica` + `COLORES_METRICA_STATCARD` /
`aplicarColoresStatCardsDesdeDataAttrs()` (mismo mecanismo centralizado que las stat-cards de
`HTMLBOX_STAT_CARDS_RESUMEN` y del panel "Tickets donde es responsable"), en vez de un estilo
`border-top` inline.

El link "Ver en el tablero de tareas" SHALL mostrar `<div class="icon-corner-down-right"></div>`
inmediatamente antes del texto, sin la flecha `->`, y ambos SHALL quedar siempre en la misma línea
(el link usa `d-inline-flex align-items-center`, no depende de que el ícono entre por casualidad en
el ancho disponible). El último `<div>` del componente (el que envuelve ese link) SHALL NOT tener
`border-top`.

#### Scenario: Render del panel de tareas del backlog
- **WHEN** el formulario termina de cargar
- **THEN** se invoca `WebserviceJKMT.Ejecutar()` sobre el webservice de `PROC_GET_BACKLOG_DASH_X_DES`
  con el `cod_desarrollador` preseleccionado, y el panel "Sus tareas del backlog" muestra los
  valores reales devueltos para "Pendiente por iniciar", "Iniciado" y "Reabierta", y el texto
  auxiliar muestra `TOTAL_TAREAS` real seguido de "tareas - límite de 4 en curso"

#### Scenario: Una tarea ligada a un ticket sigue contando como backlog
- **WHEN** el desarrollador seleccionado tiene asignaciones en `INICIADA` tanto con `NRO_TICKET`
  nulo como con `NRO_TICKET` no nulo
- **THEN** la stat-card "Iniciado" (y `TOTAL_TAREAS`) cuentan todas esas asignaciones, sin excluir
  las que tienen un ticket asociado

#### Scenario: Sin dato todavía, se muestra guion
- **WHEN** el webservice de `PROC_GET_BACKLOG_DASH_X_DES` todavía no respondió, o no devuelve valor
  para alguno de los 3 estados o para `TOTAL_TAREAS`
- **THEN** la stat-card (o el texto auxiliar) correspondiente muestra `"-"`, nunca un número
  hardcodeado

#### Scenario: Cambio de desarrollador recalcula el panel
- **WHEN** el usuario (con `_usuario.ES_ADMIN = 1`) cambia el valor de `COMBO_DESARROLLADOR`
- **THEN** el panel "Sus tareas del backlog" vuelve a invocar `WebserviceJKMT.Ejecutar()` sobre
  `PROC_GET_BACKLOG_DASH_X_DES` y repinta las 3 stat-cards y el texto auxiliar (`TOTAL_TAREAS`) con
  los valores reales del desarrollador recién seleccionado

#### Scenario: Color de las stat-cards vía mecanismo centralizado
- **WHEN** el panel "Sus tareas del backlog" se renderiza
- **THEN** cada una de sus 3 stat-cards obtiene su color mediante `data-stat-metrica` +
  `aplicarColoresStatCardsDesdeDataAttrs()`, sin ningún `style="border-top: ..."` inline en el HTML

#### Scenario: Icono antes del link al tablero, en la misma línea que el texto, sin border-top en el contenedor
- **WHEN** el panel "Sus tareas del backlog" se renderiza
- **THEN** el link al tablero de tareas muestra `<div class="icon-corner-down-right"></div>`
  inmediatamente antes del texto (ya no la flecha `->`), ambos en la misma línea, y el `<div>` que
  lo envuelve no tiene `border-top`

### Requirement: Panel "Cumplimiento"
El formulario SHALL mostrar un panel titulado "Cumplimiento", sin ningún `SELECT` de rango de
periodo, con padding interno visible (sin contenido pegado a los bordes del panel). El panel SHALL
mostrar 3 estadísticas, obtenidas invocando `WebserviceJKMT.Ejecutar()` sobre el webservice del
stored procedure `PROC_GET_CUMPLIM_DASH_X_DES` (recibe `P_COD_DESARROLLADOR` como parámetro
directamente, sin pasar por `COD_USUARIO`), con los valores reales del desarrollador seleccionado:
- el porcentaje de tareas (`ASIGNACION_JK3`) con fecha de compromiso al cliente (`FECHA_COMPROMISO`
  no nula) cumplidas a tiempo, con detalle "X de Y tareas" (Y = total de tareas del desarrollador
  con `FECHA_COMPROMISO` no nula; X = de esas, las finalizadas en o antes de su
  `FECHA_COMPROMISO`), que conserva su presentación actual (no es una stat-card);
- la cantidad de tareas pendientes (no `FINALIZADA` ni `FINALIZA DESARROLLO`) con
  `FECHA_COMPROMISO` anterior a la fecha actual, mostrada como stat-card;
- la cantidad de tickets donde el desarrollador es responsable, el cliente espera respuesta (mismo
  criterio de "último mensaje no es del desarrollador" que ya usa `PROC_GET_TICK_RESP_DASH_X_DES`
  para `ESPERAN_RESPUESTA`), y pasaron más de 2 días desde ese último mensaje sin responder,
  mostrada como stat-card.

Las 2 stat-cards de este panel ("tareas vencidas", "tickets sin respuesta +2 días") SHALL seguir el
mismo patrón visual/markup que las stat-cards del panel "Tickets donde es responsable" de este
mismo formulario, y SHALL obtener su color mediante `data-stat-metrica` +
`COLORES_METRICA_STATCARD` / `aplicarColoresStatCardsDesdeDataAttrs()` (mismo mecanismo
centralizado, proveniente de la plantilla "Portal de Tickets"), en vez de una barra de progreso.
Mientras el webservice todavía no respondió, o el procedure no encuentra el desarrollador, el panel
SHALL manejar el caso sin romper el resto del dashboard, mostrando `"-"` en las 3 estadísticas en
vez de un valor hardcodeado o una excepción visible. Al cambiar el desarrollador seleccionado en
`COMBO_DESARROLLADOR`, el panel SHALL recalcularse con los datos reales de ese desarrollador.

#### Scenario: Sin selector de periodo en el panel
- **WHEN** el formulario termina de cargar
- **THEN** el panel "Cumplimiento" no muestra ningún `SELECT` de rango de periodo

#### Scenario: Padding interno del panel
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** su contenido tiene padding interno visible, sin quedar pegado a los bordes del panel

#### Scenario: Render del panel con datos reales
- **WHEN** el formulario termina de cargar
- **THEN** se invoca `WebserviceJKMT.Ejecutar()` sobre el webservice de
  `PROC_GET_CUMPLIM_DASH_X_DES` con el `P_COD_DESARROLLADOR` preseleccionado, y el panel
  "Cumplimiento" muestra el porcentaje de cumplimiento con su detalle "X de Y tareas", la cantidad
  de tareas vencidas y la cantidad de tickets sin respuesta hace más de 2 días con los valores
  reales devueltos

#### Scenario: Tareas vencidas como stat-card
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** la cantidad de tareas pendientes con `FECHA_COMPROMISO` anterior a la fecha actual se
  muestra como stat-card, no como barra de progreso, con color obtenido vía `data-stat-metrica` +
  `aplicarColoresStatCardsDesdeDataAttrs()`

#### Scenario: Tickets sin respuesta +2 días como stat-card
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** la cantidad de tickets donde el desarrollador es responsable, el cliente espera
  respuesta y pasaron más de 2 días sin responder se muestra como stat-card, no como barra de
  progreso, con color obtenido vía `data-stat-metrica` + `aplicarColoresStatCardsDesdeDataAttrs()`

#### Scenario: Porcentaje de cumplimiento sin cambios
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** el porcentaje de tareas cumplidas a tiempo (con detalle "X de Y tareas") sigue
  mostrándose con su presentación actual, sin convertirse en stat-card ni en barra de progreso,
  pero con el valor real devuelto por `PROC_GET_CUMPLIM_DASH_X_DES`

#### Scenario: Sin dato todavía o usuario no encontrado, se muestra guion
- **WHEN** el webservice de `PROC_GET_CUMPLIM_DASH_X_DES` todavía no respondió, o el procedure no
  encuentra el desarrollador (`RESULTADO = 0`)
- **THEN** las 3 estadísticas del panel "Cumplimiento" muestran `"-"`, y el resto del dashboard
  sigue funcionando sin interrupción

#### Scenario: Cambio de desarrollador recalcula el panel
- **WHEN** el usuario (con `_usuario.ES_ADMIN = 1`) cambia el valor de `COMBO_DESARROLLADOR`
- **THEN** el panel "Cumplimiento" vuelve a invocar `WebserviceJKMT.Ejecutar()` sobre
  `PROC_GET_CUMPLIM_DASH_X_DES` y repinta sus 3 estadísticas con los valores reales del
  desarrollador recién seleccionado
