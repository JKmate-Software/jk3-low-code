## Purpose

Unifica cómo se muestra el usuario en el panel de Planificación del modal de detalle de tarea,
mostrando el nombre con fallback a alias igual que el resto de los paneles del modal.

## ADDED Requirements

### Requirement: Nombre con fallback a alias en Planificación

El procedure `GET_HORARIOS_ASIGNACION` SHALL devolver el nombre del usuario responsable de cada
horario (hoy expuesto como `ALIAS_USUARIO`, tomado solo de `USUARIOS.ALIAS`) aplicando
`COALESCE(NOMBRE, ALIAS)`, igual que ya hacen `PROC_GET_MENSAJES_ASIGNACION`,
`PROC_GET_TAREAS_ASOCIADAS` y `PROC_GET_AGENDAS_TICKET_ADMIN`. El panel de Planificación
(`#contenedor-historial`, dentro de `CONTROL_FORM_17042384`) SHALL mostrar ese valor consistente.

#### Scenario: Usuario con nombre cargado
- **WHEN** el panel de Planificación muestra un registro de horario cuyo usuario tiene `NOMBRE` no
  vacío
- **THEN** se muestra el `NOMBRE`, no el `ALIAS`

#### Scenario: Usuario sin nombre cargado
- **WHEN** el panel de Planificación muestra un registro de horario cuyo usuario tiene `NOMBRE`
  vacío/null
- **THEN** se muestra el `ALIAS` como fallback, igual que en los demás paneles del modal (chat,
  agenda, otras tareas del ticket)
