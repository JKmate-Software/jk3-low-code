# Tarea 6933 — Traslados de anticipos de clientes: listado para el asiento de ajuste

Change: `apt-tarea-6933-traslados-anticipos-duplicados` · Base: tepic-prod · Corrección aplicada el
2026-11-24 con `PROC_FIX_TRASLADOS_ANT_CLI` (fuente: `FIX_TRASL_ANT_CLI_CASOS`, estado `APLICADO`).

## Qué se corrigió en fondos

- **Duplicados** (5 traslados, $120.230,01): un cobro trasladado más de una vez. Queda vigente el
  primer traslado cargado; los demás se desvincularon del cobro y de las cuotas. Conservan su total,
  sus renglones y su asiento.
- **Excesos** (6 traslados, $87.700): un traslado por más que el cobro. El traslado quedó por el
  importe correcto y se creó un movimiento nuevo por la diferencia (columna "Movimiento exceso"),
  sin cobro asociado y con el **mismo asiento** que el original.
- **Vínculo de cuotas** (33 cuotas reapuntadas): las cuotas apuntaban a otro traslado del mismo cobro
  (a veces uno de $0). No genera ajuste contable; corrige el listado de Recupero de IVA.

No se modificó ni generó ningún asiento contable. El ajuste lo registra contabilidad.

## Regla del asiento de ajuste

El ajuste revierte el traslado de más: **DEBE la cuenta del renglón haber** del traslado y **HABER la
cuenta del renglón debe**. En todos los casos el traslado fue DEBE `23 ENGANCHES` / HABER
`151 CLIENTES CONTADO`, así que el ajuste es:

| Cuenta | Debe | Haber |
|---|---|---|
| 151 CLIENTES CONTADO | importe del mes | |
| 23 ENGANCHES | | importe del mes |

## Resumen por mes (un asiento por período)

| Período | Cuenta debe del traslado | Cuenta haber del traslado | Traslados | Importe de ajuste |
|---|---|---|---:|---:|
| 2026-01 | 23 ENGANCHES | 151 CLIENTES CONTADO | 2 | 9.795,00 |
| 2026-02 | 23 ENGANCHES | 151 CLIENTES CONTADO | 1 | 85.365,00 |
| 2026-03 | 23 ENGANCHES | 151 CLIENTES CONTADO | 3 | 21.325,00 |
| 2026-04 | 23 ENGANCHES | 151 CLIENTES CONTADO | 2 | 72.075,00 |
| 2026-05 | 23 ENGANCHES | 151 CLIENTES CONTADO | 2 | 10.075,01 |
| 2026-07 | 23 ENGANCHES | 151 CLIENTES CONTADO | 1 | 9.295,00 |
| **Total** | | | **11** | **207.930,01** |

Control: el total coincide con `SUM(IMPORTE_AJUSTE)` de los casos `APLICADO` (207.930,01).

## Detalle por traslado (respaldo del asiento)

| Período | Cobro | Total cobro | Cliente | Traslado | Origen | Fecha | Asiento | Total traslado | Clase | Importe correcto | Ajuste | Movimiento exceso |
|---|---|---:|---:|---|---|---|---:|---:|---|---:|---:|---|
| 2026-01 | A-P000-00004488 | 9.295,00 | 25996 | T-AC00-00016042 | JK3 | 2026-01-21 | 721972 | 9.295,00 | DUPLICADO | 0,00 | 9.295,00 | |
| 2026-01 | R-0004-00001058 | 500,00 | 122760 | T-AC00-00014980 | JK3 | 2026-01-31 | 567523 | 1.000,00 | EXCESO | 500,00 | 500,00 | T-AC00-00017948 |
| 2026-02 | A-H001-00032420 | 86.940,00 | 123516 | T-AC00-00015176 | JK3 | 2026-02-28 | 682854 | 85.365,00 | DUPLICADO | 0,00 | 85.365,00 | |
| 2026-03 | A-H001-00032378 | 16.275,00 | 22790 | T-AC00-00014194 | JK3 | 2026-03-02 | 602973 | 16.275,00 | DUPLICADO | 0,00 | 16.275,00 | |
| 2026-03 | A-H001-00032463 | 4.050,00 | 3633 | T-AC00-00014341 | JK3 | 2026-03-20 | 603120 | 8.100,00 | EXCESO | 4.050,00 | 4.050,00 | T-AC00-00017949 |
| 2026-03 | R-0002-00003502 | 1.000,00 | 29059 | T-AC00-00015092 | JK3 | 2026-03-27 | 603339 | 2.000,00 | EXCESO | 1.000,00 | 1.000,00 | T-AC00-00017950 |
| 2026-04 | A-H004-00032311 | 62.000,00 | 249957 | T-AC00-00014581 | JK3 | 2026-04-14 | 531287 | 124.000,00 | EXCESO | 62.000,00 | 62.000,00 | T-AC00-00017951 |
| 2026-04 | A-P000-00004621 | 11.650,00 | 6701 | T-AC00-00015124 | JK3 | 2026-04-15 | 568521 | 21.725,00 | EXCESO | 11.650,00 | 10.075,00 | T-AC00-00017952 |
| 2026-05 | A-P000-00004653 | 10.075,00 | 250325 | T-AC00-00014863 | JK3 | 2026-05-08 | 672761 | 20.150,00 | EXCESO | 10.075,00 | 10.075,00 | T-AC00-00017953 |
| 2026-05 | C-C004-00020571 | 100,00 | 36822 | T-AC00-00015303 | JK3 | 2026-05-25 | 665621 | 0,01 | DUPLICADO | 0,00 | 0,01 | |
| 2026-07 | A-P000-00004747 | 9.295,00 | 122625 | T-AC00-00016295 | JK3 | 2026-07-28 | 718781 | 9.295,00 | DUPLICADO | 0,00 | 9.295,00 | |

Total cobro y total traslado son los valores **anteriores** a la corrección. Los traslados con
exceso quedaron por el "Importe correcto"; el "Movimiento exceso" tiene el importe del ajuste y el
mismo asiento que el traslado original.

## Casos que quedaron para revisión manual

Ninguno tiene ajuste: son cobros cuyas cuotas no se pudieron reasignar solo por importe. No se
modificaron.

| Cobro | Traslados | Motivo |
|---|---|---|
| A-G001-00009230 | T-AC00-00000024 ($450), T-AC00-00000026 ($2.788), T-AC00-00000025 ($0) | Cuotas del crédito 142350 en $0 |
| A-H004-00032029 | T-AC00-00000068 ($8.800), T-AC00-00015301 ($57.666,99) | Crédito 142162 ($21.852,19) no coincide con un único traslado |
| R-SBR0-00001128 | T-AC00-00000111 ($13.299,99), T-AC00-00000112 ($68.804), T-AC00-00000113 ($200), T-AC00-00014917 ($200,01) | Crédito 145076 ($400,01) no coincide con un único traslado |
| A-P000-00004526 | T-AC00-00014999 ($600), T-AC00-00015000 ($17.350) | Cuotas periódicas de la configuración 45212 ($7.275) |
| A-P000-00004620 | T-AC00-00015118 ($85.365), T-AC00-00015119 ($10.642,50) | Cuotas periódicas de la configuración 129421 ($1.575) |
| A-H004-00032315 | T-AC00-00014635 ($8.800), T-AC00-00015150 ($500), T-AC00-00015830 ($0), T-AC00-00016248 ($0) | Cuotas del crédito 122587 en $0 |
| A-H001-00032548 | T-AC00-00014766 ($94.850), T-AC00-00014767 ($9.295) | Cuotas periódicas de la configuración 129443 ($1.575) |
| R-0000-00003583 | T-AC00-00016157 ($1.000), T-AC00-00016171 ($2.150) | Crédito 147254 ($3.150) repartido en dos traslados |
| R-0000-00004123 | T-AC00-00015772 ($500) | El cobro no tiene cuotas trasladadas |
