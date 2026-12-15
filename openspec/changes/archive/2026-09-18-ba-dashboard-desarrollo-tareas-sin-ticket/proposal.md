**Tarea JKmate:** #6048 -- dashboardDesarrollo: agregar tareas sin ticket al grafico Cerrados vs Creados

## Why

El panel `PANEL_TENDENCIA_7D` de `abm/dashboardDesarrollo` ("Cerrados vs. creados - ultimos 7
dias") solo grafica tickets, pero el titulo no lo aclara -- genera confusion con las tareas
internas de `ASIGNACION_JK3`. Ademas, hoy no hay forma de ver de un vistazo cuantas tareas se
estan cargando sin ticket asociado por dia, un dato relevante para el seguimiento del equipo.

## What Changes

- Renombrar el titulo del panel `PANEL_TENDENCIA_7D` (`PANEL_TENDENCIA_7D-TITLE`) de "Cerrados vs.
  creados - ultimos 7 dias" a "Tickets - Cerrados vs. Creados - ultimos 7 dias", dejando explicito
  que las series "Cerrados"/"Creados" son sobre tickets.
- Agregar un tercer badge "Tareas" al header del panel, junto a los existentes "Cerrados"/"Creados",
  con `onclick="toggleDataset(2, this)"` (la funcion `toggleDataset` ya soporta cualquier indice de
  dataset sin cambios).
- En `iniciarGraficoTendencia7d()` (`eventos/170421184-FORM_SCRIPTS.js`), agregar un tercer dataset
  "Tareas sin ticket" al grafico de barras `cerradosVsCreadosChart`, con los datos que trae la nueva
  columna del procedure.
- Modificar el procedure `PROC_GET_DASH_DES_TENDENCIA` para devolver una columna adicional
  `CANTIDAD_TAREAS_SIN_TICKET`: cantidad de registros de `ASIGNACION_JK3` con `NRO_TICKET IS NULL`
  y `ES_DESCANSO = 0`, agrupados por `FECHA_HORA_CREA`, sobre la misma ventana de 7 dias (offset -6
  a 0) que ya usa el procedure.
- El webservice `PROC_GET_DASH_DES_TENDENCIA` (autogenerado `DATASET_PROCEDURE` desde el procedure
  del mismo nombre) queda actualizado automaticamente al recompilar sobre el nuevo procedure -- no
  requiere cambios propios mas alla de la regeneracion.

## Capabilities

### New Capabilities
- `dashboard_desarrollo/tendencia-tareas-sin-ticket`: tercera serie "Tareas sin ticket" en el
  grafico de tendencia 7 dias de `abm/dashboardDesarrollo`, con su badge de toggle y el titulo del
  panel aclarando que las series existentes son de tickets.

### Modified Capabilities
(sin capabilities archivadas en `openspec/specs/` que modificar -- el panel `PANEL_TENDENCIA_7D`
fue introducido por el change `ba-dashboard-desarrollo-estadisticas-equipo`, todavia en curso y sin
archivar, por lo que no existe aun un spec canonico de esa capability para deltar)

## Impact

- **Codigo/formulario afectado:** `JK3-ADA/Forms/170421184-dashboardDesarrollo/` (`abm/dashboardDesarrollo`):
  - Control `PANEL_TENDENCIA_7D` (`COD_PROCESO_SISTEMA_CONTROL` 170422520): propiedad de titulo
    (`PANEL_TENDENCIA_7D-TITLE`) y el HTML del header con los badges (agregar el badge "Tareas").
  - `eventos/170421184-FORM_SCRIPTS.js`, funcion `iniciarGraficoTendencia7d()`: agregar el tercer
    dataset y mapear la nueva columna del resultado.
- **Tools MCP para el cambio estructural:** `modificar_control` (titulo del panel y/o HTML del
  header con el badge nuevo, segun donde este declarado ese markup) y `compilar_y_previsualizar` al
  final de la tanda. El JS de `iniciarGraficoTendencia7d()` se edita directo en el `.js` (evento ya
  existente, no requiere `crear_evento_*`).
- **Cambios de BD:** si. Se modifica el procedure `PROC_GET_DASH_DES_TENDENCIA` (agrega columna de
  salida `CANTIDAD_TAREAS_SIN_TICKET`, `SELECT COUNT(*) FROM ASIGNACION_JK3 WHERE NRO_TICKET IS
  NULL AND ES_DESCANSO = 0 AND CAST(FECHA_HORA_CREA AS DATE) = :V_FECHA`, misma logica de loop por
  offset -6..0 que ya tiene). Se escribe como script en
  `db-scripts/dashboardDesarrollo/pendientes/` a la espera de confirmacion del desarrollador (ver
  `db-scripts/README.md`) -- ningun DDL se ejecuta directo. Tabla involucrada: `ASIGNACION_JK3`
  (columnas `NRO_TICKET`, `ES_DESCANSO`, `FECHA_HORA_CREA`).
- **Dependencias nuevas a declarar en `dependencias.json`:** ninguna -- el webservice
  `PROC_GET_DASH_DES_TENDENCIA` ya esta linkeado a `abm/dashboardDesarrollo` y solo cambia su
  columna de salida, no su identidad.
- **Riesgo (consumidores existentes, via `JKMT_DONDE_SE_USA`):** el unico consumidor encontrado del
  webservice `PROC_GET_DASH_DES_TENDENCIA` es el propio `abm/dashboardDesarrollo` (`FORM_ONLOAD`),
  que es el mismo evento que este change ya modifica para consumir la columna nueva. Al tratarse de
  agregar una columna de salida (no quitar/renombrar parametros ni columnas existentes), el riesgo
  es BAJO.
