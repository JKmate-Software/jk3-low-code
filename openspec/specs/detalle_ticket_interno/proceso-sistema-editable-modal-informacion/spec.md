# proceso-sistema-editable-modal-informacion Specification

## Purpose

Permite ver y editar el proceso de sistema asociado a un ticket interno directamente desde el
modal "Editar informacion" de `abm/detalleTicketInterno`, sin tener que salir de esa pantalla.

## Requirements

### Requirement: Select de proceso de sistema en el modal de edición
El modal `modal-editar-informacion` de `abm/detalleTicketInterno` SHALL mostrar un select
"Proceso sistema" junto a los selects existentes (Prioridad, Usuario asignado, Tipo sistema,
Estado, Tipo Ticket), con el listado completo de `PROC_GET_PROCESO_SISTEMA_TODOS` (clave
`COD_PROCESO_SISTEMA`, descripción `PROCESO`).

#### Scenario: Abrir el modal muestra el select de proceso sistema
- **WHEN** un usuario hace click en `#btn-editar-informacion` de un ticket
- **THEN** el modal `modal-editar-informacion` muestra un select "Proceso sistema" con todas las
  opciones devueltas por `PROC_GET_PROCESO_SISTEMA_TODOS`

### Requirement: Precarga del proceso de sistema actual
Al abrir el modal, el select de proceso de sistema SHALL quedar preseleccionado con el
`COD_PROCESO_SISTEMA` actualmente asociado al ticket, obtenido de `PROC_GET_INFO_TICKET_PORTAL`.

#### Scenario: El ticket ya tiene un proceso asociado
- **WHEN** se abre `modal-editar-informacion` para un ticket cuyo `COD_PROCESO_SISTEMA` actual es
  distinto de nulo
- **THEN** el select "Proceso sistema" muestra ese proceso seleccionado, igual que ocurre hoy con
  Prioridad/Usuario asignado/Tipo sistema/Estado/Tipo Ticket

#### Scenario: El ticket no tiene proceso asociado
- **WHEN** se abre `modal-editar-informacion` para un ticket sin `COD_PROCESO_SISTEMA` asignado
- **THEN** el select "Proceso sistema" se muestra sin ninguna opción preseleccionada

### Requirement: Opcionalidad del select de proceso de sistema
El select "Proceso sistema" SHALL ser opcional: a diferencia de los selects obligatorios del modal
(Prioridad, Usuario asignado, Estado), el usuario SHALL poder guardar el modal sin seleccionar
ningún proceso, sin que el front-end bloquee el guardado por validación de campo requerido. Cuando
el select queda vacío (ticket sin proceso previo, sin tocar), el parámetro `P_COD_PROCESO_SISTEMA`
SHALL omitirse de la llamada; cuando el select ya viene precargado con un proceso (ticket con
proceso previo) y no se toca, SHALL reenviarse ese mismo valor (no se omite, porque el campo no
está vacío) — en ambos casos el resultado neto es que el proceso del ticket no cambia.

#### Scenario: Guardar sin seleccionar proceso sistema
- **WHEN** un usuario abre el modal de un ticket sin proceso asociado y hace click en "Guardar" sin
  tocar el select "Proceso sistema"
- **THEN** el modal guarda correctamente y el ticket queda sin proceso asociado (no se bloquea ni
  se exige la selección)

### Requirement: Persistencia del proceso de sistema elegido
Al confirmar el guardado del modal (`BTN_GUARDAR_INFO_CLICK`), el `COD_PROCESO_SISTEMA` elegido en
el select SHALL enviarse a `PROC_INS_MEN_TICKET_PORTAL` y quedar reflejado en el ticket.

#### Scenario: Cambiar el proceso de sistema y guardar
- **WHEN** un usuario cambia la selección del select "Proceso sistema" y hace click en "Guardar"
- **THEN** el ticket queda actualizado con el nuevo `COD_PROCESO_SISTEMA`, verificable releyendo el
  ticket (p. ej. con `PROC_GET_INFO_TICKET_PORTAL`)

#### Scenario: Guardar sin tocar el proceso de sistema
- **WHEN** un usuario modifica otro campo del modal (por ejemplo Prioridad) sin tocar el select
  "Proceso sistema" y hace click en "Guardar"
- **THEN** el `COD_PROCESO_SISTEMA` del ticket permanece sin cambios (no se vacía ni se pierde)

### Requirement: Proceso de sistema visible en el panel "Información"
El panel "Información" de `abm/detalleTicketInterno` (fuera del modal de edición) SHALL mostrar una
fila "Proceso sistema" con la ruta del proceso asociado al ticket (`PROCESOS_SISTEMAS.PROCESO`, ej.
`abm/prueba`), consistente con lo que muestran las opciones del select del modal. Tanto esta fila
como la precarga del select usan la ruta, no el nombre descriptivo del proceso.

#### Scenario: El panel "Información" muestra la ruta del proceso asociado
- **WHEN** se abre un ticket con un `COD_PROCESO_SISTEMA` asociado
- **THEN** el panel "Información" muestra una fila "Proceso sistema" con el valor de
  `PROCESOS_SISTEMAS.PROCESO` para ese proceso

#### Scenario: El panel "Información" indica cuando no hay proceso asociado
- **WHEN** se abre un ticket sin `COD_PROCESO_SISTEMA` asociado
- **THEN** la fila "Proceso sistema" del panel "Información" muestra "Sin proceso asociado"
