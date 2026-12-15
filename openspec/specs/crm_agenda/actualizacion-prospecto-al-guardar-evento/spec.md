# crm_agenda/actualizacion-prospecto-al-guardar-evento Specification

## Purpose

Define qué datos de un prospecto existente se actualizan al guardar un evento por el webservice `setProspeccionMovilB_2` (`MM_PROC_SET_PROSPECCION_MOVILB2`), para que guardar desde la agenda no falle ni borre datos y editar desde el frame de prospecto sí los persista.

## Requirements

### Requirement: Actualización parcial del prospecto existente
Cuando `MM_PROC_SET_PROSPECCION_MOVILB2` recibe `COD_PROSPECTO` informado (distinto de 0/NULL), el sistema SHALL actualizar en `PROSPECTOS` solo los campos cuyo parámetro llegue no NULL (`TIPO_DOCUMENTO`, `NRO_DOCUMENTO`, `TELEFONO`, `TELEFONO_MOVIL`, `EMAIL`, `FECHA_NACIMIENTO`, `NOMBRE_SOLO`, `APELLIDO_SOLO`, `APELLIDO_MATERNO`, `CUIT`), conservando el valor actual de cada campo cuyo parámetro llegue NULL. Un parámetro que llegue como cadena vacía SHALL guardarse como cadena vacía (es un borrado explícito del usuario).

#### Scenario: Guardar cambios de evento desde la agenda sin datos personales
- **WHEN** en `abm/crm_agenda` se pulsa "GUARDAR CAMBIOS" (`CONTROL_FORM_112332205`) sobre un evento de un prospecto existente, y el webservice recibe `COD_PROSPECTO` sin `NOMBRE_SOLO`, `APELLIDO_SOLO`, `TELEFONO`, `EMAIL` ni `DOMICILIO`
- **THEN** el SP termina sin el error `validation error for column "PROSPECTOS"."NOMBRE"` y nombre, apellidos, teléfonos, email, documento, fecha de nacimiento, CUIT y dirección del prospecto quedan iguales que antes

#### Scenario: Editar un prospecto existente desde el frame
- **WHEN** en el modal de `abm/frame_editar_prospecto_crm` se modifica nombre, teléfono celular y email de un prospecto existente y se guarda
- **THEN** `PROSPECTOS.NOMBRE_SOLO`, `TELEFONO_MOVIL` y `EMAIL` quedan con los valores nuevos y los demás campos conservan su valor

#### Scenario: Vaciar un campo opcional desde el frame
- **WHEN** en el modal de `abm/frame_editar_prospecto_crm` se borra el apellido materno de un prospecto existente y se guarda
- **THEN** `PROSPECTOS.APELLIDO_MATERNO` queda como cadena vacía

### Requirement: Nombre compuesto siempre informado
Al actualizar un prospecto existente, `PROSPECTOS.NOMBRE` SHALL recomponerse como `<APELLIDO_SOLO> <APELLIDO_MATERNO>, <NOMBRE_SOLO>` usando los valores resultantes de la actualización parcial; el apellido materno SHALL incluirse solo si tiene texto (sin espacio sobrante si está vacío o NULL); el resultado SHALL recortarse a 100 caracteres (largo de `PROSPECTOS.NOMBRE`) y, si la composición diera NULL, SHALL conservarse el `NOMBRE` actual.

#### Scenario: Cambio de apellido con apellido materno
- **WHEN** se guarda un prospecto existente informando solo `APELLIDO_SOLO` = "PEREZ", y sus valores actuales son `APELLIDO_MATERNO` = "GOMEZ" y `NOMBRE_SOLO` = "JUAN"
- **THEN** `PROSPECTOS.NOMBRE` queda "PEREZ GOMEZ, JUAN"

#### Scenario: Sin apellido materno
- **WHEN** se guarda un prospecto existente con `APELLIDO_SOLO` = "PEREZ", `NOMBRE_SOLO` = "JUAN" y `APELLIDO_MATERNO` vacío
- **THEN** `PROSPECTOS.NOMBRE` queda "PEREZ, JUAN"

#### Scenario: Nombre compuesto demasiado largo
- **WHEN** la composición de apellido, apellido materno y nombre supera los 100 caracteres
- **THEN** el SP no falla y `PROSPECTOS.NOMBRE` queda con los primeros 100 caracteres

#### Scenario: Prospecto sin apellido ni nombre sueltos
- **WHEN** se guarda un prospecto existente sin `APELLIDO_SOLO` ni `NOMBRE_SOLO`, y en la tabla ambos están en NULL
- **THEN** `PROSPECTOS.NOMBRE` conserva su valor actual y el SP no falla

### Requirement: El vendedor del prospecto no se reasigna al guardar un evento
Guardar un evento sobre un prospecto existente SHALL NOT modificar `PROSPECTOS.COD_VENDEDOR`, aunque el llamador envíe `COD_VENDEDOR` (vendedor del usuario logueado).

#### Scenario: Otro vendedor guarda un evento
- **WHEN** un usuario cuyo vendedor por defecto es distinto del vendedor del prospecto guarda un evento sobre ese prospecto desde `abm/crm_agenda` o `abm/frame_editar_prospecto_crm`
- **THEN** `PROSPECTOS.COD_VENDEDOR` no cambia

### Requirement: La dirección solo se actualiza si viene informada
Cuando el prospecto existente ya tiene domicilio, el sistema SHALL actualizar `DOMICILIOS.DIRECCION` solo si `DOMICILIO` llega no NULL; si llega NULL, la dirección actual SHALL conservarse.

#### Scenario: Guardar desde la agenda no borra la dirección
- **WHEN** se guarda un evento desde `abm/crm_agenda` (sin parámetro `DOMICILIO`) sobre un prospecto cuyo domicilio tiene dirección cargada
- **THEN** `DOMICILIOS.DIRECCION` de ese domicilio no cambia

#### Scenario: Editar la dirección desde el frame
- **WHEN** en `abm/frame_editar_prospecto_crm` se modifica la dirección de un prospecto existente y se guarda
- **THEN** `DOMICILIOS.DIRECCION` queda con la dirección nueva

### Requirement: Contrato del webservice sin cambios
`MM_PROC_SET_PROSPECCION_MOVILB2` SHALL mantener sus 36 parámetros de entrada y su salida (`COD_PROSPECTACION_MOVIL`, `SALIDA`, `MENSAJE_SALIDA`) sin cambios. Cuando `COD_PROSPECTO` llega vacío (0 o NULL), el SP SHALL crear exactamente un `DOMICILIOS` y un `PROSPECTOS` por llamada, cualquiera sea `COD_CLIENTE_FIREBIRD`. El prospecto SHALL tomar como cliente el recibido o, si `COD_CLIENTE_FIREBIRD` llega vacío, el cliente de prospección (`CLIENTES` con `COD_CAT_CLIENTE` = 2000000). El SP SHALL guardar `APELLIDO_MATERNO` y componer `PROSPECTOS.NOMBRE` con la misma regla que el requirement "Nombre compuesto siempre informado": `<APELLIDO_SOLO> <APELLIDO_MATERNO>, <NOMBRE_SOLO>`, con el materno solo si tiene texto y recortado a 100 caracteres.

#### Scenario: Alta de prospecto nuevo
- **WHEN** se guarda desde `abm/frame_editar_prospecto_crm` un prospecto nuevo (sin `COD_PROSPECTO`)
- **THEN** se crean el domicilio, el prospecto y la prospección igual que antes del cambio, y la respuesta trae `SALIDA` = 0 y el `COD_PROSPECTACION_MOVIL` generado

#### Scenario: Alta con cliente de prospección crea un solo prospecto y un solo domicilio
- **WHEN** `MM_PROC_SET_PROSPECCION_MOVILB2` recibe `COD_CLIENTE_FIREBIRD` = 0 y `COD_PROSPECTO` = 0, con `APELLIDO_SOLO` = "PEREZ", `APELLIDO_MATERNO` = "GOMEZ" y `NOMBRE_SOLO` = "JUAN"
- **THEN** `GEN_PROSPECTOS_COD` y `GEN_DOMICILIOS` avanzan 1 cada uno, y se crea un único `PROSPECTOS` con `COD_CLIENTE` del cliente de prospección, `APELLIDO_MATERNO` = "GOMEZ" y `NOMBRE` = "PEREZ GOMEZ, JUAN", referenciado por la fila nueva de `PROSPECTACION_MOVIL`

#### Scenario: Alta con cliente existente guarda el apellido materno
- **WHEN** `MM_PROC_SET_PROSPECCION_MOVILB2` recibe `COD_CLIENTE_FIREBIRD` de un cliente existente (distinto de 0) y `COD_PROSPECTO` NULL, con `APELLIDO_SOLO` = "PEREZ", `APELLIDO_MATERNO` = "GOMEZ" y `NOMBRE_SOLO` = "JUAN"
- **THEN** se crea un único `PROSPECTOS` con `COD_CLIENTE` = el recibido, `APELLIDO_MATERNO` = "GOMEZ" y `NOMBRE` = "PEREZ GOMEZ, JUAN", y la fila nueva de `PROSPECTACION_MOVIL` queda con ese `COD_PROSPECTO`

#### Scenario: Alta con cliente existente y COD_PROSPECTO en 0
- **WHEN** `MM_PROC_SET_PROSPECCION_MOVILB2` recibe `COD_CLIENTE_FIREBIRD` de un cliente existente y `COD_PROSPECTO` = 0
- **THEN** el SP no falla por `FK_PROSPECTACION_MOVIL9`, crea un único `PROSPECTOS` y un único `DOMICILIOS`, y la respuesta trae `SALIDA` = 0

#### Scenario: Alta sin apellido materno
- **WHEN** se da de alta un prospecto con `APELLIDO_SOLO` = "PEREZ", `NOMBRE_SOLO` = "JUAN" y `APELLIDO_MATERNO` vacío o NULL
- **THEN** `PROSPECTOS.NOMBRE` queda "PEREZ, JUAN" (sin espacio sobrante)

#### Scenario: Alta con nombre compuesto demasiado largo
- **WHEN** en un alta la composición de apellido, apellido materno y nombre supera los 100 caracteres
- **THEN** el SP no falla y `PROSPECTOS.NOMBRE` queda con los primeros 100 caracteres

### Requirement: Cliente de prospección inexistente
Cuando `MM_PROC_SET_PROSPECCION_MOVILB2` recibe `COD_CLIENTE_FIREBIRD` vacío (0 o NULL) y no existe ningún cliente en `CLIENTES` con `COD_CAT_CLIENTE` = 2000000, el SP SHALL devolver una fila con `SALIDA` = -1, `COD_PROSPECTACION_MOVIL` NULL y en `MENSAJE_SALIDA` el texto "No existe el cliente de prospección (categoría de cliente 2000000). No se registró la prospección.", sin insertar ni modificar `DOMICILIOS`, `PROSPECTOS`, `PROSPECTACION_MOVIL` ni `GRUPOS_PROSPECTOS_CLIENTES`. Cuando existe al menos un cliente con esa categoría, la elección del cliente SHALL ser la misma que antes del cambio.

#### Scenario: Sin cliente de prospección configurado
- **WHEN** se guarda un prospecto nuevo desde `abm/frame_editar_prospecto_crm` (sin cliente) en una base sin clientes de `COD_CAT_CLIENTE` = 2000000
- **THEN** el frame muestra "No existe el cliente de prospección (categoría de cliente 2000000). No se registró la prospección." y no se crean filas en `DOMICILIOS`, `PROSPECTOS` ni `PROSPECTACION_MOVIL`

#### Scenario: Cliente de prospección existente
- **WHEN** en DESARROLLO (6 clientes con `COD_CAT_CLIENTE` = 2000000, todos los prospectos actuales en el cliente 2000000) se da de alta un prospecto sin cliente
- **THEN** `PROSPECTOS.COD_CLIENTE` queda en 2000000, igual que los prospectos creados antes del cambio
