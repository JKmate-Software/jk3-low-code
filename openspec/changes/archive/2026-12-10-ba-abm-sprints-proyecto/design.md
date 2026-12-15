## Context

El formulario `abm/sprints_tareas_actividades` (1111210178, "Sprint de Proyectos") existe desde
hace tiempo con `NOMBRE_TABLA = SPRINTS_TAREAS_ACTIVIDADES` y ya tiene montados los controles
`DESCRIPCION`, `FECHA_INICIO`, `FECHA_FIN` (`CONTROL_FORM_11112649`), `ESTADO`
(`CONTROL_FORM_11112634`, dataset `PROC_GET_DOMINIO('ESTADO_PROYECTO')`), `COD_AGENDA`
(`CONTROL_FORM_11112637`, dataset `select * from AGENDA_EVENTOS`) y `OBSERVACIONES`
(`CONTROL_FORM_11112638`), además de controles ajenos a `PROYECTOS_SPRINTS`
(`HORA_INICIO_TIMESTAMP`, `HORA_FIN_TIMESTAMP`, `DURACION_REAL`, `DURACION_ESTIMADA`) que vienen
de `SPRINTS_TAREAS_ACTIVIDADES`. Tiene tres eventos ya creados: `FORM_ONLOADRECORD`,
`FORM_ONBEFOREINSERTRECORD`, `FORM_ONBEFOREUPDATERECORD`. No falta ningún control de
`PROYECTOS_SPRINTS` salvo `COD_PROYECTO`. Ver proposal.md - Why para el detalle del problema.

No se encontró, con dos búsquedas puntuales (`search_objects("PROC_GET_PROYECTO")` y
`search_objects("PROYECTOS")`), ningún stored procedure existente para listar `PROYECTOS` (solo
aparecieron tablas/triggers). No hay webservice reutilizable ya linkeado a ningún formulario para
ese combo — queda como tarea de implementación crear uno nuevo o confirmar con el desarrollador si
ya existe un SP de listado bajo otro nombre no encontrado por el término buscado.

## Goals / Non-Goals

**Goals:**
- Dejar `abm/sprints_tareas_actividades` operando realmente sobre `PROYECTOS_SPRINTS`.
- Que el usuario pueda elegir el proyecto (`COD_PROYECTO`) del sprint que está creando/editando.

**Non-Goals:**
- No se migra ni se toca `SPRINTS_TAREAS_ACTIVIDADES` ni sus datos existentes (si los hubiera) —
  el formulario simplemente deja de apuntar ahí.
- No se programa la relación sprint↔tarea↔actividad (`SPRINTS_TAREAS_ACTIVIDADES`): eso sigue
  siendo responsabilidad de la solapa Sprint del 1002011598 (fuera de alcance, ver proposal.md).
- No se modifica `PROC_GET_SPRINT_PARA_PRJ` (único procedure real que consume sprints para el
  Administrador de Proyectos — `PROC_GET_SPRINT_X_PROYECTO`, nombrado en la propuesta original, no
  existe en la base; corregido en todos los artefactos durante `apply`).

## Decisions

- **Corregir el formulario existente, no crear uno nuevo.** Los controles ya montados coinciden
  1:1 con los campos de `PROYECTOS_SPRINTS` salvo por la tabla base (`NOMBRE_TABLA`) y el control
  `COD_PROYECTO` faltante. Crear un formulario nuevo implicaría duplicar ese trabajo sin ganar
  nada, y dejaría dos formularios de sprints (uno viejo roto, uno nuevo) — justo el problema que
  el criterio de aceptación de la tarea pide evitar.
- **Controles `HORA_INICIO_TIMESTAMP`/`HORA_FIN_TIMESTAMP`/`DURACION_REAL`/`DURACION_ESTIMADA` se
  desactivan (`ACTIVO: 0`), no se eliminan.** No corresponden a ningún campo de
  `PROYECTOS_SPRINTS`; `eliminar_control` es irreversible y estos campos no están en el alcance de
  la tarea, así que se los deja desactivados para no perder el trabajo de diseño si más adelante
  se decide reusarlos en otro lado. Alternativa descartada: eliminarlos directo — innecesariamente
  destructivo para este change.
- **`COD_PROYECTO` como tipo `SELECT AJAX`** (convención vigente del repo, no `SELECT` tipo
  legado), igual que `ESTADO`/`COD_AGENDA` ya existentes deberían migrar a `SELECT AJAX` si se
  tocan — pero por alcance solo se exige para el control nuevo; no se fuerza la migración de los
  demás selects existentes en este change.
- **`COD_PROYECTO` usa SQL crudo en `DATASET`, sin webservice.** Confirmado durante `apply`: el
  patrón `SELECT AJAX` vigente en este mismo formulario (`ESTADO`, `COD_AGENDA`) y en
  `abm/proyectos` (`COD_CLIENTE`) ya resuelve sus opciones con una consulta SQL directa en
  `DATASET`, sin pasar por ningún webservice/stored procedure dedicado. `PROYECTOS` (tabla base de
  `abm/proyectos`, PK `COD_PROYECTO`, campo descriptivo `NOMBRE_PROYECTO`) ya tiene todo lo
  necesario — no hace falta crear ni exponer ningún SP nuevo. Dataset:
  `SELECT COD_PROYECTO, NOMBRE_PROYECTO FROM PROYECTOS ORDER BY NOMBRE_PROYECTO`.
- **`NOMBRE` del formulario pasa de "Sprint de Proyectos" a "Sprints de Proyecto"** (ligero ajuste
  de redacción) para distinguirlo de cualquier otra pantalla relacionada con proyectos, sin
  cambiar su identificador de proceso (`abm/sprints_tareas_actividades`) ni su `COD_PROCESO_SISTEMA`
  (1111210178).

## Hallazgos de `apply`

- **Bug reproducido en vivo al verificar (sección 5): bloquear `COD_PROYECTO` con
  `$("#COD_PROYECTO").prop("disabled", true)` rompía el alta.** Contra lo que documenta
  `esquema-eventos.json` ("Al cargar un registro existente"), `FORM_ONLOADRECORD` dispara también
  en alta de un registro nuevo. Un campo `disabled` queda fuera de la serialización del POST, y el
  server arma igual el INSERT para esa columna pero con `NULL` (`validation error for column
  PROYECTOS_SPRINTS.COD_PROYECTO, value *** null ***`, procedure `SIS_INSJK3_REGISTRO`). Corregido
  usando la API propia del widget `$("#COD_PROYECTO").SelectJKMT().disabled()` (bloquea la
  interacción sin excluir el campo oculto de la serialización), condicionado a `$("#abm-accion")
  .val() === "1"` (edición). Verificado en vivo: alta y edición funcionan ambas tras el fix.

## Risks / Trade-offs

- [Repuntar `NOMBRE_TABLA` puede requerir una tool específica no listada en el catálogo estándar
  de `crear_control`/`modificar_control`] → confirmar en `apply` qué tool MCP expone ese cambio de
  cabecera (análogo a `modificar_cabecera_reporte` para reportes); si no existe tool equivalente
  para formularios, preguntar al desarrollador antes de intentar nada manual.
- [Los eventos ya existentes (`FORM_ONLOADRECORD`, `FORM_ONBEFOREINSERTRECORD`,
  `FORM_ONBEFOREUPDATERECORD`) pueden tener lógica dependiente de los controles de
  `SPRINTS_TAREAS_ACTIVIDADES` que se desactivan] → revisar su código actual antes de editarlos
  (son eventos ya existentes, se editan directo en `eventos/*.js` por convención del repo) y
  comentar (no borrar) cualquier bloque que dependa de los controles desactivados, con el formato
  `// Workaround temporal - fecha - autor` si aplica, o un comentario fechado si es remoción
  definitiva.
- [No hay SP de listado de proyectos confirmado] → ver Decisions; no bloquea el resto del change,
  pero si no se resuelve la tarea de implementación correspondiente queda sin terminar el control
  `COD_PROYECTO`.

## Open Questions

(ninguna — resuelta la única pregunta abierta, ver Decisions sobre `COD_PROYECTO`)
