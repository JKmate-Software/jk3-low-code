# proc_anal_cert_plenitud / filtro-planes-mascotas Specification

## Purpose

Clasificar, dentro de `PROC_ANAL_CERT_PLENITUD`, qué planes adicionales de un contrato corresponden
a planes de mascotas (por prefijo de descripción) y cuáles no, para calcular por separado los
totales de personas/mascotas que devuelve la procedure.

## Requirements

### Requirement: Clasificación de planes por prefijo de descripción
`PROC_ANAL_CERT_PLENITUD` SHALL clasificar cada fila de `CONFIG_CUOTA_PER_CLIENTES` (join con
`PLAN_SERVICIOS_SOCIALES` por `COD_PLAN_SERVICIO`/`COD_PLAN_SERVICIO_SOCIAL`) como "plan de mascota"
cuando `PLAN_SERVICIOS_SOCIALES.DESCRIPCION` contenga el texto `'mascot'` o el texto `'plenipet'`
(sin distinguir mayúsculas/minúsculas, coincidencia de substring en cualquier posición de la
descripción), y como "no es plan de mascota" en caso contrario.

Una fila nunca SHALL contarse simultáneamente como "plan de mascota" y "no es plan de mascota".

#### Scenario: Plan con descripción que contiene 'mascot'
- **WHEN** `PLAN_SERVICIOS_SOCIALES.DESCRIPCION` de la fila contiene el texto `'mascot'` (p. ej.
  `'PLAN MASCOTAS BASICO'`)
- **THEN** la fila se computa dentro de `CANT_MASCOTAS`, `VLRMASCOSTAS` y, si `C.IMPORTE = 0`,
  `CANT_OBSQ_MASCOTAS`
- **AND** la fila NO se computa dentro de `CANT_PERSONAS` ni `BASE_DESCUENTO`

#### Scenario: Plan con descripción que contiene 'plenipet'
- **WHEN** `PLAN_SERVICIOS_SOCIALES.DESCRIPCION` de la fila contiene el texto `'plenipet'` (p. ej.
  `'PLENIPET PREMIUM'`)
- **THEN** la fila se computa dentro de `CANT_MASCOTAS`, `VLRMASCOSTAS` y, si `C.IMPORTE = 0`,
  `CANT_OBSQ_MASCOTAS`
- **AND** la fila NO se computa dentro de `CANT_PERSONAS` ni `BASE_DESCUENTO`

#### Scenario: Plan sin ninguno de los dos prefijos
- **WHEN** `PLAN_SERVICIOS_SOCIALES.DESCRIPCION` de la fila no contiene ni `'mascot'` ni `'plenipet'`
  (p. ej. `'CLASICA'`)
- **THEN** la fila se computa dentro de `CANT_PERSONAS` y `BASE_DESCUENTO`
- **AND** la fila NO se computa dentro de `CANT_MASCOTAS`, `VLRMASCOSTAS` ni `CANT_OBSQ_MASCOTAS`

#### Scenario: COD_PLAN_SERVICIO_SOCIAL principal excluye planes de mascota
- **WHEN** se calcula `COD_PLAN_SERVICIO_SOCIAL` (el plan principal del contrato, vía
  `MAX(IIF(... , P.COD_PLAN_SERVICIO_SOCIAL, ''))`) sobre un conjunto de filas que incluye tanto
  planes cuya descripción contiene `'mascot'`/`'plenipet'` como planes que no
- **THEN** el valor devuelto en `COD_PLAN_SERVICIO_SOCIAL` corresponde únicamente a filas cuya
  descripción NO contiene `'mascot'` ni `'plenipet'`
