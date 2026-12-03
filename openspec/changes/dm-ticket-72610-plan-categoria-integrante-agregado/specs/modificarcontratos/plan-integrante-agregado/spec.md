## Purpose

Define qué plan recibe un integrante agregado a una solicitud pre-auditoría después de la venta
inicial (por ejemplo, una mascota PLENIPET agregada en Modificar contratos), para que se cotice con
el mismo plan que le correspondería si se hubiera cargado en la venta inicial.

## ADDED Requirements

### Requirement: Plan por categoría del integrante agregado
Cuando `PROC_SYNC_PRE_CONFIG_CUOTAS` da de alta en `CONFIG_CUOTA_PER_CLI_TEMP` un integrante de
`PRE_CONFIG_CLIENTE` que todavía no tiene fila para su `ORDEN` (y no está de baja), el sistema SHALL
grabarlo con el `COD_PLAN_SERVICIO_SOCIAL` asignado a su `COD_CATEGORIA_AFILIADO` en
`PLAN_SERV_SOC_CAT_AFILIADO`, con el mismo criterio que usa `PROC_INSERT_PRE_CONFIG` en la venta
inicial.

#### Scenario: Mascota PLENIPET agregada en Modificar contratos
- **WHEN** en `abm/modificarcontratos` se agrega a una solicitud pre-auditoría un integrante de
  categoría PLENIPET (524 en Plenitud) con `BTNGUARDAR_CLICK` y `sincronizarContrato` ejecuta
  `ws_crm_sincronizar_preconfig_temporales`
- **THEN** la fila nueva de `CONFIG_CUOTA_PER_CLI_TEMP` para ese `ORDEN` queda con
  `COD_PLAN_SERVICIO` 201 (PLENIPET) y no con el plan del titular

#### Scenario: Recotización con el plan de la categoría
- **WHEN** después de agregar el integrante de categoría con plan asignado se recalcula la
  solicitud (`jkmtEvalConfig` / `JKMT_EVAL_CONFIG`)
- **THEN** el importe del integrante es el que corresponde a su plan de categoría (el mismo que
  tendría ese integrante cargado en la venta inicial) y el total de la solicitud lo refleja

### Requirement: Plan por defecto cuando la categoría no tiene plan asignado
Si la `COD_CATEGORIA_AFILIADO` del integrante nuevo no tiene plan en `PLAN_SERV_SOC_CAT_AFILIADO`, el
sistema SHALL grabarlo con el `COD_PLAN_SERVICIO` del integrante de menor `ORDEN` de la solicitud en
`CONFIG_CUOTA_PER_CLI_TEMP`.

#### Scenario: Integrante humano agregado
- **WHEN** se agrega a una solicitud pre-auditoría un integrante de una categoría sin plan asignado
  (por ejemplo, un hijo o cónyuge)
- **THEN** la fila nueva de `CONFIG_CUOTA_PER_CLI_TEMP` queda con el `COD_PLAN_SERVICIO` del
  integrante de `ORDEN` más bajo (el titular), como antes del cambio

#### Scenario: Categoría MASCOTA sin plan asignado
- **WHEN** en Plenitud se agrega un integrante de categoría 532 MASCOTA, que no tiene fila en
  `PLAN_SERV_SOC_CAT_AFILIADO`
- **THEN** la fila nueva queda con el plan del integrante de `ORDEN` más bajo (comportamiento
  actual, sin cambios)

### Requirement: Integrantes existentes y bajas sin cambios
`PROC_SYNC_PRE_CONFIG_CUOTAS` SHALL mantener sin cambios el plan de los integrantes que ya tienen
fila en `CONFIG_CUOTA_PER_CLI_TEMP`, el tratamiento de las bajas, las fechas de ingreso y
habilitación, el vendedor, las observaciones (`AGG EXPRESS`) y `PRE_CONFIG_CLIENTE`.

#### Scenario: Sincronización sin integrantes nuevos
- **WHEN** se ejecuta `ws_crm_sincronizar_preconfig_temporales` sobre una solicitud cuyos integrantes
  ya tienen todos fila en `CONFIG_CUOTA_PER_CLI_TEMP` (por ejemplo, desde `btnCotizar` de
  `abm/crm_paso2` después del alta)
- **THEN** ninguna fila de `CONFIG_CUOTA_PER_CLI_TEMP` cambia de plan ni de importe

#### Scenario: Baja de un integrante
- **WHEN** se da de baja un integrante y se sincroniza la solicitud
- **THEN** su fila se borra (integrante no existente) o queda con `FECHA_SALIDA` y motivo de salida
  (integrante existente), igual que antes del cambio
