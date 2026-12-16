# Ticket #75757: saldos a favor en el Balance por tercero sin saldo en Cuentas por Cobrar

**Ticket:** #75757 | **Tarea:** #7261 | **Fecha:** 2026-12-16 | **Base:** plenitud-prod (solo lectura)

Corte 30/09/2026, cuenta 13050501 (COD_CUENTA 4057), ejercicio 20, `SEMI_CONTROL_INFORMES` con `TRANSACCION = 3722409`.

## Resultado

**La causa principal es el desfase entre cobro y factura.** El recibo acredita la 13050501 con la fecha del cobro y la
factura de esa cuota se emite después del corte. Al 30/09 el balance ya tiene el crédito, pero no el débito, y Cuentas
por Cobrar (CxC) no muestra nada porque la factura todavía no existe. Explica al peso 2.550 de los 2.893 documentos:
208.479.481 de 258.617.562 (81 %).

## 1. Reconstrucción de la lista

| | Documentos | Saldo a favor |
|---|---|---|
| CxC en 0 y saldo a favor mayor a 1.000 | 3.195 | 372.512.839,27 |
| Con líneas del asiento C-0101-00001615 | 302 | 113.895.277,68 |
| **Lista a explicar** | **2.893** | **258.617.561,59** |

Coincide con la cantidad y el monto informados. El asiento acredita 107.753.484,77 en esos 302 documentos. Los otros
6,1 millones de su saldo son movimientos propios que no se analizaron acá.

## 2. Causas

Cada documento está en un solo grupo: el primero cuyo importe cierra contra el saldo con una tolerancia de 1.000.

| # | Causa | Documentos | Importe | Estado |
|---|---|---|---|---|
| 1 | Cobro anterior al corte, factura posterior | 2.550 | 208.479.481 | Confirmado |
| 2 | Recibo revertido después del corte | 37 | 12.856.634 | Confirmado |
| 3 | Cobro a nombre de un tercero, factura a nombre de otro | 67 | 6.464.584 | Confirmado |
| 4 | Cobro sin aplicar (`SALDOS_A_FAVOR`) que CxC no lista | 38 | 4.540.218 | Confirmado |
| 5 | Cuotas de un crédito sin factura | 2 | 3.791.489 | Confirmado |
| 6 | Deducción de nómina | 72 | 3.743.163 | Ver detalle |
| 7 | Combinación de las causas 1 a 4 | 10 | 2.240.891 | Confirmado |
| 8 | Cuotas cobradas con factura en 0 | 2 | 1.532.200 | Confirmado |
| 9 | Recibos empresariales | 59 | 446.547 | Ver detalle |
| 10 | Sin movimientos de cobro (dos con NC y uno con apertura) | 3 | 113.511 | Ver detalle |
| 11 | Resto | 53 | 14.408.844 | Ver detalle |
| | **Total** | **2.893** | **258.617.562** | |

## 3. Detalle por causa

**1. Cobro anterior al corte, factura posterior.** En 206.358.460 el mismo documento recibe después el débito de la
factura, así que la diferencia se cancela sola. En los otros 2.121.054 la factura está en otro documento y no se cancela
en ese tercero. Por cuota, unos 147,1 M son cuotas hasta septiembre facturadas tarde y unos 61,4 M son cuotas futuras.
Los recibos de septiembre con factura posterior al corte (3.181 en toda la base, unos 202,7 M) acreditaron siempre la
13050501 y nunca la 2805. Si las cuotas futuras deben ir a la 2805 lo define contabilidad.

**2. Recibo revertido después del corte.** Al 30/09 el crédito seguía vigente; la reversión es de octubre o noviembre.

**3. Terceros distintos.** El recibo está a nombre de quien paga y la factura a nombre del titular. Es el punto 3 del
ticket y va en una tarea aparte.

**4. Cobro sin aplicar.** En `PROC_CUENTAS_X_COBRAR_PLENITUD`, `FECHA_CORTE_1` solo se asigna dentro de un bloque
comentado. Queda en NULL y la condición `COALESCE(MR.FECHA, :FECHA_CORTE_1) > :P_FECHA_CORTE` descarta los recibos no
revertidos. El importe es el saldo actual de `SALDOS_A_FAVOR`, no el saldo al corte.

**6. Nómina.** De los 72 documentos, 60 tienen una factura posterior que cubre el saldo, 11 no tienen débito posterior y
1 lo tiene parcial.

**8. Facturas en 0.** Documentos 15506195 y 42893328: facturas con `TOTAL = 0` y sin asiento, con cuotas con importe y
cobradas. En toda la base hay 22 cuotas así entre enero y septiembre de 2026, de 3 clientes, por 1.585.200.

**9. Empresariales.** Parte se cancela después del corte con "can cuota - titular retirado" y parte con la factura.

**11. Resto (53 documentos, 14.408.844): sin clasificar por completo.** La consulta de detalle superó el límite de
tiempo. Casos identificados a mano:

- DIAN (800197268), 7.961.488: asiento C-0101-00001636 del 31/05/2026, "DECLARACION DE RENTA 2025", contra la 13551501.
  No es un saldo de cliente.
- Notas crédito de 2026 cuyo importe es igual al saldo (36.000 a 76.500 cada una). Casi todas anulan facturas de 2025.
  Hipótesis: el débito de esas facturas no está en la apertura de ese documento.
- Deducciones Cortejo y créditos con facturación parcial (p. ej. 71661009, 540.600).

## 4. Casos trazados

| Causa | Documento | Recorrido |
|---|---|---|
| 1 | 1152448103 | Recibo X-0010-00329273 del 30/09 por 1.935.600; factura M-0012-00730789 del 01/10 |
| 1 | 43553228 | Recibo del 23/09 por 1.494.000; factura M-0012-00784149 del 03/12 |
| 2 | 31283353 | Recibo R-1012-00021148 por 4.600.000; revertido el 01/11, el pago era de otra persona |
| 3 | 21787823 | Recibo X-0010-00199304 por 1.257.000; factura P-0022-00000630 debitada a 663405 |
| 5 | 32400463 | Cuatro recibos de 530.103 de un crédito del cliente 8278267, sin factura |
| 6 | 15438744 | Dos quincenas de septiembre por 53.500; factura M-0012-00765077 del 09/11 |
| 8 | 15506195 | Cuotas cobradas por 948.400 con facturas en 0 |

## 5. Confirmado, descartado e hipótesis

- **Confirmado:** las causas marcadas así en el cuadro cierran por importe, documento por documento. De punta a punta se
  trazaron solo casos de cada grupo, no los 2.893.
- **Descartado:** saldos a favor que vienen de la apertura. 2.875 documentos tienen solo movimientos de 2026.
  Vale solo para estos 2.893: en los 302 del asiento C-0101-00001615 el saldo sí viene de 2025.
- **No medido por separado:** facturas contabilizadas en otra cuenta de clientes.
- **Hipótesis:** el origen de las notas crédito del resto.

## 6. Respuesta de Sandra y control al 16/12/2026

Transacción 3722439. La diferencia total en valor absoluto baja de 651,3 M a 320,8 M, y los documentos sin CxC y con saldo
a favor bajan de 3.195 (372,5 M) a 879 (100,5 M). No se separó cuánto aportan la facturación posterior y los ajustes de
diciembre.

**Asiento C-0101-00001615.** Sandra propone ignorarlo, junto con el inverso del 31/12/2025. La contrapartida son tres
asientos (M-0001-00000068, 72 y 86), que se compensan con el de enero en 1.049 documentos. Como los de diciembre ya están
en la apertura 2026, en el control solo se puede sacar el de enero. Efecto sobre 1.063 documentos:

| Al 16/12/2026 | Con el asiento | Sin el asiento |
|---|---|---|
| Documentos que concilian | 819 | 153 |
| Diferencia en valor absoluto | 42,3 M | 195,8 M |

Conviene revisarlo con Sandra antes de excluirlo. Los 151 documentos que pasarían a conciliar y los 93 que no concilian en
ningún caso son los que hay que mirar.

**Protección Plenitud LLC.** Se aborda al final.

## 7. Correcciones propuestas (ninguna aplicada)

1. Mostrar en el control los cobros con factura posterior al corte como partida conciliatoria, o reclasificarlos a la 2805
   si contabilidad lo decide.
2. ~~Corregir solo `FECHA_CORTE_1` en `PROC_CUENTAS_X_COBRAR_PLENITUD`~~. Descartado: 515 documentos dejarían de
   conciliar. CxC tiene que restar solo los sobrantes que quedaron en la 13050501; ver
   `75757-saldos-favor-879-al-16-12.md`.
3. Revisar con contabilidad el asiento de la DIAN, las facturas en 0 y las notas crédito.
4. Documentos que quedan al 16/12: clasificados en `75757-saldos-favor-879-al-16-12.md`.
