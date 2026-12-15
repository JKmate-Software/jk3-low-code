# administrador_proyectos/vinculacion-webservices-browser Specification

## Purpose

Que el formulario Administrador de Proyectos (`1002011598`) tenga linkeados todos los
webservices y el browser que sus controles y eventos ya invocan, para que las 4 solapas
(Sprint, Dependencias, Documentos, Usuarios) y los botones Guardar/Actualizar funcionen
sin error de webservice no encontrado.

## Requirements

### Requirement: Carga de datos de las 4 solapas al elegir un proyecto
El sistema SHALL tener linkeados al formulario `1002011598` los webservices
`getSprintXProyectoFormAdminProy`, `getUsuariosXTareasFormAdminProy`,
`getDocumentosXTareasFormAdminProy` y `getDependenciasXTareasFormAdminProy`, de forma que
al seleccionar un proyecto se completen la grilla principal y las 4 solapas sin error de
webservice no encontrado.

#### Scenario: Seleccionar un proyecto carga grilla y solapas
- **WHEN** el usuario elige un proyecto en el combo de selección del formulario `1002011598`
- **THEN** la grilla principal y las solapas Sprint, Dependencias, Documentos y Usuarios se
  completan con los datos del proyecto, sin error de webservice no linkeado

### Requirement: Listado de tareas/actividades y sprints por proyecto
El sistema SHALL tener linkeados al formulario `1002011598` los webservices
`getSprintsXTareasFormAdminProy` y `getTareasActividadesFormAdminProy`, de forma que la
grilla principal y la solapa Sprint muestren las tareas/actividades y los sprints del
proyecto seleccionado.

#### Scenario: La grilla principal lista las actividades del proyecto
- **WHEN** el usuario elige un proyecto con actividades cargadas en
  `PROYECTOS_TAREAS_ACTIVIDADES`
- **THEN** la grilla principal del formulario `1002011598` las muestra

### Requirement: Dependencias de tareas vía BrowserDependencias
El sistema SHALL tener linkeado al formulario `1002011598` el browser
`BrowserDependencias`, de forma que el combo de dependencias de una tarea lo abra para
seleccionar otra actividad como dependencia.

#### Scenario: Abrir el selector de dependencias
- **WHEN** el usuario hace clic en el combo de dependencias de una tarea en la grilla o en
  la solapa Dependencias
- **THEN** se abre `BrowserDependencias` y permite elegir una actividad existente como
  dependencia

### Requirement: Persistencia de cambios en actividades y sprints
El sistema SHALL tener linkeados al formulario `1002011598` los webservices
`actualizaProyectosTareasAct` y `actualizarSprintsTareasAct`, de forma que Guardar en la
grilla principal persista en `PROYECTOS_TAREAS_ACTIVIDADES` (vía `PROC_ACT_PROYEC_TAREAS_ACTIV`)
y Guardar en la solapa Sprint persista en `SPRINTS_TAREAS_ACTIVIDADES` (vía
`PROC_AM_SPRINTS_TAREAS_ACTIV`).

#### Scenario: Guardar cambios en la grilla principal
- **WHEN** el usuario modifica una fila de la grilla principal y presiona Guardar
- **THEN** el cambio se persiste en `PROYECTOS_TAREAS_ACTIVIDADES` sin error de webservice
  no linkeado

#### Scenario: Guardar cambios en la solapa Sprint
- **WHEN** el usuario modifica una fila de la solapa Sprint y presiona Guardar
- **THEN** el cambio se persiste en `SPRINTS_TAREAS_ACTIVIDADES` sin error de webservice no
  linkeado
