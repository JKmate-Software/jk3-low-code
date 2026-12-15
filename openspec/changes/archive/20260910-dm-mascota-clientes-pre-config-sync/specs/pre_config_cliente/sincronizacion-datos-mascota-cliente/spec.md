## Purpose

Garantizar que los datos de mascota cargados en `PRE_CONFIG_CLIENTE` (tipo, raza, color) queden reflejados en `CLIENTES` — incluyendo el flag `ES_MASCOTA` — cada vez que `PROC_ACT_CLIENTES_PRE_CONFIG` confirma un contrato, para que el cliente/mascota sea visible para el módulo de certificados de mascota.

## ADDED Requirements

### Requirement: Sincronización de datos de mascota al alta de cliente
Cuando `PROC_ACT_CLIENTES_PRE_CONFIG` da de alta un cliente nuevo en `CLIENTES` (rama `COD_CLIENTE_EXISTENTE = 0`) a partir de una fila de `PRE_CONFIG_CLIENTE` que tiene `COD_TIPO_MASCOTA` y/o `COD_RAZA_MASCOTA` cargado, el sistema SHALL copiar `COD_TIPO_MASCOTA`, `COD_RAZA_MASCOTA` y `COLOR_MASCOTA` al registro insertado en `CLIENTES` y SHALL setear `CLIENTES.ES_MASCOTA = 1`.

Cuando la fila de `PRE_CONFIG_CLIENTE` no tiene ni `COD_TIPO_MASCOTA` ni `COD_RAZA_MASCOTA` cargados, el sistema SHALL dejar `CLIENTES.ES_MASCOTA` en `NULL` (no forzar `0`).

#### Scenario: Alta de cliente con tipo y raza de mascota cargados
- **WHEN** `PROC_ACT_CLIENTES_PRE_CONFIG` procesa una fila de `PRE_CONFIG_CLIENTE` con `COD_CLIENTE_EXISTENTE = 0` y `COD_TIPO_MASCOTA`/`COD_RAZA_MASCOTA` no nulos
- **THEN** el `INSERT INTO CLIENTES` resultante incluye `ES_MASCOTA = 1`, y los valores de `COD_TIPO_MASCOTA`, `COD_RAZA_MASCOTA` y `COLOR_MASCOTA` tal como vienen en `PRE_CONFIG_CLIENTE`

#### Scenario: Alta de cliente con solo uno de los dos códigos de mascota cargado
- **WHEN** `PROC_ACT_CLIENTES_PRE_CONFIG` procesa una fila con `COD_CLIENTE_EXISTENTE = 0` donde solo `COD_RAZA_MASCOTA` está cargado (`COD_TIPO_MASCOTA` es `NULL`)
- **THEN** el `INSERT INTO CLIENTES` resultante incluye `ES_MASCOTA = 1`

#### Scenario: Alta de cliente sin datos de mascota
- **WHEN** `PROC_ACT_CLIENTES_PRE_CONFIG` procesa una fila con `COD_CLIENTE_EXISTENTE = 0` donde `COD_TIPO_MASCOTA` y `COD_RAZA_MASCOTA` son ambos `NULL`
- **THEN** el `INSERT INTO CLIENTES` resultante deja `ES_MASCOTA` en `NULL`

### Requirement: Sincronización de datos de mascota al actualizar cliente existente
Cuando `PROC_ACT_CLIENTES_PRE_CONFIG` actualiza un cliente existente en `CLIENTES` (rama `COD_CLIENTE_EXISTENTE <> 0`) a partir de una fila de `PRE_CONFIG_CLIENTE` que tiene `COD_TIPO_MASCOTA` y/o `COD_RAZA_MASCOTA` cargado, el sistema SHALL actualizar `COD_TIPO_MASCOTA`, `COD_RAZA_MASCOTA`, `COLOR_MASCOTA` y `ES_MASCOTA = 1` en el registro de `CLIENTES`.

Cuando la fila de `PRE_CONFIG_CLIENTE` no trae dato nuevo para alguno de esos campos, el sistema SHALL preservar el valor ya existente en `CLIENTES` para ese campo (no limpiarlo).

#### Scenario: Actualización de cliente existente con datos de mascota nuevos
- **WHEN** `PROC_ACT_CLIENTES_PRE_CONFIG` procesa una fila con `COD_CLIENTE_EXISTENTE` apuntando a un cliente cuyo `CLIENTES.ES_MASCOTA` es `NULL`, y la fila de `PRE_CONFIG_CLIENTE` trae `COD_TIPO_MASCOTA`/`COD_RAZA_MASCOTA` cargados
- **THEN** el `UPDATE CLIENTES` resultante deja `ES_MASCOTA = 1` y actualiza `COD_TIPO_MASCOTA`, `COD_RAZA_MASCOTA` y `COLOR_MASCOTA` con los valores de `PRE_CONFIG_CLIENTE`

#### Scenario: Actualización de cliente existente sin datos nuevos de mascota
- **WHEN** `PROC_ACT_CLIENTES_PRE_CONFIG` procesa una fila con `COD_CLIENTE_EXISTENTE` apuntando a un cliente que ya tiene `COD_RAZA_MASCOTA` cargado en `CLIENTES`, y la fila de `PRE_CONFIG_CLIENTE` no trae `COD_RAZA_MASCOTA` (es `NULL`)
- **THEN** el `UPDATE CLIENTES` resultante preserva el `COD_RAZA_MASCOTA` que el cliente ya tenía, sin pisarlo con `NULL`
