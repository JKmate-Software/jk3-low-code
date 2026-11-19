## Purpose

Garantiza que el operador de `llamada_dat_per` elija explícitamente la cobertura de un contrato de previsión cuando el plan de servicio social del contrato tiene más de una configurada, en vez de que el sistema asigne una arbitraria sin avisar.

## ADDED Requirements

### Requirement: Selección de cobertura cuando hay más de una configurada
Al elegir un resultado del browser `buscarContratosPrenecesidad`/`buscarContratosPrenecesidad_fut` en el evento `CONTROL_FORM_10038923_CLICK`, si el `COD_PLAN_SERVICIO` (`COD_PLAN_SERVICIO_SOCIAL`) del contrato seleccionado tiene más de una `COD_COBERTURA` configurada en `PLAN_SERV_SOC_COBERTURAS`, el sistema SHALL mostrar una modal de selección única con esas coberturas (`COD_COBERTURA` + descripción) antes de continuar con la resolución de plan de venta modelo (`PROC_LIST_PLANES_COBERTURA`) ya existente.

#### Scenario: Plan de servicio social con una sola cobertura configurada
- **WHEN** el operador selecciona en el browser un contrato cuyo `COD_PLAN_SERVICIO` tiene exactamente una `COD_COBERTURA` configurada en `PLAN_SERV_SOC_COBERTURAS`
- **THEN** el sistema continúa el flujo actual sin mostrar ninguna modal de cobertura, usando esa `COD_COBERTURA` como entrada de la llamada a `PROC_LIST_PLANES_COBERTURA`

#### Scenario: Plan de servicio social con más de una cobertura configurada
- **WHEN** el operador selecciona en el browser un contrato cuyo `COD_PLAN_SERVICIO` tiene más de una `COD_COBERTURA` configurada en `PLAN_SERV_SOC_COBERTURAS`
- **THEN** el sistema muestra una modal listando cada `COD_COBERTURA` configurada junto con su descripción, sin invocar todavía `PROC_LIST_PLANES_COBERTURA` ni continuar con `jsonPrevision`/`GRIDPREVISION`

#### Scenario: Operador confirma una cobertura en la modal
- **WHEN** el operador selecciona una única opción en la modal de coberturas y confirma
- **THEN** el sistema invoca `PROC_LIST_PLANES_COBERTURA` con la `COD_COBERTURA` elegida, y a partir de ahí continúa exactamente el flujo ya existente de resolución de plan de venta modelo (incluida su propia modal si corresponde)

#### Scenario: Operador cancela la modal de cobertura
- **WHEN** el operador cierra o cancela la modal de coberturas sin confirmar una opción
- **THEN** el sistema no invoca `PROC_LIST_PLANES_COBERTURA`, no agrega ningún registro a `jsonPrevision` ni modifica `GRIDPREVISION`, y no dispara `abrirModalNuevoTitular` ni `logicaPrevision`

#### Scenario: El operador no puede avanzar sin elegir una opción
- **WHEN** la modal de coberturas está abierta y el operador intenta confirmar sin haber marcado ninguna opción
- **THEN** el sistema SHALL impedir la confirmación y mantener la modal abierta
