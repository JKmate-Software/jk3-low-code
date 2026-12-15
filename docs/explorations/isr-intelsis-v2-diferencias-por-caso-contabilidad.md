# Reporte ISR al 31/12/2025 — Diferencias contra el Excel de Intelisis, por caso

**Fecha:** 24/11/2026 · **Excel:** "2026 Analisis Contratos al 31 de DIC Inicial (Depurado)"

Comparamos renglón por renglón el Excel de Intelisis contra el reporte de ISR de JakeMate: **21.367
renglones de cada lado**, uno por producto. En saldo, devoluciones, cancelaciones y estatus de
otorgamiento quedan las diferencias de abajo, agrupadas por caso. Para cada caso se indica **qué se
decidió**, cuándo, y qué significa en el reporte.

## Totales

| Columna | Excel de Intelisis | JakeMate | Diferencia | Se explica por |
|---|---:|---:|---:|---|
| Saldo total | $147.583.361,91 | $147.982.798,96 | −$399.437,05 | Caso 1 (−$399.423,14) y redondeos de centavos (−$13,91) |
| Devolución sin IVA | $809.066,89 | $771.164,60 | +$37.902,29 | Caso 1 (contrato MA8506) |
| Devolución IVA | $35.521,14 | $35.521,14 | $0,00 | — |
| Cancelación sin IVA | $98.148.073,70 | $97.745.860,65 | +$402.213,05 | Caso 1 |
| Cancelación IVA | $6.223.530,11 | $6.201.420,02 | +$22.110,09 | Caso 1 |

Todas las diferencias de importes son del **caso 1**. El caso 2 cruza saldos entre productos del mismo
contrato y suma $0.

---

## Caso 1 — Contratos cancelados en enero de 2026 (7 contratos, 9 renglones)

**Qué pasa.** Estos contratos estaban **vigentes al 31/12/2025** y se cancelaron en enero de 2026. El
Excel los informa como cancelados en el reporte de 2025: cancelación con importe, saldo $0 y
"Otorgado". JakeMate los informa como estaban al 31/12/2025: vigentes, con su saldo, sin cancelación y
"No Otorgado".

**Decisión (21/11/2026, Contabilidad — situación C, opción B):** JakeMate está bien. En el reporte de
2025 va el saldo; **la cancelación se informa en el reporte de 2026**, no en el de 2025.

| Contrato | Producto | Cancelado el | Excel: cancelación (sin IVA + IVA) | Excel: saldo | JakeMate: saldo |
|---|---|---|---:|---:|---:|
| BR4805 | ATAU-4437 | 02/01/2026 | $21.465,52 + $3.434,48 | $24.900,00 | $24.900,00 |
| CEN7039 | SERV-0007 | 15/01/2026 | $23.161,81 + $3.705,89 | $0,00 | $26.867,70 |
| CEN7039 | ATAU-4200 | 15/01/2026 | $19.921,98 + $3.187,52 | $0,00 | $23.109,50 |
| CEN7163 | ATAU-4400 | 15/01/2026 | $25.814,66 + $4.130,34 | $0,00 | $29.945,00 |
| CEN7260 | SERV-0007 | 14/01/2026 | $25.617,24 + $4.098,76 | $0,00 | $29.716,00 |
| CEN7260 | ATAU-4200 | 14/01/2026 | $22.206,90 + $3.553,10 | $0,00 | $25.760,00 |
| MA11305 | LOCAL-0133 | 17/01/2026 | $131.052,00 + $0,00 | $0,00 | $131.052,00 |
| MA8506 | LOCAL-0109 | 14/01/2026 | $24.360,94 + $0,00, **más devolución $37.902,29** | $0,00 | $24.360,94 |
| MA9946 | LOCAL-0129 | 15/01/2026 | $108.612,00 + $0,00 | $0,00 | $108.612,00 |

- BR4805: el Excel informa el importe **dos veces**, como saldo y como cancelación.
- MA8506: el Excel informa además una devolución de $37.902,29. Es toda la diferencia de devoluciones
  del reporte.

> **Para confirmar.** En el **saldo** se tomó el criterio contrario. El Excel descuenta del saldo al
> 31/12/2025 los **pagos de enero de 2026** (hasta el 18/01/2026 aproximadamente). En unos 3.250
> contratos el reporte de JakeMate se ajustó para informar ese mismo saldo del Excel, así que hoy no
> aparecen como diferencia.
>
> Es decir: los **pagos** de enero de 2026 se tomaron en 2025, pero las **cancelaciones** de enero de
> 2026 no. ¿Es correcto así, o los dos movimientos de enero deberían tratarse igual?

---

## Caso 2 — Saldo cruzado entre los dos productos del mismo contrato (14 contratos PVA)

**Qué pasa.** Son contratos con dos productos (SERV-0031 y SERV-0010). El saldo que el Excel informa
en un producto, JakeMate lo informa en el otro, y al revés. El total de cada contrato es el mismo en
los dos lados.

**Decisión (21/11/2026, desarrollo):** se acepta sin ajuste, porque es un reparto del saldo entre los
productos del mismo contrato. Se aceptaron los 11 primeros. **PVA2486, PVA2511 y PVA2560 aparecen
recién ahora**, porque ahora la comparación es por producto. Falta confirmar que valga lo mismo para
esos 3.

| Contrato | Excel SERV-0031 | Excel SERV-0010 | JakeMate SERV-0031 | JakeMate SERV-0010 |
|---|---:|---:|---:|---:|
| PVA2225 | $6.818,75 | $6.368,75 | $6.368,75 | $6.818,75 |
| PVA2263 | $3.821,25 | $3.373,68 | $3.373,68 | $3.821,25 |
| PVA2265 | $16.223,33 | $15.456,69 | $15.456,69 | $16.223,33 |
| PVA2268 | $5.011,62 | $5.584,90 | $5.584,90 | $5.011,62 |
| PVA2272 | $15.941,54 | $15.726,42 | $15.726,42 | $15.941,54 |
| PVA2330 | $16.761,71 | $17.040,83 | $17.040,83 | $16.761,71 |
| PVA2357 | $16.782,64 | $17.029,11 | $17.029,11 | $16.782,64 |
| PVA2383 | $6.531,51 | $7.000,00 | $7.000,00 | $6.531,51 |
| PVA2402 | $17.753,08 | $17.714,24 | $17.714,24 | $17.753,08 |
| PVA2419 | $16.572,79 | $16.782,64 | $16.782,64 | $16.572,79 |
| PVA2486 (nuevo) | $10.654,17 | $10.549,29 | $10.549,29 | $10.654,17 |
| PVA2511 (nuevo) | $18.469,17 | $18.470,83 | $18.470,83 | $18.469,17 |
| PVA2531 | $18.065,64 | $18.113,33 | $18.113,33 | $18.065,64 |
| PVA2560 (nuevo) | $18.470,83 | $18.451,29 | $18.451,29 | $18.470,83 |

---

## Caso 3 — Estatus de otorgamiento: servicio realizado en 2026 (250 renglones)

**Qué pasa.** El Excel los informa como **"No Otorgado"**. JakeMate los informa como "Otorgado" (183)
o "Parcialmente Otorgado" (67), porque el servicio se realizó **durante 2026** (del 20/01 al
24/11/2026). JakeMate muestra el estatus de hoy, no el del 31/12/2025.

**Decisión:** no hubo una decisión explícita. Por lo acordado en el caso 1 (se informa la situación
al 31/12/2025), **el Excel está bien**. Hay que corregir el reporte de JakeMate para que tome el
estatus a la fecha de corte.

**Corregido (25/11/2026).** El reporte de JakeMate ahora informa el estatus al 31/12/2025: estos 250
renglones salen "No Otorgado", igual que el Excel.

Contratos por mes del primer servicio. "(P)" marca los que JakeMate informa como "Parcialmente
Otorgado".

- **Enero 2026 (9):** BR4668 ATAU-4437 · PVA2317 ATAU-4438 · PVA2572 SERV-0029 · CEN5711 SERV-0007 y ATAU-4400 · MA9896 LOCAL-0129 (P) · PVA1066 SERV-0023 y ATAU-4401 · MA11277 LOCAL-0133
- **Febrero (27):** MA9445 LOCAL-0116 (P) · CEN6723 SERV-0007 · FRE1227 SERV-0018 y ATAU-4200 · MA10851 LOCAL-0131 (P) · FRE1173 SERV-0018 y ATAU-4400 · MA5736 LOCAL-0084 (P) · FRE1309 SERV-0018 · MA10843 SERV-0027 · BR2110 SERV-0021 y ATAU-4100 · CEN5815 SERV-0007 y ATAU-4600 · CEN7032 SERV-0007 y ATAU-4200 · MA10897 LOCAL-0132 (P) · PVA1682 SERV-0009 y ATAU-4200 · FRE1302 SERV-0018 · MA5486 LOCAL-0084 (P) · MA8968 LOCAL-0109 (P) · CEN4496 SERV-0007 · MA9460 LOCAL-0109 (P) · CEN4816 ATAU-4200 · MA10605 LOCAL-0131 · MA5232 LOCAL-0071 (P)
- **Marzo (24):** BR4478 ATAU-4437 · MA10932 LOCAL-0086 · MA9846 LOCAL-0129 (P) · CEN5198 ATAU-4400 · CEN7134 SERV-0007 y SERV-0027 · CEN4999 SERV-0007 · CEN5554 ATAU-4200 y SERV-0005 · MA11097 LOCAL-0139 (P) · MA6545 LOCAL-0061 (P) · MA8763 LOCAL-0113 (P) · PVA2170 ATAU-4112 y SERV-0029 · MA9339 LOCAL-0109 (P) · MA9236 LOCAL-0109 (P) · PVA1798 SERV-0023, ATAU-4200 y SERV-0027 · MA9106 LOCAL-0109 (P) · BR2858 SERV-0021 y ATAU-4110 · CEN4738 SERV-0007 y ATAU-4200
- **Abril (38):** CEN7109 SERV-0007 y ATAU-4200 · MA7258 LOCAL-0100 (P) · BR2719 SERV-0008 y ATAU-4100 · CEN4217 SERV-0009 y ATAU-4400 · MA6906 LOCAL-0100 (P) · MA8893 LOCAL-0109 (P) · MA6239 LOCAL-0026 (P) · MA8193 LOCAL-0100 (P) · CEN5410 SERV-0007 y ATAU-4400 · CEN6637 SERV-0007 y ATAU-4200 · MA6482 LOCAL-0083 (P) · MA9297 LOCAL-0109 (P) · CEN7069 SERV-0007 · MA10952 LOCAL-0130 (P) · PVA1386 SERV-0009 y ATAU-4401 · CEN4030 ATAU-4400 · BR3209 SERV-0008 y ATAU-4110 · CEN4336 SERV-0005 y ATAU-4820 · BR3348 SERV-0008 y ATAU-4110 · CEN5375 SERV-0007 y ATAU-4400 · CEN4316 SERV-0007 y ATAU-4200 · CEN6383 SERV-0007 y ATAU-4400 · CEN4425 SERV-0007 y ATAU-4200 · PVA1959 ATAU-4112 y SERV-0029
- **Mayo (35):** BR3465 SERV-0021 y ATAU-4100 · CEN6243 LOCAL-0109 (P), SERV-0009 y ATAU-4200 · MA11400 LOCAL-0134 (P) · CEN6532 SERV-0007 · MA8344 LOCAL-0108 (P) · FRE1223 SERV-0018 y ATAU-4200 · CEN5773 SERV-0007 y ATAU-4400 · MA10398 LOCAL-0126 (P) · MA7615 LOCAL-0100 (P) · CEN6281 LOCAL-0109 (P), SERV-0007 y ATAU-4200 · CEN6303 SERV-0007 · CEN7056 SERV-0007 y ATAU-4200 · CEN7217 SERV-0007 y ATAU-4400 · MA10948 SERV-0027 · CEN5320 SERV-0007 y ATAU-4200 · MA6636 LOCAL-0096 (P) · CEN6656 SERV-0007 y ATAU-4400 · MA10782 LOCAL-0104 (P) · FRE957 SERV-0018 y ATAU-4200 · MA11377 LOCAL-0133 (P) · PVA1860 SERV-0023, ATAU-4401 y SERV-0027
- **Junio (17):** CEN5514 SERV-0007 y ATAU-4400 · MA7218 LOCAL-0099 (P) · CEN3719 SERV-0007 y ATAU-4400 · PVA1414 SERV-0023 y ATAU-4401 · MA10666 LOCAL-0109 (P) · PVA2205 ATAU-4438 · BR2221 SERV-0008 y ATAU-4110 · MA7434 LOCAL-0100 (P) · PVA2057 ATAU-4438 y SERV-0029 · CEN5178 SERV-0007 y ATAU-4400 · MA9769 LOCAL-0108
- **Julio (33):** BR5310 ATAU-4437 · BR2276 SERV-0008 y ATAU-4100 · MA8037 LOCAL-0100 (P) · BR2226 SERV-0008 y ATAU-4100 · CEN4509 SERV-0007 y ATAU-4400 · PVA1021 SERV-0009 y ATAU-4401 · MA7553 LOCAL-0100 (P) · MA9637 SERV-0028 · MA11342 LOCAL-0140 (P) · MA9969 LOCAL-0125 (P) · PVA1108 SERV-0009 y ATAU-4200 · MA10756 LOCAL-0127 (P) · MA5832 LOCAL-0032 (P) · FRE835 SERV-0018 y ATAU-4400 · FRE1178 SERV-0018 y ATAU-4400 · MA9998 LOCAL-0125 (P) · BR3135 SERV-0021 y ATAU-4100 · BR3151 SERV-0008 y ATAU-4110 · CEN5464 ATAU-4400 · BR5324 ATAU-4437 · CEN3915 SERV-0007 · MA11073 LOCAL-0119 (P) · MA6701 LOCAL-0061 (P) · PVA2257 ATAU-4112
- **Agosto (19):** MA9165 LOCAL-0109 (P) · CEN5869 ATAU-4400 · MA5061 LOCAL-0043 (P) · CEN5342 SERV-0007, ATAU-4100, SERV-0005 y ATAU-4820 · CEN6364 ATAU-4200 · FRE1004 SERV-0018 y ATAU-4400 · PVA2278 ATAU-4438 · MA11323 LOCAL-0134 (P) · MA10352 LOCAL-0130 (P) · PVA1791 SERV-0009 y ATAU-4401 · FRE658 SERV-0018 y ATAU-4400 · FRE822 SERV-0018 y ATAU-4400
- **Septiembre (16):** BR2011 SERV-0008 y ATAU-4110 · MA6868 LOCAL-0036 (P) · MA7123 LOCAL-0100 (P) · MA7697 LOCAL-0100 (P) · MA10031 LOCAL-0126 (P) · MA6662 LOCAL-0061 (P) · MA11317 LOCAL-0134 (P) · PVA2230 ATAU-4112 · PVA1335 SERV-0005 y ATAU-4820 · PVA2324 ATAU-4438 · BR3953 ATAU-4437 · MA9440 LOCAL-0108 (P) · PVA1551 SERV-0023 y ATAU-4401
- **Octubre (16):** MA7252 LOCAL-0101 (P) · MA7149 LOCAL-0100 (P) · PVA1930 ATAU-4438 · CEN6899 SERV-0007 y ATAU-4200 · MA6282 LOCAL-0061 (P) · CEN5796 SERV-0007 y ATAU-4400 · MA5102 LOCAL-0084 (P) · MA7207 LOCAL-0098 (P) · MA7764 LOCAL-0100 (P) · BR3078 SERV-0021 y ATAU-4110 · MA10012 LOCAL-0129 (P) · PVA1497 SERV-0005 y ATAU-4820
- **Noviembre (16):** CEN6906 SERV-0007 y ATAU-4200 · MA6550 LOCAL-0061 (P) · MA9188 LOCAL-0109 (P) · MA7677 LOCAL-0100 (P) · MA9351 LOCAL-0109 (P) · FRE805 SERV-0018 y ATAU-4200 · FRE1190 SERV-0018 · FRE1204 ATAU-4400 · PVA1240 SERV-0023 y ATAU-4401 · CEN5459 SERV-0007 y ATAU-4600 · MA5211 LOCAL-0044 · MA5774 LOCAL-0061

---

## Caso 4 — Estatus de otorgamiento: el Excel toma servicios de enero de 2026 (17 renglones)

**Qué pasa.** Es el mismo problema del caso 1, pero en el estatus. El Excel informa "Otorgado" por un
servicio realizado en **enero de 2026** (del 06/01 al 20/01). Al 31/12/2025 todavía no estaban
otorgados.

**Decisión:** la del caso 1 (opción B): se informa como estaba al 31/12/2025. **JakeMate informa "No
Otorgado"** desde el 25/11/2026.

Antes de esa corrección solo se veían 3 renglones. Los otros **14 coincidían con el Excel** porque
JakeMate informaba el estatus de hoy; con el estatus al 31/12/2025 pasan a ser diferencia (marcados
"nuevo").

| Contrato | Producto | Servicio | Excel | JakeMate (al 31/12/2025) |
|---|---|---|---|---|
| PVA2569 | SERV-0029 (nuevo) | 06/01/2026 | Otorgado | No Otorgado |
| PVA2569 | ATAU-4438 (nuevo) | 06/01/2026 | Otorgado | No Otorgado |
| BR4545 | ATAU-4437 (nuevo) | 07/01/2026 | Otorgado | No Otorgado |
| PVA2513 | ATAU-4438 (nuevo) | 07/01/2026 | Otorgado | No Otorgado |
| BR4529 | ATAU-4307 (nuevo) | 13/01/2026 | Otorgado | No Otorgado |
| CEN6270 | SERV-0007 (nuevo) | 13/01/2026 | Otorgado | No Otorgado |
| CEN6270 | ATAU-4200 (nuevo) | 13/01/2026 | Otorgado | No Otorgado |
| CEN7027 | SERV-0007 (nuevo) | 13/01/2026 | Otorgado | No Otorgado |
| CEN7027 | ATAU-4200 (nuevo) | 13/01/2026 | Otorgado | No Otorgado |
| MA7962 | LOCAL-0100 | 13/01/2026 | Otorgado | No Otorgado |
| MA10969 | SERV-0027 (nuevo) | 17/01/2026 | Otorgado | No Otorgado |
| MA6822 | LOCAL-0061 | 17/01/2026 | Otorgado | No Otorgado |
| MA5212 | SERV-0005 (nuevo) | 19/01/2026 | Otorgado | No Otorgado |
| MA5212 | ATAU-4820 | 19/01/2026 | Otorgado | No Otorgado |
| CEN6923 | SERV-0007 (nuevo) | 20/01/2026 | Otorgado | No Otorgado |
| FRE861 | SERV-0018 (nuevo) | 20/01/2026 | Otorgado | No Otorgado |
| FRE861 | ATAU-4400 (nuevo) | 20/01/2026 | Otorgado | No Otorgado |

> Si Contabilidad decide tomar los movimientos de enero de 2026 también en el estatus (como en el
> saldo, ver la nota del caso 1), estos 17 renglones volverían a "Otorgado".

---

## Caso 5 — Estatus de otorgamiento: contratos cancelados que JakeMate informa "No Otorgado" (11 renglones)

**Qué pasa.** Son contratos cancelados en 2025 o antes. El Excel los informa como "Otorgado"; JakeMate,
como "No Otorgado".

**Decisión (24/11/2026):** un contrato **cancelado se informa como "Otorgado"**. El Excel está bien.
Hay que corregir el reporte de JakeMate.

**Corregido (25/11/2026).** Estos 11 renglones salen "Otorgado", igual que el Excel.

MA7545 (LOCAL-0099, cancelado el 31/12/2025) · MA10269 (LOCAL-0130) · MA10326 (LOCAL-0129) ·
MA10342 (LOCAL-0129) · MA10361 (LOCAL-0130) · MA10414 (LOCAL-0130) · MA10541 (LOCAL-0130) · MA10607
(LOCAL-0131) · MA10811 (LOCAL-0131) · MA11111 (LOCAL-0133) · MA11274 (LOCAL-0134)

Los otros 9 contratos cancelados con esta misma diferencia son del caso 1: cancelados en enero de
2026, así que al 31/12/2025 **no** estaban cancelados y JakeMate está bien.

---

## Caso 6 — Locales "Parcialmente Otorgado" con servicio en 2025 o antes (10 renglones) — PENDIENTE

**Qué pasa.** Son locales con algunos espacios ya usados (el primer servicio es de 2025 o antes).
JakeMate los informa como **"Parcialmente Otorgado"**; el Excel, como **"Otorgado"**. En otros 101
locales los dos lados dicen "Parcialmente Otorgado".

**Decisión: pendiente.** Para el reporte, un local con algunos espacios usados, ¿es "Parcialmente
Otorgado" (como JakeMate y como los otros 101 del Excel) u "Otorgado"?

| Contrato | Producto | Primer servicio |
|---|---|---|
| MA6197 | LOCAL-0037 | 14/07/2022 |
| MA7458 | LOCAL-0100 | 17/01/2024 |
| MA7582 | LOCAL-0100 | 27/08/2024 |
| MA6611 | LOCAL-0036 | 03/01/2025 |
| MA6776 | LOCAL-0084 | 27/01/2025 |
| MA8147 | LOCAL-0100 | 05/03/2025 |
| MA6682 | LOCAL-0084 | 08/03/2025 |
| MA9084 | LOCAL-0109 | 23/07/2025 |
| MA5875 | LOCAL-0084 | 07/08/2025 |
| MA6439 | LOCAL-0060 | 09/10/2025 |

---

## Caso 7 — JakeMate informa "Otorgado" sin ningún servicio registrado (8 renglones) — CERRADO

**Qué pasa.** El Excel los informa como "No Otorgado". JakeMate los informa como "Otorgado", pero no
tienen ningún servicio cargado.

**Decisión (IT, 26/11/2026):**
- CEN6084, CEN6364 y CEN7134 deben quedar como Intelisis ("No Otorgado").
- Los 4 locales concluidos (MA6637, MA6970, MA9796 y MA9884) están bien en JakeMate como "Otorgado".

**Corregido (27/11/2026, tarea 6982).** El estado de otorgamiento de CEN6084, CEN6364 y CEN7134 pasó
a "No Otorgado" en el sistema. Sus 4 renglones del reporte ya coinciden con el Excel.

| Contrato | Producto | Estado del contrato | Resultado |
|---|---|---|---|
| CEN6084 | SERV-0007 | Activo | Corregido: No Otorgado |
| CEN6084 | ATAU-4400 | Activo | Corregido: No Otorgado |
| CEN6364 | SERV-0007 | Vigente | Corregido: No Otorgado |
| CEN7134 | ATAU-4200 | Vigente | Corregido: No Otorgado |
| MA6637 | LOCAL-0041 | Concluido | Queda Otorgado |
| MA6970 | LOCAL-0100 | Concluido | Queda Otorgado |
| MA9796 | LOCAL-0109 | Concluido | Queda Otorgado |
| MA9884 | LOCAL-0129 | Concluido | Queda Otorgado |

---

## Caso 8 — Reporte de enero de 2026: ventas de contado (20 contratos) — CORREGIDO

**Qué pasa.** El reporte de ISR de enero de 2026 (al 31/01/2026, corte 31/12/2025) informaba 20
contratos que no deberían salir (`workspace/isr/ISR Enero 2026.xlsx`). Son ventas de contado de enero
de 2026: condición de venta 68 "CONTADO CTTO" (plazo 0 meses), sin cuotas, pagadas al firmar.

**Causa.** El reporte ya excluía el contado (plazo 0 y 3 cuotas o menos), pero solo en las ventas
migradas, anteriores al 01/01/2026. Las ventas cargadas directamente en JakeMate no pasaban por esa
regla.

**Corrección (25/11/2026, tarea 6951, cambio p de `PROC_CONSULTA_ISR_TEPIC`).** La regla del contado
vale para todas las ventas, con el mismo criterio. Los 20 contratos dejan de salir: el reporte de enero
pasa de 21.621 a 21.601 renglones. En todo 2026 hay 165 contratos de contado (condiciones 68 y 77), que
tampoco salen en los meses siguientes. El reporte al 31/12/2025 no cambia.

| Contrato | Fecha | Total |
|---|---|---:|
| 142314 | 06/01/2026 | $68.295,00 |
| 142316 | 06/01/2026 | $12.589,20 |
| 142319 | 06/01/2026 | $15.498,00 |
| 142328 | 06/01/2026 | $15.498,00 |
| 142329 | 06/01/2026 | $14.998,00 |
| 142333 | 10/01/2026 | $27.000,00 |
| 142336 | 12/01/2026 | $11.005,00 |
| 142340 | 16/01/2026 | $41.534,01 |
| 142353 | 19/01/2026 | $11.500,00 |
| 142355 | 17/01/2026 | $27.230,00 |
| 144830 | 20/01/2026 | $38.700,00 |
| 144831 | 20/01/2026 | $47.187,50 |
| 144836 | 20/01/2026 | $27.000,00 |
| 144842 | 21/01/2026 | $29.610,00 |
| 144843 | 21/01/2026 | $29.610,00 |
| 144845 | 26/01/2026 | $14.620,00 |
| 144851 | 21/01/2026 | $43.920,00 |
| 144912 | 29/01/2026 | $14.395,00 |
| 144941 | 29/01/2026 | $12.600,00 |
| 144982 | 31/01/2026 | $16.920,00 |

**Nota: contratos que desaparecían del reporte al cargar una inhumación (25/11/2026, tarea 6951).**
Al verificar esta corrección, el reporte del 31/12/2025 perdió 3 contratos: 114561, 117095 y 133725,
inhumados el 24 y 25/11/2026. La inhumación deja el contrato en "Parcialmente Otorgado" cuando le
quedan lugares, pero ese estado se toma de un parámetro de configuración (`ESTCONPARU`) que no
existía. Por eso el contrato quedaba sin estado, y el reporte de ISR solo muestra contratos que tienen
estado. Se creó el parámetro con el estado 2001 "PARCIALMENTE OTORGADO", y se corrigieron los
contratos que habían quedado sin estado: 189 pasaron a "Parcialmente Otorgado" y 2 a "Otorgado".
Los 3 contratos, que se habían restaurado a "Vigente", pasaron a "Parcialmente Otorgado": vuelven al
reporte con ese estatus. El reporte al 31/12/2025 no cambia en importes. En 2026, 5 contratos con
crédito que habían quedado sin estado vuelven a aparecer.

---

## Caso 9 — Fecha de baja copiada a todos los productos de la propuesta — CORREGIDO

Tarea #7008. Cuando una propuesta migrada tenía un solo producto cancelado, el reporte informaba la
fecha de baja (y la de cancelación) en **todos** sus productos, incluso en los vigentes. Ejemplo: la
propuesta 98128 tiene cancelado solo el contrato 119848 (ATAU-4200, cancelación del 11/04/2022), y
los vigentes 119846 y 119847 también salían dados de baja. Pasaba en unos 255 contratos vigentes.

- **Causa:** la fecha se buscaba en las cancelaciones de Intelisis de toda la propuesta, sin mirar el
  producto ni si la cancelación se había anulado.
- **Corrección (27/11/2026):** cada contrato toma la última cancelación concluida de su propio
  producto, igual que los importes de cancelación. No cambian importes ni cantidad de renglones.
- **Datos:** 457 contratos cancelados tenían fecha de baja 01/01/1900, un valor de la migración.
  Ahora tienen la fecha de cancelación de Intelisis (205) o el 31/07/2016 cuando Intelisis no la
  tiene (252), con motivo de baja "Cancelación automática".
- **Para IT:** 3 contratos están vigentes en JakeMate pero tienen una cancelación concluida en
  Intelisis: 91575 (propuesta 51551), 107103 (85896) y 133820 (117145). En el reporte al 31/12/2025
  no salen con fecha de baja; falta que IT confirme cuál es su estado real.

---

## Caso 10 — Columnas "Tipo de contrato" y "Categoría" distintas a Intelisis — CORREGIDO

Tarea #7014. El Excel de Intelisis muestra en **Tipo de contrato** el producto vendido (por ejemplo
SERV-0007) y en **Categoría** su agrupación ("SERVICIOS FUNERARIOS"). JakeMate mostraba otra cosa: el
tipo de propuesta (por ejemplo "Necesidad Inmediata") y el tipo de contrato o, en las ventas migradas,
el tipo de cliente de Intelisis. Así no se podían comparar esas dos columnas.

- **Corrección (27/11/2026):** las dos columnas muestran lo mismo que Intelisis, en todas las ventas
  (migradas y de 2026):
  - **Tipo de contrato:** el producto de la factura del contrato. Si la factura tiene varios
    productos, se muestran todos, separados por coma (por ejemplo "ATAU-4400, SERV-0018").
  - **Categoría:** la agrupación de esos productos, sin repetir (por ejemplo "FERETROS, SERVICIOS
    FUNERARIOS").
- **Diferencia esperada:** el producto ATAU-5000 de JakeMate es el ATAU-4820 de Intelisis. Se muestra
  como ATAU-5000, con la misma categoría ("URNAS").
- El tipo de cliente sigue en su columna (**Tipo de cliente**). No cambian importes ni cantidad de
  renglones.

---

## Caso 11 — Contratos cedidos en JakeMate sin datos de cesión — CORREGIDO

Tarea #7016. Las columnas **Cesión** y **Estatus productos cesión** solo se completaban con las
cesiones migradas de Intelisis. Las cesiones de derechos registradas en JakeMate (cambios de titular
por cesión voluntaria o juicio intestamentario, todas de 2026) no aparecían en el reporte.

- **Corrección (27/11/2026):** para un contrato con una cesión registrada en JakeMate hasta la fecha
  hasta del reporte (si tiene varias, la última):
  - **Cesión:** nombre del nuevo titular;
  - **Estatus productos cesión:** estatus de otorgamiento actual del contrato y su fecha de
    otorgamiento (por ejemplo "Parcialmente Otorgado 24/07/2022"; sin fecha, solo el estatus);
  - **Estatus de otorgamiento:** "Otorgado".
- Las cesiones de Intelisis (hasta el 31/12/2025) no cambian. Una cesión posterior a la fecha hasta no
  se tiene en cuenta: el reporte al 31/12/2025 no cambia.
- **Resultado:** con fecha hasta 30/11/2026, 20 contratos del reporte muestran la cesión y pasan a
  "Otorgado". No cambian importes ni cantidad de renglones.
- **Para revisar aparte:** en el reporte al 31/12/2025 la columna **Cesión** sale vacía en todos los
  renglones, aunque el Excel de Intelisis tiene 86 renglones con cesión: la lectura de las cesiones
  migradas no completa ningún contrato.

## Decisiones ya aplicadas que hoy no aparecen como diferencia

Para tenerlas presentes: estas diferencias se resolvieron **ajustando el reporte de JakeMate para que
informe lo mismo que el Excel**.

| Tema | Qué se decidió | Contratos |
|---|---|---:|
| Saldo con pagos de enero de 2026 | Se informa el saldo del Excel, que descuenta los pagos de enero de 2026 (ver la nota del caso 1) | ≈ 3.250 |
| Devoluciones de 2025 o antes (situación A) | Opción A (21/11/2026): el importe devuelto va solo en Abonos; devolución en $0 | ≈ 34 |
| Cancelaciones de 2025 o antes (situación B) | Opción A (21/11/2026): el importe cancelado va solo en Abonos; cancelación en $0 | ≈ 49 |
| Ajustes puntuales de abonos y una devolución | Se respeta lo que informa el Excel | 12 |
| Filas repetidas en el Excel (folio de Cuentas por Cobrar) | Se quitan del Excel (las 15 ya no están) | 15 |

## Resumen de lo que falta definir

1. **Caso 1 / saldo:** ¿es correcto que los pagos de enero de 2026 se descuenten del saldo de 2025,
   pero las cancelaciones de enero de 2026 vayan al reporte de 2026?
2. **Caso 2:** ¿se aceptan PVA2486, PVA2511 y PVA2560 igual que los otros 11?
3. **Caso 6:** un local con algunos espacios usados, ¿"Parcialmente Otorgado" u "Otorgado"?
4. **Caso 7:** cerrado. IT respondió el 26/11/2026 y la corrección se aplicó el 27/11/2026.

Los casos 3 y 5 quedaron corregidos en el reporte de JakeMate el 25/11/2026 (estatus al 31/12/2025 y
cancelado = "Otorgado"). En estatus de otorgamiento quedaban **44 diferencias** (antes 291).

**Respuesta de IT (26/11/2026):** CEN6084, CEN6364 y CEN7134 quedan como Intelisis, y "el resto está
bien en JakeMate". Con la corrección de esos 3 contratos quedan **40 diferencias**, todas aceptadas
como están en JakeMate:
- caso 1: 9;
- caso 4: 17;
- caso 6: 10. IT da por buena la versión de JakeMate ("Parcialmente Otorgado"), aunque la pregunta 3
  estaba planteada a Contabilidad;
- caso 7: 4 locales concluidos.
