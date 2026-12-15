## Context

Ver `proposal.md` - Why. El formulario `abm/dashboardDetallexDesarrollador` ya tiene los controles
`COMBO_DESARROLLADOR_JKSEARCH` y `HTMLBOX_STAT_CARDS_RESUMEN` creados; no hace falta crear
controles nuevos. Las horas de tickets y de tareas se registran hoy en la tabla/mecanismo de
agenda (no en un campo de horas separado en tickets/tareas) — ese es el único origen válido para el
cálculo de "Horas cargadas".

## Goals / Non-Goals

**Goals:**
- Un único stored procedure público (`PROC_GET_RESUMEN_DASH_X_DES`) que, dado
  `cod_desarrollador`, devuelva en una sola fila las 5 métricas de las stat cards.
- Reutilizar el combo y el `HTMLBOX` ya existentes sin cambiar su posición ni su gating de admin.
- Que la primera carga del formulario y cada cambio de combo pasen por el mismo flujo (una función
  JS que invoca el webservice y repinta).

**Non-Goals:**
- No se diseña el cálculo de los demás paneles (Horas por semana, En que se fue el tiempo, Tickets
  donde es responsable, Sus tareas del backlog, Cumplimiento) — siguen hardcodeados.
- No se cambia el mecanismo de autenticación/gating de admin del combo.
- No se define aquí el detalle de columnas de la tabla/vista de agenda — se investiga al implementar
  (ver Open Questions).

## Decisions

- **Un solo procedure, no uno por stat card**: las 5 métricas comparten el mismo parámetro de
  entrada (`cod_desarrollador`) y la misma ventana de "esta semana"/"30 días" — devolverlas en una
  sola fila evita 5 round-trips y es consistente con el patrón de un webservice por pantalla de
  resumen. Alternativa descartada: un procedure por métrica (más granular, pero 5x llamadas al
  cargar/cambiar combo sin beneficio real, ya que todas se piden siempre juntas).
- **Naming del SP**: `PROC_GET_RESUMEN_DASH_X_DES` (prefijo `PROC_GET_` por ser consulta simple sin
  efectos secundarios, sufijo `DASH_X_DES` pedido por la tarea, 27 caracteres — dentro del límite
  de 31 de Firebird 3). El webservice toma el mismo nombre exacto del SP (convención JK3: sin
  prefijo adicional).
- **Contrato de retorno**: el SP es invocado directamente por el webservice/app externa, así que
  sigue el contrato `RESULTADO`/`MENSAJE_ERROR` de `firebird-conventions`, con las 5 métricas como
  columnas adicionales de salida cuando `RESULTADO = 1`.
- **Color por stat card**: se resuelve en el JS del `HTMLBOX` (una clase/color fijo por posición de
  card), no en el SP — el color es una decisión de presentación, no de datos.
- **Un solo handler JS para carga inicial y cambio de combo**: se encapsula la llamada al
  webservice + repintado de `HTMLBOX_STAT_CARDS_RESUMEN` en una función (`cargarStatCardsResumen`
  o similar) llamada tanto desde `onLoad` (con el desarrollador preseleccionado) como desde el
  evento de cambio del combo — evita duplicar la lógica de armado de los 5 valores en dos lugares.

## Risks / Trade-offs

- [Riesgo] La tabla/vista de agenda podría no tener un índice por `cod_desarrollador` + rango de
  fecha, haciendo lento el cálculo de horas si el volumen de agenda es grande → Mitigación:
  verificar plan de ejecución al implementar; si hace falta, el índice se declara en el mismo script
  de `db-scripts/` pendiente de confirmación (no se asume de antemano).
- [Riesgo] Si `COMBO_DESARROLLADOR_JKSEARCH` ya tiene un `DATASET`/origen distinto cargado a mano
  (hardcodeado o con un browser que no es el de desarrolladores reales), cambiar su origen de datos
  podría romper algo que ya funciona para otro caso de uso no documentado → Mitigación: inspeccionar
  `form.json`/dependencias del formulario antes de tocar el combo, y preguntar si aparece algo
  inesperado.

## Open Questions

- Nombre exacto de la tabla/vista de agenda y de las tablas de tickets/tareas a consultar desde el
  SP — se resuelve al implementar, con `search_objects`/`get_dependencies` (máximo 1-2 búsquedas
  puntuales por regla del formulario; si no aparece, se pregunta al desarrollador). No cambia el
  contrato del SP (`cod_desarrollador` in, 5 métricas out) ni los requirements ya definidos.
