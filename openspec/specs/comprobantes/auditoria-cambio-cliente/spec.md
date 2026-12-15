# auditoria-cambio-cliente Specification

## Purpose

Deja rastro de quién, cuándo y desde dónde se cambió el cliente (o sus datos copiados) de un comprobante, cualquiera sea el camino de escritura.

## Requirements

### Requirement: Registro del cambio de cliente en comprobantes
Toda actualización de `COMPROBANTES` que cambie `COD_CLIENTE`, `CLIENTE`, `NRO_DOCUMENTO`, `CUIT`, `CUIT2`, `DIRECCION`, `LOCALIDAD`, `COD_LOCALIDAD`, `TELEFONO`, `EMAIL` o `CATEGORIA_IVA` SHALL insertar en `HIST_CAMBIOS_CLI_REGISTROS` una fila por campo cambiado, con `NOMBRE_TABLA = 'COMPROBANTES'`, `COD_TALONARIO`, `NRO_COMPROBANTE`, `CAMPO`, `VALOR_ANTERIOR` y `VALOR_NUEVO`. Aplica en todas las bases y para cualquier formulario, proceso o SQL manual.

#### Scenario: Cambio de COD_CLIENTE de una factura
- **WHEN** se ejecuta `UPDATE COMPROBANTES SET COD_CLIENTE = 6670059` sobre un comprobante con `COD_CLIENTE = 6639336`
- **THEN** queda una fila en `HIST_CAMBIOS_CLI_REGISTROS` con `CAMPO = 'COD_CLIENTE'`, `VALOR_ANTERIOR = '6639336'`, `VALOR_NUEVO = '6670059'` y el `COD_TALONARIO` + `NRO_COMPROBANTE` del comprobante

#### Scenario: Cambio de varios datos del cliente a la vez
- **WHEN** una misma actualización cambia `COD_CLIENTE`, `CLIENTE` y `NRO_DOCUMENTO` de un comprobante
- **THEN** quedan tres filas en `HIST_CAMBIOS_CLI_REGISTROS`, una por campo, con el mismo `NRO_TRANSACCION`

#### Scenario: Actualización sin cambio de datos del cliente
- **WHEN** se actualiza otra columna de `COMPROBANTES` (por ejemplo `SALDO`) o se reescribe un campo auditado con el mismo valor
- **THEN** no se inserta ninguna fila en `HIST_CAMBIOS_CLI_REGISTROS`

#### Scenario: Paso de NULL a valor
- **WHEN** `EMAIL` de un comprobante pasa de `NULL` a `'a@b.com'`
- **THEN** queda una fila con `VALOR_ANTERIOR` nulo y `VALOR_NUEVO = 'a@b.com'`

### Requirement: Contexto de la sesión en cada registro
Cada fila de `HIST_CAMBIOS_CLI_REGISTROS` SHALL guardar `FECHA_HORA`, `USUARIO_BASE` (`CURRENT_USER`), `USUARIO_SISTEMA` (variable de sesión `USER_SESSION.COD_USUARIO`, nula si la sesión no la informa), `CLIENT_ADDRESS`, `CLIENT_HOST`, `CLIENT_PROCESS`, `NRO_TRANSACCION` y `NRO_CONEXION`. La captura del contexto MUST NOT hacer fallar la actualización auditada.

#### Scenario: Cambio por SQL manual
- **WHEN** alguien cambia el cliente de un comprobante con un `UPDATE` desde un cliente SQL
- **THEN** la fila de auditoría tiene `USUARIO_BASE`, `CLIENT_ADDRESS` y `CLIENT_PROCESS` de esa conexión y `USUARIO_SISTEMA` nulo

#### Scenario: Sesión que informa el usuario del sistema
- **WHEN** la conexión ejecutó `RDB$SET_CONTEXT('USER_SESSION', 'COD_USUARIO', '15169')` antes del cambio
- **THEN** la fila de auditoría tiene `USUARIO_SISTEMA = '15169'`

#### Scenario: Cambio revertido
- **WHEN** la transacción que cambió el cliente hace rollback
- **THEN** tampoco queda la fila de auditoría
