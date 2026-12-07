# adicional-integrante-plantilla Specification

## Purpose

Garantiza que un plan adicional por beneficiario agregado a una solicitud del CRM antes de
auditoría entre en la cotización y en el total de la solicitud, aunque el integrante ya tenga
cargada a la persona real y la configuración temporal todavía use el cliente plantilla.

## Requirements

### Requirement: El adicional se graba con el cliente del integrante en la configuración temporal
`PROC_INSERT_ADIC` SHALL grabar la fila de `CONFIG_CLIENTE_SERV_ADIC_TEMP` con el `COD_CLIENTE`
que tiene en `CONFIG_CUOTA_PER_CLI_TEMP` el integrante de la misma `COD_CONFIGURACION` y `ORDEN`
(`PORDEN`), sin importar el `PCOD_CLIENTE` recibido. Si no existe integrante para ese `ORDEN`, SHALL
usar el `PCOD_CLIENTE` recibido. `ORDEN_DET_CFG` SHALL ser el mayor `ORDEN_DET_CFG` de la
`COD_CONFIGURACION` en `CONFIG_CLIENTE_SERV_ADIC_TEMP` más 1 (único dentro de la solicitud, sin
importar el integrante ni el cliente).

#### Scenario: Titular con persona real cargada en Modificar contratos
- **WHEN** en `abm/modificarcontratos` la solicitud tiene el titular (`ORDEN = 0`) con
  `COD_CLIENTE` plantilla en `CONFIG_CUOTA_PER_CLI_TEMP` y la persona real en
  `PRE_CONFIG_CLIENTE`, y el usuario agrega un plan MESHADA con `btnGuardarPlanBenef` eligiendo al
  titular en `selBeneficiario`
- **THEN** la fila nueva de `CONFIG_CLIENTE_SERV_ADIC_TEMP` queda con `ORDEN = 0` y el
  `COD_CLIENTE` plantilla del titular, y después de `jkmtEvalConfig` su `IMPORTE` es el precio del
  plan y `CONFIG_CUOTAS_PER_TEMP.IMPORTE` lo incluye

#### Scenario: Integrante todavía genérico (alta en crm_paso2)
- **WHEN** en `abm/crm_paso2` se agrega un adicional a un integrante cuyo `COD_CLIENTE` es el mismo
  en `PRE_CONFIG_CLIENTE` y en `CONFIG_CUOTA_PER_CLI_TEMP`
- **THEN** el adicional se graba con ese mismo `COD_CLIENTE`, igual que antes del cambio

#### Scenario: Orden sin integrante en la configuración temporal
- **WHEN** se llama a `PROC_INSERT_ADIC` con un `PORDEN` que no existe en `CONFIG_CUOTA_PER_CLI_TEMP`
  para esa `COD_CONFIGURACION`
- **THEN** el adicional se graba con el `PCOD_CLIENTE` recibido

#### Scenario: Varios adicionales para el mismo integrante
- **WHEN** en una solicitud sin adicionales se agregan dos planes al mismo integrante, el primero
  enviando el cliente plantilla y el segundo el cliente real
- **THEN** ambas filas quedan con el mismo `COD_CLIENTE` plantilla y `ORDEN_DET_CFG` 1 y 2, sin
  violar la clave primaria de `CONFIG_CLIENTE_SERV_ADIC_TEMP`

#### Scenario: Adicionales de distintos integrantes
- **WHEN** en una solicitud sin adicionales se agrega un MESHADA al titular y después uno al cónyuge
- **THEN** quedan con `ORDEN_DET_CFG` 1 y 2 respectivamente (no 1 y 1)

### Requirement: Vendedor del adicional opcional
`PROC_INSERT_ADIC` SHALL aceptar llamadas sin `COD_VENDEDOR` (5 parámetros, como el webservice
`PROC_INSERT_ADIC`) y con `COD_VENDEDOR` (6 parámetros, como `ws_crm_agregar_plan_grupal_a_contrato`
y `crmAgregarPlanIndividual`). Si `COD_VENDEDOR` llega nulo u omitido, SHALL grabar el
`COD_VENDEDOR` de `CONFIG_CUOTAS_PER_TEMP` de la configuración.

#### Scenario: Llamada sin vendedor desde btnGuardarPlanBenef
- **WHEN** `btnGuardarPlanBenef` invoca el webservice `PROC_INSERT_ADIC` sin `COD_VENDEDOR`
- **THEN** la llamada no falla por cantidad de parámetros y la fila queda con el
  `COD_VENDEDOR` de `CONFIG_CUOTAS_PER_TEMP`

#### Scenario: Llamada con vendedor informado
- **WHEN** `crmAgregarPlanIndividual` envía `COD_VENDEDOR` con valor
- **THEN** la fila queda con ese `COD_VENDEDOR`

### Requirement: El adicional se muestra con el nombre de la persona del integrante
`PROC_GET_CLI_PLAN_CON_BENF_TEMP` SHALL devolver en `CLIENTE` el apellido y nombre cargados en
`PRE_CONFIG_CLIENTE` para la misma `COD_CONFIGURACION` y `ORDEN` cuando existan; si no hay nombre
cargado, SHALL devolver el nombre de `CLIENTES` y, en último caso, la categoría y edad (como hoy).
Las columnas de salida no cambian.

#### Scenario: Grilla de planes por beneficiario en Modificar contratos
- **WHEN** el titular tiene la persona real en `PRE_CONFIG_CLIENTE` y un adicional grabado con el
  cliente plantilla
- **THEN** `GRILLA_PLANES_BENEFICIARIOS` muestra el adicional con el apellido y nombre de la persona
  real, no "Cliente Nacido en ..."

#### Scenario: Integrante sin persona cargada
- **WHEN** el integrante en `PRE_CONFIG_CLIENTE` no tiene nombre ni apellido cargados
- **THEN** `CLIENTE` muestra el nombre de `CLIENTES` del `COD_CLIENTE` del adicional

### Requirement: Los adicionales del integrante se encuentran aunque la pantalla envíe la persona real
`PROC_GET_ADIC_IND` SHALL devolver los adicionales de `CONFIG_CLIENTE_SERV_ADIC_TEMP` del
(`PCOD_CONFIGURACION`, `PCOD_CLIENTE`, `PORDEN`) recibido. Si no hay ninguno, SHALL devolver los del
`COD_CLIENTE` que tiene en `CONFIG_CUOTA_PER_CLI_TEMP` el integrante de ese `PORDEN`. Firma y
columnas de salida sin cambios.

#### Scenario: Matriz de planes individuales en Modificar contratos
- **WHEN** en `abm/modificarcontratos` el integrante tiene la persona real en la grilla y el cliente
  plantilla en `CONFIG_CUOTA_PER_CLI_TEMP`, y el usuario tilda un plan individual
- **THEN** después del refresco (`verificarPlanIndividual` → `ws_crm_verificar_plan_individual`) el
  checkbox queda tildado con su importe y fecha de habilitación

#### Scenario: Cliente recibido con adicionales propios
- **WHEN** se llama con un `PCOD_CLIENTE` que ya tiene adicionales para ese `PORDEN`
- **THEN** devuelve exactamente esos adicionales, igual que antes del cambio

### Requirement: Destildar un adicional lo elimina aunque la pantalla envíe la persona real
`PROC_DELETE_ADIC_IND` SHALL eliminar la fila de `CONFIG_CLIENTE_SERV_ADIC_TEMP` con
`ORDEN_DET_CFG = PORDEN` del (`PCOD_CONFIGURACION`, `PCOD_CLIENTE`) recibido y renumerar los
`ORDEN_DET_CFG` restantes de ese cliente. Si esa fila no existe, SHALL ubicar el `ORDEN` del
integrante en `PRE_CONFIG_CLIENTE` por (`PCOD_CONFIGURACION`, `PCOD_CLIENTE`) y hacer el borrado y la
renumeración con el `COD_CLIENTE` de `CONFIG_CUOTA_PER_CLI_TEMP` para ese orden. Firma sin cambios.
Al borrar el adicional SHALL borrar sus beneficiarios de `CONFIG_CUOTA_PER_BENEF_TEMP`
(`ORDEN_CONFCLISERVADIC = PORDEN` y `ORDEN_CONFCUOPERCLI` = `ORDEN` de la fila borrada), y al
renumerar SHALL pasar los beneficiarios de cada adicional restante al número nuevo, filtrando por
el `ORDEN` de esa fila. Los beneficiarios de otros integrantes SHALL quedar sin cambios.

#### Scenario: Destildar en la matriz de Modificar contratos
- **WHEN** en `abm/modificarcontratos` el usuario destilda un plan individual de un integrante cuya
  grilla muestra la persona real y cuyo adicional está grabado con el cliente plantilla
- **THEN** se elimina solo esa fila, los planes restantes del integrante quedan con `ORDEN_DET_CFG`
  1..n y `#montocotizacion` vuelve a calcularse sin el plan

#### Scenario: Cliente recibido que ya coincide
- **WHEN** se llama con el `PCOD_CLIENTE` con el que está grabada la fila
- **THEN** se elimina y renumera igual que antes del cambio

#### Scenario: Quitar un plan con beneficiarios
- **WHEN** el titular (`ORDEN` 1) tiene un MESHADA con `ORDEN_DET_CFG` 1 y dos beneficiarios en
  `CONFIG_CUOTA_PER_BENEF_TEMP` (`ORDEN_CONFCUOPERCLI` 1, `ORDEN_CONFCLISERVADIC` 1) y se quita ese plan
- **THEN** se eliminan el adicional y sus dos beneficiarios

#### Scenario: Beneficiario de otro integrante con el mismo número
- **WHEN** el titular (`ORDEN` 1) y el cónyuge (`ORDEN` 2) tienen cada uno un adicional con
  `ORDEN_DET_CFG` 1 y un beneficiario, y se quita el del titular
- **THEN** se elimina solo el beneficiario del titular; el del cónyuge (`ORDEN_CONFCUOPERCLI` 2)
  sigue enganchado a su adicional

#### Scenario: La renumeración arrastra a los beneficiarios
- **WHEN** el titular tiene adicionales con `ORDEN_DET_CFG` 1, 2 y 3, cada uno con un beneficiario,
  el cónyuge tiene un beneficiario con `ORDEN_CONFCLISERVADIC` 2, y se quita el 1 del titular
- **THEN** los adicionales del titular quedan 1 y 2, cada beneficiario del titular sigue con su
  adicional (`ORDEN_CONFCLISERVADIC` 1 y 2) y el beneficiario del cónyuge no cambia
