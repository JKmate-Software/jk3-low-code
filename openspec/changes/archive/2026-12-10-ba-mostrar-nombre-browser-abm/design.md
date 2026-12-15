## Context

Ver `proposal.md` - Why. **Corrección tras investigar (tasks 1.1/1.2):** la tabla real detrás
del proceso `abm/sprints_tareas_actividades` es `PROYECTOS_SPRINTS` (según
`PROCESOS_SISTEMAS.NOMBRE_TABLA` para `COD_PROCESO_SISTEMA 1111210178`), **no**
`SPRINTS_TAREAS_ACTIVIDADES` como se asumía originalmente — esa es una tabla distinta (detalle),
sin relación con el browser de búsqueda de este proceso. `PROYECTOS_SPRINTS` sí tiene un campo
`DESCRIPCION VARCHAR(100)` directo (confirmado vía `extract_ddl`).

El browser de búsqueda es parte del framework genérico de ABM (`api/cABMForm.js`, método
`buscar()`), que arma `#tabla-brw-abm` iterando las claves del primer registro devuelto por
`WebapiJKMT.llamada({controlador: "abm", metodo: "getBusqueda", ...})`. Se confirmó que
`cABMForm.js` es **idéntico byte a byte** entre `abm/sprints_tareas_actividades` y
`abm/procesos_proyectos` (diff sin salida) y que `buscar()` pinta sin filtrar todas las columnas
de `resultado[0]` — no hay ningún filtro de frontend ocultando `DESCRIPCION`.

La proyección de columnas de `getBusqueda` no depende de código C# por proceso: depende de la
tabla de configuración `TABLAS_SISTEMAS_BROW_ABM` (consumida por
`PROC_GET_CAMPOS_BROWSER_TABLA`/`SIS_GET_CAMPOSBRW_ABM`). Comparando ambos procesos:

| Tabla | Filas en `TABLAS_SISTEMAS_BROW_ABM` |
|---|---|
| `PROCESOS_PROYECTOS` (`abm/procesos_proyectos`, sí muestra nombre) | 1 fila: `CAMPO_TABLA=NOMBRE`, `ACTIVO=1` |
| `PROYECTOS_SPRINTS` (`abm/sprints_tareas_actividades`, no muestra nombre) | 0 filas |

Esto descarta por completo las dos alternativas originales (fix de frontend / fix de backend
C#): el mecanismo es 100% configuración de datos, no código.

## Goals / Non-Goals

**Goals:**
- Que `DESCRIPCION` de `PROYECTOS_SPRINTS` llegue en la respuesta de `getBusqueda` para
  `abm/sprints_tareas_actividades` y se pinte como columna en `#tabla-brw-abm`.
- Mantener intacto el comportamiento de `seleccionar()` (identificación de fila por
  `NRO_REGISTRO`).

**Non-Goals:**
- No se rediseña el framework genérico de ABM ni su mecanismo de proyección de columnas para
  otros procesos — el fix se acota a dar de alta la configuración faltante para
  `PROYECTOS_SPRINTS`.
- No se modifica el esquema de `PROYECTOS_SPRINTS` (el campo `DESCRIPCION` ya existe) ni el de
  `TABLAS_SISTEMAS_BROW_ABM`.
- No se toca `api/cABMForm.js` ni código C# del controlador `abm` — no hace falta.

## Decisions

- **Mecanismo del fix**: insertar una fila en `TABLAS_SISTEMAS_BROW_ABM`
  (`NOMBRE_TABLA='PROYECTOS_SPRINTS'`, `CAMPO_TABLA='DESCRIPCION'`, `NOMBRE_ETIQUETA='Nombre'`,
  `ES_BUSQUEDA=1`, `ACTIVO=1`), análoga a la ya existente para `PROCESOS_PROYECTOS`/`NOMBRE`
  (`COD_TABLAS_SISTEMAS_BROW_ABM 15363`). La etiqueta es `'Nombre'` (no `'Descripcion'`) porque el
  propio formulario ya le dice así a ese campo (`form.json`, control `CONTROL_FORM_11112629`,
  `TITULO="Nombre"` sobre la columna `DESCRIPCION`) — se mantiene la misma terminología que ve el
  usuario en el resto del formulario. La clave primaria, `FECHA_HORA_MODIFICACION` y
  `COD_MODIFICACION` se completan solos vía triggers (`CRE_TABLAS_SISTEMAS_BROW_ABM`,
  `TR_TABLAS_SISTEMAS_BROW_ABM`).
- **Dónde se escribe**: `db-scripts/sprints_tareas_actividades/aplicados/
  20261210-agregar_descripcion_browser_abm_proyectos_sprints.sql` (ya aplicado) +
  `db-scripts/sprints_tareas_actividades/pendientes/
  corregir_etiqueta_descripcion_browser_abm_proyectos_sprints.sql` (corrige la etiqueta a
  `'Nombre'`, pendiente de confirmación explícita del desarrollador — regla "Seguridad de datos"
  de `CLAUDE.md`).
- **Alcance del fix**: tratar esto como un alta de configuración puntual para
  `PROYECTOS_SPRINTS`, no como una generalización del framework ABM a todos los procesos
  existentes, para no introducir riesgo de regresión en browsers de búsqueda de otros
  formularios que ya funcionan.

## Risks / Trade-offs

- [El fix es un INSERT sobre una tabla de configuración consumida por el framework genérico] →
  acotado a una sola fila nueva (`NOMBRE_TABLA='PROYECTOS_SPRINTS'`), sin tocar ni borrar
  configuración de otros procesos — no debería afectar el browser de búsqueda de otros
  formularios.
- [Verificar que el INSERT efectivamente hace que `getBusqueda` devuelva `DESCRIPCION`, no solo
  que la agregue al combo de campo de búsqueda] → confirmar visualmente después de aplicado
  (tasks 3.x/4.1), ya que no se pudo inspeccionar el código C# de `getBusqueda` para confirmar
  en el 100% de los casos que usa esta misma tabla para armar la proyección de resultados (la
  evidencia es la comparación empírica con `abm/procesos_proyectos`, no lectura directa del
  código).
