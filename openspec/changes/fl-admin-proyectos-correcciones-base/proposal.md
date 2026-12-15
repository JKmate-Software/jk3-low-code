# Proposal

## Why

El Administrador de Proyectos (`1002011598`) se está completando: Bautista tiene asignados el ABM de proyectos, el ABM de sprints y el link de webservices del formulario. La base tiene cinco errores que van a aparecer al probarlo: la programación en sprints pierde datos, los combos de sprint y de dependencias ofrecen opciones que no corresponden, los participantes validan el proyecto contra la tabla equivocada y el primer alta de proyecto choca con el proyecto 1. Detalle en `docs/modelo-datos/administrador-proyectos.md` (observaciones 1, 2, 3 y 9).

## What Changes

- `PROC_AM_SPRINTS_TAREAS_ACTIV`:
  - Graba `FECHA_FIN` con `:FECHA_FIN`; hoy la pisa con `:FECHA_INICIO`.
  - En el alta inserta todos los valores recibidos; hoy solo guarda las claves y el estado `No iniciado`.
  - Valida las claves obligatorias, que el sprint sea del proyecto y que la fecha de fin no sea anterior a la de inicio.
  - Agrega `MENSAJE_ERROR` a la salida. `RESULTADO` pasa a ser 1 si sale bien y 0 si falla una validación; hoy es `ROW_COUNT`, que en los casos de éxito ya valía 1.
- FK de `COD_PROYECTO` en `PROYECTOS_TAREAS_ACTIVI_USUAR` y `SPRINTS_TAREAS_ACTIVI_USUARIOS`:
  - Se borran `FK_COD_PROCESO_PROYEC_USU` y `FK_COD_PROCESO_PROYECTO_USU`, que apuntan a `PROCESOS_PROYECTOS`.
  - Se crean en su lugar FK que apuntan a `PROYECTOS`.
- `PROC_GET_TAREAS_ACTIV_DEPEND`:
  - Compara la actividad con `:COD_ACTIVIDAD_ENT`; hoy la compara con `:COD_TAREA_ENT`.
  - Ofrece solo tareas-actividades planificadas en el proyecto, no el cartesiano de catálogos, que termina en violación de la FK compuesta de `PROYECTOS_TAREAS_DEPEND`.
  - No ofrece como dependencia la misma tarea-actividad.
- `PROC_GET_SPRINT_PARA_PRJ` devuelve solo los sprints del proyecto, ordenados por fecha de inicio.
- `GEN_PROYECTOS` se lleva al máximo `COD_PROYECTO` existente, que hoy es 1, para que el próximo alta no choque.

## Capabilities

### New Capabilities
- `administrador_proyectos/programacion-en-sprints`: cómo se programa una tarea-actividad del proyecto en un sprint (alta y modificación completas, sprint del mismo proyecto, sprints que se ofrecen).
- `administrador_proyectos/estructura-tareas-proyecto`: reglas de las tareas-actividades de un proyecto: dependencias candidatas, a qué proyecto pertenecen los participantes y alta de proyectos sin colisión de código.

### Modified Capabilities
(ninguna: no hay specs previos del Administrador de Proyectos)

## Impact

- **Formulario afectado:** `abm/administrador_proyectos` (`1002011598`, Administrador de Proyectos). El formulario no cambia en este change: no hay carpeta montada en `JK3-ADA/Forms/` ni se usan tools MCP de estructura.
- **Cambios de BD** (scripts en `db-scripts/administrador_proyectos/pendientes/`, respaldo en `rollback/`):
  - `CREATE OR ALTER PROCEDURE` sobre `PROC_AM_SPRINTS_TAREAS_ACTIV`, `PROC_GET_TAREAS_ACTIV_DEPEND` y `PROC_GET_SPRINT_PARA_PRJ`.
  - `ALTER TABLE ... DROP CONSTRAINT / ADD CONSTRAINT` en `PROYECTOS_TAREAS_ACTIVI_USUAR` y `SPRINTS_TAREAS_ACTIVI_USUARIOS`. Hoy no hay filas huérfanas contra `PROYECTOS`.
  - `SET GENERATOR GEN_PROYECTOS`.
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - `actualizarSprintsTareasAct` -> `abm/administrador_proyectos` (riesgo BAJO). Usa `PROC_AM_SPRINTS_TAREAS_ACTIV`, que gana el campo de salida `MENSAJE_ERROR`. La firma de entrada no cambia, y en los casos de éxito `RESULTADO` sigue valiendo 1. El webservice todavía no está linkeado al formulario.
  - `getTareasActividadesFormAdminProy` -> `abm/administrador_proyectos` y browser `BrowserDependencias` (riesgo MEDIO). Usan `PROC_GET_TAREAS_ACTIV_DEPEND`: cambia solo la lógica, con la misma firma.
  - Browser `BrowserSprint` (riesgo MEDIO). Usa `PROC_GET_SPRINT_PARA_PRJ`: cambia solo la lógica, con la misma firma.
- **Dependencias nuevas en `dependencias.json`:** ninguna. Linkear los webservices es la tarea 3 de Bautista.
- **Fuera de alcance:** los formularios nuevos (ABM de proyectos y de sprints), las FK compuestas de participantes hacia su cabecera (observación 5) y los tipos `CHAR(30)`.
