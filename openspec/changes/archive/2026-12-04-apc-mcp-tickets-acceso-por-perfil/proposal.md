# Proposal

## Why

El 2026-11-21 se corrió en producción (`crear-prod`, base `CREAR_JK3`) el script
`workspace/provisorio-acceso-clientes-mcp.sql`. Ese script limita lo que ven y hacen los usuarios
externos que entran por el MCP Tickets (.NET). Se corrió fuera de un change, sin auditoría en
`DB_AUDITORIA_CAMBIOS` y sin pasar por DESARROLLO (`CREAR_JK3_DEV`).

DESARROLLO va adelante de producción, pero no tiene el script. Por eso, cuando un SP pasa de
DESARROLLO a producción, pisa el código MCP. Ya pasó: `GET_ASIGNACION_DESARROLLADORES` se modificó
en producción el 2026-12-03 y perdió su bloque. Además, `PROC_GET_TICKETS_ADMIN_PORTAL` nunca tuvo
el suyo. Hoy, en producción, un usuario externo puede listar tickets de cualquier cliente y tareas
de cualquier desarrollador.

Este change hace tres cosas:

- Documenta lo que se hizo en producción.
- Integra el script en DESARROLLO para que deje de pisarse.
- Deja listo el parche de producción para los dos SPs que quedaron sin el bloque.

## What Changes

- **Documentación retroactiva** del acceso por perfil (0 interno, 1 desarrollador de cliente,
  2 usuario de cliente) tal como quedó en producción, con las dos diferencias detectadas: las
  secciones 4.1 y 4.10 del script no están aplicadas.
- **DESARROLLO**, objetos nuevos:
  - Tabla `MCP_USUARIOS_CLIENTES`.
  - Excepción `EXC_MCP_SIN_ACCESO`.
  - Siete funciones `FN_MCP_*`.
  - `PROC_VALIDA_ACCESO_MCP`.
- **DESARROLLO**, 18 SPs existentes: se les agrega el bloque MCP sobre su código **actual de
  DESARROLLO**, nunca copiando el fuente de producción.
  - Son los 17 de la sección 4 del script, más `GET_ASIGNACION`. Ese SP ya llama en producción a
    `PROC_VALIDA_ACCESO_MCP('TAREAS_RESPONSABLE')`, una llamada anterior al script.
  - Para quien entra sin sesión MCP (JK3, portal), el comportamiento no cambia.
- **DESARROLLO**, datos de prueba en `MCP_USUARIOS_CLIENTES` que replican los de producción, y
  `DE_CREAR = 1` para los dos desarrolladores de FUTURO.
- **Producción**, parche manual de `PROC_GET_TICKETS_ADMIN_PORTAL` (4.1) y
  `GET_ASIGNACION_DESARROLLADORES` (4.10) sobre su código actual de producción. Lo corre el
  desarrollador; el agente no escribe en producción.
- **Fuera de alcance**: llevar a producción lo que DESARROLLO tiene adelantado en esos SPs. Se
  parchea a mano, y este change no sube esos SPs al repositorio de migraciones para producción.

## Capabilities

### New Capabilities

- `mcp_tickets/acceso-usuarios-externos`: qué puede ver y hacer cada perfil de usuario que entra
  por el MCP Tickets. Cubre tickets, mensajes, tareas, agendas, presupuestos y búsqueda de
  clientes, y la garantía de que sin sesión MCP nada cambia.

### Modified Capabilities

Ninguna.

## Impact

- **Código / formulario afectado**: no se toca ningún formulario. Los 18 SPs modificados los
  consumen los formularios de abajo, a través de webservices con el mismo nombre (resultado de
  `JKMT_DONDE_SE_USA` en DESARROLLO). En todos los casos el riesgo es **MEDIO**: cambia solo la
  lógica interna y la firma se mantiene. Además, el bloque nuevo solo actúa con sesión MCP
  (`USER_SESSION.COD_USUARIO`), que JK3 no carga.

  | SP | Consumidores |
  |---|---|
  | `PROC_GET_TICKETS_ADMIN_PORTAL` | `abm/dashboardTicketsCliente`, `abm/dashboardTicketsInterno`, `abm/misTareas`, `abm/misTicketsInterno`, `abm/pruebaAdjuntos` |
  | `PROC_GET_HITOS_TICKET_PORTAL` | `abm/agendaEventoTickets`, `abm/detalleTicket`, `abm/detalleTicketInterno`, `abm/pruebaAdjuntos` |
  | `PROC_GET_PRES_TICKET_PORTAL` | `abm/detalleTicket`, `abm/detalleTicketInterno`, `abm/emisioncomprobantev2`, `abm/pruebaAdjuntos` |
  | `PROC_GET_INFO_TICKET_PORTAL` | `abm/agendaEvento`, `abm/agendaEventoTickets`, `abm/agendaEventoTicketsErr`, `abm/detalleTicket`, `abm/detalleTicketInterno`, `abm/emisioncomprobantev2`, `abm/pruebaAdjuntos` |
  | `PROC_INS_MEN_TICKET_PORTAL` | `abm/detalleTicket`, `abm/detalleTicketInterno`, `abm/pruebaAdjuntos` |
  | `PROC_GET_AGENDAS_TICKET_ADMIN` | `abm/detalleTicket`, `abm/detalleTicketInterno`, `abm/misTareas`, `abm/pruebaAdjuntos` |
  | `PROC_GRABAR_EVENTO` | `abm/agendaEvento`, `abm/agendaEventoTickets`, `abm/agendaEventoTicketsErr` |
  | `PROC_GET_EVTOS_X_USUARIO` | `abm/agendaEvento`, `abm/agendaEventoTickets`, `abm/agendaEventoTicketsErr` |
  | `PROC_CHECK_DISPONIB_AGENDAS` | `abm/agendaEventoTickets`, `abm/agendaEventoTicketsErr` |
  | `PROC_INSERT_MENSAJE_RECLAMO_JK3` | `abm/emisionreclamo`, `abm/ingreso_reclamo` |
  | `GET_ASIGNACION_DESARROLLADORES` | `abm/agendaEventoTickets`, `abm/control_horarios_desarrolladores`, `abm/detalleTicketInterno`, `abm/misTareas` |
  | `PROC_GET_MENSAJES_ASIGNACION` | `abm/Mensajes_Asignacion`, `abm/misTareas` |
  | `PROC_INSERT_MENSAJES_ASIGNACION` | `abm/Mensajes_Asignacion`, `abm/misTareas` |
  | `UDP_ASIGNACION_JK3` | `abm/control_horarios_desarrolladores`, `abm/detalleTicketInterno`, `abm/panel_desarrolladores` |
  | `SET_ORDEN_KANBAN_ASIGNACION` | `abm/misTareas` |
  | `SET_ASIGNACION_JK3` | `abm/detalleTicketInterno`, `abm/panel_desarrolladores` |
  | `PROC_GET_CLIENTES_X_NOMBRE` | `abm/listadoDeParcelasEstados` |
  | `GET_ASIGNACION` | consumidores no relevados: solo suma la llamada que ya tiene en producción |

  Fuera de JK3, el consumidor principal es el MCP Tickets (.NET, `functions.json`), que es el que
  carga la sesión MCP.
- **Tools MCP para el cambio estructural**: ninguna (no hay cambios de formulario).
- **Cambios de BD**: scripts en `db-scripts/MCPTickets/`:
  - `pendientes/01` a `04`: objetos nuevos.
  - `pendientes/06` a `23`: SPs existentes, cada uno con su rollback en `rollback/`.
  - `datos-prueba/mcp-usuarios-clientes.sql`.

  Parche de producción en `openspec/changes/apc-mcp-tickets-acceso-por-perfil/produccion/`, fuera
  del flujo de `db-scripts/`.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna.
- **Migraciones**: al archivar, los SPs de este change **no** se deben aplicar en producción desde
  el repositorio central:
  - Arrastrarían lo que DESARROLLO tiene adelantado.
  - `CREATE TABLE` y `CREATE EXCEPTION` fallarían porque esos objetos ya existen en producción.
