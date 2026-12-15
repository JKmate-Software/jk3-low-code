# modal-detalle-columna-tablero Specification

## Purpose

Permitir ver, desde el header de cada columna del tablero kanban de `abm/misTareas`
(`CONTROL_FORM_17042365`), un indicador de cantidad más compacto y un listado completo de las
tareas de esa columna puntual, sin tener que scrollear las tarjetas una por una.

## Requirements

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
(no son trabajo real del desarrollador). La grilla SHALL incluir, por cada tarea, en este orden:
`COD_ASIGNACION_JK3` (formateado `#D-<código>`, con borde izquierdo coloreado según prioridad),
`NOMBRE_ASIGNACION`, `PRIORIDAD`, `AVANCE_HORAS` (dos líneas: avance declarado en % y horas
trabajadas/estimadas — en rojo si las trabajadas superan la estimación, en gris si están en o por
debajo, y siempre en gris cuando no hay estimación cargada), `RESPONSABLE` (avatar circular con
iniciales y color de perfil del desarrollador responsable — sin nombre en texto al lado; ver
Requirement "Responsable y Desarrollador muestran solo avatar, con tooltip del nombre"),
`DESARROLLADOR` (avatar circular con iniciales y color de perfil del desarrollador actual, mismo
criterio de solo-avatar, visible únicamente cuando `_usuario.ES_ADMIN === 1` y
`codDesarrolladorFiltro === undefined` — mismo criterio ya usado para el avatar de desarrollador en
la card del tablero, `construirTarea`), `EMPRESA` (razón social del cliente) y `FECHA_COMPROMISO`.
Para `NOMBRE_ASIGNACION`, `EMPRESA` y `FECHA_COMPROMISO`, si el dato no llega (`null`, `undefined`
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
  iniciales del desarrollador responsable (color de fondo igual a su color de perfil),
  independientemente de si el usuario logueado es administrador o no — sin nombre en texto al lado
  (el nombre completo está disponible como tooltip, ver Requirement "Responsable y Desarrollador
  muestran solo avatar, con tooltip del nombre")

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
  color de perfil) del desarrollador actual de cada tarea

### Requirement: Ver detalle de una tarea desde la grilla de la columna
Al hacer click en una fila de `GRID_TAREAS_COLUMNA` (sobre la celda `COD_ASIGNACION_JK3` o un
botón de acción "Ver" al final de la fila), el sistema SHALL invocar la función ya existente
`verDetalleTarea(codAsignacion)` con el `COD_ASIGNACION_JK3` de esa fila, abriendo el mismo modal
de detalle que ya usan las tarjetas del tablero kanban y `GRID_ARCHIVADOS`
(`ver-detalle-archivados`), sin implementar lógica de carga de datos adicional. Un click sobre el
avatar de las columnas "Responsable" o "Desarrollador" no SHALL abrir ningún detalle adicional ni
interferir con este comportamiento.

#### Scenario: Click en una fila de la grilla abre el detalle existente
- **WHEN** un usuario hace click en la fila de `GRID_TAREAS_COLUMNA` correspondiente a la tarea
  con código `COD_ASIGNACION_JK3`
- **THEN** el sistema SHALL abrir el modal de detalle de tarea mostrando los datos de esa tarea,
  tal como los devuelve `window.tareasMap[COD_ASIGNACION_JK3]`, igual que al clickear su tarjeta
  en el tablero

### Requirement: Título de la modal con el color de la columna de origen
Al abrir `modal-tareas-columna`, el sistema SHALL anteponer al texto del título (que se mantiene en
negrita) un indicador circular de color (`<span class="p-2 rounded-circle d-inline-block" style="background-color: <color-columna>;">`)
correspondiente al color real de la columna (`data-status`) que originó la apertura de la modal —
el mismo color que ya identifica a esa columna en el tablero, nunca un valor fijo.

#### Scenario: El título de la modal muestra el círculo de color de la columna que la abrió
- **WHEN** un usuario hace click en el botón `icon-eye` de una columna con `data-status` `EN_CURSO`
- **THEN** el título de `modal-tareas-columna` SHALL mostrar el círculo de color con el mismo color
  que identifica a la columna `EN_CURSO` en el tablero, antepuesto al texto del título en negrita

#### Scenario: El color del círculo cambia según la columna de origen
- **WHEN** un usuario abre `modal-tareas-columna` primero desde la columna `POR INICIAR` y luego
  desde la columna `FINALIZADA`
- **THEN** el círculo de color del título SHALL reflejar, en cada apertura, el color propio de la
  columna que disparó esa apertura (no un color fijo compartido entre columnas)

### Requirement: Scroll vertical acotado a la grilla interna de la modal
El contenido de `modal-tareas-columna` (fuera de `GRID_TAREAS_COLUMNA`) SHALL no presentar scroll
vertical propio bajo ningún escenario. El scroll vertical SHALL quedar confinado exclusivamente al
contenedor `.dataTables_scrollBody` de `GRID_TAREAS_COLUMNA`, manteniendo fijos el título y
cualquier control de acción ubicado por encima de la grilla.

#### Scenario: La modal no scrollea aunque la grilla tenga muchas filas
- **WHEN** se abre `modal-tareas-columna` para una columna con suficientes tareas como para exceder
  el alto disponible de la grilla
- **THEN** el modal completo (fuera de `.dataTables_scrollBody`) SHALL permanecer sin scrollbar
  vertical, y el título junto con los controles superiores SHALL permanecer visibles mientras se
  scrollea la grilla

#### Scenario: La grilla scrollea internamente cuando excede su alto disponible
- **WHEN** `GRID_TAREAS_COLUMNA` lista más filas de las que caben en el alto disponible del modal
- **THEN** el contenedor `.dataTables_scrollBody` SHALL mostrar su propio scroll vertical para
  recorrer las filas, sin afectar al resto del modal

#### Scenario: Una columna con pocas filas no rompe el layout
- **WHEN** se abre `modal-tareas-columna` para una columna cuyas tareas caben sin necesidad de
  scroll
- **THEN** el modal SHALL mostrarse sin scrollbar en ningún contenedor, con el layout del título,
  controles y grilla igual de consistente que en el caso con scroll activo

### Requirement: Wrap por palabra de las columnas Nombre y Empresa en GRID_TAREAS_COLUMNA
Las columnas "Nombre" (`NOMBRE_ASIGNACION`, `CONTROL_GRID_170772632_2`, `RESPONSIVE col-md-2`) y
"Empresa" (`EMPRESA`/`RAZON_SOCIAL`, `CONTROL_GRID_170772632_5`, `RESPONSIVE col-md-2`) de
`GRID_TAREAS_COLUMNA` SHALL ajustar el texto por palabra completa (nunca cortando en medio de una
palabra) cuando no entra en una sola línea, en vez de recortarlo con scroll horizontal dentro de la
celda. El texto SHALL mostrarse siempre completo, sin truncar con elipsis ("...") ni con ningún otro
mecanismo de recorte, aunque eso implique que la fila crezca más de lo que ocupa hoy (decisión
explícita: mostrar el texto completo tiene prioridad sobre mantener un alto de fila fijo). Si
existiera una palabra individual más ancha que el ancho asignado a la columna que no se pueda partir
sin cortarla, el sistema SHALL priorizar el scroll horizontal de la grilla antes que recortar esa
palabra.

#### Scenario: Nombre de tarea largo ocupa varias líneas, la fila crece si hace falta
- **WHEN** se abre `#modal-tareas-columna` y `GRID_TAREAS_COLUMNA` lista una tarea cuyo
  `NOMBRE_ASIGNACION` no entra en el ancho de la columna
- **THEN** el texto se muestra completo en tantas líneas como haga falta, cortado por palabra
  completa, sin scroll horizontal dentro de la celda y sin truncar con elipsis, aunque la altura de
  la fila sea mayor que la de una fila con nombre corto

#### Scenario: Razón social larga ocupa varias líneas, la fila crece si hace falta
- **WHEN** se abre `#modal-tareas-columna` y `GRID_TAREAS_COLUMNA` lista una tarea cuya `EMPRESA`
  (`RAZON_SOCIAL`) no entra en el ancho de la columna
- **THEN** el texto se muestra completo en tantas líneas como haga falta, cortado por palabra
  completa, sin scroll horizontal dentro de la celda y sin truncar con elipsis

#### Scenario: Reabrir la misma columna no angosta el ancho de las columnas Nombre/Empresa
- **WHEN** se abre `#modal-tareas-columna` para una columna del tablero, se cierra, y se vuelve a
  abrir la misma columna
- **THEN** el ancho de las columnas "Nombre" y "Empresa" en la segunda apertura es equivalente al de
  la primera (el recálculo de ancho que hace DataTables al reabrir no las angosta de forma
  inconsistente)

#### Scenario: Nombre de tarea corto se ve igual que antes
- **WHEN** `GRID_TAREAS_COLUMNA` lista una tarea cuyo `NOMBRE_ASIGNACION` ya entra en una sola línea
- **THEN** la celda se muestra igual que antes de este cambio, sin wrap ni alteración visual

### Requirement: Responsable y Desarrollador muestran solo avatar, con tooltip del nombre
Las celdas "Responsable" y "Desarrollador" de `GRID_TAREAS_COLUMNA` (`avatarConNombre` en
`FORM_SCRIPTS.js`) SHALL mostrar únicamente el círculo de avatar con las iniciales (sin el nombre en
texto al lado). El nombre completo de la persona SHALL estar disponible como tooltip nativo (atributo
`title`) sobre el avatar. Este comportamiento aplica a ambas columnas por igual, independientemente
de si la columna "Desarrollador" está visible (vista admin sin filtro) u oculta.

#### Scenario: Avatar sin nombre en Responsable
- **WHEN** se abre `#modal-tareas-columna` y `GRID_TAREAS_COLUMNA` lista una tarea con responsable
  asignado
- **THEN** la celda "Responsable" muestra solo el círculo con las iniciales, sin el nombre en texto

#### Scenario: Tooltip muestra el nombre completo al pasar el cursor
- **WHEN** el usuario posiciona el cursor sobre el avatar de "Responsable" o "Desarrollador"
- **THEN** se muestra un tooltip con el nombre completo de la persona correspondiente

#### Scenario: Sin responsable/desarrollador asignado se ve igual que antes
- **WHEN** `GRID_TAREAS_COLUMNA` lista una tarea sin responsable o sin desarrollador asignado
- **THEN** la celda sigue mostrando "-" (sin avatar ni tooltip), igual que antes de este cambio

### Requirement: Orden de la barra de búsqueda y cantidad de registros en GRID_TAREAS_COLUMNA
La barra superior de DataTables de `GRID_TAREAS_COLUMNA` (`dataTables_wrapper`,
`dataTables_filter`, `dataTables_length`) SHALL mostrar el buscador (`dataTables_filter`) a la
izquierda y el selector "mostrar N registros" (`dataTables_length`) a la derecha. Este
reordenamiento SHALL aplicar únicamente a `GRID_TAREAS_COLUMNA`, sin afectar la barra superior de
otras grillas del formulario (por ejemplo `GRID_ARCHIVADOS`).

#### Scenario: Buscador a la izquierda y cantidad de registros a la derecha
- **WHEN** se abre `#modal-tareas-columna` y se renderiza la barra superior de `GRID_TAREAS_COLUMNA`
- **THEN** el buscador aparece a la izquierda y el selector "mostrar N registros" aparece a la
  derecha

#### Scenario: Otras grillas del formulario no cambian su orden
- **WHEN** se visualiza la barra superior de `GRID_ARCHIVADOS` u otra grilla del formulario
- **THEN** el orden de su buscador y selector de cantidad de registros permanece igual que antes de
  este cambio
