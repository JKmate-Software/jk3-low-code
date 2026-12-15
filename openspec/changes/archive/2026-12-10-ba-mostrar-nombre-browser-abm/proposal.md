**Tarea JKmate:** #7174 -- Browser de búsqueda ABM no muestra columna NOMBRE, solo NRO_REGISTRO

## Why

El browser de búsqueda del formulario `abm/sprints_tareas_actividades` (modal `#modal-brw-abm`,
tabla `#tabla-brw-abm`) solo muestra la columna `NRO_REGISTRO`, sin ninguna columna descriptiva.
Esto impide distinguir un registro de otro antes de abrirlo, obligando al usuario a adivinar o
abrir registros al azar.

## What Changes

- El browser de búsqueda de `abm/sprints_tareas_actividades` pasa a mostrar una columna adicional
  con el nombre/descripción del registro (`DESCRIPCION` de `PROYECTOS_SPRINTS`, la tabla real del
  proceso), además de `NRO_REGISTRO`.
- **Actualizado tras investigación (ver `design.md` - Context):** el origen del problema no es
  código (ni frontend ni backend C#), sino que falta configuración de datos: la tabla
  `TABLAS_SISTEMAS_BROW_ABM` (consumida por el framework genérico de ABM para armar la
  proyección de columnas del browser) no tiene ninguna fila para `PROYECTOS_SPRINTS`, a
  diferencia de otros procesos como `abm/procesos_proyectos` que sí la tienen. El fix es un
  INSERT puntual en esa tabla, dejado en `db-scripts/sprints_tareas_actividades/pendientes/`.
- El flujo de selección de un registro desde ese browser (`seleccionar()`) no cambia.

## Capabilities

### New Capabilities
- `sprints_tareas_actividades/nombre-visible-browser-busqueda`: el browser de búsqueda del
  formulario muestra una columna descriptiva (no solo `NRO_REGISTRO`) para identificar cada
  registro antes de seleccionarlo.

### Modified Capabilities
(ninguna — no se encontró spec existente que ya cubra el comportamiento del browser de búsqueda
genérico de este formulario; `sprints_tareas_actividades/abm-sprint-proyecto` cubre alta/baja/
modificación contra `PROYECTOS_SPRINTS` y no esta pantalla de búsqueda)

## Impact

- **Código/formulario afectado**: ninguno — se confirmó que `api/cABMForm.js` (método `buscar()`)
  es genérico y no filtra columnas, y que no hay código C# de este proceso en este repo para
  modificar.
- **Dato de configuración**: tabla `TABLAS_SISTEMAS_BROW_ABM` — falta la fila
  `NOMBRE_TABLA='PROYECTOS_SPRINTS'`, `CAMPO_TABLA='DESCRIPCION'` que sí existe para otros
  procesos (ej. `PROCESOS_PROYECTOS`/`NOMBRE`).
- **Tools MCP**: no se anticipan cambios de estructura de controles/grillas del formulario vía MCP
  — no es un cambio de código.
- **Cambios de BD**: un INSERT sobre `TABLAS_SISTEMAS_BROW_ABM` (no DDL, no cambia esquema),
  escrito en `db-scripts/sprints_tareas_actividades/pendientes/
  agregar_descripcion_browser_abm_proyectos_sprints.sql`, pendiente de confirmación explícita del
  desarrollador antes de ejecutarse.
- **Dependencias**: sin dependencias nuevas a declarar en `dependencias/dependencias.json`.
