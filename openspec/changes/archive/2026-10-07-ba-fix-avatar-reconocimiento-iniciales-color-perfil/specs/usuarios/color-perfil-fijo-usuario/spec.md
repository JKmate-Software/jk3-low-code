## MODIFIED Requirements

### Requirement: Propagación del color en los puntos de identificación de usuario
En cada uno de los siguientes puntos de UI, el sistema SHALL mostrar el `COLOR_PERFIL_JK` del usuario
correspondiente (con fallback `#3B82F6` si viniera nulo) en el indicador/avatar que hoy usa un
círculo azul genérico:

- ABM/detalle de ticket (`170421168-detalleTicket`, `PROC_GET_HITOS_TICKET_PORTAL`,
  `construirMensaje` en `eventos/170421168-FORM_SCRIPTS.js`)
- Chat de ticket interno (`170421176-detalleTicketInterno`, mismo `PROC_GET_HITOS_TICKET_PORTAL`,
  `construirMensaje` en `eventos/170421176-FORM_SCRIPTS.js`)
- Chat de la tarea (`170421183-misTareas`, `PROC_GET_MENSAJES_ASIGNACION`)
- Círculo de "pendientes por responsable" (`170421174-dashboardTicketsInterno`,
  `PROC_GET_PEND_X_RESP`, `pendientesPorResponsable` en `eventos/170421174-FORM_SCRIPTS.js`)
- Card de usuario en "Mis tareas" — tablero kanban (`170421183-misTareas`,
  `GET_ASIGNACION_DESARROLLADORES` con `COLOR_PERFIL_JK_ACTUAL`, y `GET_ACTUAL_HORARIOS_DES` con el
  mismo campo para las tarjetas de "descanso"/EN_CURSO)
- Indicador de usuario en "otras tareas del ticket" (`170421183-misTareas`,
  `PROC_GET_TAREAS_ASOCIADAS`, `cargarPendientes` en `eventos/170421183-FORM_SCRIPTS.js`)
- Avatares de "Mejor Desarrollador" y "Destrabó el más viejo" en el bloque "Reconocimiento de la
  semana" (`170421184-dashboardDesarrollo`, `PROC_GET_DASH_DES_RECONOC` con
  `MEJOR_DEV_COLOR_PERFIL_JK` / `TICKET_VIEJO_DEV_COLOR_PERFIL_JK`, `pintarReconocimientoSemana` en
  `eventos/170421184-FORM_SCRIPTS.js`)

#### Scenario: El indicador de usuario usa su color de perfil
- **WHEN** se renderiza el indicador/avatar de un usuario en cualquiera de los 7 puntos listados
- **THEN** el color de ese indicador es el `COLOR_PERFIL_JK` del usuario representado, no un color
  azul genérico fijo

#### Scenario: Distintos usuarios en la misma pantalla se distinguen por color
- **WHEN** una misma pantalla (por ejemplo, "otras tareas del ticket") muestra indicadores de más de
  un usuario
- **THEN** cada indicador usa el `COLOR_PERFIL_JK` propio de su usuario, no un color compartido entre
  usuarios distintos

#### Scenario: Los avatares de reconocimiento semanal usan el color de perfil real
- **WHEN** se renderizan los avatares de "Mejor Desarrollador" y "Destrabó el más viejo" en el
  bloque "Reconocimiento de la semana" de `170421184-dashboardDesarrollo`
- **THEN** cada avatar usa el `COLOR_PERFIL_JK` del desarrollador que representa (fallback
  `#3B82F6` si viniera nulo), no el gris fijo `#F1F5F9` que usaban antes
