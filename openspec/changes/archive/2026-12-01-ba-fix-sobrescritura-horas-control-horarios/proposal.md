**Tarea JKmate:** #7037 -- Corregir sobrescritura de registros al editar horas manualmente (Control de Horarios)

## Why

La edición manual de horas de una tarea (`EDITAR_HORARIO_MANUAL`) hace un `UPDATE` sobre el registro
de `HORARIOS_DESARROLLADORES` más reciente en vez de insertar uno nuevo. Esto pierde historial real:
si se edita la misma hora dos veces, la segunda edición pisa la primera; y si el registro editado
provenía de una fichada automática (no manual), esa fichada original desaparece sin dejar rastro. El
spec existente (`misTareas/edicion-manual-horas-tarea`) documenta este `UPDATE` como comportamiento
intencional (preservando `DURACION_ANTERIOR_MIN` para mostrar "antes -> después" sobre el mismo
registro); este change lo reemplaza deliberadamente por `INSERT`, confirmado con el desarrollador.

## What Changes

- El guardado del modal de edición manual de horas pasa de `UPDATE` a `INSERT`: cada confirmación
  crea un registro nuevo en `HORARIOS_DESARROLLADORES` con los valores editados, dejando intacto
  el/los registro(s) previos de esa tarea (sea su origen una fichada automática o una edición manual
  anterior).
- El registro nuevo mantiene `ES_EDITADO_MANUAL = 1`, `MOTIVO_EDICION_MANUAL` con el motivo ingresado,
  y `DURACION_ANTERIOR_MIN` con la duración del registro más reciente previo a esta edición (se
  preserva la visualización "antes -> después" sobre el card nuevo, ahora sin destruir el card
  anterior).
- **BREAKING** (comportamiento, no firma): el stored procedure `EDITAR_HORARIO_MANUAL` deja de
  modificar el registro indicado por `COD_HORARIOS_DESARROLLADORES` y en su lugar inserta uno nuevo
  asociado a la misma tarea (`COD_ASIGNACION_JK3`) -- misma firma de entrada/salida, cambia solo la
  lógica interna.
- El stored procedure `GET_HORARIOS_ASIGNACION` cambia su criterio de orden de
  `HORARIO_INICIO DESC` a `COD_HORARIOS_DESARROLLADORES DESC`: una edición manual recalcula
  `HORARIO_INICIO` hacia atrás (para que la suma total dé el valor ingresado), así que ordenar por
  `HORARIO_INICIO` deja de identificar correctamente "el registro más reciente" en cuanto hay
  ediciones manuales de por medio -- el PK, al ser secuencial (`GEN_ID`), sí refleja siempre el
  orden real de creación/acción sobre la tarea. Afecta tanto el orden visual del panel "Control de
  horarios" como qué registro usa el modal de edición como base para la siguiente edición.
- El modal de edición manual ahora permite bajar el total de horas de la tarea a cualquier valor,
  incluso por debajo de la suma de los registros previos ya preservados (no solo del registro más
  reciente) -- el caso de uso real ("me olvidé de pausar la tarea") es justamente reducir un total
  inflado por error, y con el historial preservado la única forma de que la suma final dé
  exactamente lo ingresado es permitir que el registro nuevo tenga duración NEGATIVA (una resta al
  total, no una ventana de trabajo real). Se saca el bloqueo que antes lo impedía, y se corrige el
  formato de `HORAS_TRABAJADAS`/duración (SP y JS) para que los negativos se vean legibles (`-2:10`
  en vez de `-2:-10`).

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `misTareas/edicion-manual-horas-tarea`: el requirement "La edición ajusta el registro más reciente
  de la tarea" cambia de ajustar (UPDATE) ese registro a insertar un registro nuevo, sin alterar
  ningún registro preexistente; el criterio para determinar cuál es "el registro más reciente"
  pasa a ser el orden de creación (`COD_HORARIOS_DESARROLLADORES`), no `HORARIO_INICIO` (que una
  edición manual puede dejar backdated respecto de registros posteriores reales); y el registro
  nuevo puede tener duración negativa cuando el total ingresado es menor a la suma de los registros
  previos preservados.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas` (`abm/misTareas`) -- el fix
  del stored procedure se complementa con un ajuste puntual en el evento
  `170421183-FORM_SCRIPTS.js` (`abrirModalEditarHorasManual`): deja de reusar
  `historialHorariosActual` cacheado al reabrir el modal para la misma tarea y siempre
  re-consulta `GET_HORARIOS_ASIGNACION` antes de armar `tareaEditandoHorasManual`. Necesario
  porque, a diferencia del `UPDATE` anterior, el "registro más reciente" de la tarea cambia de
  identidad en cada edición manual (se inserta uno nuevo) -- reusar el estado cacheado de cuando
  se abrió el modal puede anclar una segunda edición sobre un registro stale (confirmado en
  validación funcional, ver design.md - Decisions).
- **Tools MCP para el cambio estructural**: ninguna -- no se crean/modifican controles, columnas de
  grilla ni eventos del formulario. El cambio de lógica del SP se maneja como script de BD (ver
  abajo), no con tools MCP del formulario.
- **Cambios de BD**: sí -- `CREATE OR ALTER PROCEDURE EDITAR_HORARIO_MANUAL`, cambiando el `UPDATE`
  por un `INSERT` sobre `HORARIOS_DESARROLLADORES`. Sin cambios de esquema (no se agregan/quitan
  columnas ni tablas); `COD_HORARIOS_DESARROLLADORES` se seguirá recibiendo como parámetro para leer
  los valores previos del registro a "reemplazar" (de dónde sale `DURACION_ANTERIOR_MIN`), pero ya no
  se usará para el `UPDATE`.
- **Cambios de BD (2)**: `CREATE OR ALTER PROCEDURE GET_HORARIOS_ASIGNACION`, cambiando solo el
  `ORDER BY` (`HORARIO_INICIO DESC` -> `COD_HORARIOS_DESARROLLADORES DESC`). Sin cambios de
  parámetros, columnas de `RETURNS` ni lógica de cálculo -- únicamente el criterio de orden de las
  filas devueltas.
- **Cambios de BD (3)**: `CREATE OR ALTER PROCEDURE GET_HORARIOS_ASIGNACION`, corrigiendo el formato
  de `HORAS_TRABAJADAS` para que un registro con duración negativa (una resta al total) se muestre
  legible (`-2:10`) en vez de roto (`-2:-10`). Sin cambios de parámetros ni columnas de `RETURNS`.
- **JS adicional**: se saca el bloqueo `nuevaDuracionRegistroMin < 0` de
  `btn_guardar_horas_manual_CLICK.js` (ya no es un error, es el caso de "bajar el total por debajo
  de lo acumulado"), y se corrige `duracionAnteriorFormateada` en `170421183-FORM_SCRIPTS.js` para
  formatear negativos igual que el SP.
- **Dependencias nuevas a declarar en dependencias.json**: ninguna -- `EDITAR_HORARIO_MANUAL` ya está
  declarado en `dependencias/dependencias.json` de este formulario.
- **Consumidores existentes de `EDITAR_HORARIO_MANUAL`** (vía `JKMT_DONDE_SE_USA`): un único
  consumidor, `abm/misTareas` (el propio formulario del que sale el pedido). Riesgo **MEDIO**
  (cambia solo la lógica interna del SP; misma firma de parámetros y campos de resultado
  `RESULTADO`/`MENSAJE_ERROR`).
- **Consumidores existentes de `GET_HORARIOS_ASIGNACION`**: según el comentario del script que lo dio
  de alta (`20261130-alerta-inactividad-edicion-horas-mistareas.sql`), tres consumidores --
  `abm/misTareas`, `abm/control_horarios_desarrolladores`, `abm/panel_desarrolladores`. Riesgo
  **BAJO**: cambia solo el orden de las filas devueltas (no agrega/quita columnas ni cambia su
  significado); cualquier consumidor que hoy asuma orden por `HORARIO_INICIO` para registros sin
  ediciones manuales no nota diferencia (el PK secuencial coincide con ese orden en ausencia de
  backdating).
