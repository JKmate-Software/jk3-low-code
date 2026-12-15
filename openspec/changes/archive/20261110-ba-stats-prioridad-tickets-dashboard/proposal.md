**Tarea JKmate:** #6734 — SP/WS reales para stat cards - Prioridad por tickets (Dashboard Doc. Procesos)

## Why

Las 4 stat cards del panel "Prioridad por tickets" en `abm/dashboardDocumentacionProcesos` muestran
hoy valores quemados en el HTML del control (`HTMLBOX_STATS_PRIORIDAD_TICKETS`), heredados de la
etapa de mock de la vista. No hay ningún procedure ni webservice detrás, así que los números no
reflejan la actividad real de tickets ni el estado real de la documentación.

## What Changes

- Crear el procedure `PROC_GET_STATS_PRIORIDAD_DASHD` que calcule, para un período fijo de 30 días
  (mismo criterio que `PROC_GET_PROCESOS_DASHD`), los valores reales de las 4 stat cards: tickets del
  período (+ procesos con al menos un ticket), procesos con tickets sin guía publicada (+ %),
  consultas de uso evitables (+ %), y guías publicadas este mes (usuario/técnica + borradores
  pendientes).
- Crear el webservice `DATASET_PROCEDURE` asociado al procedure nuevo y linkearlo al formulario.
- Reemplazar el HTML hardcodeado de `HTMLBOX_STATS_PRIORIDAD_TICKETS` por placeholders, y agregar en
  `170771186-FORM_onLoad.js` (o una función dedicada) la llamada a `WebserviceJKMT.Ejecutar()` que
  pinta los 4 valores + subtítulos reales al cargar el dashboard.
- El parámetro de período queda fijo en 30 días por ahora (placeholder), documentado para que una
  tarea futura (selector semana/mes/todos) lo extienda sin rehacer el SP.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `dashboardDocumentacionProcesos/mock-vista-prioridad-tickets`: el primer requirement (las 4 stat
  cards con datos quemados/mock) deja de aplicar para las stat cards — pasan a mostrar datos reales
  obtenidos del procedure nuevo. El segundo requirement (paneles "Impacto de lo documentado" /
  "Motivo de los tickets", con datos mock) no se toca, sigue fuera de alcance de este change.

## Impact

- **Formulario/control afectado**: `abm/dashboardDocumentacionProcesos` (COD_PROCESO_SISTEMA
  170771186), control `HTMLBOX_STATS_PRIORIDAD_TICKETS` (COD_PROCESO_SISTEMA_CONTROL 170772653).
  Edición directa permitida sobre `eventos/170771186-FORM_onLoad.js` (evento ya existente); el cambio
  de HTML del control se hace con la tool MCP `modificar_control`.
- **Tools MCP de estructura**: `modificar_control` (texto del `HTMLBOX_STATS_PRIORIDAD_TICKETS`),
  `crear_webservice_desde_procedure` (o `modificar_webservice` si ya existe uno homónimo sin usar),
  `linkear_webservice_formulario`, `compilar_y_previsualizar` tras la tanda de cambios.
- **Cambios de BD**: sí — alta de un procedure nuevo (`PROC_GET_STATS_PRIORIDAD_DASHD`). Sin
  `INSERT`s. El script queda en `db-scripts/dashboardDocumentacionProcesos/pendientes/` a la espera de
  confirmación del desarrollador antes de ejecutarse (ver `tasks.md`).
- **Dependencias nuevas**: el webservice nuevo debe quedar declarado en
  `dependencias/dependencias.json` del formulario tras linkearlo (confirmar con el desarrollador antes
  de linkear, según la regla general del repo).
- **Tablas consultadas (sin alterar esquema)**: `RECLAMOS`, `TIPOS_TICKET`, `ARTICULOS_HELPDESK`,
  `ARTICULOS_HELPDESK_VERSIONES`, `PROCESOS_SISTEMAS`.
