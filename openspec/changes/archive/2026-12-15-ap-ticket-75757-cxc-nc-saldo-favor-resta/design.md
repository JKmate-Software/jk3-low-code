# Design

## Context

`PROC_CUENTAS_X_COBRAR_PLENITUD` arma el resultado con cuatro `FOR SELECT`: comprobantes con crédito,
movimientos de fondos con saldo a favor, comprobantes con saldo a favor (las NC) y facturas de cuotas
periódicas. El cambio está en el tercero. Motivación en proposal.md.

En `plenitud-test`, las NC pendientes de mayor importe están acreditadas en 1.3.05.05.01, así que restarlas
acerca la cartera al balance.

## Goals / Non-Goals

**Goals:**
- Corregir el signo en el origen, para que lo tomen el Excel y `PROC_GEN_CONTROL_INFORMES`.
- No cambiar los bloques de comprobantes con crédito ni la firma.

**Non-Goals:**
- Corregir datos de NC o asientos.
- Reconstruir el saldo a favor a la fecha de corte.

## Decisions

1. **Signo en el SP, no en los consumidores.** `0 - S.SALDO` en el bloque de NC, coherente con `NETO` y `TOTAL`,
   que ya salen negativos ahí, y con el código comentado del mismo SP. Invertirlo en
   `PROC_GEN_CONTROL_INFORMES` dejaría mal el Excel.
2. **Filtro `S.SALDO <> 0` en el `WHERE` de las NC.** Alternativa descartada: filtrar en el evento de
   exportación, que no cubre el control de informes.
3. **`A_CUENTA = 0` antes del bloque de cuotas periódicas.** En DESARROLLO la única factura de ese bloque sale hoy
   con `A_CUENTA` 5.060.000, heredado de una NC.
4. **El SQL parte de la versión que deja el script 107**, aplicado en DESARROLLO el 2026-12-15. Ese script excluye
   las cuotas anuladas (`CU.ANULADO = 0`) del bloque de comprobantes con crédito y comenta su `PLAN`; no toca el
   bloque de NC. Un `CREATE OR ALTER` sobre la versión anterior lo revertiría.
5. **Saldo actual, no a la fecha de corte.** `HIST_SALDOS_A_FAVOR` no alcanza para reconstruirlo: la NC
   C-0104-00015765 está consumida y no tiene historial. Una NC aplicada después del corte seguirá sin restar en
   un informe con fecha pasada.
6. **Movimientos de fondos sin cambios.** Ese bloque tiene el mismo signo, pero casi no devuelve filas:
   `FECHA_CORTE_1` se asigna dentro de un comentario, queda NULL y descarta los movimientos no revertidos.
   En `plenitud-test` hay 1.148 movimientos con saldo (70.123.052) que no aparecen. Incluirlos cambia la
   cartera y depende de en qué cuenta se contabilizan.

## Risks / Trade-offs

- [La cartera baja y el usuario lo nota] → Avisar en el ticket; diferencia esperada: el doble del saldo a favor.
- [`plenitud-test` no tiene el 107] → Ahí la cartera también baja por las cuotas anuladas: 131.697.570 al
  30/09/2026. Al comparar totales en Plenitud, separar ese efecto del de las NC.
- [Producción tiene una versión distinta a DESARROLLO con el 107] → Comparar el SP antes del pase.

## Migration Plan

1. Script 107 en DESARROLLO: aplicado el 2026-12-15.
2. Aplicado en DESARROLLO el 2026-12-15: `db-scripts/cuentas_por_cobrar_plenitud/aplicados/20261215-proc_cuentas_x_cobrar_plenitud_nc_saldo_favor.sql`.
3. Subir por migraciones al archivar.

Rollback: `db-scripts/cuentas_por_cobrar_plenitud/rollback/20261215-proc_cuentas_x_cobrar_plenitud_nc_saldo_favor-rollback.sql`.
