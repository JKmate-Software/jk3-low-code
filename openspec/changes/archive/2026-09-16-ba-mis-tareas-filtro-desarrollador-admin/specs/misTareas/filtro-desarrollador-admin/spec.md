## Purpose

Permitir que los usuarios administradores del formulario `abm/misTareas` consulten las tareas de
cualquier desarrollador desde el menú de filtros ya existente, sin exponer esa capacidad a usuarios
no administradores.

## ADDED Requirements

### Requirement: Visibilidad del botón de filtros solo para administradores
El sistema SHALL mostrar el control `BTN_FILTROS` únicamente cuando la sesión del usuario logueado
tenga `_usuario.ES_ADMIN` igual a `1`. Para cualquier otro valor de `_usuario.ES_ADMIN` (incluido
`0`, `undefined` o ausente), el control `BTN_FILTROS` SHALL permanecer oculto y el panel
`COLLAPSE_FILTROS` SHALL permanecer colapsado, sin posibilidad de expandirlo desde la interfaz.

#### Scenario: Usuario administrador ve el botón de filtros
- **WHEN** un usuario con `_usuario.ES_ADMIN === 1` abre el formulario `abm/misTareas`
- **THEN** el control `BTN_FILTROS` se muestra visible en la barra superior del tablero

#### Scenario: Usuario no administrador no ve el botón de filtros
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` abre el formulario `abm/misTareas`
- **THEN** el control `BTN_FILTROS` permanece oculto y el tablero sigue cargando automáticamente
  solo las tareas del desarrollador logueado, igual que antes de este cambio

### Requirement: Búsqueda de tareas por desarrollador seleccionado
El sistema SHALL agregar un control de tipo botón "Buscar" dentro de `COLLAPSE_FILTROS`, ubicado al
final del panel (abajo a la derecha), después de todos los demás filtros. Al presionarlo, el sistema
SHALL recargar el tablero de tareas usando como filtro de desarrollador el valor actualmente
seleccionado en el control `CONTROL_FORM_17042370` ("Desarrollador"), en lugar del desarrollador
logueado. La búsqueda SHALL poder ejecutarse sin haber modificado ningún otro filtro del panel. Si el
control `CONTROL_FORM_17042370` no tiene ningún valor seleccionado al presionar "Buscar", el sistema
SHALL enviar el filtro de desarrollador vacío (`undefined`), trayendo las tareas de todos los
desarrolladores.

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
