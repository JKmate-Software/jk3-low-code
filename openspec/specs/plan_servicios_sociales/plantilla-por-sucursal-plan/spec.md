# plantilla-por-sucursal-plan Specification

## Purpose

Permite configurar, en el ABM de planes de servicios sociales, qué plantilla de cuota periódica
corresponde a cada plan en cada sucursal donde está habilitado, para que el CRM cotice con esa plantilla.

## Requirements

### Requirement: Plantilla opcional por plan y sucursal
La grilla "Sucursales" (`CONTROL_FORM_1111698`, tabla `PLAN_SERV_SOC_SUCURSALES`) del ABM
`abm/plan_servicios_sociales` SHALL permitir elegir, para cada sucursal asociada al plan, una plantilla
de cuota periódica (columna `COD_PLANTILLA_CUOTA_PERIODICA`, lista de `PROC_GET_PLANTILLAS_CUOTAS_PER`).
La plantilla SHALL ser opcional: una fila sin plantilla SHALL grabarse y leerse sin error.

#### Scenario: Asignar plantilla a una sucursal del plan
- **WHEN** el usuario edita un plan, agrega o modifica una fila de la grilla `CONTROL_FORM_1111698`
  eligiendo una sucursal y una plantilla, y graba el plan
- **THEN** la fila de `PLAN_SERV_SOC_SUCURSALES` queda con esa `COD_PLANTILLA_CUOTA_PERIODICA` y, al
  volver a abrir el plan, la grilla la muestra

#### Scenario: Sucursal sin plantilla
- **WHEN** el usuario graba una fila de la grilla `CONTROL_FORM_1111698` sin elegir plantilla
- **THEN** la fila se guarda con `COD_PLANTILLA_CUOTA_PERIODICA` nulo, igual que antes de este cambio

#### Scenario: Planes existentes
- **WHEN** se abre un plan cuyas filas de `PLAN_SERV_SOC_SUCURSALES` fueron cargadas antes de este cambio
- **THEN** la grilla muestra esas sucursales sin plantilla y el plan se puede grabar sin cambios

#### Scenario: Quitar la plantilla
- **WHEN** el usuario borra la plantilla de una fila que la tenía y graba el plan
- **THEN** la fila de `PLAN_SERV_SOC_SUCURSALES` queda con `COD_PLANTILLA_CUOTA_PERIODICA` nulo
