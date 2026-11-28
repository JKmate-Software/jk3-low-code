**Tarea JKmate:** #7016 -- Ajustar información de contratos cedidos en reportes fiscales ISR
**Ticket JKmate:** #72215 -- Reportes Fiscales - ISR

# Proposal

## Why

`PROC_CONSULTA_ISR_TEPIC` completa `CESION` y `ESTATUS_PRODUCTOS_CESION` solo con las cesiones
migradas de Intelisis (`MIG_CONTRATO.IDCONTRATOCD`), y solo para contratos vendidos antes de 2026.
Las cesiones de derechos que se cargan en JakeMate (trámites de cambio de titular) no aparecen en el
reporte. En tepic-prod son todas de 2026: 216 trámites sobre 213 contratos (cesión voluntaria y
juicio intestamentario). Como el reporte se arma por contrato original, una venta de 2023 cedida en
2026 tampoco muestra la cesión, porque el bloque que la lee depende de la fecha de venta.

## What Changes

- **`PROC_CONSULTA_ISR_TEPIC` (cambio s, sobre la versión de la tarea 7014):** para los contratos con una cesión cargada en JakeMate,
  es decir el último trámite de `HIST_CONTRATOS_CLIENTES` con motivo de transferencia
  (`ES_TRANFERENCIA_CONTRATO = 1`) y fecha anterior o igual a `FECHA_HASTA`:
  - `CESION` = nombre del nuevo titular (`ORDEN` 1 del trámite);
  - `ESTATUS_PRODUCTOS_CESION` = estatus de otorgamiento actual del contrato + fecha de otorgamiento
    (`dd/mm/aaaa`);
  - `ESTATUS_OTORGAMIENTO` = "Otorgado".
- Las cesiones posteriores a `FECHA_HASTA` se ignoran. El reporte al 31/12/2025 queda igual que el
  conciliado contra Intelisis.
- Las cesiones de Intelisis (hasta el 31/12/2025) se informan como hoy, incluido su
  `ESTATUS_OTORGAMIENTO`.
- Misma firma y mismas columnas. No cambian importes ni cantidad de filas.

Criterios definidos por el desarrollador (2026-11-27): corte Intelisis/JakeMate al 31/12/2025;
nuevo titular por nombre, `ORDEN` 1, último trámite; "Otorgado" solo para cesiones de JakeMate.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `proc_consulta_isr_tepic/consulta-isr`: requirement nuevo "Contratos cedidos en JakeMate". Tiene
  prioridad sobre "Estatus de otorgamiento a la fecha de corte" para esos contratos.

## Impact

- **Código/formulario afectado:** ninguno de `JK3-ADA/Forms/`. El panel 913 "ISR" muestra los datos
  nuevos sin cambios de código.
- **Tools MCP para cambio estructural:** no aplica.
- **Cambios de BD (tepic-prod, `firebird-clientes`, `base: "tepic-prod"`):** sin cambios de esquema.
  - `CREATE OR ALTER PROCEDURE PROC_CONSULTA_ISR_TEPIC` (excepción de trabajo directo en tepic-prod):
    `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-7016-isr-contratos-cedidos-01-sp.sql`,
    con su rollback previo.
- **Consumidores de `PROC_CONSULTA_ISR_TEPIC`:** `JKMT_DONDE_SE_USA('PROC_CONSULTA_ISR_TEPIC', NULL,
  NULL, NULL)` (2026-11-27, en DESARROLLO y en tepic-prod) no devuelve ninguno. Esa función no lee
  `PANELES.CONSULTA_SQL` ni el SQL de los webservices, y por esas vías el SP sí se usa:
  - Panel 913 "ISR" / webservice 111741876 (riesgo MEDIO): cambia solo la lógica interna, con la
    misma firma. Los contratos cedidos en JakeMate pasan a mostrar la cesión y "Otorgado".
- **Dependencias nuevas en `dependencias.json`:** ninguna.
