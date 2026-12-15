## Purpose

Permitir ver, desde el header de cada columna del tablero kanban de `abm/misTareas`
(`CONTROL_FORM_17042365`), un indicador de cantidad más compacto y un listado completo de las
tareas de esa columna puntual, sin tener que scrollear las tarjetas una por una.

## ADDED Requirements

### Requirement: Indicador de cantidad redondo por columna
El sistema SHALL mostrar, en el `card-header` de cada columna del tablero (`CONTROL_FORM_17042365`,
columnas con `data-status` `POR INICIAR`, `INICIADA`, `REABIERTO`, `EN_CURSO`,
`FINALIZA DESARROLLO` y `FINALIZADA`), el contador de cantidad de tareas como un indicador
circular en vez del `<span class="badge badge-count">` rectangular actual. La clase `badge-count`
SHALL mantenerse en el elemento (es el selector que usa `actualizarContadores()` en
`eventos/170421183-FORM_SCRIPTS.js` para actualizar el texto del contador), agregando únicamente
el estilo visual circular.

#### Scenario: El contador de una columna se muestra redondo
- **WHEN** se renderiza el header de cualquier columna del tablero
- **THEN** el contador de cantidad de tareas de esa columna SHALL mostrarse como un indicador
  circular (ancho y alto iguales, `border-radius: 50%`), en vez del badge rectangular actual

#### Scenario: El contador sigue actualizándose igual que antes
- **WHEN** `actualizarContadores()` recalcula la cantidad de tareas de una columna (por carga
  inicial, paginación progresiva, drag & drop o alta de tarea)
- **THEN** el indicador circular de esa columna SHALL mostrar el valor actualizado, igual que el
  badge rectangular lo hacía antes de este cambio

#### Scenario: El contador trunca valores de 3+ dígitos y expone el valor exacto en tooltip
- **WHEN** la cantidad de tareas de una columna es mayor a 99
- **THEN** el indicador circular SHALL mostrar `+99` en vez del número completo, y el atributo
  `title` del elemento SHALL exponer la cantidad exacta (tooltip nativo al pasar el cursor)

### Requirement: Botón "ver" en el header de cada columna
El sistema SHALL mostrar, en el `card-header` de cada columna del tablero, un botón con
`<div class="icon-eye"></div>` que identifique el `data-status` de esa columna.

#### Scenario: Cada columna tiene su botón de ver
- **WHEN** se renderiza el header de cualquier columna del tablero
- **THEN** esa columna SHALL mostrar un botón con el icono `icon-eye` visible, asociado al
  `data-status` de esa columna puntual

### Requirement: Modal con grilla de detalle de tareas de la columna
Al hacer click en el botón `icon-eye` de una columna, el sistema SHALL abrir una modal
(`modal-tareas-columna`) con una grilla (`GRID_TAREAS_COLUMNA`) que lista únicamente las tareas
cuyo estado corresponde al `data-status` de esa columna — combinando las tarjetas activas ya
renderizadas en el DOM (`.kanban-card[data-activa="true"]` de esa columna) con el resto de las
tareas de ese estado que todavía no se renderizaron por paginación progresiva
(`window.kanbanPaginacion[estadoBD].tareas`), de forma análoga a como `actualizarContadores()` ya
calcula el total de cada columna. Las tareas de tipo "descanso" (`ES_DESCANSO`, solo existen en
`EN_CURSO`) SHALL excluirse de la grilla, aunque el indicador circular de la columna sí las cuente
(no son trabajo real del desarrollador). La grilla SHALL incluir, por cada tarea: `COD_ASIGNACION_JK3`
(formateado `#D-<código>`, con borde izquierdo coloreado según prioridad), `NOMBRE_ASIGNACION`,
`PRIORIDAD`, `EMPRESA` (razón social del cliente), `FECHA_COMPROMISO` (en blanco si la tarea no
tiene una cargada) y `AVANCE_HORAS` (dos líneas: avance declarado en % y horas trabajadas/estimadas
— en rojo si las trabajadas superan la estimación, en gris si están en o por debajo, y siempre en
gris cuando no hay estimación cargada).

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

### Requirement: Ver detalle de una tarea desde la grilla de la columna
Al hacer click en una fila de `GRID_TAREAS_COLUMNA` (sobre la celda `COD_ASIGNACION_JK3` o un
botón de acción "Ver" al final de la fila), el sistema SHALL invocar la función ya existente
`verDetalleTarea(codAsignacion)` con el `COD_ASIGNACION_JK3` de esa fila, abriendo el mismo modal
de detalle que ya usan las tarjetas del tablero kanban y `GRID_ARCHIVADOS`
(`ver-detalle-archivados`), sin implementar lógica de carga de datos adicional.

#### Scenario: Click en una fila de la grilla abre el detalle existente
- **WHEN** un usuario hace click en la fila de `GRID_TAREAS_COLUMNA` correspondiente a la tarea
  con código `COD_ASIGNACION_JK3`
- **THEN** el sistema SHALL abrir el modal de detalle de tarea mostrando los datos de esa tarea,
  tal como los devuelve `window.tareasMap[COD_ASIGNACION_JK3]`, igual que al clickear su tarjeta
  en el tablero
