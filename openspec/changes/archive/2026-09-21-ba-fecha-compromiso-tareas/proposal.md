**Tarea JKmate:** #6021 -- Agregar campo fecha de compromiso a las tareas (BD + procedures)

## Why

Las tareas de desarrollador (`ASIGNACION_JK3`) no tienen forma de registrar una fecha de
compromiso: ni la tabla tiene la columna, ni los procedures que las listan, crean o editan la
leen o la persisten, ni el formulario "Mis Tareas" ofrece un campo para cargarla al crear o editar
una tarea. Sin este campo en la base, en los procedures y en la UI, no hay forma real de que se
registre ni se consulte esa fecha.

## What Changes

- Agregar la columna `FECHA_COMPROMISO` (`TIMESTAMP`, nullable) a la tabla `ASIGNACION_JK3`.
- Modificar el procedure `GET_ASIGNACION_DESARROLLADORES` para que devuelva `FECHA_COMPROMISO`
  tanto en el listado de tareas como en el detalle de una tarea puntual (`IN_COD_ASIGNACION_JK3`).
- Modificar el procedure `SET_ASIGNACION_JK3` para que reciba `FECHA_COMPROMISO` como parámetro de
  entrada y la persista en el `INSERT` al crear una tarea.
- Modificar el procedure `UDP_ASIGNACION_JK3` para que reciba `FECHA_COMPROMISO` como parámetro de
  entrada y la persista en el `UPDATE` al editar una tarea.
- En el formulario "Mis Tareas" (`170421183-misTareas`), agregar un input de tipo fecha en el
  modal de alta/edición de tarea para cargar y editar `FECHA_COMPROMISO`, enviándolo como
  parámetro a `SET_ASIGNACION_JK3` (alta) y `UDP_ASIGNACION_JK3` (edición), y precargando el valor
  existente al editar una tarea ya cargada.

El formulario "Mis Tareas" (`170421183-misTareas`) sí se modifica en este change (ver bullet
anterior). Los formularios `panel_desarrolladores` y `control_horarios_desarrolladores` no se
modifican, quedan solo como referencia de otros consumidores de los procedures (ver Impact).

## Capabilities

### New Capabilities
- `misTareas/fecha-compromiso-tarea`: la tabla `ASIGNACION_JK3` persiste una fecha de compromiso
  opcional por tarea, `GET_ASIGNACION_DESARROLLADORES`/`SET_ASIGNACION_JK3`/`UDP_ASIGNACION_JK3`
  la exponen y la persisten sin alterar el comportamiento existente para tareas sin esa fecha, y el
  formulario "Mis Tareas" permite cargarla/editarla mediante un input de fecha en el modal de
  alta/edición de tarea.

### Modified Capabilities
(ninguna -- no se modifica el comportamiento descripto por ninguna capability ya existente)

## Impact

- **Código/formulario afectado**: `170421183-misTareas` -- se agrega un control de tipo fecha en
  el modal de alta/edición de tarea para cargar/editar `FECHA_COMPROMISO`. Los otros dos
  formularios consumidores de los procedures modificados no se tocan (ver abajo, relevado con
  `JKMT_DONDE_SE_USA`).
- **Tools MCP**: `crear_control` (nuevo input de fecha) y, si hace falta enviar el valor en el
  guardado, `crear_evento_control`/edición del `.js` de un evento ya existente -- seguido del
  protocolo de compilación (`compilar_y_previsualizar`) tras los cambios de estructura.
- **Cambios de BD**: `ALTER TABLE ASIGNACION_JK3 ADD FECHA_COMPROMISO TIMESTAMP` (nullable) +
  modificación de los procedures `GET_ASIGNACION_DESARROLLADORES`, `SET_ASIGNACION_JK3` y
  `UDP_ASIGNACION_JK3` -- todo vía script en `db-scripts/misTareas/pendientes/`, sin ejecución
  directa.
- **Dependencias nuevas**: ninguna.
- **Consumidores existentes de los procedures modificados** (relevado con `JKMT_DONDE_SE_USA`,
  búsqueda de texto sobre el código guardado -- evidencia fuerte, no verdad absoluta):
  - `abm/misTareas` (riesgo **ALTO**): usa `GET_ASIGNACION_DESARROLLADORES` (agrega columna de
    salida -- BAJO), `SET_ASIGNACION_JK3` y `UDP_ASIGNACION_JK3` (agregan parámetro de entrada --
    ALTO cada uno).
  - `abm/panel_desarrolladores` (riesgo **ALTO**): usa `SET_ASIGNACION_JK3` y
    `UDP_ASIGNACION_JK3` (agregan parámetro de entrada -- ALTO cada uno).
  - `abm/control_horarios_desarrolladores` (riesgo **ALTO**): usa
    `GET_ASIGNACION_DESARROLLADORES` (BAJO) y `UDP_ASIGNACION_JK3` (agrega parámetro de entrada --
    ALTO).
