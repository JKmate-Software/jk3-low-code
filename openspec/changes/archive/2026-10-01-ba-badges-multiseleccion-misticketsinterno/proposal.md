**Tarea JKmate:** #6206 -- misTicketsInterno: badges de estado acumulativos y filtros fuera del panel flotante

## Why

El panel de filtros flotante de "Mis Tickets Interno" (resuelto en el change archivado
`2026-09-29-ba-panel-filtros-flotante-misticketsinterno`) obliga a abrir un popover para acceder a
filtros secundarios, y los badges de estado son excluyentes (un único estado visible a la vez), lo
que impide al usuario ver de un vistazo tickets en varios estados simultáneos. El pedido (tarea
#6206) es volver a un layout fijo con todos los filtros siempre visibles y convertir los badges de
estado en una selección múltiple acumulativa, con "Cancelado" y "Finalizados" ocultos del filtro por
defecto.

## What Changes

- Se elimina el badge "Todos" (`badge-todos`, `17042210`).
- Los 8 badges de estado restantes pasan de selección excluyente a selección múltiple acumulativa
  (toggle independiente por badge); la grilla filtra por la unión de los estados activos. **BREAKING**
  para cualquier consumidor que asumiera un único estado activo a la vez.
- Estado por defecto al cargar el formulario: todos los badges activos excepto `badge-cancelados`
  ("Cancelado") y `badge-finalizados` ("Finalizados").
- Se desarma el panel flotante (`PANEL COLLAPSE CONTROL_FORM_17042357`): todos los filtros que vivían
  dentro (`select-responsable`, `select-prioridad`, `select-cliente`, `select-tipo`,
  `input-nro-ticket`, `filtro-fecha-desde`, `filtro-fecha-hasta`, `filtro-fecha-agenda`,
  `select_agendado_a`, `CONTROL_FORM_1704278` "Ordenar por") pasan a mostrarse siempre visibles,
  debajo de la fila de badges. **BREAKING** respecto del comportamiento de panel flotante vigente.
- `BTN_FILTROS` (`17042358`) deja de abrir/cerrar nada; se quita de la UI.
- `BTN_LIMPIAR` (`17042224`) se reubica al lado del buscador (`barraBusqueda`, `17042214`) y pasa a
  mostrar un contador de filtros activos.

## Capabilities

### New Capabilities
- `misTicketsInterno/badges-estado-multiseleccion`: selección múltiple acumulativa de badges de
  estado (toggle independiente, filtrado por unión, eliminación del badge "Todos", estado por
  defecto con "Cancelado"/"Finalizados" desmarcados).
- `misTicketsInterno/filtros-siempre-visibles`: layout fijo de filtros (sin panel flotante, sin
  botón "Filtros"), reubicación de "Limpiar filtros" junto al buscador con contador de filtros
  activos.

### Modified Capabilities
- `misTicketsInterno/filtros-panel-flotante`: se elimina por completo el comportamiento de panel
  flotante (apertura/cierre anclado, responsive, ubicación de "Limpiar filtros" dentro del panel) —
  los requisitos existentes quedan `REMOVED`, reemplazados por `filtros-siempre-visibles`.

## Impact

- **Formulario afectado**: `170421179-misTicketsInterno` (`JK3-ADA/Forms/170421179-misTicketsInterno/`,
  módulo `abm`).
- **Controles involucrados**: contenedor de badges `CONTROL_FORM_17042223` (quitar `badge-todos`
  `17042210`; cambiar lógica de selección de `badge-tramite` `17042209`, `badge-iniciados`
  `17042211`, `badge-iniciados-tramite` `17042212`, `badge-cancelados` `17042213`,
  `badge-pendientes` `17042262`, `badge-agendados` `17042261`, `badge-presupuesto-aprobados`
  `17042263`, `badge-finalizados` `17042325`); panel `CONTROL_FORM_17042357` a desarmar (los
  controles que contiene se mueven de contenedor, no se eliminan); `BTN_FILTROS` `17042358` a
  eliminar; `BTN_LIMPIAR` `17042224` a reposicionar junto a `barraBusqueda` `17042214`.
- **Tools MCP**: cambios de estructura (mover/eliminar controles, ajustar layout) vía
  `mover_control`/`modificar_control`/`eliminar_control`; después de cada tanda,
  `compilar_y_previsualizar` antes de revisar `form.json`/`form.html`. El JS de eventos ya existentes
  (toggle de badges, cálculo de unión de estados, contador de filtros activos) se edita directo en
  `eventos/*.js`.
- **Base de datos**: sin cambios de esquema. El filtrado por unión de estados y el estado por
  defecto son lógica de cliente sobre el resultado ya devuelto por `PROC_GET_TICKETS_ADMIN_PORTAL`
  (no requiere tocar el procedure).
- **Dependencias**: sin webservices/browsers/reportes nuevos a linkear.
- **Specs relacionadas no modificadas**: `misTicketsInterno/filtro-agendado-a-desarrollador` y
  `misTicketsInterno/limpiar-filtros-selects-ajax-editables` referencian el mecanismo de
  `filtrosActivos`/"Limpiar filtros" pero no cambian su contrato (solo cambia dónde vive cada
  control en el DOM, no su comportamiento).
