## MODIFIED Requirements

### Requirement: Renovación manual registra el usuario de aplicación que la ejecutó
Al hacer click en `btnRenovacion` (evento `BTNRENOVACION_CLICK`) en `abm/generacion_servicios_sociales`,
el sistema SHALL invocar el webservice `PROC_RENOVAR_CONFIG_USU`, pasando tanto `COD_CONFIGURACION`
(la configuración de cuotas periódicas seleccionada) como `COD_USUARIO` (el usuario de aplicación
logueado). El registro resultante en `CONFIG_CUOTA_PER_RENOVA` SHALL quedar asociado a ese
`COD_USUARIO`, y el sistema SHALL generar las notificaciones correspondientes en
`MENSAJES_CLIENTES` y `MENSAJES_USUARIOS` mencionando al usuario que ejecutó la renovación.

Si la invocación a `PROC_RENOVAR_CONFIG_USU` responde con éxito, el sistema SHALL ejecutar a
continuación el mismo flujo de guardado/generación de certificado que dispara el botón "Generar
Certificado" (función `GenerarCertificado`), sin duplicar su lógica. Si ese flujo determina que la
configuración no queda en estado de baja, el sistema SHALL mostrar el mensaje "Solicitud
`<COD_CONFIGURACION>` renovada, los datos se grabaron con éxito" — en lugar tanto del mensaje
"Contrato renovado" como del mensaje genérico que ese mismo flujo muestra cuando se invoca desde el
botón "Generar Certificado" directamente. Si ese flujo determina que la configuración queda en
estado de baja, el sistema SHALL seguir el mismo comportamiento que ya existe para ese caso (inicio
del flujo de baja), sin mostrar ningún mensaje de éxito de renovación.

#### Scenario: Renovación exitosa registra el usuario logueado
- **WHEN** un usuario logueado selecciona un contrato válido en `txtCodConfiguracion` y hace
  click en `btnRenovacion`
- **THEN** se invoca `PROC_RENOVAR_CONFIG_USU` con `COD_CONFIGURACION` igual al contrato
  seleccionado y `COD_USUARIO` igual al usuario logueado (`_cod_usuario`)
- **AND** el registro en `CONFIG_CUOTA_PER_RENOVA` para esa configuración queda con el
  `COD_USUARIO` del usuario que ejecutó la renovación

#### Scenario: Renovación exitosa dispara la generación de certificado y muestra un único mensaje
- **WHEN** `PROC_RENOVAR_CONFIG_USU` responde con éxito para una configuración que, al procesarse,
  no queda en estado de baja
- **THEN** se ejecuta el mismo flujo que dispara el botón "Generar Certificado"
  (`GenerarCertificado`), incluyendo el guardado de cuotas periódicas, el recálculo de precios y la
  limpieza del formulario al finalizar
- **AND** se muestra el mensaje "Solicitud `<COD_CONFIGURACION>` renovada, los datos se grabaron con
  éxito", con `<COD_CONFIGURACION>` igual al contrato renovado
- **AND** no se muestra el mensaje "Contrato renovado" ni el mensaje genérico que ese mismo flujo
  usa cuando se lo invoca desde el botón "Generar Certificado" directamente

#### Scenario: Renovación exitosa que resulta en baja no muestra el mensaje de renovación
- **WHEN** `PROC_RENOVAR_CONFIG_USU` responde con éxito, pero el flujo de generación de certificado
  determina que la configuración queda en estado de baja
- **THEN** se sigue el mismo comportamiento que ya existe hoy para ese caso (inicio del flujo de
  baja)
- **AND** no se muestra el mensaje "Solicitud `<COD_CONFIGURACION>` renovada, los datos se grabaron
  con éxito"

#### Scenario: No se selecciona ningún contrato antes de renovar
- **WHEN** el usuario hace click en `btnRenovacion` sin haber cargado un valor en
  `txtCodConfiguracion`
- **THEN** el sistema muestra el aviso "Debe seleccionar un contrato para renovar"
- **AND** no se invoca ningún webservice de renovación

#### Scenario: El webservice de renovación falla
- **WHEN** la invocación a `PROC_RENOVAR_CONFIG_USU` devuelve un error
- **THEN** el sistema muestra ese error al usuario (mismo manejo de error que existía con
  `PROC_RENOVAR_CONFIG`)
- **AND** no se muestra ningún mensaje de éxito ni se ejecuta el flujo de generación de certificado
