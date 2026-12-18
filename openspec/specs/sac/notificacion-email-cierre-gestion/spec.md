# notificacion-email-cierre-gestion Specification

## Purpose

Avisar por email al cliente cuando el asistente cierra su gestión desde la solapa "Actualizar Gestión"
del SAC (`100384960-sac`). El email lleva una respuesta fija a su PQRS-F y las observaciones cargadas
en el cierre, y se envía con el servicio de notificaciones (plantilla `CIERREGESTIONSAC`).

## Requirements

### Requirement: Encolado al cerrar la gestión
Al grabarse OK una actualización con `GuardarTicketSac` en `CONTROL_FORM_10008120_CLICK`, y después
de grabar sus adjuntos de `GRIDADJACT`, el formulario SHALL llamar a
`PROC_PROGRAMAR_NOTIF_CIERRE_REC` con el `COD_MENSAJE_CLIENTE` devuelto, que SHALL ser el del mensaje
recién grabado. El SP SHALL encolar la notificación de cierre solo si el estado grabado para ese
mensaje (`DET_RECLAMOS_CLIENTES.COD_RESULTADO_RECLAMO`) tiene `RESULTADOS_RECLAMOS.CERRADO = 1`:
- si el mensaje tiene filas en `ARCHIVOS_ADJUNTOS_SAC` con `RUTA_REAL` cargada y la plantilla
  `CIERREGESTIONSACADJ` existe y está activa, un evento de `CIERREGESTIONSACADJ` por cada una;
- si no, un solo evento de `CIERREGESTIONSAC`.

Cada evento lleva en `PARAMS_EVENTOS_NOTIF` el parámetro `P_COD_MENSAJE_CLIENTE` (`ORDEN = 1`) y el
parámetro `P_COD_ARCHIVO` (`ORDEN = 2`, el `COD_ARCHIVO` del adjunto, o 0 sin adjunto).

#### Scenario: Actualización con estado que cierra
- **WHEN** el asistente elige en `ddlEstadoAct` un estado con `CERRADO = 1`, carga `txtObsAct` y hace
  clic en Actualizar (`CONTROL_FORM_10008120`), sin archivos en `GRIDADJACT`, y el cliente tiene email
- **THEN** la gestión se graba como hoy y se ve el mismo `BSAlert` de éxito
- **AND** `PROC_PROGRAMAR_NOTIF_CIERRE_REC` devuelve `RESULTADO = 1` y queda un evento encolado de
  `CIERREGESTIONSAC` con `P_COD_MENSAJE_CLIENTE` igual al mensaje grabado y `P_COD_ARCHIVO = 0`

#### Scenario: Cierre con varios adjuntos
- **WHEN** el asistente cierra la gestión desde Actualizar con tres archivos en `GRIDADJACT` y los
  tres se graban
- **THEN** quedan tres eventos encolados de `CIERREGESTIONSACADJ` para ese mensaje, cada uno con un
  `P_COD_ARCHIVO` distinto, ninguno de `CIERREGESTIONSAC`, y `PROC_PROGRAMAR_NOTIF_CIERRE_REC` devuelve
  `RESULTADO = 1`

#### Scenario: Gestión con mensajes anteriores
- **WHEN** el asistente cierra con adjuntos una gestión que ya tenía otras actualizaciones
- **THEN** `GuardarTicketSac` devuelve el `COD_MENSAJE_CLIENTE` del mensaje recién grabado, y los
  adjuntos y los eventos quedan asociados a ese mensaje, no a uno anterior de la gestión

#### Scenario: Sin plantilla con adjunto
- **WHEN** el mensaje tiene adjuntos pero `CIERREGESTIONSACADJ` no existe o está inactiva
- **THEN** queda un solo evento de `CIERREGESTIONSAC` con `P_COD_ARCHIVO = 0` y el email sale sin
  archivo

#### Scenario: Cierre desde Finalizar trámite
- **WHEN** el asistente cierra la gestión desde el modal Finalizar trámite
  (`CONTROL_FORM_10039735_CLICK`) con un estado con `CERRADO = 1`
- **THEN** queda un solo evento encolado de `CIERREGESTIONSAC` con `P_COD_ARCHIVO = 0`

#### Scenario: Actualización con estado que no cierra
- **WHEN** el estado elegido tiene `CERRADO` en 0 o nulo
- **THEN** la gestión se graba igual y no se encola ninguna notificación (`RESULTADO = 0`, motivo en
  `MENSAJE_ERROR`), aunque tenga adjuntos

#### Scenario: Casos que no encolan
- **WHEN** la plantilla `CIERREGESTIONSAC` no existe o está inactiva, el mensaje no pertenece a un
  reclamo, el cliente no tiene email o ese mensaje ya tiene un evento de cierre encolado en
  `CIERREGESTIONSAC` o en `CIERREGESTIONSACADJ`
- **THEN** `PROC_PROGRAMAR_NOTIF_CIERRE_REC` devuelve `RESULTADO = 0` con el motivo y no inserta nada

#### Scenario: El encolado no bloquea la actualización
- **WHEN** la llamada a `PROC_PROGRAMAR_NOTIF_CIERRE_REC` falla o devuelve `RESULTADO = 0`
- **THEN** el usuario no ve ningún error adicional y el flujo posterior de
  `CONTROL_FORM_10008120_CLICK` (limpieza, `seleccionarCliente`) sigue igual

### Requirement: Contenido del email de cierre
Las plantillas `CIERREGESTIONSAC` y `CIERREGESTIONSACADJ` SHALL ser de tipo `EMAIL`, con destinatario
en el campo `EMAIL` del dataset `PROC_GET_DATOS_NOTIF_CIERRE_REC` y el mismo asunto, cuerpo y copia.
Solo `CIERREGESTIONSACADJ` SHALL tener adjunto (`CAMPO_ADJUNTO = 'RUTA_ADJUNTO'`);
`CIERREGESTIONSAC` SHALL tener `CAMPO_ADJUNTO` nulo, porque el servicio de notificaciones falla si una
plantilla con adjunto recibe la ruta vacía. El cuerpo SHALL contener, en este orden:
1. El texto literal "En relación con la manifestación presentada con la PQRS-F , después de nuestra
   verificación y análisis compartimos la respuesta."
2. La respuesta: el `MENSAJE` de la actualización que cerró la gestión.
3. El texto literal "Agradecemos que nos hayas compartido tu experiencia, tus opiniones son valiosas
   para nosotros es importante acompañarte y atender sus manifestaciones."

`PROC_GET_DATOS_NOTIF_CIERRE_REC` SHALL recibir `P_COD_MENSAJE_CLIENTE` y `P_COD_ARCHIVO` y devolver,
además de los datos actuales, `RUTA_ADJUNTO` (el `RUTA_REAL` del adjunto, si pertenece a ese mensaje)
y `NOMBRE_ARCHIVO` (el nombre del archivo, tomado del final de la ruta).

#### Scenario: Email con adjunto
- **WHEN** el servicio de notificaciones procesa un evento de `CIERREGESTIONSACADJ` con
  `P_COD_ARCHIVO` de un adjunto del mensaje
- **THEN** el cliente recibe el email con la respuesta y ese archivo adjunto

#### Scenario: Email sin adjunto
- **WHEN** el servicio procesa un evento de `CIERREGESTIONSAC`, con `P_COD_ARCHIVO = 0` o sin ese
  parámetro (eventos encolados antes de este cambio)
- **THEN** el cliente recibe el email con la respuesta, sin archivo, y el envío no falla

#### Scenario: Adjunto de otro mensaje
- **WHEN** `P_COD_ARCHIVO` corresponde a un adjunto de otro `COD_MENSAJE_CLIENTE`
- **THEN** `RUTA_ADJUNTO` vuelve nulo

#### Scenario: Respuesta con saltos de línea y caracteres HTML
- **WHEN** las observaciones grabadas tienen varias líneas y caracteres como `<`, `>` o `&`
- **THEN** `PROC_GET_DATOS_NOTIF_CIERRE_REC` devuelve `RESPUESTA` con esos caracteres escapados
  (`&lt;`, `&gt;`, `&amp;`) y cada salto de línea como `<br>`, y el email los muestra como texto

#### Scenario: Mensaje inexistente
- **WHEN** `PROC_GET_DATOS_NOTIF_CIERRE_REC` recibe un `P_COD_MENSAJE_CLIENTE` que no pertenece a ningún
  reclamo
- **THEN** no devuelve filas

### Requirement: Configuración portable por base
Los scripts de plantilla SHALL ser idempotentes por `EVENTO` y no usar códigos fijos. La plantilla
`CIERREGESTIONSACADJ` SHALL crearse copiando `CIERREGESTIONSAC` de la misma base (asunto, cuerpo, copia,
intervalos, correo y webservice), con `CAMPO_ADJUNTO = 'RUTA_ADJUNTO'`; si ya existe, el script no le
pisa el texto. Las dos plantillas SHALL tener los parámetros `P_COD_MENSAJE_CLIENTE` (`ORDEN = 1`) y
`P_COD_ARCHIVO` (`ORDEN = 2`). Los scripts SHALL no pisar el asunto, el cuerpo, los intervalos ni el
correo que cada base tenga personalizados en `CIERREGESTIONSAC`.

#### Scenario: Re-ejecución del script
- **WHEN** el script de las plantillas se ejecuta dos veces en la misma base
- **THEN** queda una sola fila con `EVENTO = 'CIERREGESTIONSAC'` (`CAMPO_ADJUNTO` nulo) y una sola con
  `EVENTO = 'CIERREGESTIONSACADJ'` (`CAMPO_ADJUNTO = 'RUTA_ADJUNTO'`), cada una con los parámetros 1 y 2

#### Scenario: Plantilla personalizada en el cliente
- **WHEN** el script se ejecuta en una base donde `CIERREGESTIONSAC` tiene otro asunto, cuerpo, copia o
  intervalos
- **THEN** esos campos quedan como estaban y `CIERREGESTIONSACADJ` se crea con los mismos valores
