# proteccion-cliente-fe-presentada Specification

## Purpose

Evita que el adquirente de una factura electrónica ya presentada a la DIAN deje de coincidir con lo informado, rechazando a nivel de base el cambio de cliente o de documento del comprobante.

## Requirements

### Requirement: Criterio de comprobante electrónico presentado
Un comprobante SHALL considerarse "FE presentada" cuando existe una fila en `COMPROBANTES_FE_GEN_COL` con su `COD_TALONARIO` + `NRO_COMPROBANTE` y `XML_GENERADO = 1`. El criterio MUST resolverse en un único lugar (`PRV_GET_COMP_FE_PRESENTADA`, que devuelve `PRESENTADA` 1/0).

#### Scenario: FE enviada
- **WHEN** el comprobante tiene fila en `COMPROBANTES_FE_GEN_COL` con `XML_GENERADO = 1`
- **THEN** `PRV_GET_COMP_FE_PRESENTADA` devuelve `PRESENTADA = 1`

#### Scenario: FE pendiente de envío
- **WHEN** el comprobante tiene fila en `COMPROBANTES_FE_GEN_COL` con `XML_GENERADO = 0` o nulo
- **THEN** devuelve `PRESENTADA = 0`

#### Scenario: Comprobante no electrónico
- **WHEN** el comprobante no tiene fila en `COMPROBANTES_FE_GEN_COL`
- **THEN** devuelve `PRESENTADA = 0`

### Requirement: Bloqueo del cambio de documento en una FE presentada
En una base con el precompilador `PRJ_PLENITUD`, toda actualización de `COMPROBANTES` que cambie `NRO_DOCUMENTO` o `CUIT` de una FE presentada MUST ser rechazada por `TR_COMPROBANTES_BU_CLI_FE` con `EX_COMP_CLIENTE_FE_PRESENTADA`. El mensaje SHALL nombrar el comprobante e indicar que corresponde emitir una nota crédito y una factura nueva. No se modifica nada.

#### Scenario: Cambio de NRO_DOCUMENTO por pantalla
- **WHEN** `PROC_UPD_DTS_CLIENTE_COMPRO` cambia `NRO_DOCUMENTO` y `CUIT` de una FE presentada
- **THEN** la operación falla con `EX_COMP_CLIENTE_FE_PRESENTADA` y el comprobante queda sin cambios

#### Scenario: Normalización sin cambio real
- **WHEN** `NRO_DOCUMENTO` o `CUIT` cambian solo en espacios al inicio o al final, o pasan de `NULL` a cadena vacía (o al revés)
- **THEN** no se considera cambio de documento y la actualización se graba

#### Scenario: Otros datos del cliente en una FE presentada
- **WHEN** se cambian `CLIENTE`, `DIRECCION`, `TELEFONO` o `EMAIL` de una FE presentada sin tocar `COD_CLIENTE`, `NRO_DOCUMENTO` ni `CUIT`
- **THEN** la actualización se graba y queda auditada

### Requirement: Bloqueo del cambio de cliente con otro NIT en una FE presentada
En una base con `PRJ_PLENITUD`, toda actualización que cambie `COMPROBANTES.COD_CLIENTE` de una FE presentada hacia un cliente cuyo NIT (`COALESCE(NRO_DOCUMENTO, CUIT)` de `CLIENTES`, sin espacios) difiere del NIT del cliente anterior MUST ser rechazada con `EX_COMP_CLIENTE_FE_PRESENTADA`. Si el NIT coincide, el cambio SHALL grabarse.

#### Scenario: Cambio a un cliente con otro NIT
- **WHEN** se cambia `COD_CLIENTE` de una FE presentada de JAIME DE JESUS RESTREPO SALDARRIAGA (C.C. 3351577) a PREVENIR PREVISIÓN FUNERARIA S.A.S
- **THEN** la operación falla con `EX_COMP_CLIENTE_FE_PRESENTADA` y no se modifica nada

#### Scenario: Unión de clientes repetidos con el mismo NIT
- **WHEN** `UNIR_CLIENTE_REPETIDO` reasigna una FE presentada de un cliente duplicado a otro con el mismo NIT
- **THEN** el cambio se graba y queda auditado en `HIST_CAMBIOS_CLI_REGISTROS`

#### Scenario: Unión de clientes repetidos con distinto NIT
- **WHEN** `UNIR_CLIENTE_REPETIDO` intenta reasignar una FE presentada a un cliente con otro NIT
- **THEN** la unión falla con `EX_COMP_CLIENTE_FE_PRESENTADA` y no se aplica ningún cambio de esa unión

### Requirement: Comprobantes fuera del bloqueo
`TR_COMPROBANTES_BU_CLI_FE` MUST NOT rechazar actualizaciones de comprobantes que no son FE presentada, ni actuar en bases sin el precompilador `PRJ_PLENITUD`. En esos casos los cambios se graban como hoy y quedan auditados.

#### Scenario: FE pendiente de envío
- **WHEN** se cambia `COD_CLIENTE` de un comprobante electrónico con `XML_GENERADO = 0`
- **THEN** la actualización se graba y queda auditada

#### Scenario: Comprobante no electrónico
- **WHEN** se cambia `COD_CLIENTE` de un recibo o una factura de talonario no electrónico, por ejemplo con `JKMT_CAMBIO_CLIENTES_PAGO`
- **THEN** la actualización se graba y queda auditada

#### Scenario: Base sin PRJ_PLENITUD
- **WHEN** en una base sin `PRJ_PLENITUD` se cambia el cliente o el documento de una FE presentada
- **THEN** la actualización se graba y queda auditada
