# planes-adicionales-individuales Specification

## Purpose

Define el comportamiento esperado de `abm/contratos_agregados` (grilla `GRILLA_AGREGADOS` y su
reporte `reporteContratosAgregados`) al incluir, en el mismo circuito de revisión que un agregado
nuevo, los planes adicionales individuales agregados a un integrante ya existente del contrato.

## Requirements

### Requirement: PROC_GET_CONTRATOS_AGREGADOS incluye planes adicionales individuales autorizados
El procedure `PROC_GET_CONTRATOS_AGREGADOS` SHALL incluir, además de las filas de agregado nuevo,
una fila por cada plan adicional individual ya autorizado en `CONFIG_CLIENTE_SERV_ADIC` cuya
`FECHA_ALTA` coincida con la fecha (`CAST(... AS DATE)`) de una solicitud en
`PRE_CONFIG_PENDIENTES` para el mismo `COD_CONFIGURACION`, respetando los mismos filtros de
entrada (`PCOD_EMPRESA`, `PFECHA_DESDE`, `PFECHA_HASTA`, `PESTADO`, `PCOD_CONFIGURACION`) que ya
aplican a las ramas de agregado nuevo.

#### Scenario: Plan adicional individual ya autorizado
- **WHEN** se ejecuta `PROC_GET_CONTRATOS_AGREGADOS` con filtros que incluyen la fecha de alta de
  un plan adicional individual registrado en `CONFIG_CLIENTE_SERV_ADIC` para un integrante que ya
  estaba en el contrato
- **THEN** el resultado incluye una fila para ese plan adicional, con los datos del integrante
  (`NOMBRE_AGREGADO`, `NRO_DOCUMENTO_AGREGADO`) y el `ESTADO` de la solicitud correspondiente en
  `PRE_CONFIG_PENDIENTES`

### Requirement: PROC_GET_CONTRATOS_AGREGADOS incluye planes adicionales individuales pendientes de autorizar
El procedure SHALL incluir también, con la misma lógica de la rama de agregado nuevo pendiente, los
planes adicionales individuales que todavía están en `CONFIG_CLIENTE_SERV_ADIC_TEMP` (insertados
por `PROC_INSERT_ADIC`, llamado desde `clickPlanAdicInd()` en `100841137-modificarcontratos` vía
`ws_crm_agregar_plan_grupal_a_contrato`) y aún no fueron migrados a `CONFIG_CLIENTE_SERV_ADIC`.

#### Scenario: Plan adicional individual pendiente de autorizar
- **WHEN** existe una fila en `CONFIG_CLIENTE_SERV_ADIC_TEMP` para un integrante ya existente en el
  contrato, cuya `FECHA_ALTA` coincide con una solicitud vigente en `PRE_CONFIG_PENDIENTES`, y esa
  fila todavía no tiene su contraparte en `CONFIG_CLIENTE_SERV_ADIC`
- **THEN** `PROC_GET_CONTRATOS_AGREGADOS` incluye esa fila en el resultado, con el `ESTADO` de la
  solicitud pendiente correspondiente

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

### Requirement: El alcance excluye planes adicionales grupales
Las nuevas ramas de `PROC_GET_CONTRATOS_AGREGADOS` SHALL cubrir únicamente los planes adicionales
individuales (`PROC_INSERT_ADIC` / `CONFIG_CLIENTE_SERV_ADIC[_TEMP]`); los planes adicionales
grupales (`PROC_INSERT_ADIC_GRUPAL`) SHALL quedar fuera de este alcance y no deben aparecer en
`abm/contratos_agregados` como resultado de este change.

#### Scenario: Plan adicional grupal no aparece
- **WHEN** se agrega un plan adicional grupal a un contrato (vía `PROC_INSERT_ADIC_GRUPAL`)
- **THEN** `PROC_GET_CONTRATOS_AGREGADOS` no incluye una fila por ese alta grupal
