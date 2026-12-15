**Tarea JKmate:** #6036 -- Corregir responsable inconsistente y mostrar fecha de compromiso real en Mis Tareas

## Why

En "Mis Tareas" (`170421183-misTareas`) el detalle de una tarea y su card en el tablero muestran
un "Responsable" (`NOMBRE_PESPONDABLE`, derivado de `COD_DESARROLLADOR_RESP`) que no coincide con
el desarrollador que carga el select "Responsable *" del modal de editar (`COD_DESARROLLADOR_ACTUAL`
/`DESARROLLADOR_ACTUAL`), y que además queda vacío ("-") cuando `COD_DESARROLLADOR_RESP` no está
cargado. Por otro lado, el detalle muestra `FECHA_HORA_CREA` (fecha de alta) en el campo pensado
para la fecha de compromiso, en vez de una fecha de compromiso real -- hoy inexistente en el
modelo, pero ya cubierta por el change `ba-fecha-compromiso-tareas` (Tarea #6021), que agrega la
columna `ASIGNACION_JK3.FECHA_COMPROMISO` y la expone en `GET_ASIGNACION_DESARROLLADORES`. Sin
esa fecha real visible, tampoco hay forma de que el usuario detecte de un vistazo qué tareas
vencen pronto.

## What Changes

- El detalle de una tarea y la card del tablero muestran como "Responsable" el mismo desarrollador
  que precarga el select "Responsable *" del modal de agregar/editar (`COD_DESARROLLADOR_ACTUAL`/
  `DESARROLLADOR_ACTUAL`), en vez de `NOMBRE_PESPONDABLE`/`COD_DESARROLLADOR_RESP`.
- El detalle de una tarea muestra `tarea.FECHA_COMPROMISO` (fecha de compromiso real) en el campo
  "Compromiso", en vez de `tarea.FECHA_HORA_CREA` -- **depende de que el script pendiente del
  change `ba-fecha-compromiso-tareas` (`db-scripts/misTareas/pendientes/fecha-compromiso-tareas.sql`)
  ya esté aplicado**, condición a verificar antes de implementar este punto.
- La card del tablero muestra `FECHA_COMPROMISO` (en vez de `FECHA_HORA_CREA`) junto con un punto
  de color sutil (no un badge grande, para no competir con la barra de prioridad del borde
  izquierdo) cuyo color depende de `FECHA_COMPROMISO`/`ESTADO_ASIGNACION` de esa tarea: amarillo si
  cae 1 o 2 días después de hoy, morado si cae hoy, rojo si es anterior a hoy y la tarea no está en
  estado `FINALIZADA` ni `FINALIZA DESARROLLO`.
- El modal de agregar/editar tarea agrega un input de fecha (`type="date"`, opcional) para
  cargar/editar `FECHA_COMPROMISO`, enviado en `SET_ASIGNACION_JK3`/`UDP_ASIGNACION_JK3` (ambos ya
  aceptan el parámetro `@FECHA_COMPROMISO`, confirmado contra la BD de DESARROLLO -- no requiere
  cambios de BD ni de webservice).

## Capabilities

### New Capabilities
- `misTareas/responsable-consistente-tarea`: el "Responsable" mostrado en el detalle y en la card
  de una tarea siempre coincide con el desarrollador precargado en el select "Responsable *" del
  modal de editar, para la misma tarea.
- `misTareas/fecha-compromiso-detalle`: el detalle de una tarea muestra su fecha de compromiso
  real (`FECHA_COMPROMISO`), no la fecha de creación.
- `misTareas/aviso-compromiso-proximo-card`: la card de una tarea en el tablero muestra un aviso
  visual sutil cuando su fecha de compromiso es hoy o mañana.
- `misTareas/editar-fecha-compromiso-modal`: el modal de agregar/editar tarea permite cargar y
  editar una fecha de compromiso opcional para la tarea, que se persiste vía los webservices
  existentes.

### Modified Capabilities
(ninguna -- las tres capabilities de arriba son comportamiento nuevo, no modifican un requirement
ya documentado en `openspec/specs/misTareas/`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  -- funciones `verDetalleTarea` (responsable en detalle, línea ~358; fecha de compromiso, línea
  ~362) y `construirTarea` (avatar de responsable en la card, líneas ~443-444; zona de fecha,
  línea ~461). También
  `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-170422472-CONTROL_FORM_170422472_CLICK.js`
  -- `guardarNuevaTarea` (params de `SET_ASIGNACION_JK3`, línea ~85) y `editarTarea` (params de
  `UDP_ASIGNACION_JK3`, línea ~144) para sumar `FECHA_COMPROMISO`, más la función que precarga el
  modal al editar una tarea existente.
- **Tools MCP**: sí -- `crear_control` para el nuevo input de fecha (`type="date"`, opcional) en el
  modal de agregar/editar, seguido de `compilar_y_previsualizar` (protocolo obligatorio de
  compilación).
- **Cambios de BD**: ninguno -- `SET_ASIGNACION_JK3` y `UDP_ASIGNACION_JK3` ya exponen el parámetro
  `@FECHA_COMPROMISO` (verificado contra la BD de DESARROLLO), por lo que el script de
  `ba-fecha-compromiso-tareas` (`db-scripts/misTareas/pendientes/fecha-compromiso-tareas.sql`) ya
  está aplicado y no bloquea ningún punto de este change.
- **Dependencias nuevas**: ninguna.
- **Consumidores del procedure leído** (`GET_ASIGNACION_DESARROLLADORES`, sin modificar su firma
  en este change -- solo se cambia qué columnas ya devueltas lee el JS del formulario): no aplica
  relevamiento de impacto con `JKMT_DONDE_SE_USA`, porque este change no modifica el procedure, solo
  el consumo que hace `170421183-misTareas` de columnas que el procedure ya devuelve (o va a
  devolver una vez aplicado el script de `ba-fecha-compromiso-tareas`).
