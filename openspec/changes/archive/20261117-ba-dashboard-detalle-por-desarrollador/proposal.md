**Tarea JKmate:** #6670 -- Dashboard Detalle Por Desarrollador - ABM con stats, graficos y combo por admin

## Why

Hoy no existe una vista de detalle por desarrollador individual: el dashboard de equipo
(`abm/dashboardDesarrollo`) agrega métricas a nivel grupo, pero no hay una pantalla que muestre a
cada desarrollador (o a un admin mirando a otro) su propio desempeño — tickets atendidos, backlog,
tiempo de ciclo, cumplimiento. El formulario `abm/dashboardDetallexDesarrollador` ya está creado
como shell vacío en esta instancia; esta propuesta arma su estructura visual completa con datos de
ejemplo, dejando la conexión a datos reales para una iteración posterior una vez validado el layout.

## What Changes

- Armar el layout completo de `abm/dashboardDetallexDesarrollador`: breadcrumb/título estándar,
  combo "Desarrollador" (visible solo si `_usuario.ES_ADMIN = 1`), 5 stat cards, dos paneles de
  gráficos Chart.js ("Horas por semana" y "En que se fue el tiempo"), y tres paneles adicionales
  ("Tickets donde es responsable", "Sus tareas del backlog", "Cumplimiento").
- Todo el contenido de datos (stat cards, gráficos, paneles) queda **hardcodeado** con valores de
  ejemplo — no se crea ningún procedure ni webservice nuevo en este change.
- Panel "Cumplimiento" incluye un `SELECT` de rango (1 semana / 30 días / 1 año / todo) visible pero
  sin recálculo real todavía.

## Capabilities

### New Capabilities
- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: layout completo del dashboard de
  detalle por desarrollador (breadcrumb, combo admin, 5 stat cards, 2 paneles de gráficos Chart.js,
  y los 3 paneles restantes), todo con datos de ejemplo hardcodeados — sin conexión a datos reales.

### Modified Capabilities
_Ninguna — el formulario es un shell vacío recién creado, no tiene specs previas archivadas._

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/`
  (`PROCESO = abm/dashboardDetallexDesarrollador`), actualmente un shell vacío (sin controles, sin
  eventos) ya montado en esta instancia de desarrollo.
- **Tools MCP de estructura**: `crear_control` (breadcrumb/título, combo, stat cards, paneles,
  canvas de gráficos, select de rango), `crear_evento_formulario` (ONLOAD para condicionar
  visibilidad del combo por `_usuario.ES_ADMIN`, e inicialización de los charts Chart.js), seguido
  de `compilar_y_previsualizar` para regenerar `form.html`.
- **Referencia de patrón reutilizado**: `abm/dashboardDesarrollo`
  (`JK3-ADA/Forms/170421184-dashboardDesarrollo/`) para el armado de gráficos de barras apiladas con
  Chart.js (ver `eventos/170421184-FORM_SCRIPTS.js`) — ese formulario no tiene, sin embargo, un combo
  de desarrollador condicionado por admin ya resuelto; identificar el control estándar a reutilizar
  para ese combo (o si no existe, su patrón de armado) queda como tarea de la fase de implementación,
  no bloqueante para esta propuesta.
- **Cambios de BD**: sin cambios de esquema — no se crea ni modifica ningún procedure, tabla, vista,
  trigger ni índice. No aplica `db-scripts/`.
- **Dependencias nuevas**: ninguna — no se linkea ningún webservice/browser/reporte en este change
  (todo el dato es hardcodeado en JS/HTML).
- **Reportes/Plantillas**: no aplica.
