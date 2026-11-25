# proc_list_recupero_iva/plazo-meses-recupero-iva Specification

## Purpose

Define de dónde sale la columna `PLAZO_MESES` del reporte de recupero de IVA (`PROC_LIST_RECUPERO_IVA`)
en las secciones de créditos y punitorios, para que los contratos migrados muestren el plazo real del
crédito en lugar de 0 y los punitorios muestren 0.

## Requirements

### Requirement: Plazo tomado de la condición de venta del crédito
En las filas con `TIPO = 'CREDITOS'`, `PROC_LIST_RECUPERO_IVA` SHALL devolver en `PLAZO_MESES` el
`CANT_PERIODOS_EN_MESES` de la condición de venta del crédito (`CREDITOS.COD_CONDICION_VENTA`) cuando esa
condición no es `NULL` ni 1 ("MIGRACION").

#### Scenario: Contrato migrado con condición real en el crédito
- **WHEN** el crédito 142301 (contrato 124848) tiene `CREDITOS.COD_CONDICION_VENTA = 69` ("12 Meses") y su factura `C-0001-00142301` tiene `COMPROBANTES.COD_CONDICION_VENTA = 1`
- **THEN** sus filas `CREDITOS` del reporte devuelven `PLAZO_MESES = 12`

#### Scenario: Contrato con la misma condición en factura y crédito
- **WHEN** el crédito 148007 (contrato 134064) y su factura `F-0001-90003227` tienen la condición 349 ("46 Meses 202 Semanas")
- **THEN** sus filas `CREDITOS` devuelven `PLAZO_MESES = 46`, igual que antes del cambio

### Requirement: Respaldo en la condición de la factura origen
Cuando la condición de venta del crédito es `NULL` o 1 ("MIGRACION"), `PROC_LIST_RECUPERO_IVA` SHALL
devolver en `PLAZO_MESES`, para las filas `CREDITOS`, el `CANT_PERIODOS_EN_MESES` de la condición de
venta de la factura origen (`COMPROBANTES.COD_CONDICION_VENTA`), como hasta ahora.

#### Scenario: Factura y crédito con MIGRACION
- **WHEN** el crédito 143657 (contrato 130757) y su factura `C-0001-00142450` tienen la condición 1 ("MIGRACION")
- **THEN** sus filas `CREDITOS` devuelven `PLAZO_MESES = 0` y el crédito aparece en la consulta de control de créditos migrados sin condición

#### Scenario: Contado sigue en 0
- **WHEN** la factura del contrato 134523 tiene la condición 77 ("Contado", `CANT_PERIODOS_EN_MESES = 0`)
- **THEN** sus filas `CREDITOS` siguen devolviendo `PLAZO_MESES = 0`

### Requirement: Punitorios sin plazo
En las filas con `TIPO = 'PUNITORIOS'`, `PROC_LIST_RECUPERO_IVA` SHALL devolver `PLAZO_MESES = 0`,
cualquiera sea la condición de venta del crédito o de la nota de débito de punitorios. Contabilidad lo
definió así el 2026-11-23, porque el punitorio no tiene plazo propio.

#### Scenario: Punitorio de un contrato a 36 meses
- **WHEN** el contrato 108657 (FRESNOS, crédito con la condición 143 "36 Meses") tiene un punitorio de $3.302,10 cobrado el 15/09/2026
- **THEN** su fila `PUNITORIOS` devuelve `PLAZO_MESES = 0`, mientras que sus filas `CREDITOS` devuelven 36

### Requirement: Sin cambios en importes ni en el resto de las columnas
El cambio de `PLAZO_MESES` MUST NOT alterar la firma de `PROC_LIST_RECUPERO_IVA` (2 parámetros de
entrada, 38 columnas de salida), la cantidad de filas, los importes (`NETO`, `NO_GRAVADO`, `IVA`,
`TOTAL`, `IMPORTE_TRASLADO`) ni ninguna otra columna, en ninguna sección.

#### Scenario: Totales de un mes sin cambios
- **WHEN** se corre `PROC_LIST_RECUPERO_IVA('2026-09-01', '2026-09-30')` antes y después del cambio
- **THEN** la cantidad de filas y la suma de `TOTAL` por `TIPO` coinciden; en `PUNITORIOS` todas las filas tienen `PLAZO_MESES = 0`, y en `CREDITOS` solo cambia `PLAZO_MESES` en créditos con factura en condición 1
