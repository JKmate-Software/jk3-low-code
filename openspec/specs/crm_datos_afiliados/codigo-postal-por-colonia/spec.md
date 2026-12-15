# codigo-postal-por-colonia Specification

## Purpose

Garantizar que el código postal del domicilio de un afiliado cargado en `crm_datos_afiliados` coincida siempre con
la colonia elegida: se toma de `BARRIOS.CODIGO_POSTAL` y el usuario no puede editarlo (instalaciones `PRJ_MEXICO`).

## Requirements

### Requirement: Precarga del código postal según la colonia
Con el precompilador `PRJ_MEXICO` activo, al seleccionar una colonia en `COD_BARRIO` el sistema SHALL consultar
`PROC_GET_BARRIOS_X_LOCAL_PROV` con `COD_BARRIO` (más `COD_LOCALIDAD`/`COD_PROVINCIA` si están elegidos) y SHALL
cargar el `CODIGO_POSTAL` devuelto en el control `codigo_postal`, reemplazando cualquier valor previo.

#### Scenario: Colonia con código postal
- **WHEN** con `PRJ_MEXICO` el usuario selecciona en `COD_BARRIO` una colonia cuyo `BARRIOS.CODIGO_POSTAL` es `63000`
- **THEN** `codigo_postal` muestra `63000`

#### Scenario: Cambio de colonia
- **WHEN** `codigo_postal` muestra el CP de una colonia y el usuario selecciona otra colonia con otro CP
- **THEN** `codigo_postal` muestra el CP de la nueva colonia

#### Scenario: Colonia sin código postal
- **WHEN** el usuario selecciona una colonia cuyo `BARRIOS.CODIGO_POSTAL` es nulo o vacío
- **THEN** `codigo_postal` queda vacío, sin conservar el CP de una colonia anterior

#### Scenario: Colonia limpiada
- **WHEN** se limpia `COD_BARRIO`, ya sea con el botón de limpiar o al cambiar `COD_LOCALIDAD`
- **THEN** `codigo_postal` queda vacío

#### Scenario: Error al consultar el webservice
- **WHEN** falla la llamada a `PROC_GET_BARRIOS_X_LOCAL_PROV`
- **THEN** se informa el error con `BSAlert`, se oculta `#LOADING` y `codigo_postal` queda vacío

### Requirement: Código postal de solo lectura
Con `PRJ_MEXICO` activo, el control `codigo_postal` SHALL ser de solo lectura en todo momento, esté vacío o con
valor. El usuario MUST NOT poder escribir en él.

#### Scenario: Intento de edición
- **WHEN** el usuario hace clic en `codigo_postal` e intenta escribir
- **THEN** el valor no cambia

#### Scenario: Campo vacío
- **WHEN** `codigo_postal` está vacío porque la colonia no tiene CP o no hay colonia elegida
- **THEN** el campo sigue sin poder editarse

### Requirement: El código postal de la colonia prevalece sobre el del cliente
Cuando la colonia se completa de forma programática, ya sea al traer un cliente existente
(`CONTROL_FORM_100202534_CLICKBUSCAR`) o al copiar la colonia del titular (`CHECKBARRIOTITULAR_CLICK`), el sistema
SHALL mostrar en `codigo_postal` el CP de esa colonia según `PROC_GET_BARRIOS_X_LOCAL_PROV`, y no el CP guardado
del cliente.

#### Scenario: Cliente existente con CP distinto
- **WHEN** se trae por documento un cliente cuyo domicilio tiene CP `63001` y cuya colonia tiene
  `BARRIOS.CODIGO_POSTAL` = `63000`
- **THEN** `codigo_postal` muestra `63000`

#### Scenario: Copiar colonia del titular
- **WHEN** el usuario marca `CHECKBARRIOTITULAR`
- **THEN** `codigo_postal` muestra el CP de la colonia del titular

### Requirement: El guardado persiste el código postal de la colonia
Al guardar (`CONTROL_FORM_100202585_CLICK`), el sistema SHALL seguir enviando `CODIGO_POSTAL` a
`ws_crm_crear_cliente_a_precontrato` con el valor que muestra `codigo_postal`, aunque el control esté de solo
lectura, y `PROC_SET_PRECONTRATO_CLI_MOV` lo guarda en `DOMICILIOS.CODIGO_POSTAL`.

#### Scenario: Alta con colonia
- **WHEN** el usuario guarda un afiliado con una colonia cuyo CP es `63000`
- **THEN** el domicilio creado en `DOMICILIOS` tiene `CODIGO_POSTAL` = `63000`

#### Scenario: Alta con colonia sin CP
- **WHEN** el usuario guarda un afiliado con una colonia sin CP
- **THEN** el domicilio creado tiene `CODIGO_POSTAL` vacío, y el guardado no se bloquea por eso
