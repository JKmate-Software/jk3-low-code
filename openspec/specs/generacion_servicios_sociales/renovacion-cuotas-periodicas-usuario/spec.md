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

Si la invocación a `PROC_RENOVAR_CONFIG_USU` responde con éxito, el sistema SHALL ejecutar a
continuación el mismo flujo de guardado/generación de certificado que dispara el botón "Generar
Certificado" (función `GenerarCertificado`), sin duplicar su lógica. Si ese flujo determina que la
configuración no queda en estado de baja, el sistema SHALL mostrar el mensaje "Solicitud
`<COD_CONFIGURACION>` renovada, los datos se grabaron con éxito" — en lugar tanto del mensaje
"Contrato renovado" como del mensaje genérico que ese mismo flujo muestra cuando se invoca desde el
botón "Generar Certificado" directamente. Si ese flujo determina que la configuración queda en
estado de baja, el sistema SHALL seguir el mismo comportamiento que ya existe para ese caso (inicio
del flujo de baja), sin mostrar ningún mensaje de éxito de renovación.

Además, `PROC_RENOVAR_CONFIG_USU` SHALL calcular el total de descuento vigente de esa
configuración a partir de `DESCUENTOS_FIJOS_CUOTAS_PERIOD` (sumando, por cada fila de esa
configuración, `CONFIG_CUOTAS_PERIODICAS.IMPORTE * (DESCUENTO / 100)` cuando `TIPO_DESCUENTO =
'Porcentaje'`, o `DESCUENTO` en cualquier otro caso) y SHALL persistir en la columna
`IMPORTE_DESCUENTO` (antes `IMPORTE_BASE`) del mismo registro insertado/actualizado en
`CONFIG_CUOTA_PER_RENOVA` el resultado de restar ese total de descuento al importe neto
(`CONFIG_CUOTAS_PERIODICAS.IMPORTE`, el mismo valor persistido en `CONFIG_CUOTA_PER_RENOVA.IMPORTE`
— que ya incluye el descuento aplicado). Este cálculo SHALL ocurrir enteramente dentro del
procedure, sin recibir el valor como parámetro de entrada ni leerlo del formulario
(`txtDescuentosAplicados` es solo un reflejo en pantalla del cálculo de descuento, no la fuente del
dato persistido). Las filas de `CONFIG_CUOTA_PER_RENOVA` grabadas antes de este cambio conservan el
valor previo (el importe bruto, no el neto menos descuento) bajo el nombre de columna nuevo — no
se recalculan retroactivamente.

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

#### Scenario: Renovación con descuentos fijos aplicados persiste el importe de descuento
- **WHEN** la configuración renovada tiene filas en `DESCUENTOS_FIJOS_CUOTAS_PERIOD` (por ejemplo,
  una con `TIPO_DESCUENTO = 'Porcentaje'` y `DESCUENTO = 10`, sobre un
  `CONFIG_CUOTAS_PERIODICAS.IMPORTE` (neto) de 1000)
- **THEN** el registro insertado/actualizado en `CONFIG_CUOTA_PER_RENOVA` para esa configuración
  queda con `IMPORTE_DESCUENTO` igual al importe neto menos la suma de los descuentos calculados
  fila por fila (en el ejemplo, 1000 - 100 = 900)

#### Scenario: Renovación sin descuentos fijos persiste importe de descuento en cero
- **WHEN** la configuración renovada no tiene ninguna fila en `DESCUENTOS_FIJOS_CUOTAS_PERIOD`
- **THEN** el registro en `CONFIG_CUOTA_PER_RENOVA` para esa configuración queda con
  `IMPORTE_DESCUENTO` igual a `CONFIG_CUOTAS_PERIODICAS.IMPORTE` (sin descuento a restarle — no en
  cero, a diferencia de la semántica original de la columna)

### Requirement: La categoría de la notificación de renovación depende del proyecto activo
Al generar las notificaciones de renovación en `MENSAJES_CLIENTES` y `MENSAJES_USUARIOS`,
`PROC_RENOVAR_CONFIG_USU` SHALL determinar el valor de `COD_CATEGORIA_MENSAJE` consultando si el
precompilador `PRJ_PLENITUD` está activo (`PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD')`). Cuando ese
precompilador está activo, `COD_CATEGORIA_MENSAJE` SHALL ser `201` en ambos INSERT; en cualquier
otro caso (precompilador inactivo o cualquier otro proyecto), SHALL seguir siendo `0`, igual que el
comportamiento anterior a este requirement.

#### Scenario: Renovación con el precompilador PRJ_PLENITUD activo
- **WHEN** `PROC_RENOVAR_CONFIG_USU` se ejecuta en una base donde `PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD')` devuelve `1`
- **THEN** el registro insertado en `MENSAJES_CLIENTES` para esa renovación queda con `COD_CATEGORIA_MENSAJE = 201`
- **AND** el registro insertado en `MENSAJES_USUARIOS` para esa renovación queda con `COD_CATEGORIA_MENSAJE = 201`

#### Scenario: Renovación sin el precompilador PRJ_PLENITUD activo
- **WHEN** `PROC_RENOVAR_CONFIG_USU` se ejecuta en una base donde `PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD')` devuelve `0`
- **THEN** el registro insertado en `MENSAJES_CLIENTES` para esa renovación queda con `COD_CATEGORIA_MENSAJE = 0`
- **AND** el registro insertado en `MENSAJES_USUARIOS` para esa renovación queda con `COD_CATEGORIA_MENSAJE = 0`

### Requirement: La renovación desde otros formularios no se ve afectada
El comportamiento de renovación de configuración de cuotas periódicas en `abm/contratosserviciossociales`
(control `btnRenovarContrato`) SHALL seguir invocando `PROC_RENOVAR_CONFIG` sin cambios; esta
capability no modifica ese formulario.

#### Scenario: Renovación desde contratosserviciossociales sigue igual
- **WHEN** un usuario renueva un contrato desde `abm/contratosserviciossociales`
  (`btnRenovarContrato`)
- **THEN** el sistema sigue invocando `PROC_RENOVAR_CONFIG` (sin `COD_USUARIO`), igual que antes
  de este change
