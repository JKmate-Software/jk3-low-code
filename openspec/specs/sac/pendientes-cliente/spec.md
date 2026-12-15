# pendientes-cliente Specification

## Purpose

Define cómo se carga en el SAC (`100384960-sac`) la grilla de gestiones pendientes del cliente
(`gridPendientes`, control 1003887): cuándo se llena, con qué columnas y sin avisos de DataTables.

## Requirements

### Requirement: Columna "Acción" de gridPendientes ligada al campo ACCION
La columna `CONTROL_GRID_1003887_15` ("Acción") de `gridPendientes` SHALL tener `CAMPO = "ACCION"`, para
que `GRIDPENDIENTES_ONPINTARCELDA` dibuje el botón de ticket de autogestión (`verticketdeautogestion`)
y DataTables no pida un dato `COL_1003887_<n>` inexistente.

#### Scenario: Carga de pendientes desde "Ver Gestiones"
- **WHEN** el usuario busca un cliente con `btnBusCli`, elige el cliente en el browser y hace clic en
  "Ver Gestiones" en `gridBuscar` (`seleccionarCliente`), y `Get_Mens_Pend_Cli` devuelve al menos una fila
- **THEN** `gridPendientes` se llena sin ningún aviso `DataTables warning ... Requested unknown parameter`
- **AND** cada fila muestra en la columna "Acción" el botón de ticket de autogestión

#### Scenario: Filtro de pendientes por bandera
- **WHEN** el usuario aplica el filtro de pendientes (`BTNFILTRARPENDIENTES_CLICK`, con
  `Get_Mens_Pend_Cli` o `Get_Mens_Pend_Cli_Band`)
- **THEN** `gridPendientes` se llena sin avisos de DataTables y con el botón en la columna "Acción"

### Requirement: La búsqueda de cliente no llena gridPendientes
`BTNBUSCLI_CLICK` (control 1003834) SHALL llenar solo `gridBuscar` con el cliente elegido, en todos los
criterios de búsqueda (nombre, documento, contrato, ticket y parcela). No SHALL cargar `gridPendientes`
con filas de `Get_Mens_Pend_Cli` sin las columnas calculadas (`BTNSEGUIMIENTO`, `BTNDOCUMENTOS`,
`BTNMSJ`, `SEMAFORO`, `BTNFIN`, `MACRO_FORMULARIO`). Los pendientes se cargan completos desde
`seleccionarCliente`.

#### Scenario: Búsqueda por documento, contrato, ticket o parcela
- **WHEN** el usuario elige `rdbDoc1`, `rdbCon`, `rdbTic` o `rdbPar`, ingresa un valor en
  `txtParamCli`, hace clic en `btnBusCli` y elige un cliente en el browser
- **THEN** `gridBuscar` muestra el cliente con el enlace "Ver Gestiones"
- **AND** no aparece ningún aviso de DataTables
- **AND** `gridPendientes` no cambia hasta que el usuario hace clic en "Ver Gestiones"

#### Scenario: Búsqueda por nombre
- **WHEN** el usuario elige `rdbNom1`, busca y elige un cliente
- **THEN** el comportamiento es el mismo que hoy: `gridBuscar` muestra el cliente con "Ver Gestiones" y
  no aparece ningún aviso de DataTables
