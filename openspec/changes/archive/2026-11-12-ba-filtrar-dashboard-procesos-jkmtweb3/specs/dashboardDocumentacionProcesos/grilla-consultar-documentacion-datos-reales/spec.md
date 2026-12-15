## MODIFIED Requirements

### Requirement: Origen de datos real de la grilla
La grilla de la vista "Consultar documentación" (`GRID_CONSULTAR_DOC_PROC`) SHALL obtener sus filas
invocando `WebserviceJKMT.Ejecutar('PROC_GET_DOC_PROCESOS_DASHD', { P_DUMMY: 1 }, ...)` desde
`eventos/170771186-FORM_onLoad.js`, sin usar ningún array de data ficticia ni
`fetch`/`XMLHttpRequest`/`$.ajax` directos. A diferencia de `PROC_GET_PROCESOS_DASHD` (que usada por
`GRID_PRIORIDAD_DOC_PROC` y solo lista procesos con tickets en los últimos 30 días), este procedure
SHALL devolver una fila por cada proceso de `PROCESOS_SISTEMAS` con `JKMTWEB3 = 1`, tenga o no tickets
recientes, excluyendo los procesos de escritorio (`JKMTWEB3 <> 1`).

#### Scenario: Carga de la grilla al entrar por primera vez a la vista
- **WHEN** el usuario cambia a la vista "Consultar documentación" por primera vez en la sesión del
  formulario
- **THEN** la grilla se puebla con el resultado de `PROC_GET_DOC_PROCESOS_DASHD`, sin rastros
  del array `mockGridConsultarDocProc`

#### Scenario: Proceso sin tickets en los últimos 30 días
- **WHEN** un proceso web (`JKMTWEB3 = 1`) de `PROCESOS_SISTEMAS` no tiene ningún `RECLAMOS` asociado
  en los últimos 30 días
- **THEN** igual aparece como fila en la grilla, con `TICKETS_30D` en 0

#### Scenario: Proceso de escritorio excluido
- **WHEN** un proceso de `PROCESOS_SISTEMAS` tiene `JKMTWEB3 <> 1` (proceso de escritorio)
- **THEN** `PROC_GET_DOC_PROCESOS_DASHD` no incluye ese proceso entre las filas devueltas y, por lo
  tanto, no aparece como fila en `GRID_CONSULTAR_DOC_PROC`

## ADDED Requirements

### Requirement: Columna Proceso sin prefijo "Escritorio: "
La columna "Proceso" de `GRID_CONSULTAR_DOC_PROC` (campo `RUTA_PROCESO`) SHALL mostrar el nombre de
ruta del proceso tal cual lo devuelve `PROC_GET_DOC_PROCESOS_DASHD`, sin que el procedure anteponga el
prefijo "Escritorio: " (dado que, al filtrar por `JKMTWEB3 = 1`, todo proceso devuelto es siempre
web).

#### Scenario: Nombre de proceso sin prefijo
- **WHEN** `PROC_GET_DOC_PROCESOS_DASHD` devuelve una fila para un proceso web
- **THEN** la columna "Proceso" muestra `RUTA_PROCESO` sin ningún prefijo "Escritorio: " antepuesto
