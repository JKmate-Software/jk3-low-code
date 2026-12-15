# Tarea 6957: ajuste de asientos de NC dobles y Recupero de IVA

Change: `apt-tarea-6957-ajuste-asientos-nc-dobles`. Excel para la contadora:
[6957-ajuste-asientos-nc-dobles.xlsx](6957-ajuste-asientos-nc-dobles.xlsx).

## Recupero de IVA: no está afectado

Consultado en tepic-prod (solo lectura) el 2026-11-25:

- Las filas de descuento de `CUOTAS` (`MONTO = 0`, `DESCUENTO > 0`) ya apuntan a la NC corregida, con
  el importe correcto y la `FECHA_RENDICION` del cobro original. Por ejemplo, N-0000-00000286 (504,93)
  pasa a N-0000-00001190 (62,83 + 54,32 + 51,16 = 168,31), con el cobro de febrero.
- `PROC_LIST_RECUPERO_IVA` agrupa por `CU.FECHA_RENDICION`, así que toma la NC correcta en el mes del
  cobro. Ninguna de las 1.798 NC originales sigue vinculada a `CUOTAS`.
- Los reportes generados antes del 21/11/2026 no descontaban NC: sumaban solo `MONTO`, así que las NC
  dobles nunca entraron al reporte. Si los períodos declarados tienen diferencias, vienen del cambio
  del 21/11, no de las NC dobles.
- Hay un caso que no es de la lista y queda fuera del change: N-0002-00002967 (talonario 10281,
  anulada) sigue vinculada a 2 filas de `CUOTAS` (cobro 628924, junio, 102,64).

## Asientos: qué se hizo

- **Base:** copia de tepic-prod del 25/11/2026 (alias `tepic-isr`). Antes de usarla se comparó con
  prod: 1.787 NC, 167 con segunda reemisión y total vigente 611.503,15 en las dos bases. Además ya
  tenía la corrección de alícuotas a 2 decimales.
- **Regeneración:** el asiento de módulo de cada NC corregida se regeneró con
  `GENERAR_ASIENTO_COMPROBANTE`, el generador del sistema (`TMP_NCD_REGENERAR`). Dio 1.787 `OK`, sin
  errores.
- **Comparación:** el asiento contable vigente (lo que está en el mayor) contra el asiento regenerado,
  los dos netos por cuenta.

## Resultado

| Período | NC | Ajuste debe = haber |
|---|---:|---:|
| 2026-01 | 141 | 60.161,00 |
| 2026-02 | 313 | 160.269,61 |
| 2026-03 | 323 | 74.210,17 |
| 2026-04 | 267 | 127.462,84 |
| 2026-05 | 248 | 101.913,91 |
| 2026-06 | 220 | 92.363,88 |
| 2026-07 | 234 | 102.183,13 |
| 2026-08 | 41 | 18.476,72 |

- **CLIENTES CONTADO (4104):**
  - actual 1.343.846,13, que es exactamente el total de las NC originales dobles;
  - debió ser 611.346,05;
  - diferencia 732.500,08.
- **Total de las NC vigentes:** 611.503,15. Los 157,10 contra el 4104 regenerado son de una sola NC
  (ver abajo).
- **Cierre:** cada período cierra (debe = haber) y el detalle coincide con el resumen por período y
  cuenta.

### Casos de control (331 NC, hoja "Controles")

- **N-0001-00005591** (original N-0001-00001420, 157,10): al regenerarla, el sistema manda el total a
  3974 DEVOLUCIONES A CLIENTES y no a 4104, por las reglas contables vigentes. Está balanceada. Hay que
  revisarla con la contadora.
- **331 NC con otra fecha en el asiento regenerado:** no afectan el ajuste, porque el período sale del
  asiento vigente.
  - 167 segundas reemisiones: el generador las fecha el 19/10/2026 (`FECHA_CONTABLE` de la NC nueva).
  - 164 reemitidas una vez: quedan en el mismo mes, salvo 1 que pasa de abril a mayo.
- **Sin problemas de proceso:** ninguna NC con error, sin cuenta, desbalanceada ni con el total
  modificado al regenerar.

### Cuentas que cambian

- **Solo en el asiento actual:**
  - 50 IVA TRASLADADO;
  - 249 IVA POR TRASLADAR VENTAS CONTADO;
  - 1313/1316, cuentas de orden de criptas (1 peso por NC);
  - 812/818 (CP UI).
- **Solo en el asiento regenerado:**
  - 543, 570 y 573 (cuentas de venta PREV);
  - 548 TERRENO NICHOS OB/OBRA (EXENTAS CP);
  - 3974 DEVOLUCIONES A CLIENTES.
- **Por qué:** el asiento regenerado resuelve las cuentas con la configuración actual de reglas y
  artículos, que pudo cambiar desde enero–agosto. Por eso conviene que la contadora revise estas
  cuentas antes de cargar el ajuste.

### Corrección hecha durante el análisis

`TEPIC_NCDOBLES_REHACER.TOTAL_ORIGINAL` trae el total corregido, no el de la NC doble (suma
611.510,92). Por eso en las consultas de comparación (`tepic-test-02-...sql`) el total original sale
de `COMPROBANTES.TOTAL` de la NC original. Con ese criterio, el 4104 actual cuadra en las 1.787 NC:
no aparecen los ~22 casos que se esperaban.
