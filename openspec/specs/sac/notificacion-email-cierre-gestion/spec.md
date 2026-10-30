# notificacion-email-cierre-gestion Specification

## Purpose

Avisar por email al cliente cuando el asistente cierra su gestión desde la solapa "Actualizar Gestión"
del SAC (`100384960-sac`). El email lleva una respuesta fija a su PQRS-F y las observaciones cargadas
en el cierre, y se envía con el servicio de notificaciones (plantilla `CIERREGESTIONSAC`).

## Requirements

### Requirement: Encolado al cerrar la gestión
Al grabarse OK una actualización con `GuardarTicketSac` en `CONTROL_FORM_10008120_CLICK`, el
formulario SHALL llamar a `PROC_PROGRAMAR_NOTIF_CIERRE_REC` con el `COD_MENSAJE_CLIENTE` devuelto. El
SP SHALL encolar una notificación de la plantilla `CIERREGESTIONSAC` (una fila en
`EVENTOS_NOTIFICACIONES` y una en `PARAMS_EVENTOS_NOTIF` con `NOMBRE = 'P_COD_MENSAJE_CLIENTE'`) solo
si el estado grabado para ese mensaje (`DET_RECLAMOS_CLIENTES.COD_RESULTADO_RECLAMO`) tiene
`RESULTADOS_RECLAMOS.CERRADO = 1`.

#### Scenario: Actualización con estado que cierra
- **WHEN** el asistente elige en `ddlEstadoAct` un estado con `CERRADO = 1`, carga `txtObsAct` y hace
  clic en Actualizar (`CONTROL_FORM_10008120`), y el cliente tiene email
- **THEN** la gestión se graba como hoy y se ve el mismo `BSAlert` de éxito
- **AND** `PROC_PROGRAMAR_NOTIF_CIERRE_REC` devuelve `RESULTADO = 1` y queda un evento encolado de
  `CIERREGESTIONSAC` con `P_COD_MENSAJE_CLIENTE` igual al mensaje grabado

#### Scenario: Actualización con estado que no cierra
- **WHEN** el estado elegido tiene `CERRADO` en 0 o nulo
- **THEN** la gestión se graba igual y no se encola ninguna notificación (`RESULTADO = 0`, motivo en
  `MENSAJE_ERROR`)

#### Scenario: Casos que no encolan
- **WHEN** la plantilla `CIERREGESTIONSAC` no existe o está inactiva, el mensaje no pertenece a un
  reclamo, el cliente no tiene email o ese mensaje ya tiene un evento encolado
- **THEN** `PROC_PROGRAMAR_NOTIF_CIERRE_REC` devuelve `RESULTADO = 0` con el motivo y no inserta nada

#### Scenario: El encolado no bloquea la actualización
- **WHEN** la llamada a `PROC_PROGRAMAR_NOTIF_CIERRE_REC` falla o devuelve `RESULTADO = 0`
- **THEN** el usuario no ve ningún error adicional y el flujo posterior de
  `CONTROL_FORM_10008120_CLICK` (adjuntos, limpieza, `seleccionarCliente`) sigue igual

### Requirement: Contenido del email de cierre
La plantilla `CIERREGESTIONSAC` SHALL ser de tipo `EMAIL`, con destinatario en el campo `EMAIL` del
dataset `PROC_GET_DATOS_NOTIF_CIERRE_REC`, y su cuerpo SHALL contener, en este orden:
1. El texto literal "En relación con la manifestación presentada con la PQRS-F , después de nuestra
   verificación y análisis compartimos la respuesta."
2. La respuesta: el `MENSAJE` de la actualización que cerró la gestión.
3. El texto literal "Agradecemos que nos hayas compartido tu experiencia, tus opiniones son valiosas
   para nosotros es importante acompañarte y atender sus manifestaciones."

#### Scenario: Respuesta con saltos de línea y caracteres HTML
- **WHEN** las observaciones grabadas tienen varias líneas y caracteres como `<`, `>` o `&`
- **THEN** `PROC_GET_DATOS_NOTIF_CIERRE_REC` devuelve `RESPUESTA` con esos caracteres escapados
  (`&lt;`, `&gt;`, `&amp;`) y cada salto de línea como `<br>`, y el email los muestra como texto

#### Scenario: Mensaje inexistente
- **WHEN** `PROC_GET_DATOS_NOTIF_CIERRE_REC` recibe un `P_COD_MENSAJE_CLIENTE` que no pertenece a ningún
  reclamo
- **THEN** no devuelve filas

### Requirement: Configuración portable por base
El script de plantilla SHALL ser idempotente por `EVENTO = 'CIERREGESTIONSAC'` y no usar códigos
fijos: si la plantilla existe, actualiza sus campos sobre el mismo `COD_PLANTILLA_NOTIFICACION`. Si
falta el webservice `PROC_GET_DATOS_NOTIF_CIERRE_REC`, no inserta nada.

#### Scenario: Re-ejecución del script
- **WHEN** el script se ejecuta dos veces en la misma base
- **THEN** queda una sola fila con `EVENTO = 'CIERREGESTIONSAC'` y un solo parámetro con `ORDEN = 1`
