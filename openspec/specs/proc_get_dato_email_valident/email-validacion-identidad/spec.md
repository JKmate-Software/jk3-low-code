# proc_get_dato_email_valident/email-validacion-identidad Specification

## Purpose

Define qué datos devuelve `PROC_GET_DATO_EMAIL_VALIDENT` para enviar el código de validación de identidad de una configuración de cuotas periódicas, y de dónde sale el email destino.

## Requirements

### Requirement: Email destino con prioridad de la preconfiguración
`PROC_GET_DATO_EMAIL_VALIDENT(COD_CONFIGURACION)` SHALL devolver en `EMAIL` el email de `PRE_CONFIG_CLIENTE` (fila con el mismo `COD_CONFIGURACION` y `COD_CLIENTE_EXISTENTE` igual al `COD_CLIENTE` de `CONFIG_CUOTAS_PERIODICAS`). Si ese email es nulo o en blanco, SHALL devolver el email de `CLIENTES` del mismo cliente. Un email en blanco se trata igual que uno nulo.

#### Scenario: Cliente sin email, preconfiguración con email
- **WHEN** la configuración tiene `CODIGO_VALIDACION` no nulo, `CLIENTES.EMAIL` es nulo y `PRE_CONFIG_CLIENTE.EMAIL` = `a@x.com`
- **THEN** el SP devuelve una fila con `CODIGO_VALIDACION` de la configuración, `CLIENTE` = nombre y apellido de `PRE_CONFIG_CLIENTE`, `EMAIL` = `a@x.com` y `COD_CONFIG` = `COD_CONFIGURACION`

#### Scenario: Ambos emails cargados
- **WHEN** `PRE_CONFIG_CLIENTE.EMAIL` = `a@x.com` y `CLIENTES.EMAIL` = `b@x.com`
- **THEN** el SP devuelve `EMAIL` = `a@x.com`

#### Scenario: Preconfiguración sin email, cliente con email
- **WHEN** `PRE_CONFIG_CLIENTE.EMAIL` es nulo o en blanco y `CLIENTES.EMAIL` = `b@x.com`
- **THEN** el SP devuelve `EMAIL` = `b@x.com` con el resto de los datos de la configuración

### Requirement: Sin email disponible no hay datos de validación
Cuando ni `PRE_CONFIG_CLIENTE` ni `CLIENTES` tienen email no vacío, o cuando la configuración no tiene `CODIGO_VALIDACION`, `PROC_GET_DATO_EMAIL_VALIDENT` SHALL devolver una única fila con `CODIGO_VALIDACION`, `CLIENTE` y `EMAIL` en `NULL` y `COD_CONFIG` = `COD_CONFIGURACION`.

#### Scenario: Ningún email disponible
- **WHEN** `PRE_CONFIG_CLIENTE.EMAIL` y `CLIENTES.EMAIL` son nulos o en blanco
- **THEN** el SP devuelve una fila con `CODIGO_VALIDACION`, `CLIENTE` y `EMAIL` en `NULL` y `COD_CONFIG` = `COD_CONFIGURACION`

#### Scenario: Configuración sin código de validación
- **WHEN** `CONFIG_CUOTAS_PERIODICAS.CODIGO_VALIDACION` es nulo para `COD_CONFIGURACION`
- **THEN** el SP devuelve una fila con `CODIGO_VALIDACION`, `CLIENTE` y `EMAIL` en `NULL`, aunque haya emails cargados
