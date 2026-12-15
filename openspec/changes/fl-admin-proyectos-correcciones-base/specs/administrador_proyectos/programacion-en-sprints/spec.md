# Spec Delta

## Purpose

Define cómo se programa una tarea-actividad de un proyecto dentro de un sprint de ese proyecto desde el Administrador de Proyectos: qué se guarda, qué se valida y qué sprints se ofrecen.

## ADDED Requirements

### Requirement: El alta de una tarea-actividad en un sprint guarda todos los datos recibidos
Cuando la tarea-actividad todavía no está en el sprint, `PROC_AM_SPRINTS_TAREAS_ACTIV` SHALL insertar en `SPRINTS_TAREAS_ACTIVIDADES` la fila con todos los valores recibidos: fechas, estado, duraciones, horas y observaciones. Si `ESTADO` llega vacío, SHALL usar `No iniciado`.

#### Scenario: Primer guardado con datos completos
- **WHEN** se llama `PROC_AM_SPRINTS_TAREAS_ACTIV` con proyecto 1, sprint 3, tarea y actividad que no están programadas en ese sprint, `FECHA_INICIO` 2026-12-01, `FECHA_FIN` 2026-12-02, `ESTADO` `En progreso`, `DURACION_ESTIMADA` 4 y `HORA_INICIO` 09:00
- **THEN** la fila nueva de `SPRINTS_TAREAS_ACTIVIDADES` tiene exactamente esos valores y el SP devuelve `RESULTADO` 1 y `MENSAJE_ERROR` NULL

#### Scenario: Alta sin estado
- **WHEN** se da de alta una tarea-actividad en un sprint con `ESTADO` NULL
- **THEN** la fila queda con `ESTADO` `No iniciado`

### Requirement: La modificación guarda la fecha de fin recibida
Cuando la tarea-actividad ya está en el sprint, `PROC_AM_SPRINTS_TAREAS_ACTIV` SHALL actualizar `FECHA_FIN` con el parámetro `FECHA_FIN`, y no con `FECHA_INICIO`, junto con el resto de los valores recibidos.

#### Scenario: Modificar con fin distinto del inicio
- **WHEN** se llama `PROC_AM_SPRINTS_TAREAS_ACTIV` sobre una fila existente con `FECHA_INICIO` 2026-11-16 y `FECHA_FIN` 2026-11-26
- **THEN** la fila queda con `FECHA_INICIO` 2026-11-16 y `FECHA_FIN` 2026-11-26

### Requirement: Solo se programa en sprints del mismo proyecto
`PROC_AM_SPRINTS_TAREAS_ACTIV` SHALL rechazar, con `RESULTADO` 0 y un `MENSAJE_ERROR` que lo explique, un `COD_SPRINT` que no exista en `PROYECTOS_SPRINTS` para el `COD_PROYECTO` recibido, sin escribir nada.

#### Scenario: Sprint de otro proyecto
- **WHEN** se llama `PROC_AM_SPRINTS_TAREAS_ACTIV` con `COD_PROYECTO` 1 y un `COD_SPRINT` que pertenece a otro proyecto o no existe
- **THEN** el SP devuelve `RESULTADO` 0, `MENSAJE_ERROR` indica que el sprint no pertenece al proyecto y `SPRINTS_TAREAS_ACTIVIDADES` no cambia

### Requirement: Validación de datos obligatorios y fechas
`PROC_AM_SPRINTS_TAREAS_ACTIV` SHALL devolver `RESULTADO` 0 con `MENSAJE_ERROR`, sin escribir, si falta `COD_PROYECTO`, `COD_SPRINT`, `COD_TAREA` o `COD_ACTIVIDAD`, o si `FECHA_FIN` es anterior a `FECHA_INICIO` cuando ambas tienen valor.

#### Scenario: Falta una clave
- **WHEN** se llama `PROC_AM_SPRINTS_TAREAS_ACTIV` con `COD_SPRINT` NULL
- **THEN** devuelve `RESULTADO` 0 y `MENSAJE_ERROR` nombra el dato faltante

#### Scenario: Fin antes que inicio
- **WHEN** se llama con `FECHA_INICIO` 2026-11-20 y `FECHA_FIN` 2026-11-18
- **THEN** devuelve `RESULTADO` 0 y la fila no se inserta ni se modifica

### Requirement: Los sprints candidatos son solo los del proyecto
`PROC_GET_SPRINT_PARA_PRJ` SHALL devolver solo los sprints de `PROYECTOS_SPRINTS` cuyo `COD_PROYECTO` sea `COD_PROYECTO_ENT` y en los que la tarea-actividad recibida todavía no esté programada, ordenados por `FECHA_INICIO`.

#### Scenario: Proyecto con sprints propios y ajenos
- **WHEN** existen sprints de los proyectos 1 y 2 y se llama `PROC_GET_SPRINT_PARA_PRJ(1, <tarea>, <actividad>)`
- **THEN** solo se devuelven sprints del proyecto 1, sin los que ya tienen programada esa tarea-actividad, ordenados de menor a mayor `FECHA_INICIO`
