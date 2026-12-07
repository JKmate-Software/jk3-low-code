**Ticket JKmate:** #72610 -- Error en CRM (Protección Plenitud: el total de la solicitud no se recalcula al agregar Meshada/PDF)

## Why

En `abm/modificarcontratos`, al editar una solicitud del CRM antes de auditoría y agregarle un
adicional (Meshada, PDF u otro plan con beneficiario) desde el modal de planes por beneficiario
(`btnGuardarPlanBenef`), el adicional se guarda pero queda con importe 0 y el total de la solicitud
no cambia. El selector `selBeneficiario` devuelve el `COD_CLIENTE` de `PRE_CONFIG_CLIENTE`, que ya es
la persona real, mientras que `CONFIG_CUOTA_PER_CLI_TEMP` conserva el cliente plantilla
("Cliente Nacido en 1985") hasta que auditoría confirma la venta (`PROC_CONFIR_VENTA_PRE_CONFIG` →
`PROC_ACT_CLIENTES_PRE_CONFIG`). Como `PRV_LLENAR_TEMPV_COT_PLENITUD` y `TOTAL_IMPORTE_CONFIG_TEMP`
unen el adicional con el integrante por `COD_CLIENTE` + `ORDEN`, el adicional queda fuera de la
cotización. En Plenitud producción hay ~20 solicitudes de 2026 afectadas.

## What Changes

- `PROC_INSERT_ADIC` (partiendo de la versión vigente en **Plenitud prod**, no la de DESARROLLO;
  revisión 2026-12-07) resuelve el `COD_CLIENTE` del adicional desde `CONFIG_CUOTA_PER_CLI_TEMP` por
  (`COD_CONFIGURACION`, `ORDEN`); si no hay integrante para ese orden, usa el `PCOD_CLIENTE` recibido
  (como hoy). `ORDEN_DET_CFG` se sigue numerando **por solicitud** (mayor de la configuración + 1,
  como en prod), para que los beneficiarios de `CONFIG_CUOTA_PER_BENEF_TEMP`, que se enganchan por
  ese número, no se mezclen entre integrantes.
- `PROC_INSERT_ADIC`: el parámetro `COD_VENDEDOR` pasa a tener `DEFAULT NULL`; si llega nulo, se toma
  de `CONFIG_CUOTAS_PER_TEMP.COD_VENDEDOR` (comportamiento de producción). Así el webservice
  `PROC_INSERT_ADIC` (5 parámetros, sin `COD_VENDEDOR`) vuelve a funcionar en DESARROLLO y no se
  rompe al llevar el SP a Plenitud.
- `PROC_GET_CLI_PLAN_CON_BENF_TEMP`: el nombre que muestra (`CLIENTE`) sale de `PRE_CONFIG_CLIENTE`
  por `ORDEN` cuando la persona ya está cargada, para que el adicional siga mostrando a la persona
  real aunque quede grabado con el cliente plantilla. Misma firma.
- `PROC_GET_ADIC_IND`: si no hay adicionales para (config, cliente, orden) recibidos, usa el
  `COD_CLIENTE` del integrante en `CONFIG_CUOTA_PER_CLI_TEMP` por (config, `PORDEN`), para que la
  matriz de planes individuales siga mostrando tildado el adicional.
- `PROC_DELETE_ADIC_IND`: si no hay fila para (config, cliente, `ORDEN_DET_CFG`) recibidos, resuelve
  el integrante por `PRE_CONFIG_CLIENTE` (cliente recibido → `ORDEN`) y borra y renumera con el
  `COD_CLIENTE` de `CONFIG_CUOTA_PER_CLI_TEMP` para ese orden, para que destildar funcione. Parte de
  la versión de Plenitud prod: conserva el borrado de los beneficiarios del adicional en
  `CONFIG_CUOTA_PER_BENEF_TEMP` y el arrastre de la renumeración a `ORDEN_CONFCLISERVADIC`, filtrando
  ambos también por el integrante (`ORDEN_CONFCUOPERCLI` = `ORDEN` de la fila del adicional).
- Sin cambios de JS ni de webservices.

## Capabilities

### New Capabilities
- `modificarcontratos/adicional-integrante-plantilla`: cómo se graba y se muestra un plan adicional
  por beneficiario agregado a una solicitud pre-auditoría, para que entre en el total aunque el
  integrante ya tenga cargada a la persona real.

### Modified Capabilities
- `crm_cotizacion_adicionales/planes-individuales-cotizacion`: el `ORDEN_PLAN` (`ORDEN_DET_CFG`) de
  cada plan individual pasa a ser único dentro de la solicitud (ya no arranca en 1 por integrante).
  Delta spec en `specs/crm_cotizacion_adicionales/planes-individuales-cotizacion/spec.md`, que
  además registra que quitar un plan borra sus beneficiarios.

## Impact

- **Formularios/código**: ningún archivo de formulario cambia. Comportamiento afectado en
  `JK3-ADA/Forms/100841137-modificarcontratos` (modal `btnGuardarPlanBenef`, matriz de planes individuales `clickPlanAdicInd`/`verificarPlanIndividual` y grilla
  `GRILLA_PLANES_BENEFICIARIOS`) y, sin cambio visible, en `JK3-ADA/Forms/1002011660-crm_paso2`.
- **Tools MCP**: ninguna (sin cambios de estructura).
- **BD** (scripts en `db-scripts/100841137-modificarcontratos/pendientes/`, con rollback previo):
  - `PROC_INSERT_ADIC`: lógica interna + `DEFAULT NULL` en `COD_VENDEDOR` (firma compatible con la
    de Plenitud, 5 parámetros). Base: versión de Plenitud prod; numeración por solicitud (en
    DESARROLLO pasa de por cliente a por solicitud).
  - `PROC_GET_CLI_PLAN_CON_BENF_TEMP`: lógica interna del campo `CLIENTE` (misma firma).
  - `PROC_GET_ADIC_IND`: lógica interna, resolución del cliente sin filas (misma firma).
  - `PROC_DELETE_ADIC_IND`: lógica interna, resolución del cliente sin filas (misma firma). Base:
    versión de Plenitud prod, con borrado y renumeración de beneficiarios filtrados por integrante.
  - Rollbacks de `PROC_INSERT_ADIC`, `PROC_DELETE_ADIC_IND` y `PROC_GET_ADIC_IND` sacados de
    plenitud-prod (los de DESARROLLO no coinciden con prod).
  - Tablas: `CONFIG_CUOTA_PER_BENEF_TEMP` (beneficiarios de cada adicional), que
    `PROC_GUARDAR_CUOPER_DE_TEMPO` copia entera al contrato definitivo al confirmar la venta.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `PROC_INSERT_ADIC` (riesgo MEDIO: misma firma, el parámetro nuevo opcional no obliga a cambiar
    llamadas; cambia el `COD_CLIENTE` grabado cuando el integrante ya tiene persona real):
    - `abm/modificarcontratos` (MEDIO): `btnGuardarPlanBenef` vía ws `PROC_INSERT_ADIC` (caso del
      ticket) y `FORM_SCRIPTS` vía `ws_crm_agregar_plan_grupal_a_contrato` (matriz de checkboxes).
    - `abm/crm_paso2` (MEDIO): `btnGuardarPlanBenef` vía ws `PROC_INSERT_ADIC` y `FORM_SCRIPTS` vía
      `ws_crm_agregar_plan_grupal_a_contrato`; en el alta el cliente enviado ya coincide.
    - `abm/sf_paso2`, `abm/crm_declaracion_de_salud` (MEDIO): `ws_crm_agregar_plan_grupal_a_contrato`
      con el cliente de `CONFIG_CUOTA_PER_CLI_TEMP`; sin cambio de resultado.
    - `abm/crm_cotizacion_adicionales` (MEDIO): `crmAgregarPlanIndividual`, cliente de
      `CONFIG_CUOTA_PER_CLI_TEMP`; mismo cliente, pero en DESARROLLO el `ORDEN_PLAN` deja de
      arrancar en 1 por integrante (el formulario usa el `ORDEN_PLAN` que devuelve el webservice).
  - `PROC_GET_CLI_PLAN_CON_BENF_TEMP` (riesgo MEDIO: misma firma, cambia el texto de `CLIENTE`):
    `abm/modificarcontratos` y `abm/crm_paso2` (`FORM_SCRIPTS`).
  - `PROC_GET_ADIC_IND` (riesgo MEDIO: misma firma; solo cambia el resultado cuando el cliente
    recibido no tiene filas):
    - vía `ws_crm_verificar_plan_individual`: `abm/modificarcontratos`, `abm/crm_paso2`,
      `abm/sf_paso2`, `abm/crm_declaracion_de_salud`.
    - vía `ws_crm_obtener_adicionales_de_beneficiario`: `abm/crm_paso2`, `abm/sf_paso2`,
      `abm/crm_declaracion_de_salud`, `abm/crm_descuentos`, `abm/vss_paso3`, `abm/vss_paso4`.
    - vía `ws_crm_listar_planes_disponibles_para_asignarle_a_`: `abm/crm_paso2`, `abm/sf_paso2`,
      `abm/crm_declaracion_de_salud`.
    - vía `getAdicionalesIndividualesDefinitivas`: `abm/abm_config_cuotas_periodicas`,
      `abm/modificarcontratos`.
    - vía `crmListarPlanesIndividualesDisponibles`: `abm/crm_cotizacion_adicionales`.
    - SP `PROC_GET_TODOS_ADIC_IND` (dependencia en BD).
  - `PROC_DELETE_ADIC_IND` (riesgo MEDIO: misma firma; respecto de prod solo cambia cuando el
    cliente recibido no tiene la fila y en que los beneficiarios se filtran por integrante; en
    DESARROLLO además vuelve a borrar y renumerar beneficiarios, que su versión había perdido): vía `ws_crm_quitar_plan_grupal_a_contrato` en `abm/modificarcontratos`,
    `abm/crm_paso2`, `abm/sf_paso2`, `abm/crm_declaracion_de_salud`; vía `crmEliminarPlanIndividual`
    en `abm/crm_cotizacion_adicionales`.
- **Relacionado**: `ticket-74387-mostrar-productos-adicionales-contrato` (implementado, sin
  archivar) toca el JS de `modificarcontratos`; este change no toca JS, no se pisan.
- **Fuera de alcance**: corrección de datos de las ~20 solicitudes afectadas en Plenitud producción
  (tarea aparte, fuera de `db-scripts/`); diferencia de `PROC_GET_CLIENTES_PLT_X_CONFIG` entre
  DESARROLLO y Plenitud; `PROC_DELETE_BENF_TEMPIND` (sigue borrando beneficiarios solo por
  `ORDEN_CONFCLISERVADIC`); la renumeración por cliente de `PROC_DELETE_ADIC_IND`, que ya existe en
  prod y puede repetir `ORDEN_DET_CFG` entre integrantes después de un borrado; las 5 solicitudes
  de prod que ya tienen `ORDEN_DET_CFG` repetido.
