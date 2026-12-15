# seleccion-plan-venta-modelo-prevision Specification

## Purpose

Garantiza que el operador de `llamada_dat_per` elija explícitamente el plan de venta modelo de un contrato de previsión cuando la cobertura del cliente tiene más de uno configurado, en vez de que el sistema asigne uno arbitrario sin avisar.

## Requirements

### Requirement: Selección de plan de venta modelo cuando hay más de uno configurado
Al elegir un resultado del browser `buscarContratosPrenecesidad`/`buscarContratosPrenecesidad_fut` en el evento `CONTROL_FORM_10038923_CLICK`, si la `COD_COBERTURA` del contrato seleccionado tiene más de un `COD_PLAN_VENTA_MODELO` configurado en `COBERTURA_PLAN_MODELO`, el sistema SHALL mostrar una modal de selección única con esas opciones (`COD_PLAN_VENTA_MODELO` + nombre del plan) antes de continuar con el alta del beneficiario/titular.

#### Scenario: Cobertura con un solo plan de venta modelo configurado
- **WHEN** el operador selecciona en el browser un contrato cuya `COD_COBERTURA` tiene exactamente un `COD_PLAN_VENTA_MODELO` configurado en `COBERTURA_PLAN_MODELO`
- **THEN** el sistema continúa el flujo actual sin mostrar ninguna modal, usando ese plan como `COD_PLAN_VENTA_MODELO_PREV` en `jsonPrevision` y en la llamada subsiguiente a `abrirModalNuevoTitular`/`logicaPrevision`

#### Scenario: Cobertura con más de un plan de venta modelo configurado
- **WHEN** el operador selecciona en el browser un contrato cuya `COD_COBERTURA` tiene más de un `COD_PLAN_VENTA_MODELO` configurado en `COBERTURA_PLAN_MODELO`
- **THEN** el sistema muestra una modal listando cada `COD_PLAN_VENTA_MODELO` configurado junto con su nombre, sin agregar todavía el registro a `jsonPrevision` ni llamar a `abrirModalNuevoTitular`/`logicaPrevision`

#### Scenario: Operador confirma una opción en la modal
- **WHEN** el operador selecciona una única opción en la modal de planes de venta modelo y confirma
- **THEN** el sistema arma el objeto de `jsonPrevision` con el `COD_PLAN_VENTA_MODELO` elegido, lo agrega a `GRIDPREVISION`, fija `COD_PLAN_VENTA_MODELO_PREV` con ese valor, y continúa el flujo igual que hoy (`abrirModalNuevoTitular` si `PARENTESCO == "Titular"`, `logicaPrevision` en caso contrario)

#### Scenario: Operador cancela la modal
- **WHEN** el operador cierra o cancela la modal de planes de venta modelo sin confirmar una opción
- **THEN** el sistema no agrega ningún registro a `jsonPrevision`, no modifica `GRIDPREVISION` ni las variables `COD_COBERTURA_PREV`/`COD_PLAN_VENTA_MODELO_PREV`/`COD_CONFIGURACION_SS`, y no dispara `abrirModalNuevoTitular` ni `logicaPrevision`

#### Scenario: El operador no puede avanzar sin elegir una opción
- **WHEN** la modal de planes de venta modelo está abierta y el operador intenta confirmar sin haber marcado ninguna opción
- **THEN** el sistema SHALL impedir la confirmación y mantener la modal abierta
