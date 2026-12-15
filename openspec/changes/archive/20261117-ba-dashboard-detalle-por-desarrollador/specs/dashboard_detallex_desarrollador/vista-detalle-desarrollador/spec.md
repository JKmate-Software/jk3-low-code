## Purpose

Mostrar a un desarrollador (o a un admin mirando a cualquier desarrollador) su propio detalle de
desempeño individual — tickets atendidos, backlog, tiempo de ciclo, reaperturas, horas y
cumplimiento — en una pantalla dedicada, con datos de ejemplo hasta que se conecte a datos reales.

## ADDED Requirements

### Requirement: Encabezado y selector de desarrollador
El formulario `abm/dashboardDetallexDesarrollador` SHALL mostrar un breadcrumb y el título
"Dashboard Detalle Por Desarrollador" siguiendo el mismo patrón visual que el resto de los ABM. El
formulario SHALL incluir un combo "Desarrollador" pegado a la derecha, a la altura del título, que
SOLO SHALL renderizarse (sin ocupar espacio en el layout) cuando `_usuario.ES_ADMIN = 1`.

#### Scenario: Usuario admin ve el combo de desarrollador
- **WHEN** un usuario con `_usuario.ES_ADMIN = 1` abre el formulario
- **THEN** el combo "Desarrollador" se muestra pegado a la derecha, a la altura del título

#### Scenario: Usuario no admin no ve el combo
- **WHEN** un usuario con `_usuario.ES_ADMIN = 0` abre el formulario
- **THEN** el combo "Desarrollador" no se renderiza y no ocupa espacio en el layout

### Requirement: Stat cards de resumen
El formulario SHALL mostrar 5 stat cards con el estilo estándar del sistema, cada una con un valor
hardcodeado de ejemplo: "Tickets atendidos" (7, esta semana), "Tareas del backlog cerradas" (13,
esta semana), "Tiempo de ciclo" (1,6 días), "Reaperturas (30 días)" (2%), y "Horas cargadas"
(40 / 40 h). Ninguna stat card SHALL leer datos de un procedure o webservice en este alcance.

#### Scenario: Carga inicial del formulario
- **WHEN** el formulario termina de cargar
- **THEN** las 5 stat cards se muestran con sus valores de ejemplo hardcodeados, sin ninguna
  llamada a `WebserviceJKMT.Ejecutar()`

### Requirement: Panel "Horas por semana"
El formulario SHALL mostrar, en una columna `col-md-7`, un panel titulado "Horas por semana" con un
gráfico de barras apiladas Chart.js de 8 semanas de datos de ejemplo (verde = atención de tickets,
azul = tareas del backlog), una leyenda con los dots de color correspondientes, y el texto auxiliar
"últimas 8 semanas".

#### Scenario: Render del gráfico de horas por semana
- **WHEN** el formulario termina de cargar
- **THEN** el panel "Horas por semana" renderiza un gráfico Chart.js de barras apiladas con 8
  semanas de datos de ejemplo y su leyenda de dos colores

### Requirement: Panel "En que se fue el tiempo"
El formulario SHALL mostrar, en una columna `col-md-5`, un panel titulado "En que se fue el tiempo"
con el texto auxiliar "por tipo de tarea, últimos 30 días", una barra horizontal segmentada de 0 a
100% por categoría, y una lista de detalle con una fila por categoría mostrando horas y porcentaje,
usando los valores de ejemplo: Atención de ticket 26 h/17%, Desarrollo 72 h/46%, Corrección de
errores 29 h/18%, Análisis 22 h/14%, Reuniones 8 h/5%.

#### Scenario: Render del detalle de tiempo por categoría
- **WHEN** el formulario termina de cargar
- **THEN** el panel "En que se fue el tiempo" muestra la barra segmentada 0-100% y la lista de
  detalle con los 5 valores de ejemplo indicados

### Requirement: Panel "Tickets donde es responsable"
El formulario SHALL mostrar un panel titulado "Tickets donde es responsable" con el texto auxiliar
"4 abiertos hoy" (valor de ejemplo) y, en su cuerpo, valores de ejemplo para "Esperan su
respuesta", "Con tarea en curso", "Esperan al cliente" y "Tiempo promedio de primera respuesta"
(este último con comparativo contra el promedio del desarrollador).

#### Scenario: Render del panel de tickets responsable
- **WHEN** el formulario termina de cargar
- **THEN** el panel "Tickets donde es responsable" muestra los 4 indicadores con sus valores de
  ejemplo, con el mismo layout que tendría con datos reales

### Requirement: Panel "Sus tareas del backlog"
El formulario SHALL mostrar un panel titulado "Sus tareas del backlog" con el texto auxiliar
"10 tareas - límite de 4 en curso - las de atención no se cuentan" (valor de ejemplo), y valores de
ejemplo para los estados "Pendiente por iniciar", "Iniciado" y "Bloqueada".

#### Scenario: Render del panel de tareas del backlog
- **WHEN** el formulario termina de cargar
- **THEN** el panel "Sus tareas del backlog" muestra valores de ejemplo para "Pendiente por
  iniciar", "Iniciado" y "Bloqueada"

### Requirement: Panel "Cumplimiento"
El formulario SHALL mostrar un panel titulado "Cumplimiento" con un `SELECT` de rango con las
opciones "1 semana", "30 días", "1 año" y "todo", visible pero sin recalcular ningún valor real al
cambiar de opción en este alcance. El panel SHALL mostrar 3 estadísticas con valores de ejemplo: el
porcentaje de tareas con fecha de compromiso al cliente cumplidas a tiempo (con detalle "X de Y
tareas"), la cantidad de tareas pendientes con fecha de compromiso vencida, y la cantidad de
tickets donde el desarrollador es responsable, el cliente espera respuesta, y pasaron más de 2 días
sin responder.

#### Scenario: Cambio de rango en el select de Cumplimiento
- **WHEN** el usuario selecciona una opción distinta en el `SELECT` de rango del panel
  "Cumplimiento"
- **THEN** el select cambia de valor seleccionado, pero las 3 estadísticas siguen mostrando sus
  valores de ejemplo (sin ninguna llamada a `WebserviceJKMT.Ejecutar()`)

### Requirement: Sin conexión a datos reales en este alcance
Ningún control del formulario SHALL invocar `WebserviceJKMT.Ejecutar()`, `WebapiJKMT.llamada()`, ni
ningún procedure o webservice nuevo para poblar stat cards, gráficos o paneles. Toda la información
mostrada SHALL provenir de datos hardcodeados en el JavaScript/HTML del formulario.

#### Scenario: Ningún panel llama a un webservice
- **WHEN** se inspecciona el código de los eventos del formulario
- **THEN** no existe ninguna llamada a `WebserviceJKMT.Ejecutar()` ni `WebapiJKMT.llamada()`
  asociada a los paneles de este formulario
