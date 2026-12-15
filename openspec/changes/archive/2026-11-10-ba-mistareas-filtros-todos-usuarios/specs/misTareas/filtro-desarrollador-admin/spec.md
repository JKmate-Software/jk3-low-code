## REMOVED Requirements

### Requirement: Visibilidad del botón de filtros solo para administradores
**Reason**: El gate todo-o-nada sobre `BTN_FILTROS` negaba a usuarios no administradores el acceso a
filtros (Prioridad, Estado, Tipo, Empresa, Código de tarea, fechas) que no tienen relación con la
única capacidad sensible del panel (ver tareas de otro desarrollador). Se reemplaza por dos
requirements separados que distinguen la visibilidad del botón de la del selector de desarrollador.
**Migration**: Ver los requirements "Visibilidad del botón de filtros para cualquier usuario" y
"Visibilidad del selector de desarrollador solo para administradores" en esta misma capability.

## ADDED Requirements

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
