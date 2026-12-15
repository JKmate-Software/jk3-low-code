## Purpose

Permite, desde el detalle de un ticket interno (`abm/detalleTicketInterno`), vincular una tarea
propia ya existente o crear una tarea nueva ya asociada al ticket actual, sin tener que ir a
`abm/misTareas`.

## ADDED Requirements

### Requirement: Vincular tarea existente desde detalleTicketInterno
El sistema SHALL permitir, desde un botón "vincular tarea" en `detalleTicketInterno`, abrir una
modal con una grilla seleccionable (`SELGRID` con clases `tabla-reducida tabla-select`) de las
tareas propias activas del usuario logueado, poblada mediante
`WebserviceJKMT.Ejecutar('GET_ASIGNACION_DESARROLLADORES', { IN_COD_DESARROLLADOR: codDesarrollador,
IN_TERMINADAS: 0 })` (no `GET_ASIGNACION_DESC`, que no devuelve los campos necesarios para vincular
sin pérdida de datos — ver `design.md`). Seleccionar una fila SHALL únicamente marcar la selección
(vía el evento `SeleccionFila` de la grilla) sin ejecutar ninguna acción. Un botón "Vincular" dentro
de la modal SHALL ejecutar `WebserviceJKMT.Ejecutar('UDP_ASIGNACION_JK3', ...)` con todos los datos
originales de la tarea seleccionada (la fila recibida por `SeleccionFila`) más `NRO_TICKET` fijado
al ticket actual (`codReclamo`), sin abrir ningún modal de edición intermedio.

#### Scenario: Vincular una tarea propia existente al ticket actual
- **WHEN** el usuario abre la modal de "vincular tarea" en `detalleTicketInterno`, selecciona una
  fila de la grilla de tareas propias y hace click en "Vincular"
- **THEN** se ejecuta `UDP_ASIGNACION_JK3` con los datos originales de esa tarea y `NRO_TICKET`
  igual al ticket actual, la modal se cierra y `recargarTareas()` recarga `GRID_TAREAS` mostrando la
  tarea recién vinculada

#### Scenario: Seleccionar una fila no dispara ninguna acción
- **WHEN** el usuario selecciona una fila de la grilla de tareas propias dentro de la modal de
  "vincular tarea"
- **THEN** no se ejecuta ningún webservice ni se modifica ninguna tarea hasta que se presiona el
  botón "Vincular"

#### Scenario: Cerrar la modal sin vincular no modifica nada
- **WHEN** el usuario cierra la modal de "vincular tarea" sin haber presionado "Vincular"
- **THEN** ninguna tarea se modifica y `GRID_TAREAS` no se recarga

### Requirement: Vincular tarea nueva desde detalleTicketInterno
El sistema SHALL permitir, desde un botón "vincular tarea nueva" en `detalleTicketInterno`, abrir el
modal de creación de tarea (`#modal-agregar-tarea` / flujo `guardarNuevaTarea()` →
`SET_ASIGNACION_JK3`) con el campo de ticket asociado (`#txtAsignarTicket`) oculto y con su valor
fijado automáticamente al ticket actual (`codReclamo`), sin que el usuario pueda verlo ni editarlo.

#### Scenario: Crear una tarea nueva ya vinculada al ticket actual
- **WHEN** el usuario abre la modal de "vincular tarea nueva" en `detalleTicketInterno`, completa
  los datos requeridos y guarda
- **THEN** se ejecuta `SET_ASIGNACION_JK3` con `NRO_TICKET` igual al ticket actual sin que el usuario
  lo haya indicado, la modal se cierra y `recargarTareas()` recarga `GRID_TAREAS` mostrando la tarea
  recién creada

#### Scenario: El campo de ticket asociado no es visible en el modal de tarea nueva
- **WHEN** el usuario abre la modal de "vincular tarea nueva" desde `detalleTicketInterno`
- **THEN** el campo `#txtAsignarTicket` no está visible en el formulario del modal

#### Scenario: Cancelar el modal de tarea nueva no crea nada
- **WHEN** el usuario cierra la modal de "vincular tarea nueva" sin guardar
- **THEN** no se crea ninguna tarea y `GRID_TAREAS` no se recarga

### Requirement: El modal de creación de tarea desde misTareas no cambia
El sistema SHALL mantener sin cambios el comportamiento del modal de creación de tarea
(`#modal-agregar-tarea`) cuando se abre normalmente desde `abm/misTareas`: el campo de ticket
asociado (`#txtAsignarTicket`) SHALL seguir visible y editable como hasta ahora.

#### Scenario: Crear tarea desde misTareas sigue mostrando el campo de ticket
- **WHEN** el usuario abre la modal de creación de tarea desde `abm/misTareas`
- **THEN** el campo `#txtAsignarTicket` está visible y editable, igual que antes de este cambio
