# Design

## Context

Todo el detalle del modelo y de los errores está en `docs/modelo-datos/administrador-proyectos.md`. Estado actual en PLENITEST (2026-11-26):

- **`PROC_AM_SPRINTS_TAREAS_ACTIV`:**
  - Lo creó el desarrollador el mismo día.
  - Sus parámetros no llevan el prefijo `P_`, y `RESULTADO` es `INTEGER` y se calcula con `ROW_COUNT`.
  - No tiene `MENSAJE_ERROR`.
  - Lo usa el webservice `actualizarSprintsTareasAct`, que llama a `FORM_SCRIPTS` de `abm/administrador_proyectos` y todavía no está linkeado.
- **`PROC_GET_TAREAS_ACTIV_DEPEND`:**
  - Devuelve el producto cartesiano de `TAREAS_MODELOS` × `ACTIVIDADES_MODELOS`.
  - `PROYECTOS_TAREAS_DEPEND` tiene FK compuesta hacia `PROYECTOS_TAREAS_ACTIVIDADES` en los dos lados, así que elegir un par no planificado en el proyecto termina en violación de FK.
- **`PROC_GET_SPRINT_PARA_PRJ`:** lo usa el browser `BrowserSprint`. Su salida `DESCRIPCION` es `VARCHAR(50)` y la columna, `VARCHAR(100)`.
- **FK erróneas:** `FK_COD_PROCESO_PROYEC_USU` y `FK_COD_PROCESO_PROYECTO_USU`, ambas `RESTRICT`. Hoy no hay filas huérfanas contra `PROYECTOS`.
- **`GEN_PROYECTOS`:** está en 0, el `MAX(COD_PROYECTO)` es 1 y no hay rango en `DET_TABLAS_GENERADORES`, así que `CONTROLAR_GENERADOR` no interviene.

## Goals / Non-Goals

**Goals:**
- Cumplir los specs `administrador_proyectos/programacion-en-sprints` y `administrador_proyectos/estructura-tareas-proyecto` sin romper a los consumidores actuales.

**Non-Goals:**
- Renombrar parámetros al prefijo `P_` o cambiar los tipos de las firmas existentes.
- Agregar la FK compuesta de los participantes hacia su cabecera (observación 5).
- Ensanchar `DESCRIPCION` de `PROC_GET_SPRINT_PARA_PRJ`.

## Decisions

1. **Firma de entrada intacta en `PROC_AM_SPRINTS_TAREAS_ACTIV`.**
   - Se conservan los nombres de parámetros, `ESTADO VARCHAR(50)` y `RESULTADO INTEGER`, y solo se agrega la salida `MENSAJE_ERROR VARCHAR(500)`.
   - Así el riesgo para `actualizarSprintsTareasAct` es BAJO. Pasar a `P_`/`SMALLINT` sería riesgo ALTO por una mejora cosmética.
   - Alternativa descartada: crear un SP nuevo con nombre `PROC_INS_`/`PROC_UPD_`, que obligaría a cambiar el webservice.
2. **Contrato `RESULTADO`/`MENSAJE_ERROR` solo para validaciones propias (`IF`)**, sin `WHEN ... DO` (convención `firebird-conventions`).
   - Si la tarea-actividad no está planificada en el proyecto, la FK compuesta de `SPRINTS_TAREAS_ACTIVIDADES` lanza el error y se deja propagar.
   - Un `ESTADO` de más de 20 caracteres también falla por truncamiento y se propaga.
3. **En la modificación, `ESTADO` NULL conserva el valor actual** (`COALESCE(:ESTADO, S.ESTADO)`), en vez de borrarlo como hoy. El resto de los campos se pisa con lo recibido, porque el formulario manda la fila completa.
4. **Candidatos a dependencia desde `PROYECTOS_TAREAS_ACTIVIDADES` del proyecto**, en lugar del cartesiano de catálogos.
   - Es la única forma de que la elección no viole la FK compuesta.
   - La exclusión del propio par usa `IS NOT DISTINCT FROM`, para que con parámetros NULL no se filtre todo.
5. **Reemplazar las FK con `DROP CONSTRAINT` + `ADD CONSTRAINT`**, en sentencias separadas.
   - Nombres nuevos: `FK_PTAU_PROYECTOS` y `FK_STAU_PROYECTOS` (17 caracteres, por debajo del límite de 31).
   - Mismo comportamiento `RESTRICT` por omisión.
6. **`SET GENERATOR GEN_PROYECTOS TO 1`** con el valor fijo verificado en PLENITEST (`MAX` = 1), en lugar de un `EXECUTE BLOCK` dinámico: más simple y fácil de auditar.

## Risks / Trade-offs

- [El `DROP` de la FK deja la tabla sin control entre las dos sentencias] -> Se aplican seguidas y antes se confirma que no hay huérfanos. Si el `ADD` falla, el rollback recrea la FK vieja.
- [`SET GENERATOR` con valor fijo no sirve en otra base] -> Los scripts de `db-scripts/` solo se aplican en DESARROLLO. Al archivar no hay que subir ese script al repositorio de migraciones como DDL general.
- [`BrowserSprint` y `getTareasActividadesFormAdminProy` cambian de resultado] -> Es el comportamiento buscado. Hoy no están linkeados al formulario, así que no afectan a usuarios.
- [`DESCRIPCION VARCHAR(50)` de `PROC_GET_SPRINT_PARA_PRJ` puede truncar si un sprint tiene más de 50 caracteres] -> Fuera de alcance. Queda anotado para el ABM de sprints, que puede limitar el largo.

## Migration Plan

1. Extraer a `db-scripts/administrador_proyectos/rollback/` el DDL actual de los 3 SP y la definición de las 2 FK.
2. Aplicar los scripts de `pendientes/` en orden (01 a 05) con `firebird-desarrollo`, después del ok del desarrollador.
3. Verificar cada uno contra los datos de prueba del proyecto 1.

**Rollback:** ejecutar los scripts de `rollback/` y `SET GENERATOR GEN_PROYECTOS TO 0`.
