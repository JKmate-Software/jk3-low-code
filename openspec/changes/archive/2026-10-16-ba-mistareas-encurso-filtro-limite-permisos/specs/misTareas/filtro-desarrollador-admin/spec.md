## MODIFIED Requirements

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
