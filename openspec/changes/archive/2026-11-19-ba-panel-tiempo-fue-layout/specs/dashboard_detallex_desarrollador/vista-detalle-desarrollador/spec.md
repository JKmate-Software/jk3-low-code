## MODIFIED Requirements

### Requirement: Panel "En que se fue el tiempo"
El formulario SHALL mostrar, en una columna `col-md-5`, un panel titulado "En que se fue el tiempo"
con el texto auxiliar "por tipo de tarea, últimos 30 días" y una lista de detalle con una fila por
categoría, con los valores reales del desarrollador seleccionado por tipo de tarea
(`TIPO_ASIGNACION_JK3`), obtenidos invocando `WebserviceJKMT.Ejecutar()` sobre el webservice del
stored procedure cuyo nombre termina en `_DASH_X_DES` (recibe `P_COD_USUARIO` como parámetro). El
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
- **THEN** se invoca `WebserviceJKMT.Ejecutar()` sobre el webservice `*_DASH_X_DES` con el
  `P_COD_USUARIO` preseleccionado, y el panel "En que se fue el tiempo" muestra, para cada tipo de
  tarea de `TIPO_ASIGNACION_JK3`, una fila con el nombre a la izquierda, horas en negrita y
  porcentaje en gris a la derecha en la misma línea, y debajo una barra de progreso individual
  rellena hasta ese porcentaje en el color propio de la categoría

#### Scenario: Tipo de tarea sin horas cargadas igual aparece
- **WHEN** el stored procedure `*_DASH_X_DES` calcula las horas por tipo de tarea para un
  desarrollador que no tiene horas cargadas en un tipo determinado (por ejemplo "UX/UI") en los
  últimos 30 días
- **THEN** ese tipo de tarea igual aparece en la respuesta del procedure y en el panel, con 0 horas,
  0% y su barra de progreso individual vacía

#### Scenario: Cambio de desarrollador recalcula el panel
- **WHEN** el usuario (con `_usuario.ES_ADMIN = 1`) cambia el valor de `COMBO_DESARROLLADOR`
- **THEN** el panel "En que se fue el tiempo" vuelve a invocar `WebserviceJKMT.Ejecutar()` sobre
  `*_DASH_X_DES` y repinta cada fila (nombre, horas, porcentaje y barra de progreso individual) con
  los valores reales del desarrollador recién seleccionado

#### Scenario: Cada tipo de tarea tiene un color propio
- **WHEN** el panel "En que se fue el tiempo" se renderiza con más de un tipo de tarea con horas
  cargadas
- **THEN** la barra de progreso individual de cada fila usa un color distinto por tipo de tarea, sin
  repetirse entre las categorías visibles simultáneamente

### Requirement: Panel "Horas por semana"
El formulario SHALL mostrar, en una columna `col-md-7`, un panel titulado "Horas por semana" con un
gráfico de barras apiladas Chart.js de 8 semanas de datos reales (verde = atención de tickets, azul
= tareas del backlog), calculados en base a la agenda del desarrollador seleccionado, una leyenda
con los dots de color correspondientes, y el texto auxiliar "últimas 8 semanas". La etiqueta del
eje X correspondiente a la semana actual SHALL mostrarse en negrita para diferenciarla del resto.
Al cambiar el desarrollador seleccionado en `COMBO_DESARROLLADOR`, el gráfico SHALL recalcularse
con los datos reales de ese desarrollador.

El header (`.card-header`) de este panel SHALL quedar con la misma altura visual que el header del
panel "En que se fue el tiempo", sin importar si el título de alguno de los dos envuelve a más de
una línea dentro de su columna.

#### Scenario: Render del gráfico de horas por semana
- **WHEN** el formulario termina de cargar
- **THEN** el panel "Horas por semana" invoca `WebserviceJKMT.Ejecutar()` para obtener las horas
  reales de agenda del desarrollador actual y renderiza un gráfico Chart.js de barras apiladas con
  8 semanas de datos reales y su leyenda de dos colores

#### Scenario: Semana actual resaltada
- **WHEN** el gráfico de "Horas por semana" se renderiza
- **THEN** la etiqueta del eje X correspondiente a la semana actual se muestra en negrita, a
  diferencia de las etiquetas de las demás semanas

#### Scenario: Cambio de desarrollador recalcula el gráfico
- **WHEN** el usuario (con `_usuario.ES_ADMIN = 1`) cambia el valor de `COMBO_DESARROLLADOR`
- **THEN** el panel "Horas por semana" vuelve a invocar `WebserviceJKMT.Ejecutar()` y renderiza el
  gráfico con las horas reales del desarrollador recién seleccionado

#### Scenario: Headers de ambos paneles quedan a la misma altura
- **WHEN** el formulario se renderiza en un viewport de escritorio (`min-width: 768px`)
- **THEN** el header de `PANEL_HORAS_POR_SEMANA` y el header de `PANEL_EN_QUE_SE_FUE_EL_TIEMPO`
  tienen la misma altura visual, aunque el título de alguno de los dos ocupe más de una línea
