# Ticket #75757: los 879 documentos con saldo a favor y sin CxC al 16/12/2026

**Ticket:** #75757 | **Tarea:** #7261 | **Fecha:** 2026-12-16 | **Base:** plenitud-prod

Cuenta 13050501, ejercicio 20, control al 16/12/2026 (`TRANSACCION = 3722439`). Continúa
`75757-saldos-favor-balance-sin-cxc.md`. Tablas auxiliares: `75757-objetos-temporales-plenitud-prod.md`.

## Resultado

**La causa más grande son los sobrantes de recibos que quedaron en la 13050501: 495 documentos por 29,1 M.** El recibo
cobró de más, el sobrante está en `SALDOS_A_FAVOR` y Cuentas por Cobrar (CxC) no lo lista. Cuando el asiento manda el
sobrante a la 23802001 "Reintegros por pagar", el tercero concilia. Cuando deja todo en la 13050501, no.

La lista reconstruida cierra: 879 documentos por 100.517.664,40, y los movimientos de cada uno suman exacto su saldo. Se
excluyeron los asientos cargados después de correr el control (desde el 3134660).

## Causas

Cada documento está en un solo grupo: el primero cuyo importe cierra con una tolerancia de 1.000.

| # | Causa | Documentos | Importe | Estado |
|---|---|---|---|---|
| 1 | Sobrante de recibo sin aplicar, que CxC no lista | 495 | 29.110.437 | Confirmado |
| 2 | Saldo que viene de 2025 (reabierto por C-0101-00001615) | 126 | 19.148.445 | Confirmado el origen; ver detalle |
| 3 | Resto, a revisar uno por uno | 40 | 15.681.462 | Ver detalle |
| 4 | Factura a nombre de otro documento | 100 | 13.067.089 | Confirmado |
| 5 | Cuotas de un crédito sin factura | 2 | 5.663.746 | Confirmado |
| 6 | Saldo de 2025 más otra causa | 12 | 4.803.674 | Confirmado |
| 7 | Deducción de nómina sin aplicar ni facturar | 37 | 4.560.395 | 27 confirmados (3.737.289); 10 por revisar |
| 8 | Factura sin asiento | 20 | 3.737.460 | Confirmado |
| 9 | Cobro de cuotas todavía sin factura | 32 | 2.227.391 | Confirmado |
| 10 | Combinación de las anteriores | 3 | 1.617.447 | Confirmado |
| 11 | Notas crédito | 12 | 900.118 | El importe cierra; el origen es hipótesis |
| | **Total** | **879** | **100.517.664** | |

Solo 416 de los 879 estaban en la lista del 30/09. Los otros 463 son nuevos, sobre todo de importes chicos.

## Detalle

**1. Sobrantes de recibos.** De los que hoy concilian, 21 recibos por 55,3 M tienen el sobrante en la 23802001. En los que
no concilian, 647 recibos X-0010 por 32,9 M dejaron todo en la 13050501 (incluye documentos con CxC). De los sobrantes de
este grupo, unos 9,0 M son de recibos de diciembre y pueden aplicarse solos; unos 5,3 M son de 2025.

**2. Saldos de 2025.** El ajuste de diciembre los llevó a cero y el de enero los reabrió.
- LINEA DIRECTA (811017000), 8.525.536: la factura M-0012-00344929 se anuló con una NC y el recibo R-1012-00008948 del
  16/09/2025 quedó sin factura en ese documento.
- FUNERARIA LORDUY (890802047), 2.600.000: diciembre ajustó un saldo que no existía en la cuenta y la apertura no lo
  tomó; el reverso de enero generó el saldo. Es un error del ajuste.
- 48 documentos por 2,0 M tienen deducciones de nómina en 2025.

**4. Otro documento.** Es el punto 3 del ticket (tarea #7277).

**5. Créditos.** 1037629919 (3.013.231) y 32400463 (2.650.515): se siguen cobrando cuotas y no hay factura.

**7. Nómina.** La deducción acredita la 13050501, pero falta el recibo "DEDUC <mes>" que la aplica a la cuota y dispara la
factura. Ejemplo: 43185767 tiene deducciones de septiembre a noviembre (3 x 80.198 = 240.594), y las cuotas de octubre y
noviembre siguen impagas y sin factura. En 1010039679 faltan septiembre y octubre.

**8. Facturas sin asiento.** 18 documentos (1.837.060) tienen facturas del 16/12 que se contabilizan después: se resuelven
solos. Los otros 2 (15506195 y 42893328, 1.900.400) tienen facturas con `TOTAL = 0` desde febrero y abril.

**3. Resto, los mayores.**
- DIAN (800197268), 7.961.488: declaración de renta 2025, no es saldo de cliente.
- SBS SEGUROS (860037707), 2.665.622: el cruce P-0101-00017960 del 04/12 acreditó la 13050501. El recibo del mismo cruce
  (R-1021-00000103) debitó la cuenta puente 13050503, así que parece que el crédito debía ir ahí.
- 21315830 (1.118.400): sin explicar.
- 43087441 (775.000): recibo R-1012-00024247 sin cuota, factura ni saldo a favor asociados.

## Corrección propuesta para CxC

Que CxC reste los sobrantes de recibos **solo si el asiento dejó el importe en la 13050501**. Simulado al 16/12:

| Criterio | Pasan a conciliar | Dejan de conciliar |
|---|---|---|
| Restar todos los sobrantes (corregir solo `FECHA_CORTE_1`) | 505 | 515 |
| **Restar solo los que están en la 13050501** | **508 (31,2 M)** | **0** |

La primera opción era la propuesta del informe anterior: **queda descartada**. `SALDOS_A_FAVOR` guarda el saldo actual, no
el histórico, así que el cálculo solo es exacto con la fecha del día.

La alternativa contable es que los recibos X-0010 manden el sobrante a la 23802001, como hacen los R-1012. Falta ver por
qué no lo hacen. Antes de tocar el SP hay que correr `JKMT_DONDE_SE_USA`.

## Otros pasos propuestos

1. Contabilidad: DIAN, SBS, LORDUY, LINEA DIRECTA y los demás saldos de 2025.
2. Nómina: aplicar las deducciones pendientes de septiembre a noviembre.
3. Facturación: los 2 créditos sin factura y los 2 clientes con facturas en 0.

## Resultado de aplicar la corrección (16/12/2026)

Aplicada en plenitud-prod con el change `ap-ticket-75757-cxc-sobrantes-recibos-1305`. Control corrido antes y después, el
mismo día y con tolerancia de 1.000:

| | Antes (3724747) | Después (3724754) |
|---|---|---|
| Documentos que no concilian | 1.545 | 1.037 |
| Suma de diferencias, sin signo | 356.333.026 | 320.103.696 |
| Saldo a favor en el Balance y CxC en 0 | 1.065 (115.536.585) | 559 (82.792.346) |

- Pasan a conciliar 512 documentos, por 35,7 millones.
- Deja de conciliar 1, y no es por el cambio: 890905055 recibió el recibo R-1012-00026125 (150.026) entre las dos corridas,
  todavía sin asiento.
- Los números de "antes" no son los 879 del principio: durante el día se cargaron movimientos nuevos.
- La diferencia neta pasó de -25,1 a -64,5 millones. Es esperable: los sobrantes compensaban en parte diferencias de
  signo contrario.
- En 4 documentos que ya no conciliaban, la diferencia creció más de 1.000: 800020449 (614.700), 32735499 (50.800),
  39446310 (42.800) y 890922487 (3.002). El sobrante está en la 13050501, así que tienen además otra causa por revisar.
