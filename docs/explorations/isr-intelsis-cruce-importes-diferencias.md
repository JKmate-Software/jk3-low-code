# Cruce de importes ISR Intelisis vs `PROC_COBROS_ACT` — diferencias

Change: `apt-isr-intelsis-cruce-importes` · Base: tepic-prod · Objetos: `TMP_CRUCE_IMPORTES`,
`TMP_CRUCE_IMP_HIST`, `TMP_ISR_PAR` (design D2–D5).

- `DIFERENCIA` = JK − Excel (positivo: JakeMate tiene de más). NULL cuenta como 0.
- Nivel **C**: sumas por contrato de Intelisis contra la propuesta JK. Nivel **R**: por renglón
  emparejado (`TMP_ISR_PAR`).
- Se comparan las 16 columnas de importe comunes al Excel y al resultado del SP (son todas las de
  importe que comparten; `NETO` y `EXENTO` existen solo del lado JK).
- Los contratos se citan por su código de Intelisis (sin el prefijo "SERVICIOS FUNERARIOS") y su
  `COD_PROPUESTA`. Sin nombres de clientes.

## Corrida 5 — foto inicial (TMP_PROC_COBROS_ACT v3, tolerancia 0,01)

Corrida del 2026-11-20, 1'26''. Cruce de cantidades: `CANT_SOLO_EXCEL` 0, `CANT_SOLO_PROD` 0,
14.585 contratos en ambos, 21.363 filas JK.

| Indicador | Valor |
|---|---|
| Contratos de Intelisis | 14.585 |
| Contratos con diferencia en nivel C (`CONTRATOS_DIF_IMP`) | 13.037 (89 %) |
| Celdas con diferencia nivel C (`CELDAS_DIF_IMP_C`) | 49.668 |
| Celdas con diferencia nivel R (`CELDAS_DIF_IMP_R`) | 72.614 |
| Filas sin pareja (`FILAS_SIN_PAR`) | 19 |

### Emparejamiento (`TMP_ISR_PAR`)

| `METODO` | Filas | Renglones con diferencia (nivel R) | Celdas con diferencia |
|---|---|---|---|
| `ARTICULO` | 21.356 | 18.852 | 72.541 |
| `SOLO_TOTAL` | 7 | 7 | 54 |
| `SIN_PAR` | 19 (todas filas del Excel sin contrato JK) | 19 | 19 |
| **Total** | 21.382 | 18.878 | 72.614 |

Ningún `NRO_FILA` ni `COD_CONTRATO` se repite. CEN6894 (propuesta 122913): fila 18.859 → contrato
138156 y fila 18.860 → 138155, ambas por `ARTICULO`.

### Nivel C por columna

| Columna | Contratos | Suma `DIFERENCIA` | JK > Excel | Máx. \|dif\| |
|---|---:|---:|---:|---:|
| `ABONOS_TOTAL_ANT` | 7.596 | 7.705.935,49 | 6.403 | 34.399,97 |
| `ABONOS_SIN_IVA_ANT` | 7.548 | 7.250.547,34 | 6.360 | 34.399,97 |
| `ABONOS_TOTAL_ANIO_ACT` | 5.180 | 4.020.151,61 | 3.976 | 24.900,00 |
| `ABONOS_SIN_IVA_ANIO_ACT` | 5.143 | 3.817.057,96 | 3.955 | 21.465,52 |
| `IVA_ANT` | 4.807 | 455.387,41 | 3.981 | 3.991,72 |
| `SALDO_TOTAL` | 4.702 | −77.654.098,63 | 51 | 142.656,00 |
| `BONIFICACIONES_ANIO_ANT` | 4.221 | −228.586,52 | 181 | 30.159,36 |
| `IVA_ANIO_ACT` | 3.094 | 203.093,35 | 2.353 | 3.434,48 |
| `IMPORTECANCELACIONSINIVA` | 3.009 | 1.021.443.045.239,30 | 3.001 | 2.010.470.478,71 |
| `IMPORTECANCELACIONIVA` | 2.193 | 68.794.335.356,89 | 2.187 | 248.367.448,00 |
| `BONIFICACIONES_ANIO_ACT` | 1.812 | −121.182,26 | 163 | 2.570,58 |
| `DEVOLUCIONCONTRATOSINIVA` | 141 | 13.123.202.208,11 | 140 | 350.713.925,10 |
| `TOTAL_DEL_PRODUCTO` | 93 | −366.919,02 | 73 | 73.172,50 |
| `DEVOLUCIONCONTRATOIVA` | 88 | 1.212.996.503,86 | 88 | 54.559.642,00 |
| `PRECIO_DE_VENTA_SIN_IVA` | 21 | −343.560,11 | 1 | 73.172,50 |
| `IVA` | 20 | −23.359,62 | 2 | 17.157,24 |
| **Total** | **49.668** | | | |

### Nivel R por columna

| Columna | Celdas | Propuestas | Suma `DIFERENCIA` | JK > Excel |
|---|---:|---:|---:|---:|
| `ABONOS_TOTAL_ANT` | 11.227 | 7.553 | 7.744.889,28 | 9.523 |
| `ABONOS_SIN_IVA_ANT` | 11.142 | 7.493 | 7.284.127,92 | 9.446 |
| `IVA_ANT` | 8.163 | 4.826 | 460.760,17 | 6.946 |
| `ABONOS_TOTAL_ANIO_ACT` | 7.268 | 5.217 | 4.057.169,78 | 5.518 |
| `ABONOS_SIN_IVA_ANIO_ACT` | 7.210 | 5.180 | 3.849.108,19 | 5.491 |
| `SALDO_TOTAL` | 6.162 | 4.708 | −77.345.590,27 | 76 |
| `BONIFICACIONES_ANIO_ANT` | 5.698 | 4.101 | −228.504,08 | 238 |
| `IMPORTECANCELACIONSINIVA` | 4.654 | 3.009 | 1.021.443.063.256,54 | 4.644 |
| `IVA_ANIO_ACT` | 4.626 | 3.098 | 208.061,20 | 3.601 |
| `IMPORTECANCELACIONIVA` | 3.837 | 2.193 | 68.794.338.239,65 | 3.828 |
| `BONIFICACIONES_ANIO_ACT` | 2.191 | 1.756 | −121.154,19 | 181 |
| `DEVOLUCIONCONTRATOSINIVA` | 222 | 141 | 13.123.202.208,11 | 221 |
| `DEVOLUCIONCONTRATOIVA` | 169 | 88 | 1.212.996.503,86 | 169 |
| `SIN_PAR` | 19 | 19 | −463.747,56 | 0 |
| `IVA` | 9 | 9 | 30.512,80 | 8 |
| `PRECIO_DE_VENTA_SIN_IVA` | 9 | 9 | 66.315,02 | 7 |
| `TOTAL_DEL_PRODUCTO` | 8 | 8 | 96.827,83 | 7 |
| **Total** | **72.614** | | | |

### Ejemplos nivel C (3 mayores \|diferencia\| por columna)

| Columna | Contrato (propuesta) | Excel | JK | Diferencia |
|---|---|---:|---:|---:|
| `ABONOS_TOTAL_ANT` | MA8358 (109343) | 34.399,97 | 0 | −34.399,97 |
| | CEN5111 (105036) | 0 | 28.940,00 | 28.940,00 |
| | BR3631 (110818) | 0 | 23.790,00 | 23.790,00 |
| `ABONOS_SIN_IVA_ANT` | MA8358 (109343) | 34.399,97 | 0 | −34.399,97 |
| | CEN5111 (105036) | 0 | 24.948,28 | 24.948,28 |
| | BR3631 (110818) | 0 | 20.508,62 | 20.508,62 |
| `ABONOS_TOTAL_ANIO_ACT` | BR4805 (122666) | 700,00 | 25.600,00 | 24.900,00 |
| | MA9884 (117878) | 51.016,75 | 72.107,19 | 21.090,45 |
| | MA9473 (115655) | 21.795,38 | 39.422,19 | 17.626,81 |
| `ABONOS_SIN_IVA_ANIO_ACT` | BR4805 (122666) | 603,45 | 22.068,97 | 21.465,52 |
| | MA9884 (117878) | 51.016,75 | 72.107,19 | 21.090,45 |
| | MA9473 (115655) | 21.795,38 | 39.422,19 | 17.626,81 |
| `IVA_ANT` | CEN5111 (105036) | 0 | 3.991,72 | 3.991,72 |
| | BR3631 (110818) | 0 | 3.281,38 | 3.281,38 |
| | PVA1275 (99745) | 68,97 | 2.655,17 | 2.586,21 |
| `SALDO_TOTAL` | MA11376 (129231) | 142.656,00 | 0 | −142.656,00 |
| | MA10311 (120984) | 140.852,00 | 0 | −140.852,00 |
| | MA10221 (119758) | 139.900,00 | 0 | −139.900,00 |
| `BONIFICACIONES_ANIO_ANT` | PVA1419 (104162) | 0 | 30.159,36 | 30.159,36 |
| | MA6197 (96306) | 0 | 2.477,40 | 2.477,40 |
| | MA8740 (110390) | 3.255,06 | 1.012,09 | −2.242,97 |
| `IVA_ANIO_ACT` | BR4805 (122666) | 96,55 | 3.531,03 | 3.434,48 |
| | CEN6267 (115088) | 4.543,31 | 2.715,51 | −1.827,80 |
| | CEN6451 (117114) | 918,80 | 2.141,43 | 1.222,63 |
| `IMPORTECANCELACIONSINIVA` | MA6094 (96191) | 110.921,29 | 2.010.581.400,00 | 2.010.470.478,71 |
| | CEN6870 (122685) | 0 | 1.552.296.552,00 | 1.552.296.552,00 |
| | MA10774 (124393) | 142.156,00 | 1.421.560.000,00 | 1.421.417.844,00 |
| `IMPORTECANCELACIONIVA` | CEN6870 (122685) | 0 | 248.367.448,00 | 248.367.448,00 |
| | CEN6421 (116960) | 13.559,34 | 210.884.580,00 | 210.871.020,66 |
| | CEN5370 (107268) | 12.591,45 | 199.006.896,00 | 198.994.304,55 |
| `BONIFICACIONES_ANIO_ACT` | MA10307 (121019) | 3.640,92 | 1.070,34 | −2.570,58 |
| | MA10295 (120996) | 3.681,91 | 2.113,17 | −1.568,74 |
| | MA10242 (119843) | 3.813,19 | 2.369,82 | −1.443,37 |
| `DEVOLUCIONCONTRATOSINIVA` | MA6689 (100857) | 35.074,90 | 350.749.000,00 | 350.713.925,10 |
| | CEN4501 (99354) | 0 | 340.997.758,00 | 340.997.758,00 |
| | CEN4319 (97558) | 0 | 333.772.932,00 | 333.772.932,00 |
| `TOTAL_DEL_PRODUCTO` | MA11428 (129424) | 146.345,00 | 73.172,50 | −73.172,50 |
| | CEN6267 (115088) | 100.930,44 | 60.062,40 | −40.868,04 |
| | CEN7290 (129331) | 56.536,40 | 28.268,20 | −28.268,20 |
| `DEVOLUCIONCONTRATOIVA` | CEN4501 (99354) | 0 | 54.559.642,00 | 54.559.642,00 |
| | CEN4319 (97558) | 0 | 53.403.668,00 | 53.403.668,00 |
| | CEN3690 (93416) | 0 | 51.443.752,00 | 51.443.752,00 |
| `PRECIO_DE_VENTA_SIN_IVA` | MA11428 (129424) | 146.345,00 | 73.172,50 | −73.172,50 |
| | CEN6267 (115088) | 87.009,00 | 51.777,93 | −35.231,07 |
| | CEN7290 (129331) | 48.738,28 | 24.369,14 | −24.369,14 |
| `IVA` | MA10810 (124378) | 0 | 17.157,24 | 17.157,24 |
| | CEN6267 (115088) | 13.921,44 | 8.284,47 | −5.636,97 |
| | CEN7290 (129331) | 7.798,12 | 3.899,06 | −3.899,06 |

### Primeras observaciones (a confirmar en el análisis, task 4.1)

- **Cancelaciones y devoluciones ×10.000:** en `IMPORTECANCELACION*` y `DEVOLUCIONCONTRATO*` el
  valor JK es el del Excel multiplicado por 10.000 (35.074,90 → 350.749.000; 142.156 →
  1.421.560.000). Apunta a un error de escala en la copia del SP; explica las sumas del orden de
  10¹⁰–10¹².
- **`SALDO_TOTAL`:** casi todas las diferencias son negativas (JK = 0 con saldo en el Excel).
- **Abonos:** mayoría positivas (JK cobra de más). Hay casos con abonos en un año del lado JK y en
  el otro año del lado Excel (MA8358 vs CEN5111): posible corte de fecha distinto.
- **Total del producto menor en JK:** MA11428 y CEN7290 tienen en JK exactamente la mitad del Excel,
  y CEN6267 le falta un renglón: en los tres hay una fila del Excel `SIN_PAR` (21.379, 21.301 y
  14.946), es decir, un artículo del Excel sin contrato JK en el resultado.
- **Redondeo:** con tolerancia 0,01, la suma de renglones del Excel (4 decimales) puede quedar fuera
  (CEN6894 `BONIFICACIONES_ANIO_ACT` −0,06).

## Análisis y correcciones (task 4.1)

### Causa 1 — Cancelaciones y devoluciones migradas (confirmada, corregida en la copia del SP)

Columnas: `IMPORTECANCELACIONSINIVA`, `IMPORTECANCELACIONIVA`, `DEVOLUCIONCONTRATOSINIVA`,
`DEVOLUCIONCONTRATOIVA`.

- **Escala:** `MIG_VENTA.IMPORTE`/`IMPUESTOS` (`NUMERIC(18,4)`) están cargados ×10.000 desde la
  migración de Intelisis (movimiento 881512, devolución de MA6689: `IMPORTE` = 350.749.000,0000 =
  $35.074,90). `PRECIOTOTAL` = `IMPORTE` + `IMPUESTOS` en la misma escala. Ya lo tienen en cuenta
  `MIG_CUOTAS_PERIODICAS` (y variantes), `MIG_CUOTAS_3`, `MIG_COMISIONES_TEPIC`/`2` y
  `JKMT_DAR_DESCU_X_CUOTA_PER`, que dividen por 10000. `PROC_COBROS_ACT` no.
- **Reparto:** el SP tomaba el `FIRST 1` de la propuesta para todos sus contratos. El Excel tiene un
  movimiento por artículo (`MIG_VENTA.VVICSFCONTRATODARTICULO`). Ej. MA6094 (96191): 29.923,61 /
  13.978,30 / 67.019,38 en el Excel; JK ponía 670.193.800 en los 3 contratos.
- **Decisión (desarrollador, 2026-11-20):** no corregir `MIG_VENTA` (rompería los SPs que ya dividen);
  dividir al leer y documentarlo en el SP y con `COMMENT ON` en la tabla.
- **Corrección:** `sql-prod/05-tmp-proc-cobros-act-v4.sql` (aplicada 2026-11-20, fuente 16.814,
  BLR válido). Por contrato: suma ÷10.000 de los movimientos `CONCLUIDO` de su artículo; si no hay,
  los de su familia cuyo artículo no es exactamente el de otro contrato de la propuesta.
  Verificado: 118352/118353/118354 (MA6094), 120994 (MA6689) y 138917 (MA10774) dan lo mismo que el
  Excel.
- **Simulación sobre la corrida 5** (renglones con diferencia, antes → después): cancelación sin IVA
  4.654 → 59, IVA 3.837 → 56; devolución sin IVA 222 → 36, IVA 169 → 35.
- **Residuales esperados (pendientes, a consultar con Contabilidad):**
  - ≈49 renglones con cancelación `CONCLUIDO` en `MIG_VENTA` que el Excel no informa (muchas
    `Cancela Contrato SS` de $8,62; otras con importe real, p. ej. CEN3894, BR2171, CEN6870).
  - 9 renglones con cancelación en el Excel fechada en enero 2026 sin movimiento en `MIG_VENTA`
    (MA8506, MA9946, BR4805, CEN7039, CEN7163, MA11305, CEN7260).
  - BR4273: artículo distinto entre Excel (SERV-0030) y JK (ATAU-4307).
- **Ajuste para el change definitivo de `PROC_COBROS_ACT`:** misma lógica (÷10000 y por artículo).
- **Documentación en la base:** `sql-prod/06-mig-venta-comentarios.sql` (aplicado 2026-11-20):
  `COMMENT ON` de la tabla `MIG_VENTA` y de sus 10 columnas `NUMERIC(18,4)` con datos. Rollback:
  `06-mig-venta-comentarios-rollback.sql`.

## Corrida 6 — v4 (cancelación/devolución migradas por artículo ÷10.000)

Corrida del 2026-11-20, 1'30''. Cantidades: `CANT_SOLO_EXCEL` 0, `CANT_SOLO_PROD` 0. (La columna
`OBSERVACIONES` de la corrida 6 quedó con el texto de la corrida 5.)

| Indicador | Corrida 5 | Corrida 6 |
|---|---:|---:|
| `CONTRATOS_DIF_IMP` | 13.037 | 10.755 |
| `CELDAS_DIF_IMP_C` | 49.668 | 44.415 |
| `CELDAS_DIF_IMP_R` | 72.614 | 63.918 |
| `FILAS_SIN_PAR` | 19 | 19 |

Solo cambiaron las 4 columnas corregidas; el resto quedó idéntico (mismas cantidades).

| Columna | C corr. 5 | C corr. 6 | R corr. 5 | R corr. 6 |
|---|---:|---:|---:|---:|
| `IMPORTECANCELACIONSINIVA` | 3.009 | 55 | 4.654 | 59 |
| `IMPORTECANCELACIONIVA` | 2.193 | 52 | 3.837 | 56 |
| `DEVOLUCIONCONTRATOSINIVA` | 141 | 36 | 222 | 36 |
| `DEVOLUCIONCONTRATOIVA` | 88 | 35 | 169 | 35 |

El nivel R coincide exactamente con la simulación previa a aplicar la v4.

### Causa 2 — Abonos del año anterior (`ABONOS_TOTAL_ANT`, en análisis)

Corrida 6, nivel R: 11.227 renglones con diferencia (10.064 de más de $1). El SP suma
`CUOTAS.MONTO` de las cuotas con `FECHA_RENDICION` ≤ `FECHA_CORTE`. Se encontraron tres causas
superpuestas:

1. **El Excel informa abonos netos de bonificación; JK los informa brutos.** Ej. CEN4232 (118268):
   Excel 8.482,0339 + bonificación 383,4161 = 8.865,45 = total; JK 8.865,45. Mismo patrón en MA6299,
   CEN5395, BR2310. JK guarda `CUOTAS.DESCUENTO` con 2 decimales (383,35) y el Excel con 4, así que
   el neto difiere en centavos: con tolerancia 0,01 casi no mejora; con $1 sí.
2. **Cuotas migradas infladas en `CUOTAS` (error de datos de la migración, no del SP).** 5.482 cuotas
   de 5.532 créditos migrados tienen `MONTO` mayor que su documento de Intelisis (`MIG_CXC` vía
   `CUOTAS.ID_MIG`, importe + IVA ÷10.000), por $5.134.306 en total; casi siempre la última cuota,
   y figura pagada. Ej. crédito 119896 (CEN4451, ATAU-4200, total 8.205): cuota 12 = 1.551,278 en JK
   contra 642,0837 en `MIG_CXC` 2686193; las cuotas suman 9.114,158. Los documentos de Intelisis de
   la propuesta suman exactamente 17.930 (los dos productos): el excedente no viene de Intelisis.
   Afecta cualquier reporte de cobranza de JK sobre esos créditos, no solo el ISR.
3. **Corrimiento entre años** (≈2.000 renglones): la suma ANT + ACT coincide pero el reparto entre
   años no (ej. MA8203, PVA1002). Pendiente: comparar `FECHA_RENDICION` de JK con la fecha de cobro
   de Intelisis.

Simulación de `ABONOS_TOTAL_ANT` (renglones con diferencia, tolerancia 0,01 / $1):

| Variante | > 0,01 | > $1 |
|---|---:|---:|
| Hoy (`MONTO`) | 11.227 | 10.064 |
| `MONTO − DESCUENTO` | 10.374 | 7.250 |
| `MONTO − DESCUENTO`, con cada cuota inflada topeada al documento de `MIG_CXC` | 9.966 | 4.448 |

Decisiones del desarrollador (2026-11-20):

- **Tolerancia:** una celda es distinta si la diferencia es ≥ $1; menos de $1 se descarta. Aplicado en
  `03-tmp-cruce-importes.sql` (`>=`, por defecto 1) y `04-tmp-regenerar-cobros-act-v2.sql` (por
  defecto 1). Las corridas 5 y 6 quedaron con 0,01.
- **Cuotas infladas:** se corrigen en producción si están pagadas hasta el 31/12/2025.
  - Foto: `sql-prod/07-tmp-cuotas-infladas.sql` → `TMP_CUOTAS_INFLADAS` (5.483 cuotas de 5.482
    créditos del reporte; 5.459 a corregir; quedan afuera 22 no pagadas hasta 2025, 5 con vínculo a
    fondos/recibos y 4 con varios pagos).
  - Corrección: `sql-prod/correcciones/01-cuotas-infladas-migracion.sql`, aplicada 2026-11-20.
    `MONTO` y `CAPITAL` = `SALDO_ANTERIOR` (5.294) o documento de `MIG_CXC` redondeado (165);
    `TOTAL` es `COMPUTED BY` y se recalcula. Verificado: 5.459 cuotas corregidas, baja de
    $5.133.121,16. Crédito 119896, cuota 12: 1.551,278 → 642,12; el crédito suma 8.205. Con la
    corrección, 5.349 de 5.458 créditos suman exactamente el total del comprobante (109 no).
  - Rollback: `correcciones/01-cuotas-infladas-migracion-rollback.sql` (desde
    `TMP_CUOTAS_INFLADAS`; exportarla antes de `99-tmp-drop.sql`).
  - **Fuera de alcance:** en toda la base hay 22.102 cuotas infladas pagadas hasta 2025 en 18.652
    créditos ($38,4 M); ≈16.600 son de créditos que no están en el reporte. Requiere análisis aparte.
- **Abonos netos de bonificación:** pendiente de confirmar (caso 1).

## Corrida 7 — tolerancia 1 + corrección de cuotas infladas (01)

Corrida del 2026-11-20, 1'28'', tolerancia 1. Cantidades: `CANT_SOLO_EXCEL` 0, `CANT_SOLO_PROD` 0.

| Indicador | Corrida 6 (tol. 0,01) | Corrida 6 releída con tol. 1 | Corrida 7 |
|---|---:|---:|---:|
| `CONTRATOS_DIF_IMP` | 10.755 | 10.291 | 10.299 |
| `CELDAS_DIF_IMP_C` | 44.415 | — | 36.691 |
| `CELDAS_DIF_IMP_R` | 63.918 | — | 51.195 |

Nivel R, columnas de abonos (corrida 6 releída con tolerancia 1 → corrida 7):

| Columna | Corr. 6 (tol. 1) | Corr. 7 | Suma `DIFERENCIA` corr. 7 |
|---|---:|---:|---:|
| `ABONOS_TOTAL_ANT` | 10.074 | 10.028 | 4.302.342,56 (era 7.744.889,28) |
| `ABONOS_TOTAL_ANIO_ACT` | 5.557 | 5.340 | 2.366.569,03 (era 4.057.169,78) |
| `IVA_ANT` | 7.533 | 7.487 | |
| `IVA_ANIO_ACT` | 4.011 | 3.851 | |

La corrección de cuotas bajó el monto de las diferencias de abonos en ≈$5,1 M, pero casi no la
cantidad de renglones: en esos créditos JK pasó a informar el total del producto, y sigue difiriendo
del Excel por la bonificación (caso 1).

Simulación del caso 1 sobre la corrida 7 (abono − bonificación de JK, tolerancia 1):
`ABONOS_TOTAL_ANT` 10.028 → 4.459 renglones; `ABONOS_TOTAL_ANIO_ACT` 5.340 → 3.204. De los 4.459
que quedan en el año anterior, 2.209 son solo corrimiento entre años (la suma de los dos años
coincide): caso 3.

**Caso 1 corregido (decisión del desarrollador, 2026-11-20: abonos netos de bonificación):**
`sql-prod/08-tmp-proc-cobros-act-v5.sql`, aplicada 2026-11-20 (fuente 17.365, BLR válido). En
ventas migradas, `ABONOS_TOTAL_ANT`/`ABONOS_TOTAL_ANIO_ACT` = `SUM(MONTO) − SUM(DESCUENTO)`; el IVA
y el sin IVA se calculan sobre el neto. Verificado: 118268 (CEN4232) 8.482,10 (Excel 8.482,0339);
119896 (CEN4451) 7.956,10 (Excel 7.956,079). Residual visto: 119895 (CEN4451, SERV-0007) 9.480,92
contra 9.442,44 en el Excel, porque la bonificación difiere (JK 244,08, Excel 282,56).
Ajuste para el change definitivo de `PROC_COBROS_ACT`: abonos netos de bonificación.

## Corrida 8 — v5 (abonos migrados netos de bonificación)

Corrida del 2026-11-20, 1'29'', tolerancia 1. Cantidades: `CANT_SOLO_EXCEL` 0, `CANT_SOLO_PROD` 0.

| Indicador | Corrida 7 | Corrida 8 |
|---|---:|---:|
| `CONTRATOS_DIF_IMP` | 10.299 | 7.002 |
| `CELDAS_DIF_IMP_C` | 36.691 | 24.121 |
| `CELDAS_DIF_IMP_R` | 51.195 | 29.815 |

| Columna | C corr. 7 | C corr. 8 | R corr. 7 | R corr. 8 | Suma `DIFERENCIA` R corr. 8 |
|---|---:|---:|---:|---:|---:|
| `SALDO_TOTAL` | 4.584 | 4.584 | 5.994 | 5.994 | −77.345.587,62 |
| `ABONOS_TOTAL_ANT` | 6.971 | 3.652 | 10.028 | 4.459 | −145.725,81 |
| `ABONOS_SIN_IVA_ANT` | 6.953 | 3.632 | 10.010 | 4.434 | |
| `ABONOS_TOTAL_ANIO_ACT` | 4.157 | 2.706 | 5.340 | 3.204 | 538.737,43 |
| `ABONOS_SIN_IVA_ANIO_ACT` | 4.139 | 2.684 | 5.321 | 3.181 | |
| `IVA_ANT` | 4.547 | 2.383 | 7.487 | 3.058 | |
| `IVA_ANIO_ACT` | 2.715 | 1.855 | 3.851 | 2.321 | |
| `BONIFICACIONES_ANIO_ANT` | 1.651 | 1.651 | 2.070 | 2.070 | −228.282,36 |
| `BONIFICACIONES_ANIO_ACT` | 748 | 748 | 866 | 866 | −121.100,52 |
| `IMPORTECANCELACION*` | 55 / 52 | 55 / 52 | 59 / 56 | 59 / 56 | |
| `DEVOLUCIONCONTRATO*` | 36 / 35 | 36 / 35 | 36 / 35 | 36 / 35 | |
| `TOTAL_DEL_PRODUCTO` / `PRECIO_DE_VENTA_SIN_IVA` / `IVA` | 17 / 16 / 15 | igual | 7 / 8 / 8 | igual | |
| `SIN_PAR` (R) | | | 19 | 19 | −463.747,56 |

Los abonos coinciden exactamente con la simulación del caso 1 (4.459 y 3.204). Ahora la suma de
diferencias de abonos ANT es negativa y la de ACT positiva, coherente con el corrimiento entre años
(caso 3).

### Causa 3 — Abonos asignados a otro año (confirmada, sin corregir)

JK asigna el año del abono por `CUOTAS.FECHA_RENDICION`. El Excel lo asigna por la fecha
(`FECHAEMISION`) de cada movimiento de Intelisis que aplicó el documento (`MIG_CXCD` → cabecera
`MIG_CXC`). No es el vencimiento. Dos variantes de la migración:

- **3a — documento pagado en partes en años distintos:** la migración dejó un solo `PAGO` con la
  fecha del último cobro. BR2013 (crédito 114951), cuota 172, documento BR600040: 37,0757 el
  16/12/2024 (BR137914) y 0,21 el 13/01/2025 (BR140554); JK pone los 37,29 en 2025. ACT del Excel =
  0,21 + 37,2857 × 2 + 37,2882 = 112,07. Mismo patrón en PVA1002 (crédito 116621, cuota 31).
- **3b — documento `PENDIENTE` al migrar con un cobro parcial:** el parcial quedó como `PAGO` 1 con
  la `FECHAEMISION` del documento. Crédito 114153, cuota 25 (PVA178744): 1,77 cobrados en 2025,
  fechados 16/01/2021; el resto lo pagó en JK (`PAGO` 2, 29/05/2026).

Además, en Intelisis el `Cobro` aplica el documento completo y la bonificación entra aparte como
`Nota Credito` (crédito 118000, cuota 1: cobro 1.986,88 + NC 99,34; JK y el Excel informan 1.887,54).

Objetos (solo lectura sobre `CUOTAS`/`MIG_*`, corridos por el desarrollador en IBExpert):
`09-tmp-abonos-mig-anio.sql` (`TMP_ABONOS_MIG_ANIO`, 1.111.429 filas, 2'50''),
`10-tmp-abonos-mig-contrato.sql` (`TMP_ABONOS_MIG_CONTRATO`, 31.517 filas; quedó superado por el 11
porque contaba los cobros una vez por cada `PAGO` de la cuota), `11-tmp-abonos-mig-cuota.sql`
(`TMP_ABONOS_MIG_CUOTA`, 983.685 cuotas; `TMP_ABONOS_MIG_DELTA`, 21.340 contratos) y
`12-tmp-abonos-mig-neto.sql` (NC por año y delta neto). Nota: en el 09, `SUM(IMPORTE) / 10000` truncó
a 2 decimales (`IMPORTE` es escala 2); para el SP definitivo, dividir por `10000.0`.

Simulación sobre la corrida 8, nivel R (abonos de Intelisis = Cobro + Aplicación + Documento − Nota
Crédito, por año del movimiento):

| Columna | Hoy | Se resuelven: solo corrimiento de año | Se resuelven: todo | Nuevas (todo) |
|---|---:|---:|---:|---:|
| `ABONOS_TOTAL_ANT` | 4.459 | 2.163 | 4.253 | 63 |
| `ABONOS_TOTAL_ANIO_ACT` | 3.204 | 2.184 | 3.130 | 34 |

Suma de `DIFERENCIA` simulada (todo): ANT 56.324 (hoy −145.726), ACT 49.488 (hoy 538.737). Es decir,
el Excel informa los abonos de las ventas migradas como lo cobrado en Intelisis, neto de NC, por año
del movimiento. 2.411 contratos tienen corrimiento de año de $1 o más.

## Estado para retomar (al cierre de la sesión del 2026-11-20, tarde)

**Tasks:** 1.1 a 3.3 hechas. Ciclo 4.x en curso (4.1–4.5 se marcan al cerrar el ciclo, 4.6).

**Objetos `TMP_` en tepic-prod (17):** los 7 heredados (`TMP_ISR_INTELSIS`, `TMP_COBROS_ACT_RES`,
`TMP_CRUCE_ISR_CORRIDAS`, `TMP_CRUCE_ISR_HIST`, `TMP_CRUCE_ISR`, `TMP_REGENERAR_COBROS_ACT`,
`TMP_PROC_COBROS_ACT`) y los de este change (`TMP_ISR_PAR`, `TMP_CRUCE_IMP_HIST`,
`TMP_EMPAREJAR_ISR`, `TMP_CRUCE_IMPORTES`, `TMP_CUOTAS_INFLADAS`, `TMP_ABONOS_MIG_ANIO`,
`TMP_ABONOS_MIG_CONTRATO`, `TMP_ABONOS_MIG_CUOTA`, `TMP_ABONOS_MIG_DELTA`). Las 4 últimas (scripts
09–12) todavía no están en `99-tmp-drop.sql`.

**Versiones vigentes:**

| Objeto | Versión | Script | Verificación |
|---|---|---|---|
| `TMP_PROC_COBROS_ACT` | v5 | `08-tmp-proc-cobros-act-v5.sql` | fuente 17.365, BLR válido |
| `TMP_CRUCE_IMPORTES` | tolerancia `>=`, por defecto 1 | `03-tmp-cruce-importes.sql` | BLR válido |
| `TMP_REGENERAR_COBROS_ACT` | v2, por defecto 1 | `04-tmp-regenerar-cobros-act-v2.sql` | BLR válido |
| `TMP_ABONOS_MIG_ANIO` | 1.111.429 filas, importes truncados a 2 decimales | `09-tmp-abonos-mig-anio.sql` | BR2013 ok |
| `TMP_ABONOS_MIG_CONTRATO` | superada por el 11 (cuenta los cobros una vez por `PAGO`) | `10-tmp-abonos-mig-contrato.sql` | — |
| `TMP_ABONOS_MIG_CUOTA` | 983.685 cuotas, con NC por año | `11-…` + `12-tmp-abonos-mig-neto.sql` | — |
| `TMP_ABONOS_MIG_DELTA` | 21.340 contratos, deltas `_ANIO` y `_TODO` | `12-tmp-abonos-mig-neto.sql` | simulación corrida 8 |

**Escrituras fuera de `TMP_` aplicadas en producción:** `06-mig-venta-comentarios.sql` (comentarios
en `MIG_VENTA`) y `correcciones/01-cuotas-infladas-migracion.sql` (5.459 cuotas). Ambas con rollback.

**Regeneración:** la corre el desarrollador en IBExpert:
`EXECUTE PROCEDURE TMP_REGENERAR_COBROS_ACT('2025-12-31', '2024-12-31', '<obs>', 1);` (≈1'30'').
Próxima: corrida 9.

**Decisión tomada (desarrollador, 2026-11-20): caso 3 se corrige con la opción A**, una v6 de la
copia del SP. En ventas migradas (< 01/01/2026), `ABONOS_TOTAL_ANT` y `ABONOS_TOTAL_ANIO_ACT` salen de
lo cobrado en Intelisis (Cobro + Aplicación + Documento − Nota Crédito, `CONCLUIDO`) por año de
`FECHAEMISION` del movimiento, en vez de `CUOTAS`. IVA y sin IVA sobre ese neto, como en la v5.
Descartada por ahora la opción B (partir pagos / corregir fechas en `CUOTAS`): invasiva, a consultar
con Contabilidad si se quisiera.

**Pendientes, en orden sugerido:**
1. **Caso 3, antes de la v6:** revisar con ejemplos los renglones que la simulación "todo" no resuelve
   (206 ANT, 74 ACT) y las diferencias nuevas que generaría (63 ANT, 34 ACT). Consultas sobre
   `TMP_ABONOS_MIG_DELTA` / `TMP_ABONOS_MIG_CUOTA` contra `TMP_CRUCE_IMP_HIST` (corrida 8), siempre
   con `JOIN` por índice (nunca un agregado derivado en `JOIN`: superó los 30 min).
2. **Caso 3, fuente sin truncado:** script `13-…` que rearme el cobrado por cuota dividiendo por
   `10000.0` (el 09 truncó a 2 decimales; al reemplazar importes completos se acumula). Puede ser una
   tabla nueva por cuota (`COD_CREDITO`, `CUOTA`, neto ≤ 2024 / 2025, sin repetir por `PAGO`) con
   índice, armada desde `CUOTAS` → `MIG_CXC` → `MIG_CXCD` → cabecera, igual que el 09 (≈3 min, lo
   corre el desarrollador en IBExpert). Para actualizar tablas derivadas, `MERGE`, no `UPDATE` con
   subconsultas.
3. **Caso 3, v6:** `14-tmp-proc-cobros-act-v6.sql` partiendo de la v5, leyendo los abonos migrados de
   esa tabla por índice. Aplicar con ok, verificar `RDB$VALID_BLR` y BR2013 (ANT 6.412,93 / ACT
   112,07), PVA1002 y crédito 114153. Regenerar corrida 9 y comparar con la 8 (task 4.5).
   Ajuste para el change definitivo de `PROC_COBROS_ACT`: la misma regla necesita una fuente
   permanente (índice en `MIG_CXCD (APLICA, APLICAID)` o tabla de abonos migrados).
4. **Bonificaciones** (1.651 C ANT, 748 C ACT; JK de menos). Probable misma raíz: probar las `Nota
   Credito` por año de `TMP_ABONOS_MIG_CUOTA` (`NC_LE24`, `NC_25`) contra `BONIFICACIONES_ANIO_*`.
   Ej. 119895 (CEN4451 SERV-0007): JK 244,08, Excel 282,56.
5. **`SALDO_TOTAL`** (4.584 contratos C; JK casi siempre 0 con saldo en el Excel; −$77,3 M).
6. **Residuales de cancelación/devolución** (59/56 y 36/35 R): a consultar con Contabilidad (lista en
   "Causa 1").
7. **19 filas `SIN_PAR`** y las diferencias de total/precio/IVA asociadas (MA11428, CEN7290, CEN6267).
8. **Fuera de alcance, a reportar aparte:** ≈16.600 cuotas infladas en créditos que no están en el
   reporte ($38,4 M en total en la base); y las variantes 3a/3b del caso 3 afectan cualquier reporte
   de cobranza de JK sobre ventas migradas, no solo el ISR.
9. **Antes de `99-tmp-drop.sql`:** exportar `TMP_CUOTAS_INFLADAS` (respaldo del rollback de la
   corrección 01) y sumar al script los `DROP` de las tablas de los scripts 09–12 (y la del 13). Eso
   cambia la cantidad de sentencias de la task 5.2.

**Cómo se trabajó (para mantener el criterio):** consultas de solo lectura con `firebird-clientes`
(`base: "tepic-prod"`). Toda escritura, con un script en `sql-prod/` mostrado antes: los cortos los
aplica el agente con ok, una sentencia por `execute-query` con
`change: "apt-isr-intelsis-cruce-importes"`; los pesados (los que leen `CUOTAS`/`MIG_CXCD` enteras)
los corre el desarrollador en IBExpert y pasa filas y tiempo. El filtro `validateSql` rechaza
`UNION`. Nada de consultas largas por MCP: materializar en `TMP_` con índice y cruzar por índice.

**Prompt para retomar:**

```
/jkmate-apply apt-isr-intelsis-cruce-importes
Retomamos el ciclo de análisis de importes (task 4.x). Antes de nada leé la sección
"Causa 3" y "Estado para retomar" de docs/explorations/isr-intelsis-cruce-importes-diferencias.md.
Caso 3 ya está decidido: opción A (v6 de TMP_PROC_COBROS_ACT con los abonos migrados tomados de
Intelisis, neto de Nota Crédito, por año del movimiento). Seguí con los pendientes 1 a 3: revisar
los renglones que la simulación no resuelve y las diferencias nuevas, armar el script 13 sin
truncado y la v6. La última corrida es la 8 (TMP_PROC_COBROS_ACT v5, tolerancia 1). Los scripts
pesados los corro yo en IBExpert.
```
