## MODIFIED Requirements

### Requirement: Panel "Cumplimiento"
El formulario SHALL mostrar un panel titulado "Cumplimiento", sin ningún `SELECT` de rango de
periodo, con padding interno visible (sin contenido pegado a los bordes del panel). El panel SHALL
mostrar 3 estadísticas, obtenidas invocando `WebserviceJKMT.Ejecutar()` sobre el webservice del
stored procedure `PROC_GET_CUMPLIM_DASH_X_DES` (recibe `P_COD_DESARROLLADOR` como parámetro
directamente, sin pasar por `COD_USUARIO`), con los valores reales del desarrollador seleccionado:
- el porcentaje de tareas (`ASIGNACION_JK3`) con fecha de compromiso al cliente (`FECHA_COMPROMISO`
  no nula) cumplidas a tiempo, con detalle "X de Y tareas" (Y = total de tareas del desarrollador
  con `FECHA_COMPROMISO` no nula; X = de esas, las finalizadas en o antes de su
  `FECHA_COMPROMISO`), que conserva su presentación actual (barra de progreso, no es un bloque
  estilo "Salud del backlog");
- la cantidad de tareas pendientes (no `FINALIZADA` ni `FINALIZA DESARROLLO`) con
  `FECHA_COMPROMISO` anterior a la fecha actual, mostrada como `data-stat-metrica="cumplimiento-tareas-vencidas"`;
- la cantidad de tickets donde el desarrollador es responsable, el cliente espera respuesta (mismo
  criterio de "último mensaje no es del desarrollador" que ya usa `PROC_GET_TICK_RESP_DASH_X_DES`
  para `ESPERAN_RESPUESTA`), y pasaron más de 2 días desde ese último mensaje sin responder,
  mostrada como `data-stat-metrica="cumplimiento-tickets-sin-respuesta"`.

Los 3 indicadores de esta fila (% cumplimiento, tareas vencidas, tickets sin respuesta) SHALL
seguir el mismo patrón visual que el componente "Salud del backlog" de `abm/dashboardDesarrollo`
(`HTMLBOX_SALUD_BACKLOG`): número/indicador grande (`fs-2 fw-bold`) con un label chico debajo, sin
fondo ni sombra propia (SHALL NOT usar las clases `card stat-card shadow-sm rounded-3` ni el
mecanismo de color por tipo de tarea `COLORES_METRICA_STATCARD` /
`aplicarColoresStatCardsDesdeDataAttrs()` que usaban antes). Los bloques "Tareas vencidas hoy" y
"Tickets sin respuesta +2 días" SHALL centrarse verticalmente dentro de la altura total de la fila
(alineados con el bloque, más alto, de % cumplimiento), y SHALL pintar su número según el valor
recibido con la función `colorPorValorStatCumplimiento()`: `0` = verde `#27AE60`, `1`-`3` = ámbar
`#D97706`, `4` o más = rojo `#E74C3C`, sin dato (`"-"`) = gris neutro `#64748B`. Los 3 bloques SHALL
quedar separados entre sí por un divisor `border-end d-none d-md-block` (visible solo en pantallas
MD+), apilándose sin divisor en pantallas menores. La migración de markup SHALL conservar los
mismos `id`/`data-stat-metrica` existentes (`cumplimiento-tareas-vencidas`,
`cumplimiento-tickets-sin-respuesta`) y toda la lógica JS que ya puebla esos valores. Mientras el
webservice todavía no respondió, o el procedure no encuentra el desarrollador, el panel SHALL
manejar el caso sin romper el resto del dashboard, mostrando `"-"` en las 3 estadísticas en vez de
un valor hardcodeado o una excepción visible. Al cambiar el desarrollador seleccionado en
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
- **THEN** el bloque `data-stat-metrica="cumplimiento-tareas-vencidas"` se muestra con el patrón
  visual de "Salud del backlog" (número grande + label chico), sin las clases
  `card stat-card shadow-sm rounded-3` ni el mecanismo `aplicarColoresStatCardsDesdeDataAttrs()`

#### Scenario: Tickets sin respuesta +2 días como stat-card
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** el bloque `data-stat-metrica="cumplimiento-tickets-sin-respuesta"` se muestra con el
  patrón visual de "Salud del backlog" (número grande + label chico), sin las clases
  `card stat-card shadow-sm rounded-3` ni el mecanismo `aplicarColoresStatCardsDesdeDataAttrs()`

#### Scenario: Porcentaje de cumplimiento sin cambios
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** el porcentaje de tareas cumplidas a tiempo (con detalle "X de Y tareas") sigue
  mostrándose con su presentación actual (barra de progreso), sin convertirse en el patrón de
  "Salud del backlog", pero con el valor real devuelto por `PROC_GET_CUMPLIM_DASH_X_DES`

#### Scenario: Divisores verticales entre los 3 indicadores en pantallas MD+
- **WHEN** el panel "Cumplimiento" se visualiza en una pantalla de ancho MD o mayor
- **THEN** los bloques de % cumplimiento, tareas vencidas y tickets sin respuesta quedan separados
  por una barra vertical (`border-end`) entre cada par consecutivo

#### Scenario: Sin divisores en mobile
- **WHEN** el panel "Cumplimiento" se visualiza en una pantalla de ancho menor a MD
- **THEN** los 3 bloques se apilan verticalmente sin mostrar la barra divisoria (`d-none` por
  debajo de MD)

#### Scenario: Sin dato todavía o usuario no encontrado, se muestra guion
- **WHEN** el webservice de `PROC_GET_CUMPLIM_DASH_X_DES` todavía no respondió, o el procedure no
  encuentra el desarrollador (`RESULTADO = 0`)
- **THEN** las 3 estadísticas del panel "Cumplimiento" muestran `"-"`, y el resto del dashboard
  sigue funcionando sin interrupción

#### Scenario: Color dinámico por umbral en tareas vencidas y tickets sin respuesta
- **WHEN** el panel "Cumplimiento" recibe un valor real para `cumplimiento-tareas-vencidas` o
  `cumplimiento-tickets-sin-respuesta`
- **THEN** el número se pinta de verde (`#27AE60`) si el valor es `0`, ámbar (`#D97706`) si es `1`
  a `3`, o rojo (`#E74C3C`) si es `4` o más; mientras no hay dato (`"-"`) se pinta de gris neutro
  (`#64748B`)

#### Scenario: Centrado vertical de los bloques de tareas vencidas y tickets sin respuesta
- **WHEN** el panel "Cumplimiento" se renderiza en una pantalla de ancho MD o mayor
- **THEN** el contenido de los bloques "Tareas vencidas hoy" y "Tickets sin respuesta +2 días" se
  centra verticalmente dentro de la altura de la fila, alineándose con el bloque de % cumplimiento

#### Scenario: Cambio de desarrollador recalcula el panel
- **WHEN** el usuario (con `_usuario.ES_ADMIN = 1`) cambia el valor de `COMBO_DESARROLLADOR`
- **THEN** el panel "Cumplimiento" vuelve a invocar `WebserviceJKMT.Ejecutar()` sobre
  `PROC_GET_CUMPLIM_DASH_X_DES` y repinta sus 3 estadísticas con los valores reales del
  desarrollador recién seleccionado
