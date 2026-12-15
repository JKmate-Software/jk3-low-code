**Tarea JKmate:** #6973 — Crear ABM de Sprints de proyecto (PROYECTOS_SPRINTS) para el Administrador de Proyectos JK3

## Why

Hoy no existe ninguna forma web para dar de alta o modificar un sprint de proyecto
(`PROYECTOS_SPRINTS`). El formulario `abm/sprints_tareas_actividades` (1111210178, "Sprint de
Proyectos") fue pensado para cumplir ese rol — sus controles (`DESCRIPCION`, `FECHA_INICIO`,
`FECHA_FIN`, `ESTADO`, `COD_AGENDA`, `OBSERVACIONES`) coinciden exactamente con los campos de
`PROYECTOS_SPRINTS` — pero quedó apuntando a la tabla `SPRINTS_TAREAS_ACTIVIDADES`, que tiene una
clave compuesta distinta (proyecto, sprint, tarea, actividad) que el formulario ni siquiera
declara. El resultado es un formulario que no persiste nada útil: sus eventos no insertan ni
actualizan ningún sprint real, y sus dependencias linkeadas (`getNovedades`,
`PROC_GET_FORMATO__MONEDA`, `PROC_GET_USUARIO_X_COD`, `PROC_GET_MENU_FAV_USUA_JK3_E`) son solo
infraestructura genérica del shell del formulario, sin relación con sprints.

## What Changes

- Corregir el formulario existente `abm/sprints_tareas_actividades` (1111210178) para que sea el
  ABM real de `PROYECTOS_SPRINTS`:
  - Repuntar la tabla base del formulario de `SPRINTS_TAREAS_ACTIVIDADES` a `PROYECTOS_SPRINTS`.
  - Agregar el control faltante `COD_PROYECTO` (hoy no existe en el formulario).
  - Conservar los controles ya existentes que coinciden con campos de `PROYECTOS_SPRINTS`
    (`DESCRIPCION`, `FECHA_INICIO`, `FECHA_FIN`, `ESTADO`, `COD_AGENDA`, `OBSERVACIONES`).
  - Revisar/ajustar los eventos `FORM_ONLOADRECORD`, `FORM_ONBEFOREINSERTRECORD` y
    `FORM_ONBEFOREUPDATERECORD` para que operen sobre `PROYECTOS_SPRINTS` en vez de
    `SPRINTS_TAREAS_ACTIVIDADES`.
- No se crea un formulario nuevo: no hay otro punto de entrada web para sprints, y los controles
  del formulario existente ya mapean 1:1 a los campos de `PROYECTOS_SPRINTS` salvo por la tabla
  base y el control de proyecto faltante — corregirlo es más directo que duplicar el shell.
- Renombrar el `NOMBRE` del formulario de "Sprint de Proyectos" a algo que refleje que es el ABM
  de sprints de un proyecto (p.ej. "Sprints de Proyecto"), para no confundir con otro formulario.

## Capabilities

### New Capabilities
- `sprints_tareas_actividades/abm-sprint-proyecto`: alta, modificación y consulta de un sprint de
  proyecto (`PROYECTOS_SPRINTS`) desde el formulario web `abm/sprints_tareas_actividades`.

### Modified Capabilities
(ninguna — no existe spec previo para este formulario)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1111210178-sprints_tareas_actividades/` (proceso
  `abm/sprints_tareas_actividades`).
- **Tools MCP para el cambio estructural**: `modificar_control` (repuntar `NOMBRE_TABLA` del
  formulario si la tool lo permite, o la tool de cabecera correspondiente), `crear_control` (nuevo
  control `COD_PROYECTO`), edición directa de los `.js` existentes en `eventos/` para
  `FORM_ONLOADRECORD`/`FORM_ONBEFOREINSERTRECORD`/`FORM_ONBEFOREUPDATERECORD` (eventos ya
  existentes).
- **Cambios de BD**: sin cambios de esquema — `PROYECTOS_SPRINTS` ya existe con su trigger
  `CRE_PROYECTOS_SPRINTS`/generador `GEN_PROYECTOS_SPRINTS`. Si al revisar los eventos hiciera
  falta un stored procedure nuevo (p.ej. para validar `COD_PROYECTO`), el script va a
  `db-scripts/sprints_tareas_actividades/pendientes/`.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna identificada por ahora — se
  revisa en diseño si hace falta un webservice/browser para resolver `COD_PROYECTO`.
- **Consumidor externo existente**: el formulario 1002011598 (Administrador de Proyectos, solapa
  Sprint) carga el combo Sprint con `PROC_GET_SPRINT_PARA_PRJ` (nombre corregido durante `apply`;
  `PROC_GET_SPRINT_X_PROYECTO` no existe en la base) — este change no modifica ese stored
  procedure, solo asegura que los sprints que liste existan de verdad en `PROYECTOS_SPRINTS`.
