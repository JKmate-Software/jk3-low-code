# Tarea 6958: diferencias del cruce de recupero de IVA vs mayor (septiembre 2026)

Base: tepic-prod. Listado: `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-01', '2026-09-30')` (panel 929), que
cruza `PROC_LIST_RECUPERO_IVA` contra las cuentas 4104 CLIENTES CONTADO y 4003 IVA TRASLADADO.
Antecedente: change archivado `2026-11-25-apt-tarea-5963-cruce-recupero-iva-mayor` (tasks 1.4 y 1.5).

Diferencias del mes (reporte - mayor): CLIENTES CONTADO 636,12; IVA TRASLADADO 1.934,57.
Tras el change `apt-tarea-6958-diferencias-cruce-recupero-iva` (aplicado en tepic-prod el 2026-11-26):
CLIENTES CONTADO 0,12; IVA TRASLADADO 1.846,85.

## Resumen por causa

| # | Causa | Dónde se corrige | CLIENTES CONTADO | IVA TRASLADADO |
|---|---|---|---|---|
| A | **Resuelta (2026-11-26).** Traslado que salda dos grupos se prorrateaba dos veces | `PROC_LIST_RECUPERO_IVA` (parte del traslado por grupo) | ~~636,00~~ 0 | ~~87,72~~ 0 |
| B | **Resuelta (2026-11-26).** NC de contado sin comprobante asociado que compensan facturas de servicio | `PROC_LIST_CRUCE_RECUPERO_IVA`: clasificación `NC_COMPENSADA` (6 filas, neto -0,01) | - | -675,53 / +675,52 |
| C1 | NC G-0001 por cancelación o promoción debitan IVA TRASLADADO | Modelo de asiento 76 (otro change; los asientos no se tocan) | - | 1.157,39 |
| C2 | Asiento de la factura hija toma el IVA de una cuota no cobrada | Modelo de asiento 77 (otro change; los asientos no se tocan) | - | -257,20 |
| D | Factura de agosto cobrada con anticipo y aplicada el 01/09 | Diferencia de período (esperada) | - | 824,83 |
| E | Cobros de fin de mes sin factura hija emitida | Emisión de facturas hijas (a revisar) | - | 124,15 |
| F | Línea de detalle con tasa 0 que no está en el total de la factura | `PRV_DET_FACTURA_RECUPERO_IVA` o datos (menor) | - | -0,39 |
| G | Redondeos | Esperada | 0,12 | -1,92 |

El signo de B, C1 y C2 sigue la convención del listado; la suma de las filas da los totales del mes.

## A. Traslado prorrateado dos veces (bug del SP)

- T-AC00-00016853 (mov. 677711, 01/09/2026, total 636, cliente 51708) salda dos cuotas del crédito 139854
  con facturas hijas distintas: cuota 10 (48,50, H-0009-00074299) y cuota 11 (587,50, H-0009-00077054).
- `PROC_LIST_RECUPERO_IVA` agrupa por factura hija y, cuando hay traslado, prorratea
  `IMPORTE_PRORRATEAR = IMPORTE_TRASLADO` (el `M.TOTAL` del traslado), no lo imputado al grupo. Cada grupo
  reparte los 636: el reporte muestra 1.272 y su IVA (87,72 = 636 x 16/116) también sale duplicado. Eso
  explica las diferencias de H-0009-00074299 (81,03) y H-0009-00077054 (6,69).
- Alcance en septiembre: es el único traslado con más de un grupo; en el resto, lo imputado coincide con el
  total del traslado.
- Corrección propuesta: prorratear `IMPORTE_TRASLADO * TOTAL_IMPUTADO / imputado total del traslado` en las
  secciones CREDITOS y CTA CTE CONTADO. Con un solo grupo el resultado no cambia.

## B. NC de contado que compensan facturas de servicio (pareo del cruce)

- N-0001-00004390 (502,41), N-0001-00004407 (107,59) y N-0001-00004408 (65,52): público general, sin
  comprobante asociado. Asiento: debe 4003 y 4738 BONIFICACION SERVICIO FUNERARIOS, haber 4104.
- El reporte trae S-0002-00000070, S-0003-00000039 y S-0003-00000038 por el neto de la NC; el mayor tiene la
  factura entera y la NC aparte. En el cruce se compensan (-0,01).
- Corrección: en el cruce, emparejar la NC con su factura (por cliente e importe, porque no hay asociado) o
  presentarlas como diferencia esperada.

## C1. NC G-0001 por cancelación o promoción

- G-0001-00000040 (318,88), 41 (291,63), 42 (414,58), 44 (69,01) y 45 (63,29): NC sobre contratos (propuestas
  61828, 94868 y 124756), sin crédito ni movimiento. El reporte no las incluye.
- Modelo de asiento 76 "N/CTO VENTAS DEV X CANCELACION": neto por regla condicional (4830 / 4855), IVA
  (variable 40) sin regla, que termina en 4003, y haber 5357 ACREEDORES DIVERSOS POR CANCELACION.
- Criterio de contabilidad (2026-11-25): una NC por cancelación o promoción no baja el IVA; la parte no
  cobrada es IVA por trasladar. El reporte está bien; el asiento no.
- Decisión: los asientos no se tocan. Se analiza en otro change cómo se generan, si hay que ajustar la
  configuración y cuántos comprobantes están mal. Referencia: en 2026, 35 NC G-0001 debitaron 4003 por
  30.217,01 (febrero a noviembre).

## C2. Asiento de factura hija con IVA de una cuota no cobrada

- H-0009-00072556 (crédito 141752) y H-0009-00072557 (crédito 141757), cliente 3392, 05/09/2026, mov. 679071.
  Cada hija: total 1.962,92 (cuotas 7 y 8), IVA 270,75. El reporte coincide con la hija.
- El asiento (modelo 77) acredita 399,35 en 4003: incluye la cuota 9 (981,46 sin cobro) menos su descuento
  (49,07), vinculada a la misma hija. Diferencia 128,60 por hija.
- Va al mismo análisis de asientos que C1; los asientos no se tocan.

## D. Factura de agosto aplicada en septiembre

- P-0000-00000294 (talonario 10277, 28/08/2026, total 5.980, IVA 824,83, crédito 147769, condición 295).
  Cobrada con el anticipo A-P000-00004791 (25/08) y aplicada por traslado (mov. 676587) con rendición 01/09.
- El mayor registra el IVA en agosto con la factura (asiento 738297); el reporte lo toma en septiembre por la
  fecha de rendición. Es el único caso de septiembre en CTA CTE CONTADO. Diferencia de período esperada.

## E. Cobros sin factura hija

- Créditos migrados 139885 (A-0001-00139885), 141750 y 141759: cobros del 29-30/09 por 900 (R-0002-00007498,
  B-R003-00061996 y 61995) sin factura hija, ni siquiera hoy. El reporte calcula el IVA cobrado (124,15) y el
  mayor no lo tiene porque el IVA pasa a 4003 con la hija.
- Desde el 30/09 esos créditos no recibieron más hijas. Cobros sin hija (créditos con IVA): septiembre 3,
  octubre 12 (10 créditos, 5.005,61), noviembre 10 (11 créditos, 2.650). A revisar en el proceso de emisión.

## F. Detalle con línea de tasa 0

- Tres hijas del cliente 51962 (H-0009-00072393, 73979, 75595): el IVA de la hija coincide con 4003. El
  reporte prorratea contra el detalle de P-0001-00140267, que trae una línea ATAU-4438 "Gravado" tasa 0 por
  49 que no está en el total (28.349 contra 28.300). Diferencia de 0,13 por hija.

## G. Redondeos

- IVA TRASLADADO: 205 filas, -1,92. CLIENTES CONTADO: 19 filas, 0,13, y T-AC00-00017183 (mov. 693161) con
  0,01 solo en el mayor.

## Pendiente de decidir

- ~~A: change sobre `PROC_LIST_RECUPERO_IVA`.~~ Resuelta en `apt-tarea-6958-diferencias-cruce-recupero-iva`.
- ~~B: ajuste del cruce.~~ Resuelta en el mismo change (`NC_COMPENSADA`).
- C1 y C2: change aparte de análisis de asientos (sin tocar los generados).
- E: revisar por qué no se emiten las hijas de esos créditos.
- F: definir si la línea de tasa 0 se excluye del prorrateo.
