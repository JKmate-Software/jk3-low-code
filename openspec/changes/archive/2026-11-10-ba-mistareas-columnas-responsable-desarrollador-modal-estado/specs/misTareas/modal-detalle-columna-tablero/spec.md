## MODIFIED Requirements

### Requirement: Modal con grilla de detalle de tareas de la columna
Al hacer click en el botón `icon-eye` de una columna, el sistema SHALL abrir una modal
(`modal-tareas-columna`) con una grilla (`GRID_TAREAS_COLUMNA`) que lista únicamente las tareas
cuyo estado corresponde al `data-status` de esa columna — combinando las tarjetas activas ya
renderizadas en el DOM (`.kanban-card[data-activa="true"]` de esa columna) con el resto de las
tareas de ese estado que todavía no se renderizaron por paginación progresiva
(`window.kanbanPaginacion[estadoBD].tareas`), de forma análoga a como `actualizarContadores()` ya
calcula el total de cada columna. Las tareas de tipo "descanso" (`ES_DESCANSO`, solo existen en
`EN_CURSO`) SHALL excluirse de la grilla, aunque el indicador circular de la columna sí las cuente
(no son trabajo real del desarrollador). La grilla SHALL incluir, por cada tarea, en este orden:
`COD_ASIGNACION_JK3` (formateado `#D-<código>`, con borde izquierdo coloreado según prioridad),
`NOMBRE_ASIGNACION`, `PRIORIDAD`, `AVANCE_HORAS` (dos líneas: avance declarado en % y horas
trabajadas/estimadas — en rojo si las trabajadas superan la estimación, en gris si están en o por
debajo, y siempre en gris cuando no hay estimación cargada), `RESPONSABLE` (avatar circular con
iniciales y color de perfil + nombre del desarrollador responsable, mismo estilo que el avatar ya
usado en el panel de tickets relacionados de `verDetalleTarea`), `DESARROLLADOR` (avatar circular
con iniciales y color de perfil + nombre del desarrollador actual, visible únicamente cuando
`_usuario.ES_ADMIN === 1` y `codDesarrolladorFiltro === undefined` — mismo criterio ya usado para
el avatar de desarrollador en la card del tablero, `construirTarea`), `EMPRESA` (razón social del
cliente) y `FECHA_COMPROMISO`. Para `NOMBRE_ASIGNACION`, `EMPRESA`, `FECHA_COMPROMISO` y el nombre
mostrado junto al avatar de `RESPONSABLE`/`DESARROLLADOR`, si el dato no llega (`null`, `undefined`
o cadena vacía) la celda SHALL mostrar `"-"` en vez de quedar en blanco.

#### Scenario: Abrir la modal de una columna muestra solo sus tareas
- **WHEN** un usuario hace click en el botón `icon-eye` de la columna con `data-status` `EN_CURSO`
- **THEN** el sistema SHALL abrir `modal-tareas-columna` con `GRID_TAREAS_COLUMNA` listando
  únicamente las tareas cuyo estado es `EN_CURSO` (sin contar descansos), sin tareas de otras
  columnas

#### Scenario: La columna EN_CURSO sin tareas de trabajo real muestra la grilla vacía
- **WHEN** se abre `modal-tareas-columna` para `EN_CURSO` y todas las tareas activas de esa columna
  son de tipo descanso (`ES_DESCANSO`)
- **THEN** `GRID_TAREAS_COLUMNA` SHALL mostrarse vacía, con el mensaje de "no hay tareas" en vez de
  listar las tareas de descanso

#### Scenario: La modal refleja el total ya visible en el contador de la columna (salvo descansos)
- **WHEN** se abre `modal-tareas-columna` para una columna sin tareas de descanso cuyo indicador de
  cantidad muestra N
- **THEN** `GRID_TAREAS_COLUMNA` SHALL listar exactamente N filas (tareas activas en DOM más las
  pendientes de paginación de ese mismo estado) — en `EN_CURSO` con descansos presentes, el total
  de filas de la grilla SHALL ser menor a N en la cantidad de descansos activos, ya que estos se
  excluyen de la grilla pero sí se cuentan en el indicador

#### Scenario: La columna Responsable muestra avatar e iniciales siempre
- **WHEN** se puebla `GRID_TAREAS_COLUMNA` con las tareas de una columna del tablero
- **THEN** cada fila SHALL mostrar en la columna "Responsable" un avatar circular con las
  iniciales del desarrollador responsable (color de fondo igual a su color de perfil) seguido de su
  nombre completo, independientemente de si el usuario logueado es administrador o no

#### Scenario: Una tarea sin responsable asignado muestra "-" sin avatar
- **WHEN** se puebla `GRID_TAREAS_COLUMNA` con una tarea cuyo `DESARROLLADOR_RESP` llega `null`,
  `undefined` o `""`
- **THEN** la columna "Responsable" de esa fila SHALL mostrar únicamente `"-"`, sin el círculo de
  avatar (no hay iniciales ni color de perfil reales que pintar) -- misma validación aplica a
  `DESARROLLADOR` cuando la columna es visible, y a `NOMBRE_ASIGNACION`/`EMPRESA`/`FECHA_COMPROMISO`
  (sin avatar de por medio, esas solo muestran `"-"` en la celda)

#### Scenario: Usuario no-admin no ve la columna Desarrollador
- **WHEN** un usuario con `_usuario.ES_ADMIN` distinto de `1` abre `modal-tareas-columna`
- **THEN** `GRID_TAREAS_COLUMNA` SHALL NOT mostrar la columna "Desarrollador"

#### Scenario: Usuario admin con el tablero filtrado a un desarrollador puntual no ve la columna Desarrollador
- **WHEN** un usuario con `_usuario.ES_ADMIN === 1` abre `modal-tareas-columna` con el tablero
  filtrado a un desarrollador puntual (`codDesarrolladorFiltro` definido)
- **THEN** `GRID_TAREAS_COLUMNA` SHALL NOT mostrar la columna "Desarrollador"

#### Scenario: Usuario admin sin filtro de desarrollador ve la columna Desarrollador
- **WHEN** un usuario con `_usuario.ES_ADMIN === 1` abre `modal-tareas-columna` con el tablero sin
  filtro de desarrollador puntual (`codDesarrolladorFiltro === undefined`)
- **THEN** `GRID_TAREAS_COLUMNA` SHALL mostrar la columna "Desarrollador" con el avatar (iniciales +
  color de perfil) y nombre del desarrollador actual de cada tarea

### Requirement: Ver detalle de una tarea desde la grilla de la columna
Al hacer click en una fila de `GRID_TAREAS_COLUMNA` (sobre la celda `COD_ASIGNACION_JK3` o un
botón de acción "Ver" al final de la fila), el sistema SHALL invocar la función ya existente
`verDetalleTarea(codAsignacion)` con el `COD_ASIGNACION_JK3` de esa fila, abriendo el mismo modal
de detalle que ya usan las tarjetas del tablero kanban y `GRID_ARCHIVADOS`
(`ver-detalle-archivados`), sin implementar lógica de carga de datos adicional. Un click sobre el
avatar/nombre de las columnas "Responsable" o "Desarrollador" no SHALL abrir ningún detalle
adicional ni interferir con este comportamiento.

#### Scenario: Click en una fila de la grilla abre el detalle existente
- **WHEN** un usuario hace click en la fila de `GRID_TAREAS_COLUMNA` correspondiente a la tarea
  con código `COD_ASIGNACION_JK3`
- **THEN** el sistema SHALL abrir el modal de detalle de tarea mostrando los datos de esa tarea,
  tal como los devuelve `window.tareasMap[COD_ASIGNACION_JK3]`, igual que al clickear su tarjeta
  en el tablero
