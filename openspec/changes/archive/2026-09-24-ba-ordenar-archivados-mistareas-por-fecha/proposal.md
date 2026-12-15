**Tarea JKmate:** #6106 -- Ordenar modal de Archivados de misTareas por fecha (SQL), no por JS

## Why

En el modal "Archivados" de `170421183-misTareas` ya existe un select "Mas recientes / Mas
antiguos" (`CONTROL_FORM_170422489`) pintado en el DOM, pero su handler `change` tiene el cuerpo
comentado: no dispara ninguna recarga, así que elegir una opción no reordena la grilla
`GRID_ARCHIVADOS`. El webservice que alimenta esa grilla (`GET_ASIGNACION_DESARROLLADORES`) ya
soporta ordenar por `FECHA_HORA_CREA` vía el parámetro `IN_ORDEN_DESC`, y `recargarTareas()` ya se
lo manda -- solo que siempre con el valor inicial del select, porque nada dispara una recarga
cuando el usuario cambia la selección.

## What Changes

- Conectar el `change` de `CONTROL_FORM_170422489` para que llame a `recargarTareas()` (mismo
  patrón ya usado en `misTicketsInterno` con `CONTROL_FORM_1704278` / `cargarTickets()`), de modo
  que el valor elegido en el select efectivamente reordene `GRID_ARCHIVADOS` por
  `FECHA_HORA_CREA`, resuelto en SQL vía `IN_ORDEN_DESC`.
- Verificar (no asumir) que tocar `IN_ORDEN_DESC` en cada recarga no cambia el orden visible del
  tablero Kanban -- ese orden ya debería estar totalmente determinado por `ORDEN_KANBAN`, que
  precede a `FECHA_HORA_CREA` en el `ORDER BY` de `GET_ASIGNACION_DESARROLLADORES`. Si la
  verificación muestra que sí lo afecta, separar el ordenamiento de Archivados en un parámetro
  dedicado (o filtro SQL propio) en vez de reusar `IN_ORDEN_DESC` tal cual.
- Por defecto, al abrir el modal de Archivados, la grilla viene ordenada por más reciente primero.

## Capabilities

### New Capabilities
- `misTareas/orden-modal-archivados-por-fecha`: reordenamiento (resuelto en SQL) de
  `GRID_ARCHIVADOS` por `FECHA_HORA_CREA`, controlado por el select "Mas recientes/Mas antiguos"
  del modal de Archivados.

### Modified Capabilities
(ninguna -- `misTareas/orden-persistente-tablero-kanban` ya documenta que la sección Archivados no
usa `ORDEN_KANBAN` y sigue sin usarlo; este change no altera esa relación, solo activa el
ordenamiento por fecha que ya existía a nivel de parámetro sin estar conectado al select.)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  -- listener `change` de `#CONTROL_FORM_170422489` (~línea 231) y, si la verificación de impacto
  en el Kanban lo requiere, ajustes en `recargarTareas()` (~línea 701).
- **Tools MCP para el cambio estructural**: ninguna -- es una modificación de código JS de un
  evento ya existente (`change` de un control), se edita el `.js` directamente por excepción de
  `CLAUDE.md`. No se crea ni modifica ningún control, columna de grilla ni evento nuevo.
- **Cambios de BD**: sin cambios de esquema en el escenario esperado (`IN_ORDEN_DESC` ya existe en
  `GET_ASIGNACION_DESARROLLADORES`). Si la verificación de impacto sobre el Kanban obliga a separar
  el ordenamiento en un parámetro dedicado, ese ALTER PROCEDURE se define en design.md y su script
  se deja en `db-scripts/misTareas/pendientes/` (ver tasks.md), pendiente de confirmación del
  desarrollador -- no se ejecuta en este change.
- **Dependencias nuevas**: ninguna (`GET_ASIGNACION_DESARROLLADORES` ya está linkeado y usado por
  el mismo formulario).
- **Otros consumidores de `GET_ASIGNACION_DESARROLLADORES`** (`JKMT_DONDE_SE_USA`, además de
  `abm/misTareas`): `abm/control_horarios_desarrolladores` (`1600113926-FORM_SCRIPTS.js`, ~línea
  247) también lo invoca, vía `WebserviceJKMT.EjecutarVCS`, sin mandar `IN_COD_ASIGNACION_JK3` ni
  `IN_ESTADO_ASIGNACION`, y con `IN_TERMINADAS` siempre en `0` o `1` (nunca `NULL`). Revisando el
  `WHERE` del procedure, ninguna combinación de `IN_TERMINADAS` incluye
  `ESTADO_ASIGNACION = 'ARCHIVADO'` fuera de la rama por `IN_COD_ASIGNACION_JK3` puntual -- este
  consumidor nunca recibe filas archivadas. Riesgo **BAJO**: el cambio de `ORDER BY` de este change
  está acotado a filas `ARCHIVADO`, que `control_horarios_desarrolladores` no consulta.
