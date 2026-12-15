# Spec Delta

## Purpose

Reglas de integridad de las tareas-actividades de un proyecto en el Administrador de Proyectos: qué dependencias se ofrecen, contra qué proyecto se validan los participantes y cómo se asigna el código de un proyecto nuevo.

## ADDED Requirements

### Requirement: Las dependencias candidatas son tareas-actividades del proyecto no cargadas
`PROC_GET_TAREAS_ACTIV_DEPEND(COD_PROYECTO_ENT, COD_TAREA_ENT, COD_ACTIVIDAD_ENT)` SHALL devolver solo las tareas-actividades de `PROYECTOS_TAREAS_ACTIVIDADES` del proyecto que todavía no son dependencia de esa tarea-actividad en `PROYECTOS_TAREAS_DEPEND`, comparando la actividad con `COD_ACTIVIDAD_ENT`. SHALL excluir además el propio par (`COD_TAREA_ENT`, `COD_ACTIVIDAD_ENT`).

#### Scenario: Solo se ofrecen tareas-actividades planificadas en el proyecto
- **WHEN** se llama `PROC_GET_TAREAS_ACTIV_DEPEND(1, <tarea>, <actividad>)`
- **THEN** cada par devuelto existe en `PROYECTOS_TAREAS_ACTIVIDADES` con `COD_PROYECTO` 1, porque la FK compuesta de `PROYECTOS_TAREAS_DEPEND` rechazaría cualquier otro

#### Scenario: Dependencia ya cargada
- **GIVEN** en el proyecto 1 la tarea "Cierre de caja" / Validación ya depende de "Cierre de caja" / Capacitación
- **WHEN** se llama `PROC_GET_TAREAS_ACTIV_DEPEND(1, <Cierre de caja>, 4)`
- **THEN** el par "Cierre de caja" / Capacitación no aparece en el resultado

#### Scenario: La tarea-actividad no depende de sí misma
- **WHEN** se llama `PROC_GET_TAREAS_ACTIV_DEPEND(1, <Cierre de caja>, 4)`
- **THEN** el par "Cierre de caja" / Validación no aparece en el resultado

### Requirement: Los participantes se validan contra el proyecto
`COD_PROYECTO` de `PROYECTOS_TAREAS_ACTIVI_USUAR` y de `SPRINTS_TAREAS_ACTIVI_USUARIOS` SHALL tener una FK a `PROYECTOS.COD_PROYECTO`, en lugar de a `PROCESOS_PROYECTOS`.

#### Scenario: Participante de un proyecto cuyo código no existe como proceso
- **GIVEN** un proyecto con `COD_PROYECTO` que no existe como `COD_PROCESO_PROYECTO`
- **WHEN** se inserta un participante de ese proyecto en `PROYECTOS_TAREAS_ACTIVI_USUAR`
- **THEN** el alta se acepta

#### Scenario: Participante de un proyecto inexistente
- **WHEN** se inserta en `SPRINTS_TAREAS_ACTIVI_USUARIOS` un participante con un `COD_PROYECTO` que no existe en `PROYECTOS`
- **THEN** la base rechaza el alta por violación de FK

### Requirement: El alta de un proyecto no choca con los códigos existentes
El generador `GEN_PROYECTOS` SHALL quedar en un valor mayor o igual al máximo `COD_PROYECTO` existente, de modo que un alta con `COD_PROYECTO` NULL (trigger `CRE_PROYECTOS`) obtenga un código libre.

#### Scenario: Primer alta después del proyecto 1
- **GIVEN** existe solo el proyecto 1
- **WHEN** se inserta un proyecto con `COD_PROYECTO` NULL
- **THEN** recibe un código mayor que 1 y el alta no falla por clave duplicada
