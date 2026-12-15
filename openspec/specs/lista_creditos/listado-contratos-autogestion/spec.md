# lista_creditos/listado-contratos-autogestion Specification

## Purpose

Mostrar al cliente logueado en el portal de autogestión (`abm/lista_creditos`) sus contratos con número,
descripción y estado de contrato, y darle acceso al informe de cuotas del crédito de cada uno.

## Requirements

### Requirement: Una fila por contrato de las propuestas con crédito del cliente
`GRILLA_DATOS` SHALL mostrar una fila por contrato (`COD_CONTRATO`) de cada propuesta que tenga al menos
un crédito del cliente cuyo `NRO_DOCUMENTO` es `_usuario.ALIAS`, sea el crédito activo o no (anulado o
con `FECHA_BAJA`), según lo devuelve `PROC_GET_CREDITOS_X_NRO_DOC`. Un contrato con varios cotitulares
MUST aparecer una sola vez.

#### Scenario: Propuesta con un contrato y varios cotitulares
- **WHEN** el cliente tiene un crédito cuya propuesta tiene un contrato con tres clientes en `CONTRATOS_CLIENTES`
- **THEN** `GRILLA_DATOS` muestra una sola fila para ese contrato

#### Scenario: Propuesta con dos contratos
- **WHEN** el cliente tiene un crédito cuya propuesta tiene dos contratos (por ejemplo, la propuesta del crédito 26142 en DESARROLLO)
- **THEN** `GRILLA_DATOS` muestra dos filas, una por contrato

#### Scenario: Crédito sin propuesta
- **WHEN** el cliente tiene un crédito con `COD_PROPUESTA` nulo
- **THEN** ese crédito no genera ninguna fila

#### Scenario: Solo créditos anulados o dados de baja
- **WHEN** todos los créditos de una propuesta del cliente tienen `ANULADO = 1` o `FECHA_BAJA` informada
- **THEN** los contratos de esa propuesta igual aparecen en `GRILLA_DATOS`

### Requirement: Contratos dados de baja incluidos
`PROC_GET_CREDITOS_X_NRO_DOC` SHALL devolver también los contratos cuyo `FECHA_BAJA` (según
`PROC_CONTRATOS_CLIENTES_PAR`) esté informada; su situación se ve en "Estado contrato".

#### Scenario: Contrato con baja
- **WHEN** una propuesta con crédito del cliente tiene un contrato con `FECHA_BAJA` informada (por ejemplo, el contrato 362 del doc `1270755` en DESARROLLO)
- **THEN** `GRILLA_DATOS` muestra ese contrato con el `ESTADO_CONT` que devuelve el ws

### Requirement: Datos del contrato según contratosClientesPar
Cada fila SHALL mostrar los valores que `PROC_CONTRATOS_CLIENTES_PAR` (ws `contratosClientesPar`)
devuelve para ese contrato: "Nro contrato" = `PROPUESTA`, "Descripción" = `DESCRIPCION` y
"Estado contrato" = `ESTADO_CONT`. El estado de deuda del crédito MUST NOT mostrarse.

#### Scenario: Valores coinciden con el ws
- **WHEN** se compara una fila de `GRILLA_DATOS` con `PROC_CONTRATOS_CLIENTES_PAR(NULL, <COD_PROPUESTA>, -1)` para el mismo `COD_CONTRATO`
- **THEN** `PROPUESTA`, `DESCRIPCION` y `ESTADO_CONT` son iguales

#### Scenario: Título de la tercera columna
- **WHEN** se abre el formulario
- **THEN** la columna `CONTROL_GRID_1117411994_2` se titula "Estado contrato"

### Requirement: Informe del crédito más reciente, priorizando el activo
El botón de la columna "Informe del credito" SHALL abrir `ReporteCuotasCredito` con el mayor
`COD_CREDITO` activo (`ANULADO = 0` y `FECHA_BAJA IS NULL`) del cliente para la propuesta del contrato;
si la propuesta no tiene créditos activos del cliente, con el mayor `COD_CREDITO` del cliente para esa
propuesta. `COD_CLIENTE` es el del cliente.

#### Scenario: Propuesta con varios créditos activos
- **WHEN** la propuesta de un contrato tiene los créditos activos 100 y 250 del cliente
- **THEN** el botón de esa fila descarga el informe con `COD_CREDITO = 250`

#### Scenario: Crédito más nuevo anulado
- **WHEN** la propuesta tiene el crédito activo 100 y el crédito 300 anulado
- **THEN** el botón descarga el informe con `COD_CREDITO = 100`

#### Scenario: Ningún crédito activo
- **WHEN** la propuesta tiene solo los créditos 100 (anulado) y 300 (con `FECHA_BAJA`)
- **THEN** el botón descarga el informe con `COD_CREDITO = 300`

### Requirement: Grilla sin columna de selección
`GRILLA_DATOS` MUST NOT mostrar la columna de selección (`_SEL_`) en ninguna carga.

#### Scenario: Carga inicial
- **WHEN** se abre el formulario y `FORM_ONLOAD` ejecuta `cargarDatosCliente()`
- **THEN** la grilla no muestra la columna "SEL"
