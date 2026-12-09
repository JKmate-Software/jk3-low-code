# plan-integrante-agregado Specification

## Purpose

Define qué plan recibe un integrante agregado a una solicitud pre-auditoría después de la venta
inicial (por ejemplo, una mascota PLENIPET agregada en Modificar contratos), para que se cotice con
el mismo plan que le correspondería si se hubiera cargado en la venta inicial.

## Requirements

### Requirement: Plan por categoría del integrante agregado
Cuando `PROC_SYNC_PRE_CONFIG_CUOTAS` da de alta en `CONFIG_CUOTA_PER_CLI_TEMP` un integrante de
`PRE_CONFIG_CLIENTE` que todavía no tiene fila para su `ORDEN` (y no está de baja), el sistema SHALL
grabarlo con uno de los `COD_PLAN_SERVICIO_SOCIAL` asignados a su `COD_CATEGORIA_AFILIADO` en
`PLAN_SERV_SOC_CAT_AFILIADO`, eligiendo en este orden:
1. un plan vigente: la fecha actual está entre `FECHA_VIGENCIA_DESDE` y `FECHA_VIGENCIA_HASTA` de
   `PLAN_SERVICIOS_SOCIALES` (nulas: 2001-01-01 y 2070-01-01), el mismo criterio de `VIGENTE` que
   `PROC_GET_PLANES_SERV_COMPAT_CAT`;
2. si ninguno de los asignados está vigente, uno de ellos igual (como `PROC_INSERT_PRE_CONFIG` en la
   venta inicial, que no mira la vigencia).
Entre varios planes del mismo grupo, el de menor `COD_PLAN_SERVICIO_SOCIAL`.

#### Scenario: Mascota PLENIPET agregada en Modificar contratos
- **WHEN** en `abm/modificarcontratos` se agrega a una solicitud pre-auditoría un integrante de
  categoría PLENIPET (524 en Plenitud) con `BTNGUARDAR_CLICK` y `sincronizarContrato` ejecuta
  `ws_crm_sincronizar_preconfig_temporales`
- **THEN** la fila nueva de `CONFIG_CUOTA_PER_CLI_TEMP` para ese `ORDEN` queda con
  `COD_PLAN_SERVICIO` 201 (PLENIPET) y no con el plan del titular

#### Scenario: Categoría con un plan vigente y otro vencido
- **WHEN** la categoría del integrante agregado tiene en `PLAN_SERV_SOC_CAT_AFILIADO` el plan M1
  (vigente) y el plan M2 (vencido), aunque M2 tenga menor código
- **THEN** la fila nueva de `CONFIG_CUOTA_PER_CLI_TEMP` queda con M1

#### Scenario: Categoría con todos sus planes vencidos
- **WHEN** la categoría del integrante agregado solo tiene planes vencidos en
  `PLAN_SERV_SOC_CAT_AFILIADO` (en Plenitud: 520 MASCOTA 1 -> 81 y 523 MASCOTA 2 -> 82, con
  `FECHA_VIGENCIA_HASTA` 1900-01-01; en DESARROLLO: 45 MASCOTA -> 26)
- **THEN** la fila nueva queda con el plan asignado a la categoría (81, 82 o 26), no con el plan del
  titular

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

### Requirement: Plan visible en la grilla de integrantes
Cuando `PROC_SYNC_PRE_CONFIG_CUOTAS` da de alta un integrante nuevo en `CONFIG_CUOTA_PER_CLI_TEMP`,
el sistema SHALL grabar el mismo plan en `PRE_CONFIG_CLIENTE.COD_PLAN_SERVICIO` de ese
`COD_CONFIGURACION` y `ORDEN` si ese campo está vacío, para que `GRILLABENEFICIARIOS` de
`abm/modificarcontratos` (que lo lee con `PROC_GET_PRE_CONFIG_CLIENTE`) muestre el plan, como para
un integrante cargado en la venta inicial. Si el campo ya tiene un plan, no lo cambia.

#### Scenario: Mascota agregada visible en la grilla
- **WHEN** en `abm/modificarcontratos` se agrega a una solicitud pre-auditoría una mascota PLENIPET
  (524 en Plenitud) y se guarda
- **THEN** su fila de `PRE_CONFIG_CLIENTE` queda con `COD_PLAN_SERVICIO` 201 y, después del
  refresco, `GRILLABENEFICIARIOS` muestra PLENIPET como plan principal de ese integrante

#### Scenario: Persona agregada visible en la grilla
- **WHEN** se agrega a una solicitud pre-auditoría un integrante de una categoría sin plan asignado
  (por ejemplo, un hijo)
- **THEN** su fila de `PRE_CONFIG_CLIENTE` queda con el plan del integrante de `ORDEN` más bajo y la
  grilla lo muestra

#### Scenario: Plan ya cargado en PRE_CONFIG_CLIENTE
- **WHEN** el integrante nuevo ya tiene `PRE_CONFIG_CLIENTE.COD_PLAN_SERVICIO` informado
- **THEN** ese valor no cambia

### Requirement: Integrantes existentes y bajas sin cambios
`PROC_SYNC_PRE_CONFIG_CUOTAS` SHALL mantener sin cambios el plan de los integrantes que ya tienen
fila en `CONFIG_CUOTA_PER_CLI_TEMP`, el tratamiento de las bajas, las fechas de ingreso y
habilitación, el vendedor, las observaciones (`AGG EXPRESS`) y `PRE_CONFIG_CLIENTE`, salvo completar
el plan vacío del integrante que da de alta (requirement "Plan visible en la grilla de
integrantes"). No completa el plan vacío de integrantes que ya tenían fila en
`CONFIG_CUOTA_PER_CLI_TEMP`.

#### Scenario: Sincronización sin integrantes nuevos
- **WHEN** se ejecuta `ws_crm_sincronizar_preconfig_temporales` sobre una solicitud cuyos integrantes
  ya tienen todos fila en `CONFIG_CUOTA_PER_CLI_TEMP` (por ejemplo, desde `btnCotizar` de
  `abm/crm_paso2` después del alta)
- **THEN** ninguna fila de `CONFIG_CUOTA_PER_CLI_TEMP` cambia de plan ni de importe

#### Scenario: Baja de un integrante
- **WHEN** se da de baja un integrante y se sincroniza la solicitud
- **THEN** su fila se borra (integrante no existente) o queda con `FECHA_SALIDA` y motivo de salida
  (integrante existente), igual que antes del cambio
