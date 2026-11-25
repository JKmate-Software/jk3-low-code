**Tarea JKmate:** #5963 -- Ajustar reporte de recupero de IVA - corregir cálculo de montos

# Proposal

## Why

En la migración desde Intelisis, las facturas de criptas (artículos que en JakeMate son **Exento** y que
en Intelisis se facturaban sin IVA) quedaron con el renglón como `Gravado` y un IVA discriminado. En
tepic-prod son 26.270 facturas hasta 2025, con 57.184.571,73 de IVA que no existe. Ese IVA aparece en el
reporte de recupero de IVA (`PROC_LIST_RECUPERO_IVA`) cada vez que se cobra una cuota de esos créditos.
El artículo siempre tuvo la configuración actual, así que el error está en el dato migrado, no en la
configuración. Como son comprobantes de 2025 o anteriores, corregirlos no tiene impacto contable
(confirmado por el desarrollador).

Solo importan las facturas **con saldo**: las que todavía van a generar cobros que entran al reporte. Una
factura tiene saldo si su crédito (`COMPROBANTES.COD_CREDITO`) no está dado de baja, su estado de deuda
está activo y le queda al menos una cuota sin rendir (decisión del desarrollador, 2026-11-23). De las
26.270, 24.472 son de contado y no tienen crédito. De las 1.798 con crédito, solo **11** cumplen el
criterio (IVA 44.862,887). Las demás tienen el crédito cancelado o concluido, o todas sus cuotas rendidas.

## What Changes

- Nuevo SP `PROC_FIX_IVA_CRIPTAS_MIGRADAS(P_FECHA_HASTA, P_SIMULAR)` que, por cada renglón de
  `DET_COMPROBANTES` de un artículo de las agrupaciones 11003, 11014, 11015 y 11016 con IVA distinto de 0,
  en una factura no anulada con `FECHA <= P_FECHA_HASTA` (tope 2025-12-31) y **con saldo**. El crédito de
  `COMPROBANTES.COD_CREDITO` tiene que tener `FECHA_BAJA` nula, `ANULADO = 0`, un estado de deuda con
  `ESTADOS_DEUDAS.ACTIVA = 1` y al menos una cuota no anulada con `FECHA_RENDICION` nula:
  - deja el renglón como las facturas exentas bien grabadas: `CONDICION_IMPUESTO = 'Exento'`,
    `NETO = NETO_CALC = TOTAL`, IVA en 0;
  - deja los descuentos de ese renglón (`DET_COMPROBANTES_DESCUENTOS`) solo con `IMPORTE`, con `NETO`,
    `EXENTO` e IVA en 0. Su `TOTAL` calculado queda en 0 (hoy da el doble del `IMPORTE`), como en las
    facturas exentas nativas;
  - pasa a `COMPROBANTES.NETO` el IVA neto de descuentos de ese renglón y lo resta de
    `COMPROBANTES.IVA`, sin tocar `TOTAL`;
  - antes de escribir, guarda los valores originales en una tabla de respaldo nueva;
  - con `P_SIMULAR = 1` solo devuelve el resumen (facturas, renglones, descuentos, IVA a corregir) sin
    grabar nada.
- Nueva tabla temporal `RESPALDOS_FIX_IVA_CRIPTAS` con los valores previos de cabecera, renglones y
  descuentos. Mientras exista, el rollback es un `UPDATE` desde ella. Después del `DROP`, el rollback
  es el script volcado.
- Las facturas sin saldo conservan el IVA migrado: 24.472 de contado sin crédito y 1.787 con crédito
  cancelado, concluido o sin cuotas pendientes.
- Las agrupaciones 11002, 11004 y 11005 ("ANT CRIPTAS…", **Gravado** en JakeMate) quedan fuera: su IVA es
  coherente con el artículo.
- Las 8 facturas de 2026 con el mismo síntoma (IVA 4.780,13) quedan fuera del SP. Durante el apply se
  revisan con la contadora y se decide qué hacer.
- Base de trabajo: **tepic-prod**, dentro de la excepción acordada para recupero de IVA hasta
  ~2026-12-01. La corrección de datos es propia de tepic-prod y no se replica.
- **El SP y la tabla son temporales**: existen solo mientras dura el change. Cuando el desarrollador
  valida el resultado, se borran de tepic-prod (decisión del desarrollador, 2026-11-23). Antes de borrar
  la tabla, el respaldo se vuelca a un script de reversión en `db-scripts/comprobantes/rollback/`. No se
  suben al repositorio de migraciones.

## Capabilities

### New Capabilities

- `comprobantes/correccion-iva-exento-migrado`: corrección de facturas migradas cuyo renglón de un
  artículo exento quedó grabado con IVA, solo si la factura tiene saldo, sin cambiar el total del
  comprobante, con simulación previa y respaldo reversible.

### Modified Capabilities

(ninguna)

## Impact

- **Formulario**: ninguno. Es una corrección de datos que corre el desarrollador en tepic-prod.
- **Tools MCP**: ninguna (no hay cambio estructural; `jk3-TEPIC` apunta a desarrollo).
- **BD (tepic-prod)**, scripts en `db-scripts/comprobantes/pendientes/`:
  - `CREATE TABLE RESPALDOS_FIX_IVA_CRIPTAS` (nueva).
  - `CREATE OR ALTER PROCEDURE PROC_FIX_IVA_CRIPTAS_MIGRADAS` (nuevo).
  - Ejecución del SP: `UPDATE` sobre `COMPROBANTES`, `DET_COMPROBANTES` y `DET_COMPROBANTES_DESCUENTOS`
    (11 cabeceras, 11 renglones y 8 descuentos según el relevamiento del 2026-11-23). `TOTAL`,
    `NETO_CALC` e `IVA_CALC` son columnas calculadas en esas tablas: no se escriben.
- **Triggers afectados por los `UPDATE`**: `TR_COMPROBANTES_UPD` (solo completa `FECHA_HORA_CARGA` si
  es nula: ninguna de las facturas alcanzadas la tiene nula) y `TR_COMPROBANTES_AU` (solo actúa al
  anular). `DET_COMPROBANTES` solo tiene trigger de borrado. Sin efectos laterales.
- **Objetos existentes**: no se modifica ningún SP, webservice, browser ni reporte, así que no aplica
  `JKMT_DONDE_SE_USA`. Cambia lo que devuelven, porque leen estos datos:
  - `PROC_LIST_RECUPERO_IVA` (vía `PRV_DET_FACTURA_RECUPERO_IVA`, panel 914 del exportador): las cuotas
    de esos créditos dejan de mostrar IVA y el importe queda en `NO_GRAVADO`.
  - `PROC_LIST_CRUCE_RECUPERO_IVA` (change `apt-tarea-5963-cruce-recupero-iva-mayor`): conviene volver a
    correr el cruce de septiembre de 2026 después de aplicar.
- **Fuera de alcance**: asientos contables (`MOD_VENTAS`), timbrados (`TIMBRADOS_XML_WS`), cuotas de los
  créditos y facturas sin saldo.
- **dependencias.json**: sin cambios.
- **Divergencia tepic-prod ↔ DESARROLLO**: esperable durante la excepción.
