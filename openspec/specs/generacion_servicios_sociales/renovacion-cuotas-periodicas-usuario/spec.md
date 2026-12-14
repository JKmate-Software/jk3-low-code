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

Además, `PROC_RENOVAR_CONFIG_USU` SHALL calcular el total de descuento de esa configuración a partir
de las filas de `DESCUENTOS_FIJOS_CUOTAS_PERIOD` vigentes al inicio del período renovado, es decir,
aquellas en las que la nueva `CONFIG_CUOTAS_PERIODICAS.FECHA_ULTIMA_RENOVACION` cumple
`DESDE_FECHA` ≤ fecha ≤ `HASTA_FECHA`. Por cada fila vigente suma
`CONFIG_CUOTAS_PERIODICAS.IMPORTE * (DESCUENTO / 100)` cuando `TIPO_DESCUENTO = 'Porcentaje'`, o
`DESCUENTO` en cualquier otro caso. Una fila sin `DESDE_FECHA` o sin `HASTA_FECHA` SHALL NOT sumar.
El SP SHALL persistir ese total en la columna `IMPORTE_DESCUENTO` del mismo registro
insertado/actualizado en `CONFIG_CUOTA_PER_RENOVA` (0 si no hay ninguna fila vigente). Este cálculo
SHALL ocurrir enteramente dentro del procedure, sin recibir el valor como parámetro de entrada ni
leerlo del formulario (`txtDescuentosAplicados` es solo un reflejo en pantalla del cálculo de
descuento, no la fuente del dato persistido). Las filas de `CONFIG_CUOTA_PER_RENOVA` grabadas antes
de este cambio conservan su valor; no se recalculan retroactivamente. El mismo cálculo SHALL
aplicarse cuando `PROC_RENOVAR_CONFIG_USU` es invocado por otro procedure (renovación masiva
`PROC_GRABAR_ACTPREMAS_SS` en Plenitud).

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
- **WHEN** la configuración renovada tiene en `DESCUENTOS_FIJOS_CUOTAS_PERIOD` una fila
  `TIPO_DESCUENTO = 'Porcentaje'`, `DESCUENTO = 10`, vigente a la nueva `FECHA_ULTIMA_RENOVACION`,
  sobre un `CONFIG_CUOTAS_PERIODICAS.IMPORTE` de 1000
- **THEN** el registro en `CONFIG_CUOTA_PER_RENOVA` queda con `IMPORTE_DESCUENTO` = 100

#### Scenario: Descuento vencido al inicio del período renovado no suma
- **WHEN** la configuración tiene un descuento `Importe` 19476 (01/01/2026–31/12/2026) y otro
  `Porcentaje` 18 (01/01/2027–31/12/2027), `CONFIG_CUOTAS_PERIODICAS.IMPORTE` es 129900 y la nueva
  `FECHA_ULTIMA_RENOVACION` queda en una fecha de 2027
- **THEN** `IMPORTE_DESCUENTO` = 23382 (solo el 18 %), no 42858

#### Scenario: Renovación sin descuentos fijos persiste importe de descuento en cero
- **WHEN** la configuración renovada no tiene filas en `DESCUENTOS_FIJOS_CUOTAS_PERIOD`, o ninguna
  incluye la nueva `FECHA_ULTIMA_RENOVACION`
- **THEN** el registro en `CONFIG_CUOTA_PER_RENOVA` queda con `IMPORTE_DESCUENTO` = 0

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
