## MODIFIED Requirements

### Requirement: Panel "Sus tareas del backlog"
El formulario SHALL mostrar un panel titulado "Sus tareas del backlog" con el texto auxiliar
"`N` tareas - `X` en curso", donde `N` es la cantidad real de asignaciones donde el desarrollador
seleccionado es el desarrollador actual/asignado (`ASIGNACION_JK3.COD_DESARROLLADOR`) y que NO estén
en estado `FINALIZADA` ni `FINALIZA DESARROLLO` (obtenida del mismo `PROC_GET_BACKLOG_DASH_X_DES`,
columna `TOTAL_TAREAS`) y `X` es la cantidad real de tareas en curso de ese desarrollador (obtenida
también de `PROC_GET_BACKLOG_DASH_X_DES`, columna nueva `EN_CURSO` — asignaciones con un registro
abierto en `HORARIOS_DESARROLLADORES`, `HORARIO_FIN IS NULL`) — el texto ya NO SHALL mostrar ningún
límite de ejemplo ("límite de 4 en curso" queda eliminado). `TOTAL_TAREAS` SHALL sumar las 4
categorías: pendiente por iniciar + iniciado + reabierta + en curso. El panel sigue mostrando las
mismas 3 stat-cards existentes con los valores reales del desarrollador seleccionado para los
estados "Pendiente por iniciar", "Iniciado" y "Reabierta" (este último contando asignaciones con
`ESTADO_ASIGNACION = 'REABIERTO'`), obtenidos invocando `WebserviceJKMT.Ejecutar()` sobre el
webservice del stored procedure `PROC_GET_BACKLOG_DASH_X_DES` (recibe `cod_desarrollador` como
parámetro) — el conteo "en curso" (`X`) SHALL mostrarse únicamente en el texto auxiliar del panel,
SHALL NOT agregarse una 4ta stat-card para ese estado. Las 3 stat-cards y `N`/`X` cuentan TODAS las
asignaciones donde el desarrollador seleccionado es el desarrollador actual/asignado
(`COD_DESARROLLADOR`) en el estado/condición correspondiente, **independientemente de si
`COD_DESARROLLADOR_RESP` está seteado o es `NULL`** para esa asignación, y tengan o no un ticket
asociado (`NRO_TICKET`) — una tarea de backlog ligada a un ticket sigue contando como backlog.
Mientras el webservice todavía no respondió, o no hay dato para un estado puntual, el valor mostrado
para ese estado (o para `N` o `X`) SHALL ser `"-"`, nunca un valor ficticio. Al cambiar el
desarrollador seleccionado en `COMBO_DESARROLLADOR`, el panel SHALL recalcularse con los datos
reales de ese desarrollador.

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

Cuando `_usuario.ES_ADMIN = 1`, el link "Ver en el tablero de tareas" SHALL navegar a
`/abm/misTareas?desarrollador=<COD_DESARROLLADOR>&desarrolladorNombre=<NOMBRE_DESARROLLADOR>`,
usando el `COD_DESARROLLADOR` y el nombre del desarrollador actualmente seleccionado en
`COMBO_DESARROLLADOR` (no el desarrollador del usuario logueado si difiere del seleccionado).
Cuando `_usuario.ES_ADMIN != 1`, el link SHALL seguir apuntando a `/abm/misTareas` sin ningún
parámetro de filtro, igual que el comportamiento anterior a este cambio.

#### Scenario: Render del panel de tareas del backlog
- **WHEN** el formulario termina de cargar
- **THEN** se invoca `WebserviceJKMT.Ejecutar()` sobre el webservice de `PROC_GET_BACKLOG_DASH_X_DES`
  con el `cod_desarrollador` preseleccionado, y el panel "Sus tareas del backlog" muestra los
  valores reales devueltos para "Pendiente por iniciar", "Iniciado" y "Reabierta", y el texto
  auxiliar muestra `TOTAL_TAREAS` real seguido de "tareas - `EN_CURSO` en curso"

#### Scenario: Una tarea ligada a un ticket sigue contando como backlog
- **WHEN** el desarrollador seleccionado tiene asignaciones en `INICIADA` tanto con `NRO_TICKET`
  nulo como con `NRO_TICKET` no nulo
- **THEN** la stat-card "Iniciado" (y `TOTAL_TAREAS`) cuentan todas esas asignaciones, sin excluir
  las que tienen un ticket asociado

#### Scenario: Una asignación con COD_DESARROLLADOR_RESP nulo cuenta igual en el backlog
- **WHEN** el desarrollador seleccionado tiene una asignación en estado `POR INICIAR`, `INICIADA` o
  `REABIERTO` donde `ASIGNACION_JK3.COD_DESARROLLADOR` es ese desarrollador pero
  `ASIGNACION_JK3.COD_DESARROLLADOR_RESP` es `NULL`
- **THEN** esa asignación se cuenta en la stat-card del estado correspondiente y en `TOTAL_TAREAS`,
  igual que si `COD_DESARROLLADOR_RESP` estuviera seteado a ese desarrollador

#### Scenario: Sin dato todavía, se muestra guion
- **WHEN** el webservice de `PROC_GET_BACKLOG_DASH_X_DES` todavía no respondió, o no devuelve valor
  para alguno de los 3 estados, para `EN_CURSO` o para `TOTAL_TAREAS`
- **THEN** la stat-card (o el texto auxiliar, para `N` o `X`) correspondiente muestra `"-"`, nunca un
  número hardcodeado

#### Scenario: Cambio de desarrollador recalcula el panel
- **WHEN** el usuario (con `_usuario.ES_ADMIN = 1`) cambia el valor de `COMBO_DESARROLLADOR`
- **THEN** el panel "Sus tareas del backlog" vuelve a invocar `WebserviceJKMT.Ejecutar()` sobre
  `PROC_GET_BACKLOG_DASH_X_DES` y repinta las 3 stat-cards y el texto auxiliar (`TOTAL_TAREAS` y
  `EN_CURSO`) con los valores reales del desarrollador recién seleccionado

#### Scenario: Color de las stat-cards vía mecanismo centralizado
- **WHEN** el panel "Sus tareas del backlog" se renderiza
- **THEN** cada una de sus 3 stat-cards obtiene su color mediante `data-stat-metrica` +
  `aplicarColoresStatCardsDesdeDataAttrs()`, sin ningún `style="border-top: ..."` inline en el HTML

#### Scenario: Icono antes del link al tablero, en la misma línea que el texto, sin border-top en el contenedor
- **WHEN** el panel "Sus tareas del backlog" se renderiza
- **THEN** el link al tablero de tareas muestra `<div class="icon-corner-down-right"></div>`
  inmediatamente antes del texto (ya no la flecha `->`), ambos en la misma línea, y el `<div>` que
  lo envuelve no tiene `border-top`

#### Scenario: Admin navega al tablero filtrado por el desarrollador seleccionado
- **WHEN** un usuario con `_usuario.ES_ADMIN = 1` tiene seleccionado en `COMBO_DESARROLLADOR` un
  desarrollador distinto al suyo propio, y hace click en el link "Ver en el tablero de tareas"
- **THEN** el navegador va a `/abm/misTareas?desarrollador=<COD_DESARROLLADOR>&desarrolladorNombre=<NOMBRE_DESARROLLADOR>`,
  con `COD_DESARROLLADOR`/`NOMBRE_DESARROLLADOR` correspondientes al desarrollador seleccionado en
  el combo (no al usuario logueado)

#### Scenario: No-admin navega al tablero sin filtro
- **WHEN** un usuario con `_usuario.ES_ADMIN != 1` hace click en el link "Ver en el tablero de
  tareas"
- **THEN** el navegador va a `/abm/misTareas`, sin ningún parámetro `desarrollador` ni
  `desarrolladorNombre` en la query string

#### Scenario: Total y conteo "en curso" reales al cargar el panel
- **WHEN** `PROC_GET_BACKLOG_DASH_X_DES` responde para el desarrollador seleccionado con
  `PENDIENTE_POR_INICIAR=63`, `INICIADO=4`, `REABIERTA=1` y `EN_CURSO=4`
- **THEN** el panel muestra el texto auxiliar "72 tareas - 4 en curso" (63+4+1+4) y las 3 stat-cards
  muestran 63, 4 y 1 respectivamente, sin ninguna 4ta stat-card para "en curso"
