## ADDED Requirements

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
