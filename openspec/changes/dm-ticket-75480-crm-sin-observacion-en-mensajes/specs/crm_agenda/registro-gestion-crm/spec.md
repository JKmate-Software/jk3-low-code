## Purpose

Define qué se graba en `MENSAJES_CLIENTES` y en el reclamo por cada gestión guardada desde el CRM, de dónde salen la categoría, el resultado y la comercializadora cuando el llamador no los manda, y qué responde el sistema cuando faltan.

## ADDED Requirements

### Requirement: Mensaje del cliente sin la observación
Por cada gestión con categoría informada, `PROC_SET_MENSAJE_RECLAMO_MOVIL` SHALL grabar una fila en `MENSAJES_CLIENTES`, con su `RECLAMOS` y su `DET_RECLAMOS_CLIENTES`, igual que antes del cambio. `MENSAJES_CLIENTES.MENSAJE` SHALL ser `<CAT_MENSAJE.CATEGORIA> - <RESULTADOS_RECLAMOS.DESCRIPCION>` de la categoría y el resultado de la gestión, y SHALL NOT contener el texto de la observación (`IN_MENSAJE`). Si el resultado no existe en `RESULTADOS_RECLAMOS`, `MENSAJE` SHALL ser solo la categoría; si tampoco existe la categoría en `CAT_MENSAJE`, SHALL ser "Gestión CRM". La observación SHALL seguir guardándose en `PROSPECTACION_MOVIL.MENSAJE` y, cuando se crea evento, en su descripción. Aplica a los tres llamadores: `MM_PROC_SET_PROSPECCION_MOVIL`, `MM_PROC_SET_PROSPECCION_MOVILB` y `MM_PROC_SET_PROSPECCION_MOVILB2`.

#### Scenario: Gestión con observación desde el frame de prospecto
- **WHEN** en `abm/frame_editar_prospecto_crm` se guarda una gestión con acción "PROSPECTO" (`FRAME_PROSPECTO_sAccion`), resultado "No contesta" (`FRAME_PROSPECTO_sResultado`) y observación "Llamar el lunes" (`FRAME_PROSPECTO_txtNotas`)
- **THEN** la fila nueva de `MENSAJES_CLIENTES` tiene `MENSAJE` = "PROSPECTO - No contesta", `PROSPECTACION_MOVIL.MENSAJE` = "Llamar el lunes", y se crean el `RECLAMOS` y el `DET_RECLAMOS_CLIENTES` apuntando a esa fila

#### Scenario: Gestión que genera evento
- **WHEN** se guarda una gestión cuya categoría tiene `GENERA_AGENDAMIENTO` = 1 y cuyo resultado tiene `EXIGE_AGENDAMIENTO` = 1, con observación "Llamar el lunes"
- **THEN** el evento creado conserva "Llamar el lunes" como descripción, y `MENSAJES_CLIENTES.MENSAJE` es "<categoría> - <resultado>" con `COD_EVENTO` del evento creado

#### Scenario: Resultado inexistente
- **WHEN** se guarda una gestión con una categoría válida "PROSPECTO" y un `COD_RESULTADO_RECLAMO` que no existe en `RESULTADOS_RECLAMOS`
- **THEN** `MENSAJES_CLIENTES.MENSAJE` es "PROSPECTO"

### Requirement: Categoría faltante en el registro del mensaje
Cuando `PROC_SET_MENSAJE_RECLAMO_MOVIL` recibe `IN_COD_CATEGORIA_MENSAJE` NULL o negativa, SHALL devolver `RESULTADO` = -1, `MENSAJE_ERROR` = "No se indicó la categoría de mensaje de la gestión. No se registró el mensaje ni el reclamo.", `COD_MENSAJE_CLIENTE` = 0, `COD_EVENTO` NULL y `COD_RECLAMO` = `IN_COD_RECLAMO`, sin insertar en `EVENTOS`, `MENSAJES_CLIENTES`, `RECLAMOS` ni `DET_RECLAMOS_CLIENTES`.

#### Scenario: Llamada sin categoría
- **WHEN** `PROC_SET_MENSAJE_RECLAMO_MOVIL` se ejecuta con `IN_COD_CATEGORIA_MENSAJE` NULL
- **THEN** devuelve `RESULTADO` = -1 con ese `MENSAJE_ERROR` y no se crean filas en `MENSAJES_CLIENTES` ni `RECLAMOS`

#### Scenario: Llamadores que ignoran el resultado
- **WHEN** `MM_PROC_SET_PROSPECCION_MOVILB` llama a `PROC_SET_MENSAJE_RECLAMO_MOVIL` con categoría NULL
- **THEN** su comportamiento es el mismo que antes del cambio: graba la prospección sin mensaje ni reclamo

### Requirement: Valores por defecto desde la configuración
Cuando `MM_PROC_SET_PROSPECCION_MOVILB2` recibe NULL en `COD_CATEGORIA_MENSAJE`, `COD_RESULTADO_RECLAMO` o `COD_COMERCIALIZADORA`, SHALL tomar el valor de `CONFIGURACION_GENERAL.VALOR_ENTERO` de las macros `CRM_CAT`, `CRM_ASIP` y `CRM_COMERC` respectivamente, antes de insertar o modificar `DOMICILIOS`, `PROSPECTOS` o `PROSPECTACION_MOVIL`. Un valor informado por el llamador SHALL tener prioridad sobre la configuración. Si `CRM_COMERC` no existe o no tiene valor, la comercializadora SHALL quedar NULL sin error.

#### Scenario: Gestión sin acción ni resultado en una base configurada
- **WHEN** en una base con `CRM_CAT` = 16, `CRM_ASIP` = 5 y `CRM_COMERC` = 2001454 se guarda desde `abm/frame_editar_prospecto_crm`, con el bloque de evento (`FORM_EVENTO`) oculto, solo los datos del prospecto
- **THEN** la fila nueva de `PROSPECTACION_MOVIL` queda con `COD_CATEGORIA_MENSAJE` = 16, `COD_RESULTADO_RECLAMO` = 5 y `COD_COMERCIALIZADORA` = 2001454, y `SALIDA` = 0

#### Scenario: Valor informado por el usuario
- **WHEN** el usuario elige una acción, un resultado y un pilar en el frame y guarda
- **THEN** `PROSPECTACION_MOVIL` queda con los valores elegidos, aunque las macros tengan otros

#### Scenario: Sin macro de comercializadora
- **WHEN** se guarda sin comercializadora en una base sin `CRM_COMERC` o con `CRM_COMERC` sin valor
- **THEN** `PROSPECTACION_MOVIL.COD_COMERCIALIZADORA` y `DET_RECLAMOS_CLIENTES.COD_ENTIDAD` quedan NULL y `SALIDA` = 0

### Requirement: Categoría o resultado faltantes en la prospección
Si después de aplicar la configuración `COD_CATEGORIA_MENSAJE` o `COD_RESULTADO_RECLAMO` siguen NULL, `MM_PROC_SET_PROSPECCION_MOVILB2` SHALL devolver una fila con `SALIDA` = -1, `COD_PROSPECTACION_MOVIL` NULL y en `MENSAJE_SALIDA`, según el caso, "Falta la categoría de mensaje: indique la acción o configure la macro CRM_CAT. No se registró la prospección." o "Falta el resultado: indíquelo o configure la macro CRM_ASIP. No se registró la prospección.", sin insertar ni modificar `DOMICILIOS`, `PROSPECTOS`, `PROSPECTACION_MOVIL`, `MENSAJES_CLIENTES`, `RECLAMOS` ni `GRUPOS_PROSPECTOS_CLIENTES`. La validación del cliente de prospección inexistente SHALL seguir evaluándose primero.

#### Scenario: Base sin CRM_CAT
- **WHEN** en una base sin la macro `CRM_CAT` se guarda desde el frame, con el bloque de evento oculto, un prospecto nuevo
- **THEN** el frame muestra "Falta la categoría de mensaje: indique la acción o configure la macro CRM_CAT. No se registró la prospección." y no se crean filas en `PROSPECTOS`, `DOMICILIOS` ni `PROSPECTACION_MOVIL`

#### Scenario: Base sin CRM_ASIP
- **WHEN** en una base con `CRM_CAT` y sin `CRM_ASIP` se guarda una gestión sin resultado
- **THEN** la respuesta trae `SALIDA` = -1 con el mensaje del resultado faltante y no se graba nada

### Requirement: Error del registro del mensaje informado al llamador
Cuando `PROC_SET_MENSAJE_RECLAMO_MOVIL` devuelve `RESULTADO` distinto de 1, incluido NULL, `MM_PROC_SET_PROSPECCION_MOVILB2` SHALL devolver `SALIDA` = -1 con el `MENSAJE_ERROR` recibido en `MENSAJE_SALIDA`.

#### Scenario: Usuario sin agenda
- **WHEN** se guarda una gestión que exige agendamiento con un usuario sin agenda configurada
- **THEN** la respuesta trae `SALIDA` = -1 y `MENSAJE_SALIDA` = "El usuario no tiene una agenda configurada"
