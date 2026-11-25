# edicion-integrantes-afiliacion Specification

## Purpose

Define cómo se editan los integrantes de una afiliación en Generación de Servicios Sociales (111161007): importe, fecha de habilitación, ubicación de los botones de la grilla y recálculo de totales.

## Requirements

### Requirement: Importe del integrante siempre editable en Futuro
Con `PRJ_FUTURO`, `txtImporte` del modal `modal_solicitud` SHALL estar habilitado al agregar o editar un integrante, sin importar el estado de `chkPrecioFijo`. El sistema MUST NOT tildar `chkPrecioFijo` por su cuenta. Sin `PRJ_FUTURO`, el comportamiento actual no cambia.

#### Scenario: Futuro sin Precio fijo
- **WHEN** con `PRJ_FUTURO` el usuario abre el modal para agregar o editar un integrante con `chkPrecioFijo` sin tildar
- **THEN** `txtImporte` está habilitado y `chkPrecioFijo` sigue sin tildar

#### Scenario: Futuro destilda Precio fijo
- **WHEN** con `PRJ_FUTURO` el usuario destilda `chkPrecioFijo`
- **THEN** `txtImporte` sigue habilitado

#### Scenario: Importe sin Precio fijo se recalcula
- **WHEN** con `PRJ_FUTURO` el usuario cambia el importe sin tildar `chkPrecioFijo` y después se ejecuta `JKMT_EVAL_CONFIG`
- **THEN** el importe del integrante se reemplaza por el calculado por el plan, sin aviso (`PRECIO_FIJO` = 0)

#### Scenario: Otro cliente
- **WHEN** sin `PRJ_FUTURO` el usuario abre el modal con `chkPrecioFijo` sin tildar
- **THEN** `txtImporte` está deshabilitado, como hasta ahora

### Requirement: Fecha de habilitación cargada a mano se conserva
Cuando el usuario cambia `ucFechaFechaHabilitacion` en el modal y acepta, el sistema SHALL marcar el integrante en `CONFIG_CUOTA_PER_CLI_TEMP.FECHA_HAB_MANUAL = 1`. `PROC_GUARDAR_TMP_CONF_TEMP` MUST NOT recalcular `FECHA_HABILITACION` de un integrante marcado. Aplica a todos los clientes.

#### Scenario: Alta con ingreso hoy y plan con regla de habilitación
- **WHEN** el usuario agrega un integrante con fecha de ingreso de hoy y un plan con `COD_EXPRESION_HABILITACION`, cambia la fecha de habilitación y luego presiona Actualizar y Generar Certificado
- **THEN** la fecha de habilitación guardada en `CONFIG_CUOTA_PER_CLIENTES` es la que cargó el usuario

#### Scenario: Edición de un integrante existente
- **WHEN** el usuario edita un integrante, cambia la fecha de habilitación y genera el certificado
- **THEN** la fecha guardada es la que cargó el usuario

#### Scenario: Fecha sin tocar
- **WHEN** el usuario acepta el modal sin modificar la fecha de habilitación que traía
- **THEN** `FECHA_HAB_MANUAL` no se marca y la fecha se sigue calculando como hasta ahora

#### Scenario: Otros formularios
- **WHEN** `abm/modificarcontratos`, `abm/crm_cotizar_ss` o `abm/crm_paso2` ejecutan `JKMT_EVAL_CONFIG`
- **THEN** la fecha de habilitación se calcula igual que antes, porque esos formularios no marcan `FECHA_HAB_MANUAL`

#### Scenario: Falla la marca
- **WHEN** `PROC_SET_FECHA_HAB_MANUAL_TEMP` devuelve `RESULTADO` distinto de 1 o no responde
- **THEN** se muestra un `BSAlert` avisando que la fecha de habilitación puede ser recalculada

### Requirement: Botones de la grilla de integrantes arriba
En la pestaña Integrantes, los botones borrar (`CONTROL_FORM_111122476`), editar (`CONTROL_FORM_111122477`) y agregar (`CONTROL_FORM_111121730`) SHALL ubicarse antes de `GRILLAINTEGRANTES`, para todos los clientes.

#### Scenario: Orden en pantalla
- **WHEN** el usuario abre la pestaña Integrantes
- **THEN** los tres botones se ven arriba de `GRILLAINTEGRANTES`, y la grilla y el check de responsable de pago debajo

### Requirement: Totales recalculados al modificar integrantes en Futuro
Con `PRJ_FUTURO`, después de aceptar un integrante (alta o edición) y después de borrarlo con éxito, el sistema SHALL ejecutar el mismo recálculo que el botón Actualizar. Ese recálculo refresca `Label21` (Total), `txtDescuentosAplicados` y `txtTotalConDescuentos`, y MUST mostrar las alertas de validación del plan igual que Actualizar.

#### Scenario: Alta de integrante
- **WHEN** con `PRJ_FUTURO` el usuario acepta un integrante nuevo
- **THEN** la grilla y los tres totales se actualizan sin presionar Actualizar

#### Scenario: Borrado de integrante
- **WHEN** con `PRJ_FUTURO` el usuario confirma el borrado y `PROC_BORRAR_CONFIG_CLI` termina bien
- **THEN** los totales se recalculan

#### Scenario: Validación del plan falla
- **WHEN** el recálculo devuelve `MENSAJE_ERROR` con alertas de validación
- **THEN** se muestra el `BSAlert` con esas alertas y los totales quedan con el último cálculo

#### Scenario: Otro cliente
- **WHEN** sin `PRJ_FUTURO` el usuario agrega o borra un integrante
- **THEN** los totales solo se actualizan con el botón Actualizar
