## MODIFIED Requirements

### Requirement: Origen de datos real de la grilla
La grilla principal de la vista "Prioridad por tickets" (`GRID_PRIORIDAD_DOC_PROC`) SHALL obtener sus
filas invocando `WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', { P_DUMMY: 1 }, ...)` desde
`eventos/170771186-FORM_onLoad.js`, sin usar ningún array de data ficticia ni
`fetch`/`XMLHttpRequest`/`$.ajax` directos. `PROC_GET_PROCESOS_DASHD` SHALL filtrar `PROCESOS_SISTEMAS`
por `JKMTWEB3 = 1`, devolviendo exclusivamente procesos web.

#### Scenario: Carga de la grilla al abrir la vista
- **WHEN** el usuario entra a la vista "Prioridad por tickets"
- **THEN** la grilla se puebla con el resultado de `PROC_GET_PROCESOS_DASHD`, sin rastros del array
  `mockGridPrioridadDocProc`

#### Scenario: Error al consultar el procedure
- **WHEN** `WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', ...)` devuelve error
- **THEN** se oculta el spinner de carga de la grilla y se muestra un `BSAlert` indicando el error,
  sin dejar la grilla en estado de carga infinita

#### Scenario: Proceso de escritorio excluido
- **WHEN** un proceso de `PROCESOS_SISTEMAS` tiene `JKMTWEB3 <> 1` (proceso de escritorio)
- **THEN** `PROC_GET_PROCESOS_DASHD` no incluye ese proceso entre las filas devueltas y, por lo tanto,
  no aparece como fila en `GRID_PRIORIDAD_DOC_PROC`

## ADDED Requirements

### Requirement: Columna Proceso sin prefijo "Escritorio: "
La columna "Proceso" de `GRID_PRIORIDAD_DOC_PROC` (campo `RUTA_PROCESO`, pintado por
`eventos/170771186-170772652-GRID_PRIORIDAD_DOC_PROC_ONPINTARCELDA.js`) SHALL mostrar el nombre de
ruta del proceso tal cual lo devuelve `PROC_GET_PROCESOS_DASHD`, sin que el procedure anteponga el
prefijo "Escritorio: " (dado que, al filtrar por `JKMTWEB3 = 1`, todo proceso devuelto es siempre
web).

#### Scenario: Nombre de proceso sin prefijo
- **WHEN** `PROC_GET_PROCESOS_DASHD` devuelve una fila para un proceso web
- **THEN** la columna "Proceso" muestra `RUTA_PROCESO` sin ningún prefijo "Escritorio: " antepuesto
