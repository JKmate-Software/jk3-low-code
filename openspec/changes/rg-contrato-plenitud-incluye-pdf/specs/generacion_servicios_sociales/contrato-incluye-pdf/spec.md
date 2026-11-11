## Purpose

Define cuándo el contrato de solicitud de servicios sociales de Plenitud (`ReportePedidoPlenitud`, datos de
`PROC_GET_CONTRATO_VENTASSTMP`) marca "Incluye PDF", para que refleje la cobertura Post Destino Final
contratada, sea como plan principal o como servicio adicional.

## ADDED Requirements

### Requirement: Marca Incluye PDF según los planes PDF de la solicitud
`PROC_GET_CONTRATO_VENTASSTMP(COD_CONFIGURACION)` SHALL devolver `INCLUYE_PDF = 'X'` cuando la solicitud
tiene al menos un plan PDF, ya sea como plan principal (`CONFIG_CUOTA_PER_CLI_TEMP.COD_PLAN_SERVICIO`) o
como servicio adicional (`CONFIG_CLIENTE_SERV_ADIC_TEMP.COD_PLAN_SERVICIO_SOCIAL`), y `INCLUYE_PDF` nulo en
caso contrario. Un plan es PDF cuando `PLAN_SERVICIOS_SOCIALES.ABREVIATURA` contiene `PDF` (sin distinguir
mayúsculas), independientemente de su `DESCRIPCION`.

#### Scenario: PDF como plan principal
- **WHEN** se genera el contrato de una solicitud cuyo plan principal es el 204 "PRODUCTO PDF PARTICULAR
  (PLAN POST DESTINO FINAL)" (`ABREVIATURA = 'PLANPDFP'`), por ejemplo la 727779 en `plenitud-test`
- **THEN** `PROC_GET_CONTRATO_VENTASSTMP` devuelve `INCLUYE_PDF = 'X'` y el contrato muestra la X en
  "Incluye PDF"

#### Scenario: PDF como servicio adicional sin "PDF" en la descripción
- **WHEN** la solicitud tiene como adicional el plan 173 "POST DESTINO FINAL" o el 150 "POST DESTINO FINAL
  HASTA 2.SMMLV" (`ABREVIATURA = 'PDF'`)
- **THEN** `INCLUYE_PDF = 'X'`

#### Scenario: Solicitud sin plan PDF
- **WHEN** ni el plan principal ni los adicionales de la solicitud tienen `ABREVIATURA` que contenga `PDF`
- **THEN** `INCLUYE_PDF` es nulo y el contrato no muestra la X

#### Scenario: El resto del contrato no cambia
- **WHEN** se ejecuta `PROC_GET_CONTRATO_VENTASSTMP` para cualquier solicitud
- **THEN** la firma (parámetros de entrada y salida) y todos los campos distintos de `INCLUYE_PDF` devuelven
  los mismos valores que antes del cambio
