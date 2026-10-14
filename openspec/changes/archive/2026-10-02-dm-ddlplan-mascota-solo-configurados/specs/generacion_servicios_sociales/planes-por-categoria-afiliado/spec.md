## ADDED Requirements

### Requirement: Categoría mascota limita ddlPlan a los planes configurados
Con `PRJ_PLENITUD`, cuando `ddlCategoriaAfiliado` tiene una categoría cuyo `PARENTESCO` en
`CAT_AFILIADO` es `Mascota` (devuelto por `PROC_GET_CAT_AFILIADOS`), y se recarga `ddlPlan` por cambio
de categoría (`DDLCATEGORIAAFILIADO_CHANGE`) o al abrir la edición de un integrante
(`EditarFilaAfiliado`), el sistema SHALL listar en `ddlPlan` solo los planes configurados para esa
categoría en `PLAN_SERV_SOC_CAT_AFILIADO` y con `VIGENTE` = 1. Los planes que
`PROC_GET_PLANES_SERV_COMPAT_CAT` devuelve por su fallback (categoría sin planes configurados) SHALL
NOT aparecer. Si hay `ddlEntidadConvenio` seleccionada, la lista SHALL limitarse además a los planes
de `PROC_PLANES_X_ENTIDAD`, igual que para el resto de las categorías. Si no queda ningún plan,
`ddlPlan` SHALL quedar vacío. Sin `PRJ_PLENITUD`, o con una categoría que no es mascota, el
comportamiento SHALL ser el de antes de este cambio.

#### Scenario: Alta con categoría mascota que tiene planes configurados
- **WHEN** con `PRJ_PLENITUD` el usuario cambia `ddlCategoriaAfiliado` a la categoría mascota, que
  tiene en `PLAN_SERV_SOC_CAT_AFILIADO` los planes M1 (vigente) y M2 (no vigente)
- **THEN** `ddlPlan` lista solo M1

#### Scenario: Alta con categoría mascota sin planes configurados
- **WHEN** con `PRJ_PLENITUD` el usuario cambia `ddlCategoriaAfiliado` a la categoría mascota, que no
  tiene filas en `PLAN_SERV_SOC_CAT_AFILIADO`, y `PROC_GET_PLANES_SERV_COMPAT_CAT` devuelve planes por
  su fallback
- **THEN** `ddlPlan` queda vacío, sin planes del fallback
- **AND** `ddlGrupoPlan` se recarga sin plan seleccionado

#### Scenario: Plan precargado del titular se limpia al pasar a mascota
- **WHEN** en el alta de un integrante adicional `ddlPlan` tiene precargado el plan del titular P
  (`PROC_GET_DATOS_TIT`) y el usuario cambia `ddlCategoriaAfiliado` a mascota, para la que P no está
  configurado
- **THEN** `ddlPlan` lista solo los planes vigentes configurados para mascota y queda en
  "Seleccionar..."

#### Scenario: Mascota con entidad convenio
- **WHEN** con `PRJ_PLENITUD` hay `ddlEntidadConvenio` seleccionada, `PROC_PLANES_X_ENTIDAD` devuelve
  M1 y P1, y el usuario cambia `ddlCategoriaAfiliado` a mascota, cuyos planes configurados vigentes
  son M1 y M3
- **THEN** `ddlPlan` lista solo M1

#### Scenario: Otra categoría no cambia
- **WHEN** con `PRJ_PLENITUD` el usuario cambia `ddlCategoriaAfiliado` a una categoría cuyo
  `PARENTESCO` no es `Mascota` y que no tiene planes en `PLAN_SERV_SOC_CAT_AFILIADO`
- **THEN** `ddlPlan` lista los planes vigentes que devuelve el fallback de
  `PROC_GET_PLANES_SERV_COMPAT_CAT`, igual que antes de este cambio

#### Scenario: Sin PRJ_PLENITUD no cambia
- **WHEN** en un cliente sin `PRJ_PLENITUD` el usuario cambia `ddlCategoriaAfiliado` a mascota
- **THEN** `ddlPlan` lista los planes vigentes que devuelve `ws_crm_get_planes_compatibles`, igual
  que antes de este cambio

## MODIFIED Requirements

### Requirement: Edición conserva el plan guardado aunque no sea compatible
Al editar un integrante de `GRILLAINTEGRANTES`, el sistema SHALL asignar la categoría guardada
(`COD_CATEGORIA_AFILIADO`) y cargar `ddlPlan` con los planes vigentes compatibles con esa
categoría, siguiendo las mismas reglas del cambio de categoría (incluido el cruce con
`ddlEntidadConvenio` y la regla de categoría mascota). Si el plan guardado (`COD_PLAN_SERVICIO`) no
está en esa lista, el sistema SHALL agregarlo igual como opción de `ddlPlan` y dejarlo seleccionado.
Esta excepción SHALL aplicar solo al abrir la edición, no a un cambio manual posterior de categoría.
Con `PRJ_PLENITUD` y categoría guardada mascota, el plan guardado SHALL agregarse solo si está
configurado para esa categoría en `PLAN_SERV_SOC_CAT_AFILIADO`, aunque no esté vigente. Si no está
configurado, SHALL NOT agregarse y `ddlPlan` SHALL quedar vacío.

#### Scenario: Plan guardado compatible
- **WHEN** el usuario edita un integrante con categoría C y plan P compatible y vigente para C
- **THEN** `ddlPlan` lista los planes vigentes compatibles con C, con P seleccionado

#### Scenario: Plan guardado incompatible o no vigente
- **WHEN** el usuario edita un integrante con categoría C, que no es mascota, y plan P que no está
  entre los planes vigentes compatibles con C
- **THEN** `ddlPlan` lista los planes vigentes compatibles con C más la opción P, con P seleccionado

#### Scenario: Cambio manual de categoría dentro de la edición
- **WHEN** en la edición anterior el usuario cambia `ddlCategoriaAfiliado` a otra categoría C2 para
  la que P no es compatible
- **THEN** `ddlPlan` lista solo los planes vigentes compatibles con C2 y queda vacío (P ya no se
  agrega)

#### Scenario: Mascota con plan guardado de mascota vencido
- **WHEN** con `PRJ_PLENITUD` el usuario edita un integrante de categoría mascota cuyo plan guardado
  M2 está configurado para mascota en `PLAN_SERV_SOC_CAT_AFILIADO` pero tiene `VIGENTE` = 0
- **THEN** `ddlPlan` lista los planes vigentes configurados para mascota más M2, con M2 seleccionado

#### Scenario: Mascota con plan guardado que no es de mascota
- **WHEN** con `PRJ_PLENITUD` el usuario edita un integrante de categoría mascota cuyo plan guardado P
  no está configurado para mascota en `PLAN_SERV_SOC_CAT_AFILIADO`
- **THEN** `ddlPlan` lista solo los planes vigentes configurados para mascota y queda en
  "Seleccionar..."
- **AND** P no aparece como opción
