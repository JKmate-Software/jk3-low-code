**Tarea JKmate:** #6944 -- Agregar spinner de carga a los paneles del dashboard detalle por desarrollador

## Why

El formulario `abm/dashboardDetallexDesarrollador` dispara las cargas de todos sus paneles sin
ningún indicador visual de carga, a diferencia de `abm/dashboardDesarrollo`, que ya muestra el
overlay de carga estándar (`mostrarSpinnerCarga`/`ocultarSpinnerCarga`) sobre cada panel mientras su
webservice está en vuelo. Sin ese feedback, el usuario ve paneles vacíos o con datos viejos durante
la carga inicial y durante cada refresco al cambiar de desarrollador en `COMBO_DESARROLLADOR`.

## What Changes

- Envolver cada llamada a webservice de los paneles de `abm/dashboardDetallexDesarrollador` con
  `mostrarSpinnerCarga("#selector")` antes de invocar el webservice y `ocultarSpinnerCarga("#selector")`
  tanto en el callback de éxito como en el de error, replicando el patrón ya usado en
  `abm/dashboardDesarrollo` (`eventos/170421184-FORM_ONLOAD.js`).
- Paneles alcanzados: stat cards resumen, "En que se fue el tiempo", "Tickets donde es responsable",
  "Sus tareas del backlog", "Cumplimiento" y "Horas por semana" (gráfico Chart.js).
- El spinner debe reaparecer en cada refresco disparado por el cambio de desarrollador en
  `COMBO_DESARROLLADOR` (`onSelectItem`), no solo en la carga inicial del formulario.

## Capabilities

### New Capabilities
- `dashboard_detallex_desarrollador/overlay-carga-componentes`: muestra/oculta el spinner de carga
  estándar sobre cada panel del formulario mientras su webservice está en vuelo, tanto en la carga
  inicial como en cada refresco por cambio de desarrollador.

### Modified Capabilities

(ninguna — no cambian requisitos de comportamiento ya especificados en `panel-tiempo-ui` ni en
`vista-detalle-desarrollador`, solo se agrega feedback visual de carga alrededor de las invocaciones
a webservice ya existentes)

## Impact

- Código/formulario afectado: `abm/dashboardDetallexDesarrollador` (cod_proceso 170771187) —
  funciones de carga de paneles definidas en los eventos/API del propio formulario:
  `cargarStatCardsResumen`, `cargarPanelEnQueSeFueElTiempo`, `cargarPanelTicketsResponsable`,
  `cargarPanelTareasBacklog`, `cargarPanelCumplimiento`, `iniciarGraficoHorasPorSemana`, y el
  `onSelectItem` de `COMBO_DESARROLLADOR`.
- Tools MCP: ninguna tool de estructura (no se crean/modifican controles ni columnas de grilla) —
  el cambio es edición directa de JS en `eventos/` ya existentes, seguida de
  `compilar_y_previsualizar` igual que cualquier otro cambio.
- Cambios de BD: sin cambios de esquema (no se toca ningún SP/tabla).
- Dependencias nuevas: ninguna — `mostrarSpinnerCarga`/`ocultarSpinnerCarga` ya están disponibles
  como funciones del componente de spinner compartido, mismo mecanismo que usa
  `abm/dashboardDesarrollo`.
