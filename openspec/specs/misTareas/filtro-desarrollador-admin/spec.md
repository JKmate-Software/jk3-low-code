# filtro-desarrollador-admin Specification

## Purpose

Permitir que los usuarios administradores del formulario `abm/misTareas` consulten las tareas de
cualquier desarrollador desde el menú de filtros ya existente, sin exponer esa capacidad a usuarios
no administradores.

## Requirements

### Requirement: Visibilidad del botón de filtros para cualquier usuario
El sistema SHALL mostrar el control `BTN_FILTROS` a cualquier usuario logueado en `abm/misTareas`,
sin condicionar su visibilidad a `_usuario.ES_ADMIN`.

#### Scenario: Usuario administrador ve el botón de filtros
- **WHEN** un usuario con `_usuario.ES_ADMIN === 1` abre el formulario `abm/misTareas`
- **THEN** el control `BTN_FILTROS` se muestra visible en la barra superior del tablero

#### Scenario: Usuario no administrador también ve el botón de filtros
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` abre el formulario `abm/misTareas`
- **THEN** el control `BTN_FILTROS` se muestra visible en la barra superior del tablero, y puede
  abrir `COLLAPSE_FILTROS` con normalidad

### Requirement: Visibilidad del selector de desarrollador solo para administradores
Dentro de `COLLAPSE_FILTROS`, el sistema SHALL mostrar los controles `CONTROL_FORM_17042370`
("Desarrollador"), `CONTROL_FORM_17042369` ("Desarrollador responsable") y los badges
`CONTROL_FORM_17042398`/`CONTROL_FORM_17042400` ("Mis tareas"/"Todo el equipo") únicamente cuando
`_usuario.ES_ADMIN` sea igual a `1` -- los cuatro exponen o permiten pedir tareas de otro
desarrollador (el badge "Todo el equipo" equivale a vaciar el select Desarrollador). Para
cualquier otro valor (incluido `0`, `undefined` o ausente), esos controles SHALL permanecer
ocultos, sin afectar la visibilidad ni el funcionamiento del resto de los filtros del panel
(Prioridad, Tipo, Empresa, Código de tarea, fechas).

#### Scenario: Usuario administrador ve el selector de desarrollador
- **WHEN** un usuario con `_usuario.ES_ADMIN === 1` abre `COLLAPSE_FILTROS`
- **THEN** el control `CONTROL_FORM_17042370` ("Desarrollador") se muestra

#### Scenario: Usuario no administrador no ve el selector de desarrollador
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` abre `COLLAPSE_FILTROS`
- **THEN** el control `CONTROL_FORM_17042370` ("Desarrollador") permanece oculto

#### Scenario: Usuario no administrador no ve el selector de desarrollador responsable
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` abre `COLLAPSE_FILTROS`
- **THEN** el control `CONTROL_FORM_17042369` ("Desarrollador responsable") permanece oculto

#### Scenario: Usuario no administrador no ve los badges de alcance de equipo
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` abre `COLLAPSE_FILTROS`
- **THEN** los badges "Mis tareas" (`CONTROL_FORM_17042398`) y "Todo el equipo"
  (`CONTROL_FORM_17042400`) permanecen ocultos

#### Scenario: El contador de filtros activos no cuenta el filtro de desarrollador forzado
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` abre el panel de filtros sin tocar ningún
  control
- **THEN** el contador de filtros activos sobre `BTN_FILTROS` muestra 0, sin contar el filtro de
  desarrollador forzado al propio usuario como un filtro elegido

#### Scenario: Usuario no administrador usa el resto de los filtros del panel con normalidad
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` abre `COLLAPSE_FILTROS` y carga valores en
  Prioridad, Estado, Tipo, Empresa, Código de tarea o fechas, y presiona "Buscar"
- **THEN** el tablero se recarga aplicando esos filtros con normalidad, igual que para un usuario
  administrador

#### Scenario: Usuario no administrador sigue viendo por defecto solo sus propias tareas
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` abre el formulario `abm/misTareas` sin tocar
  ningún filtro
- **THEN** el tablero carga únicamente las tareas del desarrollador logueado, sin exponerle forma
  alguna de pedir las de otro desarrollador

### Requirement: Restauración de filtros de URL para usuarios no administradores
Al cargar `abm/misTareas` con filtros presentes en la URL (`desarrollador`, `desarrolladorNombre`,
`desarrolladorResp`, `desarrolladorRespNombre`, `prioridad`, `estado`, `tipo`, `tipoNombre`,
`empresa`, `empresaNombre`, `codigoTarea`, `fechaDesde`, `fechaHasta`), el sistema SHALL restaurar y
aplicar esos filtros para cualquier usuario, incluidos los no administradores, con la única excepción
de `desarrollador`/`desarrolladorNombre`/`desarrolladorResp`/`desarrolladorRespNombre`: para un
usuario con `_usuario.ES_ADMIN !== 1`, esos cuatro parámetros SHALL ignorarse y eliminarse de la URL,
forzando el filtro de desarrollador al desarrollador logueado y dejando sin efecto el filtro de
desarrollador responsable. El sistema SHALL expandir `COLLAPSE_FILTROS` al cargar siempre que haya al
menos un filtro válido (tras aplicar la exclusión anterior) presente en la URL, sin condicionar esa
expansión a `_usuario.ES_ADMIN`. Además, para un usuario con `_usuario.ES_ADMIN !== 1` el sistema
SHALL NOT escribir esos cuatro parámetros en la URL en ningún momento posterior (ej. al presionar
"Buscar" o "Limpiar"), ni siquiera con el valor forzado al propio desarrollador -- a diferencia de un
administrador, para quien sí se reflejan en la URL.

#### Scenario: Usuario no administrador llega con un filtro de Prioridad en la URL
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` abre `abm/misTareas` con el parámetro `prioridad`
  presente en la URL
- **THEN** el panel `COLLAPSE_FILTROS` se muestra expandido con ese filtro de Prioridad ya aplicado
  y el tablero recargado en consecuencia

#### Scenario: Usuario no administrador llega con un filtro de desarrollador en la URL
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` abre `abm/misTareas` con los parámetros
  `desarrollador`/`desarrolladorNombre`/`desarrolladorResp`/`desarrolladorRespNombre` presentes en
  la URL (link compartido o manipulación manual)
- **THEN** el sistema ignora y elimina esos cuatro parámetros de la URL, y el tablero sigue
  mostrando únicamente las tareas del desarrollador logueado, sin aplicar ningún filtro de
  desarrollador responsable

#### Scenario: Usuario no administrador nunca ve su propio filtro de desarrollador reflejado en la URL
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` interactúa con el panel de filtros (ej.
  presiona "Buscar" o "Limpiar")
- **THEN** la URL nunca incluye `desarrollador`, `desarrolladorNombre`, `desarrolladorResp` ni
  `desarrolladorRespNombre`, aunque internamente el filtro de desarrollador quede forzado al
  propio usuario

#### Scenario: Usuario administrador conserva el comportamiento existente
- **WHEN** un usuario con `_usuario.ES_ADMIN === 1` abre `abm/misTareas` con cualquier combinación de
  filtros presentes en la URL, incluido `desarrollador`
- **THEN** todos los filtros se restauran y aplican igual que antes de este change

### Requirement: Búsqueda de tareas por desarrollador seleccionado
El sistema SHALL agregar un control de tipo botón "Buscar" dentro de `COLLAPSE_FILTROS`, ubicado al
final del panel (abajo a la derecha), después de todos los demás filtros. Al presionarlo, el sistema
SHALL recargar el tablero de tareas usando como filtro de desarrollador el valor actualmente
seleccionado en el control `CONTROL_FORM_17042370` ("Desarrollador"), en lugar del desarrollador
logueado. La búsqueda SHALL poder ejecutarse sin haber modificado ningún otro filtro del panel. Si el
control `CONTROL_FORM_17042370` no tiene ningún valor seleccionado al presionar "Buscar", el sistema
SHALL enviar el filtro de desarrollador vacío (`undefined`), trayendo las tareas de todos los
desarrolladores. Este filtro SHALL aplicar también a la columna `EN_CURSO`: no es una columna aparte
del resto del tablero a este efecto, sino que refleja el mismo desarrollador (o "todos") vigente en
cada momento.

#### Scenario: Admin busca las tareas de otro desarrollador
- **WHEN** un usuario administrador selecciona un desarrollador distinto al propio en
  `CONTROL_FORM_17042370` y presiona el botón "Buscar"
- **THEN** el tablero se recarga mostrando las tareas del desarrollador seleccionado

#### Scenario: Admin busca sin tocar ningún filtro puntual
- **WHEN** un usuario administrador abre el panel de filtros (con el select "Desarrollador" ya
  preseleccionado en el propio, ver requirement de preselección) y presiona "Buscar" sin haber
  tocado ningún filtro
- **THEN** el tablero se recarga usando los valores por defecto vigentes en ese momento (el
  desarrollador logueado, al seguir seleccionado), sin mostrar ningún error

#### Scenario: Admin deselecciona el filtro de desarrollador y busca
- **WHEN** un usuario administrador deselecciona explícitamente cualquier valor de
  `CONTROL_FORM_17042370` (queda vacío) y presiona "Buscar"
- **THEN** el tablero se recarga mostrando las tareas de todos los desarrolladores, sin mostrar
  ningún error

#### Scenario: EN_CURSO refleja el desarrollador seleccionado
- **WHEN** un usuario administrador selecciona un desarrollador distinto al propio en
  `CONTROL_FORM_17042370` y presiona "Buscar"
- **THEN** la columna `EN_CURSO` muestra únicamente las tareas en curso de ese desarrollador
  seleccionado, no las del admin logueado

#### Scenario: EN_CURSO muestra todos los desarrolladores en la vista combinada
- **WHEN** un usuario administrador deja el filtro de desarrollador vacío ("todos") y presiona
  "Buscar"
- **THEN** la columna `EN_CURSO` muestra las tareas en curso de todos los desarrolladores que tengan
  alguna, no sólo las del admin logueado

#### Scenario: EN_CURSO en la vista combinada también muestra las tareas de descanso de todos
- **WHEN** un usuario administrador deja el filtro de desarrollador vacío ("todos") y, entre las
  tareas en curso de los distintos desarrolladores visibles, alguna tiene `ES_DESCANSO = 1`
  (sea del admin logueado o de cualquier otro desarrollador)
- **THEN** esa tarea de descanso se muestra igual en la columna `EN_CURSO` de la vista combinada,
  sin ningún filtro adicional por `ES_DESCANSO` -- la vista combinada no oculta descansos de nadie

#### Scenario: EN_CURSO en la vista de un solo desarrollador sigue mostrando los descansos
- **WHEN** un usuario administrador selecciona un desarrollador puntual en `CONTROL_FORM_17042370`
  (o un desarrollador ve su propio tablero) y ese desarrollador tiene una tarea de descanso
  (`ES_DESCANSO = 1`) en curso
- **THEN** la columna `EN_CURSO` sigue mostrando esa tarea de descanso, igual que antes de este
  change

### Requirement: Preselección del desarrollador logueado en el filtro
Al abrir el formulario `abm/misTareas`, el sistema SHALL mostrar el control `CONTROL_FORM_17042370`
("Desarrollador") con el desarrollador de la sesión actual preseleccionado, una vez poblado el select.

#### Scenario: Admin abre el panel de filtros por primera vez
- **WHEN** un usuario administrador abre `COLLAPSE_FILTROS` sin haber tocado ningún filtro todavía
- **THEN** el control "Desarrollador" muestra seleccionado al desarrollador de la sesión actual

### Requirement: Filtros del panel poblados dinámicamente contra la base
El sistema SHALL poblar, al cargar el formulario, las opciones de los controles "Desarrollador"
(`CONTROL_FORM_17042370`), "Desarrollador responsable" (`CONTROL_FORM_17042369`), "Tipo"
(`CONTROL_FORM_17042372`) y "Empresa" (`CONTROL_FORM_17042373`) consultando la base de datos. Las
opciones de "Prioridad" (`CONTROL_FORM_17042368`) y "Estado" (`CONTROL_FORM_17042371`) SHALL
precargarse con una lista fija de valores, sin consultar la base.

#### Scenario: Admin abre el panel de filtros con las bases pobladas
- **WHEN** un usuario administrador abre `COLLAPSE_FILTROS`
- **THEN** los selects "Desarrollador", "Desarrollador responsable", "Tipo" y "Empresa" muestran
  opciones cargadas desde la base, y "Prioridad" y "Estado" muestran sus opciones fijas

### Requirement: Búsqueda de tareas por código de tarea
El sistema SHALL agregar un control de tipo texto "Código de tarea" dentro de `COLLAPSE_FILTROS`. Al
presionar "Buscar" con un valor numérico cargado en ese control, el sistema SHALL recargar el tablero
mostrando únicamente la tarea cuyo código coincide exactamente con el valor ingresado. Si el valor
ingresado no es un número, o el control está vacío, el sistema SHALL ignorar ese filtro (sin mostrar
error) y aplicar el resto de los filtros seleccionados con normalidad.

#### Scenario: Admin busca por un código de tarea existente
- **WHEN** un usuario administrador ingresa el código de una tarea existente en "Código de tarea" y
  presiona "Buscar"
- **THEN** el tablero se recarga mostrando únicamente esa tarea

#### Scenario: Admin ingresa un valor no numérico en el código de tarea
- **WHEN** un usuario administrador ingresa un valor no numérico en "Código de tarea" y presiona
  "Buscar"
- **THEN** el sistema ignora ese filtro sin mostrar error y recarga el tablero según el resto de los
  filtros seleccionados

### Requirement: Sincronización visual de los badges al clickearlos
Al clickear el badge "Mis tareas" (`CONTROL_FORM_17042398`) o el badge "Todo el equipo"
(`CONTROL_FORM_17042400`) en el panel `COLLAPSE_FILTROS`, el sistema SHALL marcar visualmente como
activo el badge clickeado y SHALL desmarcar el otro badge, además del comportamiento de filtrado ya
existente (actualizar `codDesarrolladorFiltro`, la URL y recargar el tablero).

#### Scenario: Click en "Mis tareas"
- **WHEN** el usuario admin clickea el badge "Mis tareas" (`CONTROL_FORM_17042398`) en
  `170421183-FORM_ONLOAD.js`
- **THEN** `CONTROL_FORM_17042398` queda marcado visualmente como activo y `CONTROL_FORM_17042400`
  queda desmarcado

#### Scenario: Click en "Todo el equipo"
- **WHEN** el usuario admin clickea el badge "Todo el equipo" (`CONTROL_FORM_17042400`) en
  `170421183-FORM_ONLOAD.js`
- **THEN** `CONTROL_FORM_17042400` queda marcado visualmente como activo y `CONTROL_FORM_17042398`
  queda desmarcado

### Requirement: Sincronización visual de los badges al aplicar el filtro por select/Buscar
Al aplicar el filtro de desarrollador mediante el control `CONTROL_FORM_17042370` y el botón
"Buscar" (`170421183-170422529-BTN_BUSCAR_FILTROS_CLICK.js`), el sistema SHALL actualizar el estado
visual de los badges `CONTROL_FORM_17042398` ("Mis tareas") y `CONTROL_FORM_17042400` ("Todo el
equipo") según el valor resultante de `codDesarrolladorFiltro` comparado contra `codDesarrollador`
(el desarrollador de la sesión), sin alterar qué desarrollador queda filtrado ni los datos que trae
el tablero.

#### Scenario: Filtro aplicado con el propio desarrollador seleccionado
- **WHEN** el usuario admin selecciona su propio desarrollador en `CONTROL_FORM_17042370` y presiona
  "Buscar", de forma que `codDesarrolladorFiltro === codDesarrollador`
- **THEN** `CONTROL_FORM_17042398` ("Mis tareas") queda marcado visualmente como activo y
  `CONTROL_FORM_17042400` ("Todo el equipo") queda desmarcado

#### Scenario: Filtro aplicado sin desarrollador seleccionado
- **WHEN** el usuario admin deja `CONTROL_FORM_17042370` vacío y presiona "Buscar", de forma que
  `codDesarrolladorFiltro === undefined`
- **THEN** `CONTROL_FORM_17042400` ("Todo el equipo") queda marcado visualmente como activo y
  `CONTROL_FORM_17042398` ("Mis tareas") queda desmarcado

#### Scenario: Filtro aplicado con un desarrollador distinto al propio
- **WHEN** el usuario admin selecciona en `CONTROL_FORM_17042370` un desarrollador distinto al de su
  sesión y presiona "Buscar"
- **THEN** ni `CONTROL_FORM_17042398` ("Mis tareas") ni `CONTROL_FORM_17042400` ("Todo el equipo")
  quedan marcados visualmente como activos

#### Scenario: Carga inicial con filtro restaurado desde la URL
- **WHEN** el formulario `abm/misTareas` se carga con un filtro de desarrollador persistido en la
  URL (bloque de restauración de `170421183-FORM_ONLOAD.js`, líneas 118-140)
- **THEN** el sistema aplica al badge correspondiente (`CONTROL_FORM_17042398` o
  `CONTROL_FORM_17042400`, o ninguno si el desarrollador restaurado es un tercero) el mismo estado
  visual que resultaría de aplicar ese mismo filtro manualmente, sin requerir interacción del
  usuario

### Requirement: Filtro "Desarrollador responsable" es consistente en todo el tablero
Cuando el control `CONTROL_FORM_17042369` ("Desarrollador responsable") tiene un valor seleccionado
(`codDesarrolladorRespFiltro` definido), el sistema SHALL mostrar en el Kanban principal (todas las
columnas, alimentadas por `GET_ASIGNACION_DESARROLLADORES` con `IN_COD_DESARROLLADOR_RESP` igual al
valor filtrado) únicamente las tareas cuyo `COD_DESARROLLADOR_RESP` coincide con ese valor -- con el
mismo criterio que ya aplica el panel "En curso" (ver `panel-en-curso-filtro-responsable`).

#### Scenario: El Kanban principal respeta el filtro de responsable igual que el panel En curso
- **WHEN** un administrador selecciona un valor en `CONTROL_FORM_17042369` y presiona "Buscar"
- **THEN** todas las columnas del Kanban principal SHALL mostrar únicamente tareas cuyo
  `COD_DESARROLLADOR_RESP` coincide con el valor filtrado, y el panel "En curso" SHALL mostrar el
  mismo subconjunto de tareas que el Kanban principal para ese filtro
