# seleccion-representante-vigente Specification

## Purpose

Define qué representantes (vendedores de funeraria) ofrece el combo Representante del PreServicio y
cómo se conserva el representante ya grabado cuando después se da de baja.

## Requirements

### Requirement: El combo Representante lista solo vendedores de funeraria vigentes
El combo `ddlVendedor` de `abm/llamada_dat_per`, cuyo `DATASET` es `PROC_GET_VENDEDORES_FUN`, SHALL
listar solo los registros de `VENDEDOR` con `ES_VENDEDOR_FUNERARIA = 1` y
`FECHA_BAJA_ACTIVIDAD IS NULL OR FECHA_BAJA_ACTIVIDAD >= CURRENT_DATE`, ordenados por `NOMBRE`.

#### Scenario: Vendedor dado de baja no aparece
- **GIVEN** un `VENDEDOR` con `ES_VENDEDOR_FUNERARIA = 1` y `FECHA_BAJA_ACTIVIDAD` anterior a la fecha actual
- **WHEN** el usuario despliega o busca en `ddlVendedor` al registrar un nuevo PreServicio
- **THEN** ese vendedor no figura en la lista

#### Scenario: Vendedor sin fecha de baja aparece
- **GIVEN** un `VENDEDOR` con `ES_VENDEDOR_FUNERARIA = 1` y `FECHA_BAJA_ACTIVIDAD` nula
- **WHEN** el usuario despliega `ddlVendedor`
- **THEN** ese vendedor figura en la lista

#### Scenario: Baja con fecha futura o de hoy sigue vigente
- **GIVEN** un `VENDEDOR` con `ES_VENDEDOR_FUNERARIA = 1` y `FECHA_BAJA_ACTIVIDAD` igual o posterior a la fecha actual
- **WHEN** el usuario despliega `ddlVendedor`
- **THEN** ese vendedor figura en la lista

#### Scenario: Vendedor que no es de funeraria no aparece
- **GIVEN** un `VENDEDOR` vigente con `ES_VENDEDOR_FUNERARIA` distinto de 1
- **WHEN** el usuario despliega `ddlVendedor`
- **THEN** ese vendedor no figura en la lista

### Requirement: La preselección del alta solo propone representantes vigentes
Al abrir `abm/llamada_dat_per` para un PreServicio nuevo, la preselección de `FORM_ONLOAD` (webservice
`Get_Vendedores_Fun`, que expone `PROC_GET_VENDEDORES_FUN`) SHALL considerar solo vendedores de
funeraria vigentes según el mismo criterio del combo.

#### Scenario: Vendedor por defecto del usuario dado de baja
- **GIVEN** un usuario cuyo `COD_VENDEDOR_POR_DEFECTO` corresponde a un vendedor de funeraria con `FECHA_BAJA_ACTIVIDAD` anterior a hoy, y más de un vendedor de funeraria vigente
- **WHEN** abre `abm/llamada_dat_per` para registrar un PreServicio nuevo
- **THEN** `FORM_ONLOAD` no preselecciona ese vendedor en `ddlVendedor`

### Requirement: Un PreServicio grabado conserva su representante aunque esté dado de baja
Al abrir en edición un PreServicio cuyo representante grabado se dio de baja después, `ddlVendedor`
SHALL mostrar ese representante (código y nombre), cargado con `JKSelectInstances["ddlVendedor"].selectItem`
desde `Get_Call_Llamadas`, sin depender de que figure en la lista de `PROC_GET_VENDEDORES_FUN`.

#### Scenario: Edición de un PreServicio con representante dado de baja
- **GIVEN** un PreServicio grabado con un `COD_VENDEDOR` cuyo `FECHA_BAJA_ACTIVIDAD` es anterior a hoy
- **WHEN** el usuario lo abre en `abm/llamada_dat_per`
- **THEN** `ddlVendedor` muestra el nombre de ese representante y `$("#ddlVendedor").val()` devuelve su `COD_VENDEDOR`
