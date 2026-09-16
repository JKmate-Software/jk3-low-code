# renovacion-cuotas-periodicas-usuario Specification

## Purpose

Al renovar manualmente la configuración de cuotas periódicas de un contrato desde
`abm/generacion_servicios_sociales`, el sistema debe registrar qué usuario de la aplicación
ejecutó la renovación, en lugar de inferirlo de la conexión a la base de datos.

## Requirements

### Requirement: Renovación manual registra el usuario de aplicación que la ejecutó
Al hacer click en `btnRenovacion` (evento `BTNRENOVACION_CLICK`) en `abm/generacion_servicios_sociales`,
el sistema SHALL invocar el webservice `PROC_RENOVAR_CONFIG_USU`, pasando tanto `COD_CONFIGURACION`
(la configuración de cuotas periódicas seleccionada) como `COD_USUARIO` (el usuario de aplicación
logueado). El registro resultante en `CONFIG_CUOTA_PER_RENOVA` SHALL quedar asociado a ese
`COD_USUARIO`, y el sistema SHALL generar las notificaciones correspondientes en
`MENSAJES_CLIENTES` y `MENSAJES_USUARIOS` mencionando al usuario que ejecutó la renovación.

#### Scenario: Renovación exitosa registra el usuario logueado
- **WHEN** un usuario logueado selecciona un contrato válido en `txtCodConfiguracion` y hace
  click en `btnRenovacion`
- **THEN** se invoca `PROC_RENOVAR_CONFIG_USU` con `COD_CONFIGURACION` igual al contrato
  seleccionado y `COD_USUARIO` igual al usuario logueado (`_cod_usuario`)
- **AND** se muestra el mensaje "Contrato renovado"
- **AND** el registro en `CONFIG_CUOTA_PER_RENOVA` para esa configuración queda con el
  `COD_USUARIO` del usuario que ejecutó la renovación

#### Scenario: No se selecciona ningún contrato antes de renovar
- **WHEN** el usuario hace click en `btnRenovacion` sin haber cargado un valor en
  `txtCodConfiguracion`
- **THEN** el sistema muestra el aviso "Debe seleccionar un contrato para renovar"
- **AND** no se invoca ningún webservice de renovación

#### Scenario: El webservice de renovación falla
- **WHEN** la invocación a `PROC_RENOVAR_CONFIG_USU` devuelve un error
- **THEN** el sistema muestra ese error al usuario (mismo manejo de error que existía con
  `PROC_RENOVAR_CONFIG`)
- **AND** no se muestra el mensaje "Contrato renovado"

### Requirement: La renovación desde otros formularios no se ve afectada
El comportamiento de renovación de configuración de cuotas periódicas en `abm/contratosserviciossociales`
(control `btnRenovarContrato`) SHALL seguir invocando `PROC_RENOVAR_CONFIG` sin cambios; esta
capability no modifica ese formulario.

#### Scenario: Renovación desde contratosserviciossociales sigue igual
- **WHEN** un usuario renueva un contrato desde `abm/contratosserviciossociales`
  (`btnRenovarContrato`)
- **THEN** el sistema sigue invocando `PROC_RENOVAR_CONFIG` (sin `COD_USUARIO`), igual que antes
  de este change
