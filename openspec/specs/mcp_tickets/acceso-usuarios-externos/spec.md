# acceso-usuarios-externos Specification
## Purpose

Limitar lo que ve y hace en la base `CREAR_JK3` cada usuario externo que entra por el MCP Tickets,
según su perfil. JK3, el portal y los usuarios internos no cambian.

## Requirements
### Requirement: Perfil del usuario de la sesión MCP
El perfil se resuelve con `FN_MCP_PERFIL` a partir de `USER_SESSION.COD_USUARIO` y de
`USUARIOS.PROPIO` / `USUARIOS.DE_CREAR`:

- 0 = interno (`PROPIO = 1`) o sin sesión MCP.
- 1 = desarrollador de cliente (`PROPIO = 0`, `DE_CREAR = 1`).
- 2 = usuario de cliente (`PROPIO = 0`, `DE_CREAR = 0`).

Un usuario que no existe en `USUARIOS` MUST resolverse como perfil 2.

#### Scenario: Sin sesión MCP
- **WHEN** un SP se ejecuta desde JK3 o el portal, sin `USER_SESSION.COD_USUARIO`
- **THEN** `FN_MCP_PERFIL` devuelve 0 y ninguna validación MCP restringe la operación

#### Scenario: Desarrollador de cliente
- **WHEN** la sesión MCP es de DEV-PGAONA (`PROPIO = 0`, `DE_CREAR = 1`)
- **THEN** `FN_MCP_PERFIL` devuelve 1

#### Scenario: Usuario inexistente
- **WHEN** `USER_SESSION.COD_USUARIO` no existe en `USUARIOS`
- **THEN** `FN_MCP_PERFIL` devuelve 2 y el usuario no tiene acceso a ningún cliente

### Requirement: Clientes accesibles por perfil
`FN_MCP_ACCESO_CLIENTE` MUST permitir un cliente según el perfil:

- Perfil 0: siempre.
- Perfil 1: solo si está en `MCP_USUARIOS_CLIENTES` para su usuario.
- Perfil 2: solo si está en `CLIENTES_USUARIOS` para su usuario.

Un cliente `NULL` MUST negarse a los perfiles 1 y 2.

#### Scenario: Desarrollador con cliente asignado
- **WHEN** DEV-PGAONA consulta el cliente 501777, asignado en `MCP_USUARIOS_CLIENTES`
- **THEN** el acceso se permite

#### Scenario: Desarrollador con cliente ajeno
- **WHEN** DEV-PGAONA consulta un cliente que no está en sus filas de `MCP_USUARIOS_CLIENTES`
- **THEN** el acceso se niega

### Requirement: Tickets visibles por cliente
Para los perfiles 1 y 2, las consultas de tickets MUST devolver solo tickets de clientes
accesibles. Esto aplica a `PROC_GET_TICKETS_ADMIN_PORTAL`, `PROC_GET_INFO_TICKET_PORTAL`,
`PROC_GET_HITOS_TICKET_PORTAL` y `PROC_GET_PRES_TICKET_PORTAL`.

Pedir un ticket de otro cliente MUST rechazarse con `EXC_MCP_SIN_ACCESO`. En el listado, el
responsable que completa el MCP con el usuario de la sesión MUST ignorarse para los perfiles 1 y 2.

#### Scenario: Listado de tickets de un desarrollador
- **WHEN** DEV-PGAONA ejecuta `listar_tickets` sin filtros
- **THEN** recibe solo tickets del cliente 501777

#### Scenario: Detalle de un ticket ajeno
- **WHEN** DEV-PGAONA pide `detalle_ticket` o `historial_ticket` de un ticket de otro cliente
- **THEN** la llamada falla con `EXC_MCP_SIN_ACCESO` ("No tenes acceso al ticket ...")

#### Scenario: Historial para usuario de cliente
- **WHEN** un usuario de perfil 2 pide `historial_ticket` de un ticket de su cliente
- **THEN** recibe solo los mensajes visibles para el cliente, sin los internos

### Requirement: Mensajes de usuario de cliente
En `PROC_INS_MEN_TICKET_PORTAL`, un usuario de perfil 2 MUST poder agregar solo el texto del
mensaje, en tickets de su cliente. El SP MUST descartar cualquier cambio que intente hacer en:

- interno o cotización interna;
- horas o valor de cotización;
- destinatario;
- prioridad, tipo de sistema, tipo de ticket o resultado;
- pedido normalizado o proceso.

#### Scenario: Intento de mensaje interno
- **WHEN** un usuario de perfil 2 llama a `agregar_mensaje_ticket` con `P_ES_INTERNO = 1` y una
  nueva prioridad
- **THEN** se graba solo el mensaje, como no interno y sin cambio de prioridad

#### Scenario: Mensaje sin texto
- **WHEN** un usuario de perfil 2 envía solo cambios de gestión, sin mensaje
- **THEN** la llamada se rechaza con la validación existente de mensaje vacío

### Requirement: Alta de tickets por usuarios externos
En `PROC_INSERT_MENSAJE_RECLAMO_JK3`:

- Los perfiles 1 y 2 MUST crear tickets solo para clientes accesibles.
- En un seguimiento, el perfil 1 MUST tener acceso al ticket, y el cliente del mensaje MUST ser
  el del ticket.
- El perfil 2 MUST NOT agregar seguimientos por esta vía.
- Los tickets que crea el perfil 2 MUST nacer en `COD_RESULTADO_RECLAMO = 12` (PARA REVISAR), sin
  datos de gestión.

#### Scenario: Ticket para su cliente
- **WHEN** un usuario de perfil 2 ejecuta `crear_ticket` para su cliente
- **THEN** el ticket se crea en estado PARA REVISAR, sin destinatario ni datos de gestión

#### Scenario: Ticket para otro cliente
- **WHEN** un usuario de perfil 1 o 2 ejecuta `crear_ticket` para un cliente no accesible
- **THEN** la llamada falla con `EXC_MCP_SIN_ACCESO`

### Requirement: Tareas de desarrolladores externos
Para el perfil 1:

- `GET_ASIGNACION_DESARROLLADORES`, `PROC_GET_MENSAJES_ASIGNACION` y
  `PROC_INSERT_MENSAJES_ASIGNACION` MUST admitir tareas propias o de compañeros (usuarios que
  comparten un cliente en `MCP_USUARIOS_CLIENTES`).
- `UDP_ASIGNACION_JK3` y `SET_ORDEN_KANBAN_ASIGNACION` MUST admitir solo tareas propias.
- Una tarea creada o editada MUST vincularse solo a tickets accesibles.
- `GET_ASIGNACION` MUST rechazarse.

El perfil 2 MUST NOT acceder a ninguna tarea.

#### Scenario: Tareas propias y de un compañero
- **WHEN** DEV-PGAONA ejecuta `listar_tareas_desarrollador`, primero sin `IN_COD_DESARROLLADOR` y
  después con 11164111 (DEV-GOJEDA)
- **THEN** recibe sus tareas y, después, las de DEV-GOJEDA

#### Scenario: Tareas de otra empresa
- **WHEN** DEV-PGAONA ejecuta `listar_tareas_desarrollador` con `IN_COD_DESARROLLADOR = 100936`
- **THEN** la llamada falla con `EXC_MCP_SIN_ACCESO`

#### Scenario: Editar la tarea de un compañero
- **WHEN** DEV-PGAONA comenta una tarea de DEV-GOJEDA y después intenta editarla o moverla en el
  tablero
- **THEN** el comentario se graba, y la edición y el movimiento fallan con `EXC_MCP_SIN_ACCESO`

#### Scenario: Crear tarea con ticket ajeno
- **WHEN** DEV-PGAONA ejecuta `crear_tarea` con un `NRO_TICKET` de otro cliente
- **THEN** la llamada falla con `EXC_MCP_SIN_ACCESO`; con un ticket de FUTURO se crea, aunque la
  tarea sea para otro desarrollador

#### Scenario: Usuario de cliente sin tareas
- **WHEN** un usuario de perfil 2 llama a `listar_tareas_desarrollador`, `crear_tarea` o
  `listar_comentarios_tarea`
- **THEN** la llamada falla con `EXC_MCP_SIN_ACCESO`

### Requirement: Agendas y presupuestos
- `PROC_GET_AGENDAS_TICKET_ADMIN`, `PROC_GRABAR_EVENTO`, `PROC_GET_EVTOS_X_USUARIO`,
  `PROC_CHECK_DISPONIB_AGENDAS` y `PROC_GET_PRES_TICKET_PORTAL` MUST rechazar al perfil 2.
- Para el perfil 1, agendas y presupuestos MUST limitarse a tickets accesibles y a tareas propias o
  de compañeros. Una consulta de agendas sin ticket ni tarea MUST rechazarse.

#### Scenario: Usuario de cliente pide agendas
- **WHEN** un usuario de perfil 2 llama a `agendas_ticket`, `agenda_usuario` o
  `presupuestos_ticket`
- **THEN** la llamada falla con `EXC_MCP_SIN_ACCESO`

#### Scenario: Desarrollador agenda un ticket ajeno
- **WHEN** DEV-PGAONA ejecuta `agendar_ticket` sobre un ticket de otro cliente
- **THEN** la llamada falla con `EXC_MCP_SIN_ACCESO`

### Requirement: Búsqueda de clientes
Para los perfiles 1 y 2, `PROC_GET_CLIENTES_X_NOMBRE` MUST devolver solo clientes accesibles. El
filtro MUST aplicarse antes del límite de filas.

#### Scenario: Buscar clientes como desarrollador
- **WHEN** DEV-PGAONA ejecuta `buscar_cliente` sin nombre
- **THEN** recibe solo FUTURO (501777)

### Requirement: Paridad entre DESARROLLO y producción
DESARROLLO (`CREAR_JK3_DEV`) MUST contener los mismos objetos de acceso MCP que producción, y
cada SP MUST conservar su bloque MCP: un pase de DESARROLLO a producción MUST NOT quitarlo.

#### Scenario: Pase de un SP a producción
- **WHEN** un SP de la lista pasa de DESARROLLO a producción
- **THEN** el SP de producción sigue llamando a las validaciones `FN_MCP_*` /
  `PROC_VALIDA_ACCESO_MCP`
