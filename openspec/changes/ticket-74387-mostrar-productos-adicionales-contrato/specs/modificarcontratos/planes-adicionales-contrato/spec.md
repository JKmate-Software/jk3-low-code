## Purpose

Define el comportamiento esperado al agregar o quitar un plan/producto adicional (individual o
grupal) sobre un contrato con adherentes ya cargados en `100841137-modificarcontratos`: el monto
del contrato debe quedar actualizado y el mensaje de confirmación debe identificar el producto
agregado, distinguiéndolo de un alta de adherente.

## ADDED Requirements

### Requirement: Monto actualizado tras alta o baja de plan adicional individual
Al ejecutar `clickPlanAdicInd()` sobre un checkbox `#check-{columna}-{cod_plan}` de
`panelPlanesIndividuales` (100841737), tanto para agregar (`ws_crm_agregar_plan_grupal_a_contrato`)
como para quitar (`ws_crm_quitar_plan_grupal_a_contrato`) un plan adicional individual, el sistema
SHALL invocar `sincronizarContrato(cod_config)` (`ws_crm_sincronizar_preconfig_temporales`) antes de
`servicioExpresiones()`, de modo que `span#montocotizacion` refleje el monto ya recalculado
(`jkmtEvalConfig` / `jkmtEvalConfigAgregado`) contra los datos temporales sincronizados.

#### Scenario: Agregar plan adicional individual a un adherente existente
- **WHEN** un usuario tilda el checkbox `#check-{columna}-{cod_plan}` de un plan adicional
  individual (ej. "Cremación") para un cliente que ya figura en `GRILLABENEFICIARIOS`, y
  `ws_crm_agregar_plan_grupal_a_contrato` responde con éxito
- **THEN** el sistema invoca `sincronizarContrato(cod_config)` antes de `servicioExpresiones()`, y
  `span#montocotizacion` queda con el nuevo `NUEVO_IMPORTE` que incluye el plan recién agregado

#### Scenario: Quitar plan adicional individual de un adherente existente
- **WHEN** un usuario destilda el checkbox `#check-{columna}-{cod_plan}` de un plan adicional
  individual ya asociado, y `ws_crm_quitar_plan_grupal_a_contrato` responde con éxito
- **THEN** el sistema invoca `sincronizarContrato(cod_config)` antes de `servicioExpresiones()`, y
  `span#montocotizacion` queda con el nuevo `NUEVO_IMPORTE` sin el plan quitado

### Requirement: Mensaje de confirmación identifica el plan adicional individual y el beneficiario
Al finalizar `clickPlanAdicInd()` con éxito, el mensaje mostrado por `BSAlert` SHALL incluir la
descripción del plan (`PLAN_SERVICIOS_SOCIALES.DESCRIPCION`, obtenida de
`getPlanesIndividualesServSociales` en `llenarGrillaPlanesAdicionalesPersonal()`) y el nombre del
beneficiario (`NOMBRE_COMPLETO` de la fila de `GRILLABENEFICIARIOS` / `getDatosClientesCrmXConfig`),
en vez de un texto genérico, para diferenciarlo explícitamente de un alta de adherente.

#### Scenario: Confirmación al agregar un plan adicional individual
- **WHEN** `clickPlanAdicInd()` agrega con éxito el plan adicional individual "Cremación" para el
  beneficiario "Juan Pérez"
- **THEN** el `BSAlert` de confirmación menciona tanto el nombre del plan ("Cremación") como el
  nombre del beneficiario ("Juan Pérez"), y no un texto genérico como "Plan adicional agregado para
  el cliente"

#### Scenario: Confirmación al quitar un plan adicional individual
- **WHEN** `clickPlanAdicInd()` quita con éxito un plan adicional individual ya asociado a un
  beneficiario
- **THEN** el `BSAlert` de confirmación menciona el nombre del plan quitado y el nombre del
  beneficiario, y no un texto genérico como "Plan adicional eliminado para el cliente"

### Requirement: Mensaje de confirmación identifica el plan adicional grupal agregado
Al finalizar `agregarPlanAdicGrupal()` con éxito (dropdown "Agregar Plan Grupal" de
`panelPlanesGrupales`, 100841755), el mensaje mostrado por `BSAlert` SHALL incluir el `NOMBRE_PLAN`
del plan grupal agregado (ya presente en `$("#opcionPlanGrupal"+index).data("plan")`), en vez de un
texto genérico.

#### Scenario: Confirmación al agregar un plan adicional grupal
- **WHEN** `agregarPlanAdicGrupal(index)` asocia con éxito el plan grupal cuyo `data-plan` incluye
  `NOMBRE_PLAN` "Cremación Grupo Familiar" (`ws_crm_agregar_plan_grupal`)
- **THEN** el `BSAlert` de confirmación menciona "Cremación Grupo Familiar", y no un texto genérico
  como "Plan grupal asociado correctamente"
