**Tarea JKmate:** #6465 -- Corregir badges/filtros de estado hardcodeados en misTicketsInterno (abm Mis Tickets)

## Why

Los badges de filtro por ESTADO de `abm/misTickets` (portal del cliente) son 9 controles fijos
(1 "Todos" + 8 de estado) creados a mano en el diseñador, con el texto de ESTADO hardcodeado en el JS
(`badgeMap` de la Plantilla compartida "Portal de Tickets"). Ese mapeo quedó desactualizado respecto
al catálogo real (`ESTADOS_RECLAMOS`):

- **Rotos** (filtran por un literal que ya no existe como ESTADO real): "Iniciados" (`"INICIADO"` —
  el catálogo real tiene `NUEVO`) y "Pendiente" (`"PENDIENTE"` no existe en `ESTADOS_RECLAMOS`).
- **Muestran estados que la base marca como NO visibles en el filtro** (`VISIBLE_FILTRO = 0`):
  "Iniciados y en tramite", "Agendados", "Presupuesto aprobado".
- **Faltan** 3 estados que la base sí marca `VISIBLE_FILTRO = 1` y no tienen badge ni color propio
  (caen en el badge gris `_default` de `ESTILOS_ESTADO`): `NUEVO`, `RESUELTO`,
  `ESPERANDO SU RESPUESTA`.

La base ya tiene todo lo necesario para resolver esto de forma dinámica
(`ESTADOS_RECLAMOS.VISIBLE_FILTRO`/`ORDEN_FILTRO` y el procedure `PROC_GET_ESTADOS_FILTRO`),
construido en un change anterior pero nunca linkeado a `misTickets`.

## What Changes

- `misTickets` (abm/misTickets, codProceso `170421172`) deja de tener los 8 controles BADGE de
  estado fijos en el diseñador y pasa a armar esa parte de la fila dinámicamente en `onLoad`, a
  partir de `PROC_GET_ESTADOS_FILTRO` (estados con `VISIBLE_FILTRO = 1`, ordenados por
  `ORDEN_FILTRO`). El badge "Todos" (`badge-todos`) se mantiene como control fijo. **BREAKING** para
  cualquier integración que dependa de los IDs de control fijos `badge-iniciados`/
  `badge-iniciados-tramite`/`badge-tramite`/`badge-cancelados`/`badge-pendientes`/`badge-agendados`/
  `badge-presupuesto-aprobados`/`badge-finalizados` (no se detectó ninguna fuera de este formulario).
- `PROC_GET_ESTADOS_FILTRO` se linkea como dependencia de `misTickets` (ya existe en base, usado hoy
  solo por `misTicketsInterno`, donde actualmente no se invoca desde ningún evento).
- La Plantilla compartida `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (`ESTILOS_ESTADO`) suma
  las entradas de color/badge para `NUEVO`, `RESUELTO` y `ESPERANDO SU RESPUESTA` — no se renombra ni
  se quita ninguna entrada existente.
- Dato a corregir en `ESTADOS_RECLAMOS`: `NUEVO` (COD_ESTADO_RECLAMO 4) tiene `ORDEN_FILTRO` nulo —
  se propone un `UPDATE` puntual para fijarle un orden (requiere confirmación explícita, ver
  `db-scripts/`).

## Capabilities

### New Capabilities
- `mis_tickets/badges-filtro-estado`: la fila de badges de filtro por ESTADO de `abm/misTickets` se
  arma dinámicamente desde el catálogo real de estados visibles, en vez de una lista fija en el JS.

### Modified Capabilities
(ninguna — no hay spec previo archivado para `misTickets` que cubra este comportamiento)

## Impact

- **Formulario**: `JK3-ADA/Forms/170421172-misTickets/` — eliminar los 8 controles BADGE de estado
  fijos (`CONTROL_ABM` 1704274/1704275/1704272/1704276/17042259/17042258/17042260/17042323), crear el
  contenedor dinámico, reescribir `eventos/170421172-FORM_ONLOAD.js` y
  `eventos/170421172-FORM_SCRIPTS.js` (función de render de badges + llamada a
  `PROC_GET_ESTADOS_FILTRO`).
- **Tools MCP**: `eliminar_control` (x8), `crear_control` (contenedor), `crear_webservice_desde_procedure`
  o `linkear_webservice_formulario` para `PROC_GET_ESTADOS_FILTRO` sobre `misTickets`,
  `compilar_y_previsualizar` al final.
- **Plantilla compartida**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` — ampliar
  `ESTILOS_ESTADO` (ver Impact de `jkmate-propose` para consumidores vía `getEstiloEstado`:
  `misTickets`, `misTicketsInterno`, `detalleTicketInterno` — ninguno usa las claves nuevas hoy,
  riesgo BAJO al ser solo agregado).
- **Base de datos**: sin cambios de esquema. Dato: `UPDATE` de `ORDEN_FILTRO` en `ESTADOS_RECLAMOS`
  para `NUEVO` (ver `db-scripts/mis_tickets/pendientes/`).
- **Dependencias nuevas a declarar**: `PROC_GET_ESTADOS_FILTRO` en
  `JK3-ADA/Forms/170421172-misTickets/dependencias/dependencias.json`.
