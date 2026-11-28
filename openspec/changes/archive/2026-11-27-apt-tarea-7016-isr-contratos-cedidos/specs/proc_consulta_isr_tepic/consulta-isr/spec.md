# Spec Delta

## ADDED Requirements

### Requirement: Contratos cedidos en JakeMate

Si un contrato tiene trámites de cesión en JakeMate (motivo con `ES_TRANFERENCIA_CONTRATO = 1`)
con fecha <= `FECHA_HASTA`, `PROC_CONSULTA_ISR_TEPIC` SHALL informar, según el último:
`CESION` = nuevo titular; `ESTATUS_PRODUCTOS_CESION` = estatus de otorgamiento actual + fecha de
otorgamiento `dd/mm/aaaa`; `ESTATUS_OTORGAMIENTO` = "Otorgado", con prioridad sobre el estatus al
corte.

#### Scenario: Contrato cedido antes de la fecha hasta
- **WHEN** el contrato 7499 tiene el trámite 294 (CESION VOLUNTARIA) con fecha anterior o igual a
  `FECHA_HASTA`, y en ese trámite se insertó en `ORDEN` 1 a BENITEZ ARIAS MARIA EUGENIA
- **THEN** el reporte informa `CESION` = `BENITEZ ARIAS MARIA EUGENIA`, `ESTATUS_PRODUCTOS_CESION` =
  `Parcialmente Otorgado` seguido de su fecha de otorgamiento y `ESTATUS_OTORGAMIENTO` = `Otorgado`

#### Scenario: Varias cesiones hasta la fecha hasta
- **WHEN** un contrato tiene más de un trámite de cesión con fecha anterior o igual a `FECHA_HASTA`
  (por ejemplo 7499: trámite 293 JUICIO INTESTAMENTARIO y 294 CESION VOLUNTARIA)
- **THEN** `CESION` informa el nuevo titular del último trámite (294)

#### Scenario: Trámite sin titular insertado en ORDEN 1
- **WHEN** el último trámite de cesión no tiene una fila `Inserción` en `ORDEN` 1 para el contrato,
  porque solo reordenó titulares (por ejemplo el trámite 396 del contrato 15624)
- **THEN** `CESION` informa el titular actual en `ORDEN` 1 de `CONTRATOS_CLIENTES` (GOMEZ TORRES
  CLAUDIA ELIZABETH)

#### Scenario: Contrato sin fecha de otorgamiento
- **WHEN** un contrato cedido en JakeMate no tiene `FECHA_DE_OTORGAMIENTO`
- **THEN** `ESTATUS_PRODUCTOS_CESION` informa solo el estatus de otorgamiento actual (por ejemplo
  `No Otorgado`)

#### Scenario: Cesión posterior a la fecha hasta
- **WHEN** la única cesión de un contrato en JakeMate tiene fecha posterior a `FECHA_HASTA` (por
  ejemplo cualquier cesión de 2026 con `FECHA_HASTA` 31/12/2025)
- **THEN** el reporte no la tiene en cuenta: `CESION`, `ESTATUS_PRODUCTOS_CESION` y
  `ESTATUS_OTORGAMIENTO` salen igual que sin el trámite

#### Scenario: Cesiones de Intelisis sin cambios
- **WHEN** un contrato tiene una cesión migrada de Intelisis (`MIG_CONTRATO.IDCONTRATOCD`) y ninguna
  cesión de JakeMate hasta `FECHA_HASTA`
- **THEN** `CESION`, `ESTATUS_PRODUCTOS_CESION` y `ESTATUS_OTORGAMIENTO` salen como antes del cambio

#### Scenario: Reporte al cierre de 2025 sin cambios
- **WHEN** se ejecuta el reporte con `FECHA_HASTA` 31/12/2025 y `FECHA_CORTE` 31/12/2024
- **THEN** la cantidad de filas (21.367), la suma de cada columna de importe y los valores de
  `CESION`, `ESTATUS_PRODUCTOS_CESION` y `ESTATUS_OTORGAMIENTO` no cambian respecto de la versión
  anterior

#### Scenario: Importes y filas sin cambios en 2026
- **WHEN** se ejecuta el reporte con una `FECHA_HASTA` de 2026
- **THEN** la cantidad de filas y la suma de cada columna de importe son las mismas que con la
  versión anterior; solo cambian las tres columnas de cesión y otorgamiento de los contratos cedidos
