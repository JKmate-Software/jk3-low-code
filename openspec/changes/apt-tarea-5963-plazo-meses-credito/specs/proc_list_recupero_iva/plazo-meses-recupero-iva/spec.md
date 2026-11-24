# Spec Delta

## Purpose

Define de dónde sale la columna `PLAZO_MESES` del reporte de recupero de IVA (`PROC_LIST_RECUPERO_IVA`)
en las secciones de créditos, para que los contratos migrados muestren el plazo real del crédito en
lugar de 0.

## ADDED Requirements

### Requirement: Plazo tomado de la condición de venta del crédito
En las filas con `TIPO` `CREDITOS` y `PUNITORIOS`, `PROC_LIST_RECUPERO_IVA` SHALL devolver en
`PLAZO_MESES` el `CANT_PERIODOS_EN_MESES` de la condición de venta del crédito
(`CREDITOS.COD_CONDICION_VENTA`) cuando esa condición no es `NULL` ni 1 ("MIGRACION").

#### Scenario: Contrato migrado con condición real en el crédito
- **WHEN** el crédito 142301 (contrato 124848) tiene `CREDITOS.COD_CONDICION_VENTA = 69` ("12 Meses") y su factura `C-0001-00142301` tiene `COMPROBANTES.COD_CONDICION_VENTA = 1`
- **THEN** sus filas `CREDITOS` y `PUNITORIOS` del reporte devuelven `PLAZO_MESES = 12`

#### Scenario: Contrato con la misma condición en factura y crédito
- **WHEN** el crédito 148007 (contrato 134064) y su factura `F-0001-90003227` tienen la condición 349 ("46 Meses 202 Semanas")
- **THEN** sus filas devuelven `PLAZO_MESES = 46`, igual que antes del cambio

### Requirement: Respaldo en la condición de la factura origen
Cuando la condición de venta del crédito es `NULL` o 1 ("MIGRACION"), `PROC_LIST_RECUPERO_IVA` SHALL
devolver en `PLAZO_MESES`, para las filas `CREDITOS` y `PUNITORIOS`, el `CANT_PERIODOS_EN_MESES` de
la condición de venta de la factura origen (`COMPROBANTES.COD_CONDICION_VENTA`), como hasta ahora.

#### Scenario: Factura y crédito con MIGRACION
- **WHEN** el crédito 139881 (contrato 124983) y su factura `A-0001-00139881` tienen la condición 1 ("MIGRACION")
- **THEN** sus filas devuelven `PLAZO_MESES = 0` y el crédito aparece en la consulta de control de créditos migrados sin condición

### Requirement: Sin cambios en importes ni en el resto de las columnas
El cambio de origen de `PLAZO_MESES` MUST NOT alterar la firma de `PROC_LIST_RECUPERO_IVA` (2 parámetros de
entrada, 38 columnas de salida), la cantidad de filas, los importes (`NETO`, `NO_GRAVADO`, `IVA`,
`TOTAL`, `IMPORTE_TRASLADO`) ni ninguna otra columna, en ninguna sección.

#### Scenario: Totales de un mes sin cambios
- **WHEN** se corre `PROC_LIST_RECUPERO_IVA('2026-09-01', '2026-09-30')` antes y después del cambio
- **THEN** la cantidad de filas y la suma de `TOTAL` por `TIPO` coinciden, y solo cambia `PLAZO_MESES` en filas `CREDITOS`/`PUNITORIOS` de créditos con factura en condición 1

#### Scenario: Contado sigue en 0
- **WHEN** la factura del contrato 134523 tiene la condición 77 ("Contado", `CANT_PERIODOS_EN_MESES = 0`)
- **THEN** sus filas siguen devolviendo `PLAZO_MESES = 0`
