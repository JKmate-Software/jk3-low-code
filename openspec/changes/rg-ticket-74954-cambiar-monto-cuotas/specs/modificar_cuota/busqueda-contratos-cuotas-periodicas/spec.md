## Purpose

Permite encontrar desde Modificar Cuotas Periódicas (`abm/ModificarCuota`) el contrato de cuotas periódicas
de un cliente por titular, documento, responsable o carnet, tenga o no grupo familiar cargado en
`CONFIG_CUOTA_PER_CLIENTES`.

## ADDED Requirements

### Requirement: Búsqueda de contratos sin grupo familiar
Las cuatro búsquedas del frame `abm/DlgBuscarContrado` (`BuscNombre`, `BuscNroDocu`, `BuscNombreConfig`,
`BuscCarnet`), usadas desde ModificarCuota, SHALL abrir el browser `BROW_PROC_LIST_CONTRATOS_CUOTA_PER`,
que devuelve una fila por contrato y persona, incluido el titular de `CONFIG_CUOTAS_PERIODICAS.COD_CLIENTE`
aunque el contrato no tenga filas en `CONFIG_CUOTA_PER_CLIENTES`.

#### Scenario: Por nombre en un contrato sin grupo familiar
- **WHEN** en oasis-test el usuario escribe "GALLEGO" en `TXTCLIENTE` y ejecuta `BuscNombre`
- **THEN** el browser lista los contratos cuyo titular empieza con "GALLEGO", con `COD_CONFIGURACION`,
  `NOMBRE`, `NRO_DOCUMENTO` y `NOMBRE_CONFIGURACION`

#### Scenario: Por documento
- **WHEN** en oasis-test el usuario busca el documento 7626066 con `BuscNroDocu`
- **THEN** el browser devuelve el contrato de ese titular

#### Scenario: Por carnet
- **WHEN** el usuario ingresa el carnet 42174 en `TXTCOD_CONFIG` y ejecuta `BuscCarnet`
- **THEN** el browser devuelve al titular del contrato 42174 (no se descarta por no tener grupo familiar)

#### Scenario: Por responsable
- **WHEN** el usuario busca por nombre del responsable con `BuscNombreConfig`
- **THEN** el browser lista los contratos cuyo titular empieza con ese texto

#### Scenario: Contrato con grupo familiar
- **WHEN** en DESARROLLO se busca por nombre a un adherente cargado en `CONFIG_CUOTA_PER_CLIENTES`
- **THEN** el browser devuelve el contrato de ese adherente, con `NOMBRE_CONFIGURACION` del titular

#### Scenario: Solo activos
- **WHEN** `chkActivo` está tildado
- **THEN** el browser no devuelve contratos con `CONFIG_CUOTAS_PERIODICAS.FECHA_BAJA` informada

#### Scenario: Selección carga el contrato
- **WHEN** el usuario elige una fila del browser
- **THEN** se completan `TXTCOD_CONFIG`, `txtCodCliente`, `TXTCLIENTE`, `TXTNRODOCUMENTO` y
  `TXTNOMRESPONSABLE`, y `GRID_CUOTAS` se llena con las cuotas del contrato

### Requirement: Los demás formularios del frame no cambian
El frame SHALL seguir abriendo `CONSULTA_CO_TITULAR_FILTRO` en todo formulario que no defina
`FRAME_BUSCCONTRATO_BROWSER`.

#### Scenario: Formulario sin la variable
- **WHEN** se busca un contrato desde `abm/AutorizarVenta`, `abm/InformeCarnet`, `abm/gestionpreventa` o
  `abm/gestorfirmaasesor`
- **THEN** se abre el browser `CONSULTA_CO_TITULAR_FILTRO` con los mismos resultados que antes del cambio
