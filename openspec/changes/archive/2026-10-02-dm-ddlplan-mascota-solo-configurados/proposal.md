## Why

En el modal de integrantes de `abm/generacion_servicios_sociales` (`modal_solicitud`), con
`PRJ_PLENITUD`, el combo `ddlPlan` puede ofrecer planes que no son de mascota a un integrante de
categoría mascota (`CAT_AFILIADO.PARENTESCO = 'Mascota'`). Hay dos fugas sobre el filtro por
categoría del change `2026-09-24-dm-ddlplan-por-categoria-afiliado`:

- Cuando la categoría mascota no tiene planes en `PLAN_SERV_SOC_CAT_AFILIADO`,
  `PROC_GET_PLANES_SERV_COMPAT_CAT` cae a un fallback que devuelve los planes del producto del
  titular, o todos los planes con producto (planes de personas).
- Al editar, el plan guardado se agrega siempre como opción aunque no sea compatible, de modo que
  una mascota con un plan de persona lo sigue viendo y queda seleccionado.

## What Changes

- Con `PRJ_PLENITUD` y categoría mascota en `ddlCategoriaAfiliado`, `ddlPlan` SHALL listar solo los
  planes configurados para esa categoría en `PLAN_SERV_SOC_CAT_AFILIADO` y vigentes. Se descartan
  los planes que vienen del fallback del SP. Se mantiene el cruce con `ddlEntidadConvenio`.
- Aplica en el **alta**, al cambiar a mano `ddlCategoriaAfiliado` a mascota
  (`DDLCATEGORIAAFILIADO_CHANGE`), y en la **edición** (`EditarFilaAfiliado`) de un integrante cuya
  categoría guardada es mascota.
- En la edición de una mascota, el plan guardado se agrega como opción solo si es un plan configurado
  para mascota, aunque esté vencido. Si no es de mascota, no se agrega y `ddlPlan` queda vacío.
- Si no queda ningún plan, `ddlPlan` queda vacío, sin aviso adicional.
- Lo que no cambia: el resto de las categorías, los clientes sin `PRJ_PLENITUD`, la carga inicial de
  `ddlPlan` al abrir el modal y los formularios CRM que usan el mismo webservice.

## Capabilities

### New Capabilities
_(ninguna)_

### Modified Capabilities
- `generacion_servicios_sociales/planes-por-categoria-afiliado`: se agrega la regla de mascota
  (solo planes configurados para la categoría, sin fallback) y la excepción del plan guardado en la
  edición deja de aplicar a mascotas cuyo plan guardado no es de mascota.

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/111161007-generacion_servicios_sociales/`
  - `eventos/111161007-FORM_SCRIPTS.js`: `CargarCategoriaAfiliado()` conserva el dataset de
    `PROC_GET_CAT_AFILIADOS` (ya trae `PARENTESCO`); `cargarPlanesXCategoria(codPlanForzado)` aplica
    la regla de mascota. `EditarFilaAfiliado()` y `DDLCATEGORIAAFILIADO_CHANGE` no cambian su
    llamada.
- **Tools MCP:** ninguna de estructura. Solo se edita el `.js` de un evento existente
  (`FORM_SCRIPTS`) y se ejecuta `compilar_y_previsualizar`.
- **BD:** sin cambios de esquema. No se modifica `PROC_GET_PLANES_SERV_COMPAT_CAT`,
  `PROC_GET_CAT_AFILIADOS` ni `ws_crm_get_planes_compatibles`.
- **Dependencias nuevas a declarar en `dependencias.json`:** ninguna.
  `ws_crm_get_planes_compatibles` y `PROC_GET_CAT_AFILIADOS` ya están en uso en el formulario.
- **Consumidores del SP/webservice** (`JKMT_DONDE_SE_USA('PROC_GET_PLANES_SERV_COMPAT_CAT', ...)`):
  `abm/generacion_servicios_sociales`, `abm/crm_paso2` y `abm/crm_cotizacion_adicionales`, a través
  de `ws_crm_get_planes_compatibles`. **Sin riesgo**: ninguno se modifica. La regla vive solo en el
  JS de este formulario.
- **Alcance de cliente:** solo `PRJ_PLENITUD`. DESARROLLO tiene `PRJ_PARAGUAY` y su categoría
  mascota (45) tiene un único plan configurado (26 "CDE ESPECIAL", vencido en 2020). Las pruebas
  funcionales requieren una base Plenitud.
- **Fuera de alcance:**
  - Llevar la regla al SP para que también aplique en CRM.
  - Identificar planes de mascota por descripción (`mascot`/`plenipet`), como hace
    `PROC_ANAL_CERT_PLENITUD`.
