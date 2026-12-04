# generar-codigo-cupon Specification

## Purpose

Permite que el usuario de Zunda genere desde "Links cupones de pago Zunda" el código de validación del
link del cupón de pago de una solicitud nueva, sin pedírselo a desarrollo y sin pisar códigos ya enviados.

## Requirements

### Requirement: Panel de generación separado del listado
El formulario `abm/linksCuponesPagoZunda` SHALL mostrar la generación de código en el PANEL
`pnlGenerarCodigo` ("Generar código de cupón"), arriba del listado existente, con el INPUT SEARCH
`txtBuscarSolicitud`, los STATIC `lblTitularSolicitud` ("Titular") y `lblEstadoCodigo` ("Código de cupón")
y el botón `btnGenerarCodigo`, en una misma fila.

#### Scenario: Apertura del formulario
- **WHEN** el usuario abre el formulario
- **THEN** `pnlGenerarCodigo` aparece arriba de `selCliente`/`selCodConfig`/`btnBuscar`/`GRID_CUPONES`, con `txtBuscarSolicitud`, `lblTitularSolicitud` y `lblEstadoCodigo` vacíos y `btnGenerarCodigo` oculto

### Requirement: Búsqueda de la solicitud por número
Al buscar en `txtBuscarSolicitud` (lupa o Enter), el sistema SHALL consultar `PROC_GET_CONF_COD_VALID_ZUNDA`
y mostrar el titular en `lblTitularSolicitud` y el estado del código en `lblEstadoCodigo`.

#### Scenario: Solicitud sin código
- **WHEN** el usuario busca 635202 (configuración existente con `CODIGO_VALIDACION` NULL)
- **THEN** `lblTitularSolicitud` muestra el titular, `lblEstadoCodigo` muestra "Sin generar" y `btnGenerarCodigo` se muestra

#### Scenario: Solicitud que ya tiene código
- **WHEN** el usuario busca 635252, que ya tiene `CODIGO_VALIDACION`
- **THEN** `lblEstadoCodigo` muestra "Generado (el link está en el listado)" y `btnGenerarCodigo` queda oculto

#### Scenario: Solicitud inexistente
- **WHEN** el usuario busca 999999999, que no existe en `CONFIG_CUOTAS_PERIODICAS`
- **THEN** se muestra con `BSAlert` el `MENSAJE_ERROR` de `PROC_GET_CONF_COD_VALID_ZUNDA` ("No existe la solicitud 999999999.") y `btnGenerarCodigo` queda oculto

#### Scenario: Número vacío o no numérico
- **WHEN** el usuario busca con `txtBuscarSolicitud` vacío o con texto no numérico
- **THEN** se muestra un `BSAlert` y no se ejecuta `PROC_GET_CONF_COD_VALID_ZUNDA`

### Requirement: Generar solo sobre la solicitud buscada
`btnGenerarCodigo` SHALL estar visible solo después de una búsqueda que encuentre una solicitud sin
código. Modificar `txtBuscarSolicitud` o limpiarlo (goma del INPUT SEARCH) SHALL ocultar el botón y vaciar
`lblTitularSolicitud` y `lblEstadoCodigo`.

#### Scenario: Cambio del número después de buscar
- **WHEN** el usuario busca 635202 (sin código) y luego modifica `txtBuscarSolicitud`
- **THEN** `btnGenerarCodigo` se oculta y los STATIC quedan vacíos hasta una nueva búsqueda

#### Scenario: Limpiar la búsqueda
- **WHEN** el usuario presiona la goma de `txtBuscarSolicitud`
- **THEN** el número, `lblTitularSolicitud` y `lblEstadoCodigo` quedan vacíos y `btnGenerarCodigo` oculto

### Requirement: Generación del código de validación
Al presionar `btnGenerarCodigo`, el sistema SHALL ejecutar `PROC_GEN_COD_VALID_CUPON_ZUNDA` para la
solicitud buscada. El SP asigna a `CONFIG_CUOTAS_PERIODICAS.CODIGO_VALIDACION` un UUID de 36 caracteres
nuevo, con el mismo formato que los existentes. No se muestra el link del cupón.

#### Scenario: Generación exitosa
- **WHEN** el usuario buscó una solicitud sin código y presiona `btnGenerarCodigo`
- **THEN** `CODIGO_VALIDACION` de esa configuración queda con un UUID de 36 caracteres
- **AND** se muestra con `BSAlert` "Código generado para la solicitud <n>. El link aparecerá en el listado cuando se emita la cuota."
- **AND** el panel queda vacío (número, `lblTitularSolicitud` y `lblEstadoCodigo`) y `btnGenerarCodigo` oculto, listo para otra solicitud

#### Scenario: El link no se muestra al generar
- **WHEN** la generación termina con `RESULTADO` = 1
- **THEN** el formulario no muestra ni copia el link; el link se obtiene desde `GRID_CUPONES` cuando la cuota está emitida y no facturada

### Requirement: Un código existente nunca se reemplaza
`PROC_GEN_COD_VALID_CUPON_ZUNDA` SHALL rechazar la generación con `RESULTADO` = 0 y un `MENSAJE_ERROR`
descriptivo cuando la configuración no existe o ya tiene `CODIGO_VALIDACION`, sin modificar datos.

#### Scenario: Otro usuario generó el código antes
- **WHEN** el usuario A busca una solicitud sin código, el usuario B genera su código y luego A presiona `btnGenerarCodigo`
- **THEN** `PROC_GEN_COD_VALID_CUPON_ZUNDA` devuelve `RESULTADO` = 0 con "La solicitud <n> ya tiene código generado."
- **AND** se muestra ese mensaje con `BSAlert`, se repite la búsqueda (estado "Generado") y se conserva el código generado por B

### Requirement: Errores de llamada visibles
Toda falla de invocación de los webservices `PROC_GET_CONF_COD_VALID_ZUNDA` y
`PROC_GEN_COD_VALID_CUPON_ZUNDA` SHALL mostrarse al usuario con `BSAlert`.

#### Scenario: Falla de la llamada
- **WHEN** la invocación de `PROC_GEN_COD_VALID_CUPON_ZUNDA` falla por una excepción de la base o de red
- **THEN** se muestra un `BSAlert` con el detalle del error
