**Tarea JKmate:** #6837 -- Rediseño visual panel "En que se fue el tiempo" - dashboardDetallexDesarrollador

## Why

El panel "En que se fue el tiempo" de `abm/dashboardDetallexDesarrollador` ya quedó conectado a
datos reales por tipo de tarea en `ba-panel-tiempo-dash-x-desarrollador`, pero reusó el layout
visual original (barra segmentada compartida arriba + filas con círculo/nombre/horas/porcentaje al
fondo). El desarrollador pidió un layout distinto por fila (horas/porcentaje en la cabecera, barra
de progreso propia por categoría debajo del nombre) y, de paso, corregir que los headers de ese
panel y el de "Horas por semana" no quedan a la misma altura.

## What Changes

- Reemplazar el layout de cada fila de detalle del panel "En que se fue el tiempo": nombre del tipo
  de tarea a la izquierda, horas en negrita y porcentaje en gris (`text-muted`) a la derecha en la
  misma línea, y debajo una barra de progreso individual (no segmentada con las demás filas),
  rellena hasta el % de esa categoría en su color propio.
- Eliminar la barra horizontal segmentada superior (0-100% compartida entre categorías) a favor de
  las barras individuales por fila.
- Igualar la altura de los headers de `PANEL_HORAS_POR_SEMANA` y `PANEL_EN_QUE_SE_FUE_EL_TIEMPO`,
  reusando la técnica ya aplicada en `abm/dashboardDesarrollo` (CSS scoped `height: 100%` en
  `@media (min-width: 768px)` y/o placeholder invisible, según corresponda acá).
- Sin cambios en la fuente de datos: se sigue usando el procedure `PROC_GET_TIPOS_TAREA_DASH_X_DES`
  y el cálculo de porcentaje en cliente ya existente.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: cambia el requirement "Panel 'En
  que se fue el tiempo'" (layout de fila individual con barra propia en vez de barra segmentada
  compartida) y el requirement "Panel 'Horas por semana'" (altura del header igualada con la del
  panel "En que se fue el tiempo").

## Impact

- Código/formulario afectado: `abm/dashboardDetallexDesarrollador`
  (`170771187-dashboardDetallexDesarrollador`), función `renderizarPanelEnQueSeFueElTiempo()` en
  `eventos/170771187-FORM_SCRIPTS.js` (reusa `COLORES_TIPO_TAREA`/`COLOR_TIPO_TAREA_FALLBACK` ya
  definidos ahí) y el CSS/markup de los headers de `PANEL_HORAS_POR_SEMANA`
  (`COD_PROCESO_SISTEMA_CONTROL 170772698`, `col-md-7`) y `PANEL_EN_QUE_SE_FUE_EL_TIEMPO`
  (`COD_PROCESO_SISTEMA_CONTROL 170772700`, `col-md-5`), ambos en
  `170771187-dashboardDetallexDesarrollador/form.html`.
- Tools MCP para el cambio estructural: ninguna tool `crear_*`/`modificar_*` de estructura — es
  edición directa del `.js` de un evento ya existente (`eventos/170771187-FORM_SCRIPTS.js`) más
  ajuste de markup/CSS inline del header, seguido igual del protocolo de `compilar_y_previsualizar`.
- Cambios de BD: sin cambios de esquema. `PROC_GET_TIPOS_TAREA_DASH_X_DES` no se modifica.
- Dependencias nuevas a declarar en `dependencias.json`: ninguna.
