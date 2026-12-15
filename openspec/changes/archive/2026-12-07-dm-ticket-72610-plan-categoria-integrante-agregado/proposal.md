**Ticket JKmate:** #72610 -- Error en CRM (Protección Plenitud: mascota PLENIPET agregada en Modificar contratos se cobra como humano)

## Why

Al validar en testing el change `dm-ticket-72610-adicional-cliente-plantilla` (Meshada/PDF), el
cliente observó que una mascota PLENIPET agregada a una solicitud desde Modificar contratos
(`abm/modificarcontratos`) se cobra como un integrante humano: queda con el plan del titular en vez
del plan PLENIPET, que sí toma cuando se carga en la venta inicial. El integrante nuevo lo da de alta
`PROC_SYNC_PRE_CONFIG_CUOTAS` con el primer plan que encuentra en `CONFIG_CUOTA_PER_CLI_TEMP`, sin
mirar la categoría; el alta (`PROC_INSERT_PRE_CONFIG`) en cambio toma el plan de la categoría en
`PLAN_SERV_SOC_CAT_AFILIADO` (Plenitud: categoría 524 PLENIPET -> plan 201). Caso del cliente en
plenitud-test: solicitud 727803. En plenitud-prod hay 5 solicitudes con 9 mascotas PLENIPET en el
plan del titular (732257, 727281, 726980, 682102, 669396), ninguna confirmada por auditoría.

## What Changes

- `PROC_SYNC_PRE_CONFIG_CUOTAS` (misma firma): al insertar un integrante nuevo en
  `CONFIG_CUOTA_PER_CLI_TEMP`, usa un plan de su `COD_CATEGORIA_AFILIADO` en
  `PLAN_SERV_SOC_CAT_AFILIADO`, prefiriendo uno vigente si la categoría tiene varios (sin descartar
  los vencidos: MASCOTA 1 y 2 de Plenitud figuran vencidos); si la categoría no tiene plan asignado,
  usa el plan por defecto como hasta ahora.
- `PROC_SYNC_PRE_CONFIG_CUOTAS`: el plan por defecto se toma del primer integrante **por `ORDEN`**
  (hoy `FIRST 1` sin orden, que puede devolver cualquier fila).
- `PROC_SYNC_PRE_CONFIG_CUOTAS`: al dar de alta el integrante nuevo (mascota o persona), también
  graba ese plan en `PRE_CONFIG_CLIENTE.COD_PLAN_SERVICIO` de su `ORDEN` si está vacío, para que se
  vea en `GRILLABENEFICIARIOS` (que lo lee con `getDatosClientesCrmXConfig` ->
  `PROC_GET_PRE_CONFIG_CLIENTE`), como ya pasa con los integrantes cargados en la venta inicial.
  Hallado al validar en plenitud-test: en la 727803 las mascotas agregadas (órdenes 4 y 5) quedaban
  sin plan en la grilla; en la 727805 (alta) la mascota muestra PLENIPET.
- Sin cambios de JS, eventos, controles ni webservices.
- Fuera de alcance: la categoría 532 MASCOTA (sin plan asignado en Plenitud; mantiene el
  comportamiento actual), los planes adicionales incluidos del producto (`PRODUCTOS_PLAN_ADI_IND`
  con `PRE_INCLUIDO = 1`) para integrantes agregados, la corrección de las solicitudes ya cargadas
  (la 669396, única no archivada, se revisa a mano con el cliente; tampoco se completa el plan vacío
  de integrantes agregados antes del cambio, como el orden 4 de la 727803), y el combo de plan vacío
  del titular en `GRILLABENEFICIARIOS` (`generarSelectPlanes` pide a `ws_crm_obtener_planes` solo
  los planes no vigentes, `VIGENTE = 0`, cuando el titular es un cliente existente).

## Capabilities

### New Capabilities
- `modificarcontratos/plan-integrante-agregado`: qué plan recibe un integrante agregado a una
  solicitud pre-auditoría (Modificar contratos y demás formularios que sincronizan la solicitud),
  para que coincida con el que recibiría en la venta inicial.

### Modified Capabilities
(ninguna)

## Impact

- **Formularios/código**: ningún archivo de formulario cambia. Comportamiento afectado en
  `JK3-ADA/Forms/100841137-modificarcontratos` (`BTNGUARDAR_CLICK` -> `sincronizarContrato` en
  `FORM_SCRIPTS` -> ws `ws_crm_sincronizar_preconfig_temporales`).
- **Tools MCP**: ninguna (sin cambios de estructura).
- **BD** (script en `db-scripts/100841137-modificarcontratos/pendientes/`, con rollback previo):
  - `PROC_SYNC_PRE_CONFIG_CUOTAS`: lógica interna, misma firma
    (`pendientes/dm-ticket-72610-proc-sync-plan-categoria.sql`, ya aplicado en DESARROLLO, y
    `pendientes/dm-ticket-72610-proc-sync-plan-pre-config-cliente.sql`, que agrega la grabación del
    plan en `PRE_CONFIG_CLIENTE`).
  - Sin cambios de esquema. El SP pasa a escribir `PRE_CONFIG_CLIENTE.COD_PLAN_SERVICIO` (solo si
    está vacío, solo para el integrante que da de alta); la tabla no tiene triggers.
  - Otros SPs leen `PRE_CONFIG_CLIENTE.COD_PLAN_SERVICIO` (por ejemplo `PROC_GET_PRE_CONFIG_CLIENTE`,
    `PROC_GET_CLI_PLAN_CON_BENF_TEMP`, los `PROC_CAMBIAR_PLAN_*_TMP_SS` del CRM): para el integrante
    agregado van a encontrar el plan, como para uno cargado en la venta inicial.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Consumidores (`JKMT_DONDE_SE_USA`)** de `PROC_SYNC_PRE_CONFIG_CUOTAS`, todos vía el ws
  `ws_crm_sincronizar_preconfig_temporales` (riesgo MEDIO: misma firma, cambia el plan con que se
  inserta un integrante nuevo cuyo `COD_CATEGORIA_AFILIADO` tiene plan en
  `PLAN_SERV_SOC_CAT_AFILIADO`):
  - `abm/modificarcontratos` (MEDIO): `FORM_SCRIPTS` (`sincronizarContrato`), caso del ticket.
  - `abm/crm_paso2` (MEDIO): `BTNCOTIZAR_CLICK` (`btnCotizar`) y `FORM_SCRIPTS`.
  - `abm/crm_cotizar_ss` (MEDIO): `FORM_SCRIPTS`.
  - `abm/sf_paso1` (MEDIO): `FORM_SCRIPTS`.
  - `abm/vss_paso2` (MEDIO): `FORM_SCRIPTS`.
  En el alta, `PROC_INSERT_PRE_CONFIG` borra y recrea las filas de `CONFIG_CUOTA_PER_CLI_TEMP` con el
  plan por categoría antes de sincronizar, así que la sincronización no encuentra integrantes nuevos:
  no se espera cambio de resultado en esos flujos.
