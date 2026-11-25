## ADDED Requirements

### Requirement: Cliente de prospección inexistente
Cuando `MM_PROC_SET_PROSPECCION_MOVILB2` recibe `COD_CLIENTE_FIREBIRD` vacío (0 o NULL) y no existe ningún cliente en `CLIENTES` con `COD_CAT_CLIENTE` = 2000000, el SP SHALL devolver una fila con `SALIDA` = -1, `COD_PROSPECTACION_MOVIL` NULL y en `MENSAJE_SALIDA` el texto "No existe el cliente de prospección (categoría de cliente 2000000). No se registró la prospección.", sin insertar ni modificar `DOMICILIOS`, `PROSPECTOS`, `PROSPECTACION_MOVIL` ni `GRUPOS_PROSPECTOS_CLIENTES`. Cuando existe al menos un cliente con esa categoría, la elección del cliente SHALL ser la misma que antes del cambio.

#### Scenario: Sin cliente de prospección configurado
- **WHEN** se guarda un prospecto nuevo desde `abm/frame_editar_prospecto_crm` (sin cliente) en una base sin clientes de `COD_CAT_CLIENTE` = 2000000
- **THEN** el frame muestra "No existe el cliente de prospección (categoría de cliente 2000000). No se registró la prospección." y no se crean filas en `DOMICILIOS`, `PROSPECTOS` ni `PROSPECTACION_MOVIL`

#### Scenario: Cliente de prospección existente
- **WHEN** en DESARROLLO (6 clientes con `COD_CAT_CLIENTE` = 2000000, todos los prospectos actuales en el cliente 2000000) se da de alta un prospecto sin cliente
- **THEN** `PROSPECTOS.COD_CLIENTE` queda en 2000000, igual que los prospectos creados antes del cambio

## MODIFIED Requirements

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
