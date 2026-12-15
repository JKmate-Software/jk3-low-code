**Tarea JKmate:** #6969 -- Testear formulario abm/areas_proyectos

## Why

El formulario `abm/areas_proyectos` (`COD_PROCESO_SISTEMA 1111111525`, tabla `AREAS_PROYECTOS`)
nunca fue validado de punta a punta: la tarea de desarrollo #6969 pide testearlo y reportar
cualquier error, para que quede funcionando al mismo nivel que el resto de los formularios ABM del
módulo de proyectos (ej. `abm/actividades_modelos`, `COD_PROCESO_SISTEMA 100841030`, misma plantilla
`COD_PLANTILLA_JK3 1`): que abra sin errores, permita alta y edición de registros, que la búsqueda
funcione y que el guardado/las validaciones se comporten de forma correcta y consistente.

Además, `AREAS_PROYECTOS` ya es consumida fuera de su propio ABM: `abm/administrador_proyectos`
(`1002011598`) lee la tabla directo en el combo `select_area` y en la columna `COD_AREA_PROYECTO` de
`GRILLA_TAREAS` (ambos con dataset `SELECT ... FROM AREAS_PROYECTOS ...`, clave `COD_AREA`,
descripción `NOMBRE_AREA`). Cualquier corrección debe preservar ese contrato.

## What Changes

- Verificar y, si hace falta, corregir el funcionamiento end-to-end de `abm/areas_proyectos`:
  apertura del formulario, alta de un área nueva, edición de un área existente, búsqueda/listado, y
  mensajes de validación/guardado.
- No se agregan controles ni campos nuevos salvo que el testeo detecte que son necesarios para que
  el ABM funcione (hoy el formulario solo tiene el control `NOMBRE_AREA`, sin marcar `REQUERIDO`, a
  diferencia de `actividades_modelos` donde el campo equivalente sí es requerido) -- ver Impact.
- Cualquier corrección debe mantener sin cambios la estructura de `AREAS_PROYECTOS`
  (`COD_AREA`/`NOMBRE_AREA`) que ya consume `abm/administrador_proyectos`.

## Capabilities

### New Capabilities
- `areas_proyectos/abm-areas-funcional`: comportamiento esperado del ABM de `abm/areas_proyectos`
  (alta, edición, búsqueda y validaciones) equivalente al de los demás ABM del módulo de proyectos.

### Modified Capabilities
(ninguna -- no existe spec previo para este formulario ni se modifica el contrato de
`proyectos/gestion-proyectos`)

## Impact

- **Código/formulario afectado**: `abm/areas_proyectos` (`COD_PROCESO_SISTEMA 1111111525`) --
  controles, eventos y JS que el testeo determine necesarios para habilitar alta/edición/búsqueda.
- **Tools MCP**: cualquier ajuste estructural (marcar `NOMBRE_AREA` como `REQUERIDO`, agregar
  validaciones, eventos de control) se hace con `modificar_control`/`crear_evento_control` según
  corresponda -- nunca editando `form.json`/`form.html` a mano. Después de cada tanda de cambios,
  `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de esquema previstos -- `AREAS_PROYECTOS` (`COD_AREA` INTEGER PK,
  `NOMBRE_AREA` VARCHAR(100)) ya tiene los campos que necesita el ABM y los que lee
  `abm/administrador_proyectos`. Si el testeo revela la necesidad de una columna nueva, el script va
  a `db-scripts/areas_proyectos/pendientes/` y espera confirmación del desarrollador.
- **Consumidor existente a no romper** (riesgo si se toca la tabla): `abm/administrador_proyectos`
  (`1002011598`), control `select_area` y columna `COD_AREA_PROYECTO` de `GRILLA_TAREAS`, ambos con
  dataset propio `SELECT A.NOMBRE_AREA, A.COD_AREA FROM AREAS_PROYECTOS A ORDER BY A.NOMBRE_AREA`
  (clave `COD_AREA`, descripción `NOMBRE_AREA`). Riesgo: BAJO mientras el cambio no toque
  `COD_AREA`/`NOMBRE_AREA` ni renombre/quite columnas de `AREAS_PROYECTOS` (ver regla de riesgo en
  Capa de implementación -- este es un consumidor de tabla, no de un SP/webservice/browser
  modificado, por lo que `JKMT_DONDE_SE_USA` no aplica aquí).
- **Dependencias**: sin nuevas dependencias de webservice/browser/reporte previstas.
