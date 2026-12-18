# fechas-plan-individual Specification

## Purpose

Garantiza que los planes individuales (servicios adicionales por integrante, `CONFIG_CLIENTE_SERV_ADIC`)
agregados o editados desde el formulario `abm/generacion_servicios_sociales` queden siempre con fecha
de alta y de habilitación.

## Requirements

### Requirement: Fecha de alta por defecto al agregar un plan individual
Cuando `PROC_SET_CONFIG_CLI_SERV_ADIC` recibe `FECHA_ALTA` nula, el sistema SHALL grabar en
`CONFIG_CLIENTE_SERV_ADIC_TEMP` la fecha de alta que ya tuviera esa fila (misma `COD_CONFIGURACION`,
`COD_CLIENTE`, `ORDEN`, `ORDEN_DET_CFG`); si la fila no existe o no tiene fecha, SHALL usar la fecha
del día cuando el integrante ya existe en `CONFIG_CUOTA_PER_CLIENTES` (integrante existente) y la
`FECHA_INGRESO` del integrante en `CONFIG_CUOTA_PER_CLI_TEMP` cuando no existe (integrante nuevo).

#### Scenario: Plan individual a un integrante existente
- **WHEN** el operador selecciona en `GRILLAINTEGRANTES` un integrante ya guardado (ingreso 10/03/2026), elige PLAN_MESHADA1 en `GRILLAPLANES` y lo agrega (`AgregarSolicitante()`) el 17/12/2026, y luego guarda
- **THEN** la fila de `CONFIG_CLIENTE_SERV_ADIC` del plan queda con `FECHA_ALTA` = 17/12/2026

#### Scenario: Plan individual a un integrante nuevo
- **WHEN** el operador agrega un integrante nuevo con `FECHA_INGRESO` 01/12/2026, le agrega PLAN_MESHADA1 en la misma edición y guarda
- **THEN** la fila de `CONFIG_CLIENTE_SERV_ADIC` del plan queda con `FECHA_ALTA` = 01/12/2026

#### Scenario: Fecha de alta enviada explícitamente
- **WHEN** `PROC_SET_CONFIG_CLI_SERV_ADIC` recibe `FECHA_ALTA` con valor
- **THEN** se graba ese valor, sin aplicar ningún valor por defecto

### Requirement: Fecha de habilitación por defecto igual a la de alta
Cuando `PROC_SET_CONFIG_CLI_SERV_ADIC` recibe `FECHA_HABILITACION` nula, el sistema SHALL grabar la
fecha de habilitación que ya tuviera la fila en `CONFIG_CLIENTE_SERV_ADIC_TEMP`; si no la tiene, SHALL
usar la `FECHA_ALTA` resultante.

#### Scenario: Plan nuevo sin habilitación
- **WHEN** se agrega un plan individual sin `FECHA_HABILITACION` y su `FECHA_ALTA` resultante es 17/12/2026
- **THEN** la fila queda con `FECHA_HABILITACION` = 17/12/2026

### Requirement: Editar un plan individual conserva sus fechas
Al modificar el importe de un plan individual desde la grilla `GRILLASERVICIO` (`editarServicio()`),
el sistema SHALL conservar la `FECHA_ALTA`, `FECHA_HABILITACION`, `FECHA_BAJA` y
`FECHA_VENCIMIENTO_PLAN` que el plan ya tenía.

#### Scenario: Cambio de importe de un plan con fechas
- **WHEN** el operador cambia el importe de un plan con `FECHA_ALTA` y `FECHA_HABILITACION` 10/03/2026 y guarda
- **THEN** la fila de `CONFIG_CLIENTE_SERV_ADIC` conserva `FECHA_ALTA` y `FECHA_HABILITACION` 10/03/2026 y queda con el nuevo importe

### Requirement: Fechas del webservice tipadas como fecha
El webservice `PROC_SET_CONFIG_CLI_SERV_ADIC` y el SP homónimo SHALL recibir `FECHA_ALTA`,
`FECHA_BAJA`, `FECHA_HABILITACION` y `FECHA_VENCIMIENTO_PLAN` como fecha (`Date` / `DATE`, formato
`YYYY-MM-DD`); la fecha de baja y la de vencimiento SHALL grabarse tal cual llegan, sin valor por
defecto.

#### Scenario: Fecha de baja omitida
- **WHEN** se agrega o edita un plan sin `FECHA_BAJA`
- **THEN** la fila queda con `FECHA_BAJA` nula (el plan sigue activo)
