## MODIFIED Requirements

### Requirement: La fila distingue explícitamente un plan adicional de un agregado nuevo
El resultado de `PROC_GET_CONTRATOS_AGREGADOS` SHALL incluir un campo (`TIPO_AGREGADO`) que permita
distinguir si la fila corresponde a un alta de integrante nuevo o a un plan adicional individual
agregado a un integrante ya existente, y `GRILLA_AGREGADOS` en `abm/contratos_agregados` SHALL
mostrar ese valor en una columna visible. Además, para las filas cuyo `TIPO_AGREGADO` sea "Plan
adicional", el resultado SHALL incluir el nombre del plan/producto adicional agregado
(`PLAN_SERVICIOS_SOCIALES.DESCRIPCION`), y `GRILLA_AGREGADOS` SHALL mostrarlo en una columna
visible; para las filas de "Agregado nuevo" ese campo queda vacío.

#### Scenario: Fila de agregado nuevo vs. fila de plan adicional
- **WHEN** la grilla `GRILLA_AGREGADOS` muestra, para un mismo `COD_CONFIGURACION`, una fila de
  alta de integrante nuevo y una fila de plan adicional individual sobre un integrante existente
- **THEN** ambas filas muestran valores distintos en la columna de `TIPO_AGREGADO`, permitiendo
  identificar a simple vista cuál es cuál

#### Scenario: La fila de plan adicional muestra el nombre del plan
- **WHEN** `PROC_GET_CONTRATOS_AGREGADOS` devuelve una fila con `TIPO_AGREGADO='Plan adicional'`
  (originada en `CONFIG_CLIENTE_SERV_ADIC` o `CONFIG_CLIENTE_SERV_ADIC_TEMP`)
- **THEN** esa fila incluye el nombre del plan/producto adicional agregado (ej. "Cremación"), y
  `GRILLA_AGREGADOS` en `abm/contratos_agregados` lo muestra en una columna visible

#### Scenario: La fila de agregado nuevo no muestra nombre de plan
- **WHEN** `PROC_GET_CONTRATOS_AGREGADOS` devuelve una fila con `TIPO_AGREGADO='Agregado nuevo'`
- **THEN** el campo de nombre de plan/producto adicional queda vacío para esa fila
