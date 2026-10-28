# clientes/proteccion-identidad-cliente-facturado Specification

## Purpose

Evita que el NIT y el nombre de un cliente con facturas electrónicas emitidas dejen de coincidir con lo informado a la DIAN: bloquea el cambio de NIT a nivel de base y pide confirmación antes de cambiar el nombre.

## Requirements

### Requirement: Criterio de cliente con factura electrónica emitida
Un cliente SHALL considerarse "con factura electrónica emitida" cuando existe al menos una fila en `COMPROBANTES_FE_GEN_COL` unida a `COMPROBANTES` por `COD_TALONARIO` + `NRO_COMPROBANTE` con `COMPROBANTES.COD_CLIENTE` igual al cliente. El criterio MUST estar resuelto en un único lugar (`PRV_GET_CLIENTE_TIENE_FE`) y exponerse a los formularios mediante el webservice `PROC_VAL_CLIENTE_TIENE_FE`, que devuelve `TIENE_FE` (1/0), `RESULTADO` y `MENSAJE_ERROR`.

#### Scenario: Cliente con factura electrónica generada
- **WHEN** se invoca `PROC_VAL_CLIENTE_TIENE_FE` con el `COD_CLIENTE` de un cliente que tiene un comprobante con fila en `COMPROBANTES_FE_GEN_COL`
- **THEN** devuelve `TIENE_FE = 1` y `RESULTADO = 1`

#### Scenario: Cliente sin factura electrónica
- **WHEN** se invoca `PROC_VAL_CLIENTE_TIENE_FE` con el `COD_CLIENTE` de un cliente sin comprobantes en `COMPROBANTES_FE_GEN_COL`
- **THEN** devuelve `TIENE_FE = 0` y `RESULTADO = 1`

#### Scenario: Parámetro faltante
- **WHEN** se invoca `PROC_VAL_CLIENTE_TIENE_FE` sin `P_COD_CLIENTE`
- **THEN** devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que indica el parámetro faltante

### Requirement: Bloqueo del cambio de NIT de un cliente con factura electrónica
En una base con el precompilador `PRJ_PLENITUD` activo, toda actualización de `CLIENTES` que cambie `NRO_DOCUMENTO` o `CUIT` de un cliente con factura electrónica emitida MUST ser rechazada por el trigger `TR_CLIENTES_BU_NIT_FE` con la excepción `EX_CLIENTE_NIT_CON_FE`, cuyo mensaje indica que el NIT no se puede modificar porque el cliente tiene facturas electrónicas emitidas. El bloqueo SHALL aplicar sin importar el formulario o proceso que haga la actualización.

#### Scenario: Cambio de NRO_DOCUMENTO con FE emitida
- **WHEN** se actualiza `CLIENTES.NRO_DOCUMENTO` de un cliente con factura electrónica emitida, desde cualquier formulario (Clientes, Clientes Resumido, Clientes CRM, Clientes Actualizar) o proceso
- **THEN** la actualización falla con `EX_CLIENTE_NIT_CON_FE`, el cliente queda sin cambios y el usuario ve el mensaje del motivo

#### Scenario: Cambio de CUIT con FE emitida
- **WHEN** se actualiza `CLIENTES.CUIT` de un cliente con factura electrónica emitida
- **THEN** la actualización falla con `EX_CLIENTE_NIT_CON_FE`

#### Scenario: Cambio de NIT sin FE emitida
- **WHEN** se actualiza `NRO_DOCUMENTO` o `CUIT` de un cliente sin factura electrónica emitida
- **THEN** la actualización se graba y, donde exista, `TR_CLIENTES_AU_DOCUMENTO` sigue propagando el documento a `DET_ASIENTOS` como hoy

#### Scenario: Actualización que no toca el NIT
- **WHEN** se actualiza cualquier otra columna de `CLIENTES` (incluido el nombre) de un cliente con factura electrónica emitida, sin cambiar `NRO_DOCUMENTO` ni `CUIT`
- **THEN** el trigger `TR_CLIENTES_BU_NIT_FE` no bloquea la actualización

#### Scenario: Normalización sin cambio real
- **WHEN** `NRO_DOCUMENTO` o `CUIT` cambian solo en espacios al inicio o al final, o pasan de `NULL` a cadena vacía (o al revés)
- **THEN** no se considera cambio de NIT y la actualización se graba

#### Scenario: Base sin PRJ_PLENITUD
- **WHEN** se cambia `NRO_DOCUMENTO` o `CUIT` de un cliente con factura electrónica emitida en una base sin el precompilador `PRJ_PLENITUD`
- **THEN** la actualización se graba y, donde exista, `TR_CLIENTES_AU_DOCUMENTO` se comporta como hoy

### Requirement: Alerta de confirmación al cambiar el nombre de un cliente con factura electrónica
En una base con el precompilador `PRJ_PLENITUD` activo, al grabar una modificación en los formularios Clientes (1111111486), Clientes Resumido (1000110360) y Clientes Actualizar (1121910284), el evento `FORM_ONBEFOREUPDATERECORD` SHALL pedir confirmación cuando cambió cualquiera de `APELLIDO_SOLO`, `APELLIDO_MATERNO_SOLO`, `NOMBRE_SOLO` o `NOMBRE_SOLO_DOS` respecto del valor cargado y el cliente tiene factura electrónica emitida según `PROC_VAL_CLIENTE_TIENE_FE`. Si el usuario acepta, la grabación MUST continuar; si cancela, MUST NOT grabarse nada.

#### Scenario: Cambio de nombre aceptado
- **WHEN** en uno de los tres formularios el usuario cambia `APELLIDO_SOLO` de un cliente con factura electrónica emitida, graba y acepta la confirmación
- **THEN** el cliente se graba con el nombre nuevo

#### Scenario: Cambio de nombre cancelado
- **WHEN** el usuario cambia `NOMBRE_SOLO_DOS` de un cliente con factura electrónica emitida, graba y cancela la confirmación
- **THEN** no se graba ningún cambio y el formulario queda en edición con los valores ingresados

#### Scenario: Cambio de nombre sin FE emitida
- **WHEN** el usuario cambia cualquier componente del nombre de un cliente sin factura electrónica emitida y graba
- **THEN** se graba sin confirmación

#### Scenario: Edición sin cambio de nombre
- **WHEN** el usuario modifica otros datos de un cliente con factura electrónica emitida sin tocar los componentes del nombre
- **THEN** se graba sin confirmación y sin consultar `PROC_VAL_CLIENTE_TIENE_FE`

#### Scenario: Cambio de NIT y nombre a la vez
- **WHEN** el usuario cambia el NIT y el nombre de un cliente con factura electrónica emitida, acepta la confirmación del nombre y graba
- **THEN** la grabación falla por `EX_CLIENTE_NIT_CON_FE` y no se graba ningún cambio

#### Scenario: Error al consultar el webservice
- **WHEN** cambió el nombre y `PROC_VAL_CLIENTE_TIENE_FE` falla o devuelve `RESULTADO = 0`
- **THEN** no se graba y se muestra el error con `BSAlert`

#### Scenario: Cambio de nombre en una base sin PRJ_PLENITUD
- **WHEN** en una base sin el precompilador `PRJ_PLENITUD` el usuario cambia cualquier componente del nombre de un cliente con factura electrónica emitida y graba
- **THEN** se graba sin confirmación y sin consultar `PROC_VAL_CLIENTE_TIENE_FE`
