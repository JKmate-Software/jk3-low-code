# notificacion-email-inicio-gestion Specification

## Purpose

Avisar por email al cliente cuando se graba un mensaje de su gestión en un estado iniciado desde las
solapas "Nuevo ingreso" o "Actualizar Gestión" del SAC (`100384960-sac`), con el servicio de
notificaciones (plantilla `INICIOGESTIONSAC`).

## Requirements

### Requirement: Encolado al grabar un mensaje en estado iniciado
Al grabarse OK un mensaje con `GuardarTicketSac` en `BTNGRABARINI_CLICK` o en
`CONTROL_FORM_10008120_CLICK`, el formulario SHALL llamar a `PROC_PROGRAMAR_NOTIF_INICIO_REC` con el
`COD_MENSAJE_CLIENTE` devuelto. El SP SHALL encolar una notificación de la plantilla
`INICIOGESTIONSAC` (una fila en `EVENTOS_NOTIFICACIONES` y una en `PARAMS_EVENTOS_NOTIF` con
`NOMBRE = 'P_COD_MENSAJE_CLIENTE'`) solo si el resultado grabado para ese mensaje
(`DET_RECLAMOS_CLIENTES.COD_RESULTADO_RECLAMO`) pertenece a un estado con
`ESTADOS_RECLAMOS.INICIADO = 1` y no tiene `RESULTADOS_RECLAMOS.CERRADO = 1`.

#### Scenario: Nuevo ingreso con resultado de estado iniciado
- **WHEN** el asistente completa la solapa Nuevo ingreso, elige en `ddlEstadoIni` un resultado cuyo
  estado tiene `INICIADO = 1` y `CERRADO` distinto de 1, hace clic en `btnGrabarIni`, y el cliente
  tiene email
- **THEN** la gestión se graba como hoy y se ve el mismo `BSAlert` de éxito
- **AND** `PROC_PROGRAMAR_NOTIF_INICIO_REC` devuelve `RESULTADO = 1` y queda un evento encolado de
  `INICIOGESTIONSAC` con `P_COD_MENSAJE_CLIENTE` igual al mensaje grabado

#### Scenario: Actualización con resultado de estado iniciado
- **WHEN** el asistente elige en `ddlEstadoAct` un resultado cuyo estado tiene `INICIADO = 1` y
  `CERRADO` distinto de 1 y hace clic en Actualizar (`CONTROL_FORM_10008120`), y el cliente tiene
  email
- **THEN** la gestión se graba como hoy y queda un evento encolado de `INICIOGESTIONSAC` para ese
  mensaje

#### Scenario: Resultado que cierra la gestión
- **WHEN** el resultado grabado tiene `CERRADO = 1`, aunque su estado tenga `INICIADO = 1`
- **THEN** `PROC_PROGRAMAR_NOTIF_INICIO_REC` devuelve `RESULTADO = 0` con el motivo y no encola nada;
  la notificación de cierre (`PROC_PROGRAMAR_NOTIF_CIERRE_REC`) sigue funcionando igual

#### Scenario: Resultado de un estado no iniciado
- **WHEN** el resultado grabado pertenece a un estado con `INICIADO` en 0 o nulo
- **THEN** `PROC_PROGRAMAR_NOTIF_INICIO_REC` devuelve `RESULTADO = 0` con el motivo y no encola nada

#### Scenario: Casos que no encolan
- **WHEN** la plantilla `INICIOGESTIONSAC` no existe o está inactiva, el mensaje no pertenece a un
  reclamo, el cliente no tiene email o ese mensaje ya tiene un evento `INICIOGESTIONSAC` encolado
- **THEN** `PROC_PROGRAMAR_NOTIF_INICIO_REC` devuelve `RESULTADO = 0` con el motivo y no inserta nada

#### Scenario: El encolado no bloquea la grabación
- **WHEN** la llamada a `PROC_PROGRAMAR_NOTIF_INICIO_REC` falla o devuelve `RESULTADO = 0`
- **THEN** el usuario no ve ningún error adicional y el resto de `BTNGRABARINI_CLICK` /
  `CONTROL_FORM_10008120_CLICK` (adjuntos, `BSAlert`, limpieza, `seleccionarCliente`) sigue igual

#### Scenario: Finalizar trámite no notifica inicio
- **WHEN** el asistente cierra la gestión desde el modal Finalizar trámite
  (`CONTROL_FORM_10039735_CLICK`)
- **THEN** no se llama a `PROC_PROGRAMAR_NOTIF_INICIO_REC`

### Requirement: Contenido del email de inicio
La plantilla `INICIOGESTIONSAC` SHALL ser de tipo `EMAIL`, con destinatario en el campo `EMAIL` del
dataset `PROC_GET_DATOS_NOTIF_INICIO_REC` (el email del cliente). Su asunto SHALL ser
`Recibimos tu solicitud N° [COD_RECLAMO] - [TIPO_SOLICITUD]` y su cuerpo el mismo texto que la
plantilla `ALTARECLAMOAUTG`: "Inicio de solicitud", "Hola [CLIENTE]:", "Te confirmamos que el [FECHA]
registramos tu solicitud de [TIPO_SOLICITUD] con el número [COD_RECLAMO].", los dos párrafos sobre la
revisión del caso y el aviso de mensaje automático. Es una plantilla independiente de
`ALTARECLAMOAUTG`: modificar una no modifica la otra.

#### Scenario: Email al cliente
- **WHEN** el servicio de notificaciones procesa un evento `INICIOGESTIONSAC`
- **THEN** envía el email al `EMAIL` del cliente del mensaje, con el asunto y el cuerpo de la
  plantilla y los marcadores reemplazados con los datos de ese mensaje

#### Scenario: Mensaje con subcategoría
- **WHEN** el mensaje se grabó con categoría (`ddlCateIni`/`ddlCateAct`) y subcategoría
  (`ddlSubCateIni`/`ddlSubCateAct`)
- **THEN** `PROC_GET_DATOS_NOTIF_INICIO_REC` devuelve `TIPO_SOLICITUD` = `<Categoría> - <Subcategoría>`
  y `FECHA` con la fecha del mensaje en formato dd/mm/aaaa

#### Scenario: Mensaje sin subcategoría
- **WHEN** el mensaje se grabó solo con categoría
- **THEN** `PROC_GET_DATOS_NOTIF_INICIO_REC` devuelve `TIPO_SOLICITUD` = `<Categoría>`

#### Scenario: Mensaje inexistente
- **WHEN** `PROC_GET_DATOS_NOTIF_INICIO_REC` recibe un `P_COD_MENSAJE_CLIENTE` que no pertenece a ningún
  reclamo
- **THEN** no devuelve filas

### Requirement: Configuración portable por base
El script de plantilla SHALL ser idempotente por `EVENTO = 'INICIOGESTIONSAC'` y no usar códigos
fijos: si la plantilla existe, actualiza sus campos sobre el mismo `COD_PLANTILLA_NOTIFICACION`. Si
falta el webservice `PROC_GET_DATOS_NOTIF_INICIO_REC`, no inserta nada.

#### Scenario: Re-ejecución del script
- **WHEN** el script se ejecuta dos veces en la misma base
- **THEN** queda una sola fila con `EVENTO = 'INICIOGESTIONSAC'` y un solo parámetro con `ORDEN = 1`
