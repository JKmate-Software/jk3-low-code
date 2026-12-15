# vinculacion-tarea-interna Specification

## Purpose

Permite, desde el detalle de un ticket interno (`abm/detalleTicketInterno`), vincular una tarea
propia ya existente o crear una tarea nueva ya asociada al ticket actual, sin tener que ir a
`abm/misTareas`.

## Requirements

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

Además, al abrirse, el modal SHALL precargar los siguientes campos con los datos del ticket actual:
- **Nombre**: `[Ticket: <NRO_TICKET>] <TITULO del ticket>` (ej. `[Ticket: 1234] Error al imprimir
  comprobante de servicio`).
- **Descripción**: `RECLAMOS.PEDIDO_NORMALIZADO` del ticket; si está vacío/null, el primer mensaje
  del ticket.
- **Prioridad**: `RECLAMOS.PRIORIDAD` (texto) convertido a la escala numérica de
  `ASIGNACION_JK3.PRIORIDAD` según esta equivalencia fija: `SIN ASIGNAR` → sin prioridad (campo
  vacío), `BAJA` → 1, `MEDIA` → 2, `ALTA` → 3, `URGENTE` → 4, `CRITICA` → 5.
- **Desarrollador**: el usuario asignado al ticket (`COD_USUARIO_DESTINO` del registro de asignación
  vigente en `DET_RECLAMOS_USUARIOS`). Si el ticket no tiene usuario asignado, el campo SHALL quedar
  vacío para que se elija manualmente.
- **Empresa**: la empresa/cliente del ticket (`RECLAMOS.COD_CLIENTE` / `CLIENTES.NOMBRE`, expuestos
  por `PROC_GET_INFO_TICKET_PORTAL` como `COD_CLIENTE_TICKET`/`NOMBRE_CLIENTE_TICKET`). Si el ticket
  no tiene empresa asociada, el campo SHALL quedar vacío.

Todos los campos precargados SHALL seguir siendo editables antes de guardar.

Los campos obligatorios del modal SHALL coincidir con los de `abm/misTareas`
(`#modal-agregar-tarea`): únicamente Nombre, Descripción, Desarrollador y Tipo de tarea son
obligatorios (asterisco rojo, `<span style="color:red">*</span>`, y bloquean el guardado si están
vacíos). Responsable, Prioridad, Horas estimadas, Proceso sistema, Empresa y Fecha de compromiso
SHALL ser opcionales, sin asterisco, igual que en `misTareas`.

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

#### Scenario: El modal se abre con nombre, descripción, prioridad, desarrollador y empresa precargados
- **WHEN** el usuario abre la modal de "vincular tarea nueva" desde un ticket con pedido
  normalizado, prioridad, usuario asignado y empresa
- **THEN** el campo de nombre queda cargado con `[Ticket: <NRO_TICKET>] <TITULO>`, el de descripción
  con el `PEDIDO_NORMALIZADO` del ticket, el de prioridad con el valor numérico equivalente a la
  prioridad textual del ticket, el de desarrollador con el usuario asignado al ticket y el de empresa
  con la empresa/cliente del ticket, y el usuario puede guardar la tarea sin completar nada más

#### Scenario: Descripción cae al primer mensaje si no hay pedido normalizado
- **WHEN** el usuario abre la modal de "vincular tarea nueva" desde un ticket sin
  `PEDIDO_NORMALIZADO` cargado
- **THEN** el campo de descripción queda precargado con el texto del primer mensaje del ticket

#### Scenario: Desarrollador queda vacío si el ticket no tiene usuario asignado
- **WHEN** el usuario abre la modal de "vincular tarea nueva" desde un ticket sin usuario asignado
- **THEN** el campo de desarrollador queda vacío para que el usuario lo elija manualmente

#### Scenario: Empresa queda vacía si el ticket no tiene empresa asociada
- **WHEN** el usuario abre la modal de "vincular tarea nueva" desde un ticket sin empresa/cliente
  asociado
- **THEN** el campo de empresa queda vacío para que el usuario lo elija manualmente

#### Scenario: Los campos precargados siguen siendo editables
- **WHEN** el usuario abre la modal de "vincular tarea nueva" con los campos precargados
- **THEN** puede modificar el nombre, la descripción, la prioridad y/o el desarrollador antes de
  guardar, y la tarea se crea con los valores finales que haya dejado en el formulario

#### Scenario: Los campos obligatorios coinciden con misTareas
- **WHEN** el usuario abre la modal de "vincular tarea nueva" y completa solo Nombre, Descripción,
  Desarrollador y Tipo de tarea, dejando Responsable, Prioridad y Horas estimadas vacíos
- **THEN** la tarea se guarda correctamente (`SET_ASIGNACION_JK3` se ejecuta y la modal se cierra),
  igual que en `abm/misTareas`

### Requirement: El modal de creación de tarea desde misTareas no cambia
El sistema SHALL mantener sin cambios el comportamiento del modal de creación de tarea
(`#modal-agregar-tarea`) cuando se abre normalmente desde `abm/misTareas`: el campo de ticket
asociado (`#txtAsignarTicket`) SHALL seguir visible y editable como hasta ahora.

#### Scenario: Crear tarea desde misTareas sigue mostrando el campo de ticket
- **WHEN** el usuario abre la modal de creación de tarea desde `abm/misTareas`
- **THEN** el campo `#txtAsignarTicket` está visible y editable, igual que antes de este cambio
