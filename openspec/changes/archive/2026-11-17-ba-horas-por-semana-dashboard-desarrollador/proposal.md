**Tarea JKmate:** #6828 -- Datos reales en "Horas por semana" (abm/dashboardDetallexDesarrollador)

## Why

El panel "Horas por semana" del formulario `abm/dashboardDetallexDesarrollador` muestra hoy un
gráfico de barras con 8 semanas de datos de ejemplo fijos en JS (`atencionTickets`,
`tareasBacklog`), tal como lo dejó el change que creó la pantalla con mocks. El equipo necesita ver
ahí las horas reales cargadas en la agenda (tickets + tareas) por desarrollador, destacando la
semana actual, para que el dashboard sea útil como herramienta de seguimiento real.

## What Changes

- Crear (o reutilizar si ya existe algo equivalente) un procedure Firebird que devuelva, por cada
  una de las últimas N semanas, las horas reales de agenda discriminadas en atención de tickets y
  tareas de backlog, filtrando por desarrollador/usuario.
- Crear el webservice que expone ese procedure y linkearlo a `abm/dashboardDetallexDesarrollador`,
  declarándolo en `dependencias/dependencias.json`.
- Modificar `iniciarGraficoHorasPorSemana()` (y `etiquetasUltimasSemanas()` si cambia el origen de
  las etiquetas) en `eventos/170771187-FORM_SCRIPTS.js` para llamar al webservice nuevo vía
  `WebserviceJKMT.Ejecutar()`, usando el desarrollador seleccionado en `COMBO_DESARROLLADOR`, y
  armar los datasets del gráfico con la respuesta real en vez de los arrays fijos.
- Resaltar en negrita la semana actual (etiqueta del eje X y, si aplica visualmente, la barra/valor
  de esa semana).
- Enganchar el refresco del panel al cambio de `COMBO_DESARROLLADOR` (reutilizando el evento de
  "change" existente si ya dispara refrescos de otros paneles del dashboard, sin duplicar lógica).
- **BREAKING** (acotado a este panel): deja de aplicar, solo para "Horas por semana", la regla
  vigente de `dashboard_detallex_desarrollador/vista-detalle-desarrollador` que prohíbe invocar
  webservices/procedures para poblar paneles del formulario — el resto de los paneles (stat cards,
  "En que se fue el tiempo", "Tickets donde es responsable", "Sus tareas del backlog",
  "Cumplimiento") sigue con datos de ejemplo hardcodeados, sin cambios.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: el requisito que describe el
  panel "Horas por semana" pasa de datos de ejemplo fijos a datos reales de agenda filtrados por
  desarrollador, con la semana actual resaltada; y el requisito que prohíbe invocar
  webservices/procedures para poblar paneles pasa a excluir explícitamente a este panel puntual.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/`
  - `eventos/170771187-FORM_SCRIPTS.js`, función `iniciarGraficoHorasPorSemana()` (y
    `etiquetasUltimasSemanas()` si cambia el origen de las etiquetas) — edición directa de JS de
    evento ya existente.
  - `dependencias/dependencias.json` — se agrega el webservice nuevo.
- **Tools MCP para el cambio estructural**: ninguna sobre `form.json`/controles (no se agregan ni
  modifican controles); se usa `crear_webservice_desde_procedure` y `linkear_webservice_formulario`
  para el webservice nuevo, y edición directa del `.js` del evento existente para la lógica del
  gráfico.
- **Cambios de BD**: se necesita un procedure nuevo (o adaptación de uno existente) que calcule
  horas reales de agenda por semana y por desarrollador — pendiente de script SQL en
  `db-scripts/dashboardDetallexDesarrollador/pendientes/` (ver tasks.md), sujeto a confirmación
  explícita del desarrollador antes de ejecutarse.
- **Dependencias nuevas a declarar**: el webservice nuevo que expone el procedure, en
  `dependencias/dependencias.json` del formulario `dashboardDetallexDesarrollador` (se linkea
  recién con confirmación explícita, mostrando antes la tabla correspondiente).
- **Otros formularios**: ninguno — el procedure/webservice nuevo es de uso exclusivo de este panel,
  salvo que `JKMT_DONDE_SE_USA` detecte consumidores adicionales durante la implementación (no
  aplica en esta propuesta porque no se modifica ningún objeto existente, solo se crean objetos
  nuevos).
