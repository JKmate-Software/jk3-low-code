# Spec Delta

## Purpose

Permite que el usuario de Zunda genere desde "Links cupones de pago Zunda" el código de validación del
link del cupón de pago de una solicitud nueva, sin pedírselo a desarrollo y sin pisar códigos ya enviados.

## ADDED Requirements

### Requirement: Búsqueda de la solicitud por número
El formulario `abm/linksCuponesPagoZunda` SHALL permitir escribir un número de solicitud en
`txtNroSolicitud` y, al presionar `btnBuscarSolicitud`, mostrar en `htmlResultadoSolicitud` el titular y si
la solicitud ya tiene código, según `PROC_GET_CONF_COD_VALID_ZUNDA`.

#### Scenario: Solicitud sin código
- **WHEN** el usuario escribe 41558 (configuración existente con `CODIGO_VALIDACION` NULL) y presiona `btnBuscarSolicitud`
- **THEN** `htmlResultadoSolicitud` muestra el titular de la solicitud 41558 y que no tiene código
- **AND** `btnGenerarCodigo` queda habilitado

#### Scenario: Solicitud que ya tiene código
- **WHEN** el usuario busca 41552, cuyo `CODIGO_VALIDACION` es '1B7FF80E-1C79-40BD-86F6-35C2F088641E'
- **THEN** `htmlResultadoSolicitud` muestra el titular y que la solicitud ya tiene código
- **AND** `btnGenerarCodigo` queda deshabilitado

#### Scenario: Solicitud inexistente
- **WHEN** el usuario busca 999999999, que no existe en `CONFIG_CUOTAS_PERIODICAS`
- **THEN** `PROC_GET_CONF_COD_VALID_ZUNDA` devuelve `RESULTADO` = 0, se muestra su `MENSAJE_ERROR` con `BSAlert` y `btnGenerarCodigo` queda deshabilitado

#### Scenario: Número vacío
- **WHEN** el usuario presiona `btnBuscarSolicitud` con `txtNroSolicitud` vacío
- **THEN** se muestra un `BSAlert` pidiendo el número de solicitud y no se ejecuta `PROC_GET_CONF_COD_VALID_ZUNDA`

### Requirement: Generar solo sobre la solicitud buscada
`btnGenerarCodigo` SHALL estar deshabilitado al abrir el formulario y SHALL habilitarse solo tras una
búsqueda que encuentre una solicitud sin código. Si el usuario modifica `txtNroSolicitud`, el botón se
deshabilita y se limpia `htmlResultadoSolicitud`.

#### Scenario: Cambio del número después de buscar
- **WHEN** el usuario busca 41558 (sin código) y luego modifica `txtNroSolicitud`
- **THEN** `btnGenerarCodigo` queda deshabilitado y `htmlResultadoSolicitud` vacío hasta una nueva búsqueda

### Requirement: Generación del código de validación
Al presionar `btnGenerarCodigo`, el sistema SHALL ejecutar `PROC_GEN_COD_VALID_CUPON_ZUNDA` para la
solicitud buscada. El SP asigna a `CONFIG_CUOTAS_PERIODICAS.CODIGO_VALIDACION` un UUID de 36 caracteres
nuevo (mismo formato que los existentes) y devuelve `RESULTADO` = 1. No se muestra el link del cupón.

#### Scenario: Generación exitosa
- **WHEN** el usuario buscó la solicitud 41558 (sin código) y presiona `btnGenerarCodigo`
- **THEN** `CODIGO_VALIDACION` de la configuración 41558 queda con un UUID de 36 caracteres
- **AND** se muestra con `BSAlert` "Código generado. El link aparecerá en el listado cuando se emita la cuota."
- **AND** `htmlResultadoSolicitud` pasa a mostrar que la solicitud ya tiene código y `btnGenerarCodigo` queda deshabilitado

#### Scenario: El link no se muestra al generar
- **WHEN** la generación termina con `RESULTADO` = 1
- **THEN** el formulario no muestra ni copia el link; el link se obtiene desde `GRID_CUPONES` cuando la cuota está emitida y no facturada

### Requirement: Un código existente nunca se reemplaza
`PROC_GEN_COD_VALID_CUPON_ZUNDA` SHALL rechazar la generación con `RESULTADO` = 0 y un `MENSAJE_ERROR`
descriptivo cuando la configuración no existe o ya tiene `CODIGO_VALIDACION`, sin modificar datos.

#### Scenario: Otro usuario generó el código antes
- **WHEN** el usuario A busca 41558 (sin código), el usuario B genera su código y luego A presiona `btnGenerarCodigo`
- **THEN** `PROC_GEN_COD_VALID_CUPON_ZUNDA` devuelve `RESULTADO` = 0 con `MENSAJE_ERROR` indicando que la solicitud ya tiene código
- **AND** se muestra ese mensaje con `BSAlert` y se conserva el código generado por B

### Requirement: Errores de llamada visibles
Toda falla de invocación de los webservices `PROC_GET_CONF_COD_VALID_ZUNDA` y
`PROC_GEN_COD_VALID_CUPON_ZUNDA` SHALL mostrarse al usuario con `BSAlert`.

#### Scenario: Falla de la llamada
- **WHEN** la invocación de `PROC_GEN_COD_VALID_CUPON_ZUNDA` falla por una excepción de la base o de red
- **THEN** se muestra un `BSAlert` con el detalle del error y `btnGenerarCodigo` queda deshabilitado
