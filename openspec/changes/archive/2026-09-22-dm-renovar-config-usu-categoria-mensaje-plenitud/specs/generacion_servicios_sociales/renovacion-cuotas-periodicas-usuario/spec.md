## ADDED Requirements

### Requirement: La categoría de la notificación de renovación depende del proyecto activo
Al generar las notificaciones de renovación en `MENSAJES_CLIENTES` y `MENSAJES_USUARIOS`,
`PROC_RENOVAR_CONFIG_USU` SHALL determinar el valor de `COD_CATEGORIA_MENSAJE` consultando si el
precompilador `PRJ_PLENITUD` está activo (`PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD')`). Cuando ese
precompilador está activo, `COD_CATEGORIA_MENSAJE` SHALL ser `201` en ambos INSERT; en cualquier
otro caso (precompilador inactivo o cualquier otro proyecto), SHALL seguir siendo `0`, igual que el
comportamiento anterior a este requirement.

#### Scenario: Renovación con el precompilador PRJ_PLENITUD activo
- **WHEN** `PROC_RENOVAR_CONFIG_USU` se ejecuta en una base donde `PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD')` devuelve `1`
- **THEN** el registro insertado en `MENSAJES_CLIENTES` para esa renovación queda con `COD_CATEGORIA_MENSAJE = 201`
- **AND** el registro insertado en `MENSAJES_USUARIOS` para esa renovación queda con `COD_CATEGORIA_MENSAJE = 201`

#### Scenario: Renovación sin el precompilador PRJ_PLENITUD activo
- **WHEN** `PROC_RENOVAR_CONFIG_USU` se ejecuta en una base donde `PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD')` devuelve `0`
- **THEN** el registro insertado en `MENSAJES_CLIENTES` para esa renovación queda con `COD_CATEGORIA_MENSAJE = 0`
- **AND** el registro insertado en `MENSAJES_USUARIOS` para esa renovación queda con `COD_CATEGORIA_MENSAJE = 0`
