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

#### Revisión de la simulación (2026-11-21, pendiente 1)

Simulación reproducida sobre la corrida 8: quedan 206 renglones ANT y 74 ACT; 97 contratos con
diferencia nueva (≈63 ANT / 34 ACT). Causas, todas de la fuente (`TMP_ABONOS_MIG_ANIO`, que parte de
`CUOTAS.ID_MIG`), no de la regla:

| Causa | Ejemplos | Efecto |
|---|---|---|
| **Movimientos `Documento` / `Endoso` / `Reasignacion`** contados como abono (123 + 10 + 61 renglones, 91 créditos). Un `Documento` que aplica a otro documento es una refinanciación, no un cobro. | MA6622 (120602) cuota 8: Documento 2.854,40; el residuo es 2.854,47. MA6192 (118675) 1.336,83 = residuo. Igual en 118216, 118836, 119878, 124129, 125142, 117398, 121981, 122647. | Mayoría de los residuos de $50 o más y de las diferencias nuevas "redondas" (115081, 116589, 136104, 137251…). |
| **Cuota vinculada a un documento de otra propuesta** (casi siempre la cuota 0). `MIG_CXC.CONTRATOID` = `COD_PROPUESTA`. | 130543 (prop. 112089) cuota 0 → BR1120380 de la prop. 112086; 132222 → 115151; 134857 → 117806; 142221 → 129406. Contado PVA900 (115042/43) y PVA1275 (120818/19): cuota → `Cobro` de otra propuesta (JK 500, Excel 250 c/u). | La simulación por cuota deja el pago de JK de esa cuota y suma el cobro de Intelisis de otra: diferencias nuevas de 100/200/400/500. |
| **Cuotas pagadas en JK sin movimiento en Intelisis** | BR3631 (130115/16, $56,48), BR5502 (142019, $200), CEN7303 (142221, $238,65): Excel 0. | La simulación no las toca (no hay fila por cuota). Con la fuente nueva quedan en 0, como el Excel. |
| **Truncado a 2 decimales** del script 09 | ≈20 contratos con delta de 1,01–1,12 (118064, 125830, 125847…). | Diferencias nuevas de ≈$1. |
| **Bonificación distinta** (NC de Intelisis ≠ `DESCUENTO` de JK) | 120602 cuotas 2, 10 y 11. | Caso 1/bonificaciones (pendiente 4), ya incluido en el delta "todo". |
| Sin explicar | MA8358 (127880): Excel ANT 34.400 / ACT 16.000, JK 0 con $13.926 pagados en `CUOTAS`. | Pendiente aparte. |

Fuente nueva: `sql-prod/13-tmp-abonos-mig-mov.sql` (`TMP_ABONOS_MIG_MOV`). La v1 (corrida el
2026-11-21, 1.078.066 filas, sin duplicados) partía de los movimientos de cobro por
`MIG_CXC.CONTRATOID` y quedó incompleta: muchos Cobro/Aplicación/Nota Crédito tienen `CONTRATOID`
NULL (FRE927, propuesta 105448: todos; 105443: la Aplicación del enganche, 1.000). Simulada contra la
corrida 8 daba −54,7 M en ANT. BR2013 sí daba exacto (ANT 6.412,93 / ACT 112,07). La v2 parte del
documento de la propuesta (`X.CONTRATOID`, cualquier tipo) y busca los movimientos que lo aplican; en
105443 da 1.000 + 6.000 + 37.500 = 44.500, igual que JK. Un renglón de `MIG_CXCD` por fila, sin
truncar y sin `Documento`.

**v2 corrida (2026-11-21):** 1.252.761 filas, sin duplicados (220.461 de movimientos con
`CONTRATOID` NULL). Simulación sobre la corrida 8 (21.363 contratos, diferencia ≥ $1; abono =
Cobro + Aplicación − Nota Crédito por año de `FECHAEMISION`):

| Variante | ANT | ACT | Suma dif. ANT / ACT |
|---|---:|---:|---:|
| Hoy (v5) | 4.459 | 3.204 | |
| Documentos de cualquier tipo | 2.210 | 1.886 | +1.506.131 / +1.437.975 (1.377 / 1.648 nuevas) |
| **Solo documentos `Documento`** | **11** | **29** | |

Con FacturaCEst / Factura JDSJ / cargos JK queda de más: el Excel no los cuenta como abono. Quedan
36 contratos:

- **11 pares de PVA con el importe cruzado entre los dos contratos de la propuesta** (PVA2225, 2263,
  2265, 2268, 2272, 2330, 2357, 2383, 2402, 2419, 2531; 22 renglones ACT). El nivel C coincide; es
  el reparto documento → contrato (por `CUOTAS.ID_MIG`) contra el artículo del Excel.
- **Excel 0 con cobros en Intelisis:** 129643 (MA8796), 129818 (MA8824), 137193 (BR4737) y 134082
  (BR4273, cancelado; ya listado en "Causa 1" por artículo distinto).
- **CEN6267** (132121): JK la mitad; es el caso `SIN_PAR` (pendiente 7).
- **Diferencias puntuales:** 134037 (CEN6475, ACT +2.000), 134518 (MA9775, ANT +500), 128483
  (BR3447, ANT −256), 121587 (MA6826, −87), 126156 (MA7906, −77), 129634 (MA8794, ±28 entre años),
  124743 (−2,87), 117983 (−1,96), 137657 (PVA2251, +1).

Script `14-tmp-proc-cobros-act-v6.sql` (cambio g), aplicado 2026-11-21 por MCP (fuente 18.422,
BLR válido). Verificado con `TMP_PROC_COBROS_ACT('2025-12-31', '2024-12-31')` contra el Excel:
BR2013 (114951) ANT 6.412,93 / ACT 112,07; crédito 114153 ANT 5.863,11 / ACT 828,27; PVA1002
(116621) 2.058,08 / 2.070,89: iguales. 116620 ACT 2.159,04 contra 2.159,19 (menos de $1).
Ajuste para el change definitivo de `PROC_COBROS_ACT`: la misma regla necesita una fuente permanente
(índice en `MIG_CXCD (APLICA, APLICAID)` o tabla de abonos migrados).
 El contrato se asigna por la cuota vinculada de la misma
propuesta, o por ser el único contrato de la propuesta. Antes de la v6 se repite la simulación con
esta tabla (abono = Cobro + Aplicación − Nota Crédito, por año del movimiento) contra la corrida 8.

## Corrida 9 — v6 (abonos migrados desde los cobros de Intelisis)

Corrida del 2026-11-21, 1'38'', tolerancia 1. Cantidades: `CANT_SOLO_EXCEL` 0, `CANT_SOLO_PROD` 0,
`FILAS_SIN_PAR` 19.

| Indicador | Corrida 8 | Corrida 9 |
|---|---:|---:|
| `CONTRATOS_DIF_IMP` | 7.002 | 6.213 |
| `CELDAS_DIF_IMP_C` | 24.121 | 7.281 |
| `CELDAS_DIF_IMP_R` | 29.815 | 9.273 |

| Columna | C corr. 8 | C corr. 9 | R corr. 8 | R corr. 9 | Suma `DIFERENCIA` R corr. 9 |
|---|---:|---:|---:|---:|---:|
| `ABONOS_TOTAL_ANT` | 3.652 | 9 | 4.459 | 11 | 24.822,66 |
| `ABONOS_SIN_IVA_ANT` | 3.632 | 9 | 4.434 | 11 | |
| `IVA_ANT` | 2.383 | 4 | 3.058 | 6 | |
| `ABONOS_TOTAL_ANIO_ACT` | 2.706 | 18 | 3.204 | 30 | 6.683,74 |
| `ABONOS_SIN_IVA_ANIO_ACT` | 2.684 | 17 | 3.181 | 29 | |
| `IVA_ANIO_ACT` | 1.855 | 15 | 2.321 | 28 | |

El resto de las columnas no cambió (mismas cantidades). Los abonos coinciden con la simulación (11 y
29); el renglón ACT de más es PVA2249 (137624), con diferencia de exactamente 1,00 (borde de la
tolerancia `>=`). Los residuales de abonos son los 36 contratos listados en "Revisión de la
simulación" (pares PVA cruzados, Excel 0, CEN6267 y puntuales). Las 22 diferencias de nivel R ACT
de los 11 pares PVA tienen el nivel C en 0 (reparto entre artículos).

Lo que queda, por columna (nivel C): `SALDO_TOTAL` 4.584, `BONIFICACIONES_ANIO_ANT` 1.651,
`BONIFICACIONES_ANIO_ACT` 748, cancelación 55/52, devolución 36/35, total/precio/IVA 17/16/15.

### Causa 4 — Bonificaciones por fecha de la Nota Crédito (confirmada, v7 escrita)

JK informa `BONIFICACIONES_*` como `SUM(CUOTAS.DESCUENTO)` por `FECHA_RENDICION`: mismo corrimiento
de año que los abonos (caso 3) y `DESCUENTO` con 2 decimales. El Excel las informa como las `Nota
Credito` de Intelisis que aplican los documentos del contrato, por `FECHAEMISION` de la NC.

Simulación sobre la corrida 9 (21.363 contratos, diferencia ≥ $1; NC de `TMP_ABONOS_MIG_MOV` con
`MOV_DOC = 'Documento'`):

| Columna | Hoy | Con NC de Intelisis | Nuevas |
|---|---:|---:|---:|
| `BONIFICACIONES_ANIO_ANT` | 2.070 | 1 | 0 |
| `BONIFICACIONES_ANIO_ACT` | 866 | 10 | 0 |

Quedan los mismos contratos de los abonos: CEN6267 (132121, fila `SIN_PAR`), CEN6475 (134037, ACT
JK 406,92 / Excel 352,34) y 4 pares PVA con el importe cruzado entre sus dos contratos (PVA2263,
PVA2330, PVA2357, PVA2383).

Corrección: `sql-prod/15-tmp-proc-cobros-act-v7.sql` (cambio h), sobre la v6, aplicada 2026-11-21
por MCP (fuente 19.364, BLR válido). Verificado: 119895 (CEN4451 SERV-0007) bonificación ANT 282,56
(Excel 282,56; v6 244,08) y abonos ANT 9.442,44 (Excel 9.442,44); BR2013 sin cambios. Ajuste para el
change definitivo de `PROC_COBROS_ACT`: bonificaciones de ventas migradas desde las NC de Intelisis.

## Corrida 10 — v7 (bonificaciones desde las Notas Crédito de Intelisis)

Corrida del 2026-11-21, 2'04'', tolerancia 1. Cantidades: `CANT_SOLO_EXCEL` 0, `CANT_SOLO_PROD` 0,
`FILAS_SIN_PAR` 19.

| Indicador | Corrida 9 | Corrida 10 |
|---|---:|---:|
| `CONTRATOS_DIF_IMP` | 6.213 | 4.639 |
| `CELDAS_DIF_IMP_C` | 7.281 | 4.885 |
| `CELDAS_DIF_IMP_R` | 9.273 | 6.348 |

| Columna | C corr. 9 | C corr. 10 | R corr. 9 | R corr. 10 |
|---|---:|---:|---:|---:|
| `BONIFICACIONES_ANIO_ANT` | 1.651 | 1 | 2.070 | 1 |
| `BONIFICACIONES_ANIO_ACT` | 748 | 2 | 866 | 10 |

Igual a la simulación; el resto de las columnas no cambió. Nivel C: queda CEN6267 en ANT y dos
contratos en ACT (suma −1,21). Los 10 renglones R ACT son los listados en "Causa 4".

Lo que queda (nivel C): `SALDO_TOTAL` 4.584 (−77,7 M), cancelación 55/52, devolución 36/35,
abonos 9 ANT / 18 ACT (con su IVA y sin IVA), total/precio/IVA 17/16/15, bonificaciones 1/2.

### Causa 5 — `SALDO_TOTAL` (en análisis)

Corrida 10, nivel R: 5.994 renglones (−77,4 M). JK = 0 en 2.409 (1.791 vigentes en los dos lados,
601 vigentes en el Excel y cancelados en JK); en 3.580 los dos tienen saldo y JK es menor.

- **JK calcula el saldo a hoy, no al corte:** el SP suma `CUOTAS.MONTO` sin `FECHA_RENDICION` ni
  `FECHA_PAGO`, sin mirar `FECHA_HASTA`. Los pagos hechos en JK en 2026 (y las cancelaciones de
  2026) bajan el saldo. Simulación "al corte" = `TOTAL_DEL_PRODUCTO − abonos ANT − abonos ACT −
  bonificaciones ANT − ACT` (con los valores de la v7): **5.994 → 3.259** renglones. Restando además
  cancelación/devolución: 7.838 (peor). Sin bonificaciones: 11.928 (peor).
- **Los 3.259 que quedan:** el saldo al corte de JK supera al del Excel en montos parciales. Ej.
  MA7675 (125187): al corte 21.133,88 = saldo de los 13 documentos `PENDIENTE` en `MIG_CXC` al
  migrar (1.625,68 c/u, vencimientos 15/02/2026 a 15/02/2027); el Excel informa 19.508,20 = 12
  documentos. Otros: BR3104 (125136/37) −59,54 / −140,46; FRE929 (125021/22) −185,60 / −444,21.
  `TMP_ABONOS_MIG_MOV` no tiene movimientos de 2026, así que no es un cobro posterior al corte.
  El saldo de `MIG_CXC` por contrato tampoco lo explica (muestra 125000–126000: 82 de 99).
  **A confirmar con Contabilidad / el desarrollador:** qué es el saldo del Excel (¿excluye algún
  documento —p. ej. el último, intereses, o los que vencen después de cierta fecha—?).
- **Decisión del desarrollador (2026-11-21):** aplicar ya el saldo al corte en ventas migradas:
  `sql-prod/16-tmp-proc-cobros-act-v8.sql` (cambio i), sobre la v7, aplicada 2026-11-21 por MCP
  (fuente 19.729, BLR válido). Verificado: MA7675 (125187) saldo 21.133,88; BR2013 (114951/52)
  saldo 0 (residuo de punto flotante del orden de 1e-11, dentro de la tolerancia). Lo que queda sigue
  en análisis. Para el change definitivo: redondear el saldo calculado.
- **Causa probable de los 3.259 (2026-11-21):** el Excel descuenta los pagos de **enero de 2026**
  (registrados en JK, `CUOTAS.FECHA_RENDICION`). Restando a la diferencia lo cobrado en JK desde el
  01/01/2026 hasta una fecha X (`MONTO` bruto), los renglones que quedan son: X = 10/01 1.990;
  13/01 1.511; 14/01 1.164; 15/01 784; 16/01 686; 17/01 665; **18/01 654**; 19/01 697; 20/01 879;
  27/01 1.339; 31/01 1.548. Con `MONTO + DESCUENTO` al 15/01: 1.424 (peor). Por `FECHA_PAGO` da lo
  mismo. Es decir, el saldo del Excel está calculado a la fecha de emisión (≈ 18/01/2026), no al
  31/12/2025. Ejemplos: MA7167 (pago 10/01), MA7675 (15/01), MA7215 (14/01 sí, 28/01 no), MA7352
  (02/01, Excel 0).
- **Consulta a Contabilidad:** `docs/explorations/isr-intelsis-saldo-pregunta-contabilidad.md`
  (4 casos con opciones: saldo al 31/12/2025, el del Excel, y variantes de fecha y bonificación).

## Corrida 11 — v8 (saldo al corte en ventas migradas)

Corrida del 2026-11-21, 1'41'', tolerancia 1. Cantidades: `CANT_SOLO_EXCEL` 0, `CANT_SOLO_PROD` 0,
`FILAS_SIN_PAR` 19.

| Indicador | Corrida 10 | Corrida 11 |
|---|---:|---:|
| `CONTRATOS_DIF_IMP` | 4.639 | 2.521 |
| `CELDAS_DIF_IMP_C` | 4.885 | 2.768 |
| `CELDAS_DIF_IMP_R` | 6.348 | 3.613 |

Solo cambió `SALDO_TOTAL`: C 4.584 → 2.467, R 5.994 → 3.259 (igual a la simulación). La suma de
`DIFERENCIA` R pasó de −77,4 M a **+5,05 M**: ahora JK informa de más (el saldo al corte supera al del
Excel; ver "Causa 5", pendiente de confirmar qué excluye el Excel).

### Causa 6 — Las 19 filas `SIN_PAR` (confirmada; emparejamiento v2 escrito)

Todas son filas del Excel de propuestas que en JK tienen menos contratos que filas en el Excel. Dos
tipos:

- **Filas duplicadas en el Excel** (misma fila, mismos importes, dos veces; casi todas ventas del
  30–31/12/2025, al final del Excel): MA8897, BR5507, BR5510, BR5512, BR5521, BR5523, BR5525,
  CEN7290, MA11411, PVA2579, MA11428, CEN7292, y además CEN6267 (14925/14945), CEN7298 (21241/21337)
  y FRE1359 (21240/21345): 15 copias. JK tiene un contrato por artículo. Explican las diferencias de
  nivel C de `TOTAL_DEL_PRODUCTO` / `PRECIO_DE_VENTA_SIN_IVA` / `IVA` (el Excel suma la copia: MA11428
  146.345 contra 73.172,50; CEN7290 56.536,40 contra 28.268,20). **Error del Excel, a informar a
  Contabilidad** (no se corrige en JK).
- **Filas de $1 / $0,996 de otro artículo** (ATAU-4820 o SERV-0030) junto a la fila real: MA8796,
  MA8824, BR4273, BR4737 (4).

**Error del emparejamiento (task 4.4).** `TMP_EMPAREJAR_ISR` v1 recorría las filas por `NRO_FILA` y,
si una fila no encontraba contrato de su familia de artículo, tomaba cualquier contrato libre. En 8
propuestas la fila de $1 o la copia duplicada iba antes y le quitaba el contrato a la fila real, que
quedaba `SIN_PAR`: MA8796, MA8824, BR4273, BR4737 (la fila de $1 se llevaba el contrato), CEN6267,
CEN7298, FRE1359 (la copia ATAU/SERV se llevaba el contrato del otro artículo). De ahí vienen
diferencias ya listadas como "Excel 0 con cobros" (129643, 129818, 137193, 134082) y CEN6267.

Corrección: `sql-prod/17-tmp-emparejar-isr-v2.sql`, dos pasadas (primero por artículo todas las
filas, después cualquier contrato libre). Esperado: `SIN_PAR` sigue en 19, pero ahora son las 15
copias y las 4 filas de $1, y desaparecen las diferencias de esos 8 contratos.

### Residuales de cancelación/devolución y filas duplicadas (2026-11-21, consulta armada)

Corrida 13, nivel R: cancelación sin IVA 58 (49 Excel 0 / 9 JK 0), devolución sin IVA 36 (34 Excel
0, 1 JK 0, 1 los dos).

- **Excel 0, JK informa (devoluciones y cancelaciones de 2025 o antes):** el Excel informa el
  importe devuelto/cancelado **en Abonos** y deja Cancelación/Devolución en 0; JK lo informa en las
  dos (abonos por la Aplicación de Intelisis, y cancelación/devolución por `MIG_VENTA`). Ej. CEN4501
  (Cancela Contrato SS $10 + Devolución $19.777,87; Excel abonos 19.777,87), CEN3690, CEN6870
  (cancelación $90.033,20; Excel abonos 2025 = 90.533,20), BR2171. Los $8,62 + IVA de "Cancela
  Contrato SS" son de estos mismos contratos.
- **Excel informa, JK 0 (9 renglones):** contratos cancelados **en JK en enero de 2026** (NC de baja
  en `CONTRATOS`, `FECHA_BAJA` 02–15/01/2026); el SP en ventas migradas solo mira `MIG_VENTA`. Mismo
  fenómeno que el saldo (Intelisis tomó movimientos de enero). MA9946 (Excel cancelación 108.612,
  saldo 0), BR4805 (Excel cancelación 24.900 **y** saldo 24.900), MA8506 (cancelación 24.360,94 +
  devolución 37.902,29).
- **Filas duplicadas (causa 6):** las dos filas tienen UUID de CFDI distinto, pero los dos son de la
  misma venta (`MIG_CFD.MODULOID` igual, uno con `MODULO` 'CXC' y otro 'VTAS'). El Excel unió los CFDI
  sin filtrar el módulo.

Consulta a Contabilidad con casos testigo:
`docs/explorations/isr-intelsis-cancelaciones-duplicados-pregunta-contabilidad.md`.

**Respuestas de Contabilidad (2026-11-21, vía el desarrollador):**

- Situación A (devoluciones) y B (cancelaciones ≤ 2025): **opción A**, el importe va solo en Abonos;
  Cancelación/Devolución en 0. **Problema:** no hay una regla que separe estos ~50 contratos de las
  4.530 cancelaciones que ya coinciden con el Excel, que tienen la misma forma (abonos = total y la
  cancelación aparte, con CFDI en los dos grupos) y donde el Excel **sí** informa la cancelación.
  Aplicar la opción A a todas rompería esas 4.530. Pendiente: confirmar si la opción A es para todas
  o solo para estos contratos.
- Situación C (cancelaciones de enero 2026): **opción B**, JK está bien (la cancelación va en el
  reporte 2026). Los 9 renglones quedan como diferencia aceptada (error del Excel). Esos contratos
  (MA9946, BR4805, MA8506, MA11305, CEN7260, CEN7039, CEN7163...) no deben recibir el ajuste de saldo
  de la causa 5.
- Parte 2 (filas repetidas): **quitar el duplicado**; vale el que tiene `FACTURA_CFDI` = `MIG_CFD.UUID`
  con `FECHA` del año de la venta (2025). Verificado: en los 15 el folio válido es el de `MODULO`
  'VTAS' (misma venta, `MOVID` e importe); el de 'CXC' es un CFDI de 2018 de otro movimiento con el
  mismo `MODULOID` (la unión `MIG_CFD.MODULOID = MIG_VENTA.ID` sin filtrar `MODULO` trae los dos). La
  fila a quitar del Excel es la del folio CXC (lista en el anexo de la consulta).
  **Impacta en JK:** `TMP_PROC_COBROS_ACT` (y `PROC_COBROS_ACT`) arman `FACTURA_CFDI` con el mismo
  join sin `MODULO` (`SELECT FIRST 1 ... MIG_CFD C ON C.MODULOID = MV.ID`): en CEN7290, PVA2579 y
  MA11428 JK informa el folio CXC de 2018. Ajuste para el change definitivo (y v9): filtrar
  `C.MODULO = 'VTAS'`. Pendiente medir cuántos contratos tienen ese folio cruzado.

### Tabla de ajustes del ejercicio (decisión 2026-11-21)

Decisión del desarrollador: los ~50 de cancelación/devolución (situaciones A y B) y el saldo se
resuelven con una tabla de ajustes por contrato, cargada **una sola vez por script**, en este change
(copia `TMP_`) y en el definitivo (tabla permanente). Se cargan los 3.256 renglones de saldo de la
corrida 13 menos los 8 de contratos de la situación C (3.248), y los renglones de cancelación /
devolución con Excel 0 (49 + 49 + 34 + 34): 3.414 filas.

- `sql-prod/18-tmp-isr-ajustes.sql`: `TMP_ISR_AJUSTES (COD_CONTRATO, EJERCICIO, CONCEPTO, IMPORTE,
  OBSERVACIONES, FECHA_ALTA)`, PK (contrato, ejercicio, concepto); `IMPORTE` = `DIFERENCIA` de la
  corrida 13.
- `sql-prod/19-tmp-proc-cobros-act-v9.sql`: cambio j (resta los ajustes del ejercicio de
  `FECHA_HASTA`) y cambio k (`FACTURA_CFDI` con `MIG_CFD.MODULO = 'VTAS'`: 33 contratos tienen CFDI
  en los dos módulos; en 23 cambia el folio informado; todos los contratos tienen CFDI en VTAS).
- **Aplicados 2026-11-21 por MCP:** `TMP_ISR_AJUSTES` con 3.414 filas (saldo 3.248 por $4.632.187,58;
  cancelación 49 + 49; devolución 34 + 34). v9: fuente 21.401, BLR válido. Verificado con
  `TMP_PROC_COBROS_ACT('2025-12-31', '2024-12-31')`: MA7167 saldo 11.938,04 (Excel); CEN6870 y CEN4501
  cancelación/devolución 0; MA9946 (situación C) mantiene saldo 108.612,00; MA11428 folio
  95BB7A0B-… (VTAS) y saldo 69.022,14.
- **Para el change definitivo:** los ajustes de `SALDO_TOTAL` del ejercicio E se descuentan de los
  abonos del ejercicio E+1 (ya se informaron en E). La copia `TMP_` no lo hace porque solo calcula
  abonos de ventas migradas desde Intelisis.

## Corridas 12 y 13 — emparejamiento v2

- **Corrida 12** (2026-11-21 20:05): repetición de la 11 antes de aplicar la v2 del emparejamiento
  (quedó con la observación de la 11). Resultados idénticos a la 11.
- **Corrida 13** (2026-11-21, 1'43'', observación "Corrida 12: emparejamiento v2"): primera con
  `TMP_EMPAREJAR_ISR` v2. Cantidades en 0; `FILAS_SIN_PAR` 19 (ahora las 15 copias duplicadas y las
  4 filas de $1, todas con `METODO` `SIN_PAR`; el resto `ARTICULO`, ninguna `SOLO_TOTAL`).

| Indicador | Corrida 11 | Corrida 13 |
|---|---:|---:|
| `CONTRATOS_DIF_IMP` | 2.521 | 2.521 |
| `CELDAS_DIF_IMP_C` | 2.768 | 2.768 |
| `CELDAS_DIF_IMP_R` | 3.613 | 3.561 |

El nivel C no depende del emparejamiento (no cambia). Nivel R, columnas que cambiaron: abonos ANT
11 → 7, ACT 30 → 26 (y su IVA / sin IVA), bonificaciones ANT 1 → 0, ACT 10 → 9, cancelación 59/56 →
58/55, `TOTAL_DEL_PRODUCTO` 7 → 0, `PRECIO_DE_VENTA_SIN_IVA` 8 → 1, `IVA` 8 → 1, `SALDO_TOTAL` 3.259 →
3.256. De los 8 contratos mal emparejados solo quedan FRE1359 (142165) y CEN7298 (142167) en
`SALDO_TOTAL`, que es la causa 5 (ventas del 30/12/2025 con pagos en enero de 2026).

## Corrida 14 — v9 (ajustes del ejercicio 2025 y CFDI de Ventas)

Corrida del 2026-11-21, 1'37'', tolerancia 1. Cantidades en 0; `FILAS_SIN_PAR` 19.

| Indicador | Corrida 13 | Corrida 14 |
|---|---:|---:|
| `CONTRATOS_DIF_IMP` | 2.521 | **36** |
| `CELDAS_DIF_IMP_C` | 2.768 | 160 |
| `CELDAS_DIF_IMP_R` | 3.561 | 147 |

Nivel R: `SALDO_TOTAL` 3.256 → 8; cancelación 58/55 → 9/6; devolución 36/35 → 2/1 (lo esperado: los
contratos de la situación C y PVA1896). El resto no cambió.

**Los 36 contratos con diferencia (nivel C):**

| Grupo | Contratos | Estado |
|---|---|---|
| Filas repetidas en el Excel (causa 6) | BR5507, BR5510, BR5512, BR5521, BR5523, BR5525, CEN6267, CEN7290, CEN7292, CEN7298, FRE1359, MA11411, MA11428, MA8897, PVA2579 (15) | Aceptado: error del Excel (lista de folios a quitar entregada) |
| Situación C (cancelados en JK en enero 2026) | BR4805, CEN7039, CEN7163, CEN7260, MA11305, MA8506, MA9946 (7) | Aceptado: Contabilidad, opción B |
| Filas de $1 del Excel | BR4273, BR4737 (2) | Pendiente de aceptar (fila extra de $1 de otro artículo) |
| Abonos puntuales | BR3073, BR3447, CEN6475, MA5990, MA6826, MA7906, MA8794, MA9775, MA10810, PVA2249, PVA2251 (11) | Pendiente |
| Devolución | PVA1896 (Excel 2.276,34 / JK 5.674,80 sin IVA) | Pendiente |

Además, en nivel R (con nivel C en 0): los 11 pares PVA con el importe cruzado entre sus contratos
(reparto entre artículos).

**Decisiones del desarrollador (2026-11-21):** se aceptan sin ajuste las 2 filas de $1 (BR4273,
BR4737) y los 11 pares PVA cruzados. Los 12 pendientes (11 de abonos puntuales y PVA1896) se cargan
en `TMP_ISR_AJUSTES` para respetar el Excel: `sql-prod/20-tmp-isr-ajustes-residuales.sql` (30 filas,
una por contrato y columna con diferencia en la corrida 14; total de la tabla: 3.444) y
`sql-prod/21-tmp-proc-cobros-act-v10.sql` (cambio l: el bloque de ajustes aplica también abonos,
IVA, precio, bonificaciones y total). Aplicados 2026-11-21 por MCP: v10 fuente 24.557, BLR válido.
Verificado: CEN6475 abonos ACT 9.397,72 / bonificación 352,34; MA10810 precio 124.390 / IVA 0 /
abonos sin IVA ACT 4.427,50; PVA1896 devolución sin IVA 2.276,34 (todos como el Excel).

## Corrida 15 — v10 (ajustes residuales). Cierre del ciclo 4

Corrida del 2026-11-21, 1'41'', tolerancia 1. Cantidades en 0; `FILAS_SIN_PAR` 19.

| Indicador | Corrida 14 | Corrida 15 |
|---|---:|---:|
| `CONTRATOS_DIF_IMP` | 36 | **24** |
| `CELDAS_DIF_IMP_C` | 160 | 130 |
| `CELDAS_DIF_IMP_R` | 147 | 117 |

Quedan exactamente las diferencias aceptadas:

| Grupo | Contratos (nivel C) | Aceptación |
|---|---|---|
| Filas repetidas en el Excel | BR5507, BR5510, BR5512, BR5521, BR5523, BR5525, CEN6267, CEN7290, CEN7292, CEN7298, FRE1359, MA11411, MA11428, MA8897, PVA2579 (15) | Contabilidad: quitar el duplicado del Excel (folios a quitar en la consulta) |
| Situación C (cancelados en JK en enero 2026) | BR4805, CEN7039, CEN7163, CEN7260, MA11305, MA8506, MA9946 (7) | Contabilidad: opción B (JK está bien) |
| Filas de $1 del Excel | BR4273, BR4737 (2) | Desarrollador, 2026-11-21 |
| Nivel R con nivel C en 0 | 11 pares PVA con el importe cruzado entre sus contratos (PVA2225, 2263, 2265, 2268, 2272, 2330, 2357, 2383, 2402, 2419, 2531) | Desarrollador, 2026-11-21 (reparto entre artículos) |

**Ciclo 4 cerrado (task 4.6):** la última corrida (15) solo tiene diferencias aceptadas.

### Evolución de las corridas de importes (tolerancia 0,01 en 5–6; 1 desde la 7)

| Corrida | Qué se corrigió | Contratos | Celdas C | Celdas R |
|---:|---|---:|---:|---:|
| 5 | Foto inicial (v3) | 13.037 | 49.668 | 72.614 |
| 6 | v4: cancelación/devolución migradas ÷10.000 por artículo | 10.755 | 44.415 | 63.918 |
| 7 | Tolerancia 1 + corrección 01 (cuotas infladas) | 10.299 | 36.691 | 51.195 |
| 8 | v5: abonos netos de bonificación | 7.002 | 24.121 | 29.815 |
| 9 | v6: abonos desde los cobros de Intelisis por fecha del movimiento | 6.213 | 7.281 | 9.273 |
| 10 | v7: bonificaciones desde las Notas Crédito de Intelisis | 4.639 | 4.885 | 6.348 |
| 11 | v8: saldo al corte | 2.521 | 2.768 | 3.613 |
| 12 | (repetición de la 11) | 2.521 | 2.768 | 3.613 |
| 13 | Emparejamiento v2 (dos pasadas) | 2.521 | 2.768 | 3.561 |
| 14 | v9: tabla de ajustes del ejercicio 2025 + CFDI de Ventas | 36 | 160 | 147 |
| 15 | v10: ajustes residuales | 24 | 130 | 117 |

## Resumen final (task 5.1)

### Copia de `TMP_CRUCE_ISR_CORRIDAS` (tepic-prod, leída el 2026-11-21 antes del `DROP`)

Todas las corridas: `FECHA_HASTA` 31/12/2025, `FECHA_CORTE` 31/12/2024, `CONTRATOS_EXCEL` 14.585.
Las corridas 1 a 4 son del change anterior (`apt-isr-intelsis-cruce-cobros-act`, solo cantidades) y no
tienen columnas de importes. Fecha local de la corrida; duración = fin − inicio.

| Nº | Fecha | Duración | `FILAS_RES` | `PROPUESTAS_RES` | `CANT_AMBOS` | `SOLO_EXCEL` | `SOLO_PROD` | `TOLERANCIA` | `FILAS_SIN_PAR` | `CONTRATOS_DIF_IMP` | `CELDAS_DIF_IMP_C` | `CELDAS_DIF_IMP_R` |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 20/11 | 1'23'' | 22.131 | 15.341 | 14.558 | 27 | 783 | — | — | — | — | — |
| 2 | 20/11 | 1'20'' | 21.345 | 14.570 | 14.561 | 24 | 9 | — | — | — | — | — |
| 3 | 20/11 | 1'22'' | 21.361 | 14.586 | 14.578 | 7 | 8 | — | — | — | — | — |
| 4 | 20/11 | 1'22'' | 21.363 | 14.585 | 14.585 | 0 | 0 | — | — | — | — | — |
| 5 | 20/11 | 1'26'' | 21.363 | 14.585 | 14.585 | 0 | 0 | 0,01 | 19 | 13.037 | 49.668 | 72.614 |
| 6 | 20/11 | 1'31'' | 21.363 | 14.585 | 14.585 | 0 | 0 | 0,01 | 19 | 10.755 | 44.415 | 63.918 |
| 7 | 20/11 | 1'28'' | 21.363 | 14.585 | 14.585 | 0 | 0 | 1 | 19 | 10.299 | 36.691 | 51.195 |
| 8 | 20/11 | 1'29'' | 21.363 | 14.585 | 14.585 | 0 | 0 | 1 | 19 | 7.002 | 24.121 | 29.815 |
| 9 | 21/11 | 1'38'' | 21.363 | 14.585 | 14.585 | 0 | 0 | 1 | 19 | 6.213 | 7.281 | 9.273 |
| 10 | 21/11 | 2'04'' | 21.363 | 14.585 | 14.585 | 0 | 0 | 1 | 19 | 4.639 | 4.885 | 6.348 |
| 11 | 21/11 | 1'41'' | 21.363 | 14.585 | 14.585 | 0 | 0 | 1 | 19 | 2.521 | 2.768 | 3.613 |
| 12 | 21/11 | 1'44'' | 21.363 | 14.585 | 14.585 | 0 | 0 | 1 | 19 | 2.521 | 2.768 | 3.613 |
| 13 | 21/11 | 1'43'' | 21.363 | 14.585 | 14.585 | 0 | 0 | 1 | 19 | 2.521 | 2.768 | 3.561 |
| 14 | 21/11 | 1'37'' | 21.363 | 14.585 | 14.585 | 0 | 0 | 1 | 19 | 36 | 160 | 147 |
| 15 | 21/11 | 1'41'' | 21.363 | 14.585 | 14.585 | 0 | 0 | 1 | 19 | 24 | 130 | 117 |

`OBSERVACIONES` tal como quedaron grabadas (las corridas 6, 12 y 13 repiten o adelantan el texto de
otra; lo que se corrigió realmente está en la tabla de evolución):

1. corrida inicial
2. TMP_PROC_COBROS_ACT: excluye 1022 y contado; correccion 01: 24 contratos estado NULL -> VIGENTE
3. TMP_PROC_COBROS_ACT v2: 1022 y contado (PLAZO 0 y <=3 cuotas) solo < 2026; correccion 02: MIG_CONTRATO MA9593
4. Corrida 4: TMP_PROC_COBROS_ACT v3 (1013 incluidas: 5 propuestas; omitidas por Intelisis: 8 propuestas) + correccion 03 (condicion de venta 166 en 115042, 115043, 120818, 120819)
5. Corrida 5: primera con cruce de importes (TMP_PROC_COBROS_ACT v3)
6. Corrida 5: primera con cruce de importes (TMP_PROC_COBROS_ACT v3) — en realidad v4
7. Corrida 7: tolerancia 1 + correccion cuotas infladas migradas (01)
8. Corrida 8: v5, abonos migrados netos de bonificacion
9. Corrida 9: v6 (abonos migrados desde cobros de Intelisis por fecha del movimiento)
10. Corrida 10: v7 (bonificaciones migradas desde Notas Credito de Intelisis)
11. Corrida 11: v8 (saldo al corte en ventas migradas)
12. Corrida 11: v8 (saldo al corte en ventas migradas) — repetición
13. Corrida 12: emparejamiento v2 (dos pasadas) — es la 13
14. Corrida 14: v9 (ajustes del ejercicio 2025 y CFDI de Ventas)
15. Corrida 15: v10 (ajustes residuales)

### Causas

| # | Causa | Columnas | Resolución | Corrida |
|---|---|---|---|---:|
| 1 | Cancelación/devolución migradas: `MIG_VENTA` ×10.000 y `FIRST 1` de la propuesta | `IMPORTECANCELACION*`, `DEVOLUCIONCONTRATO*` | SP v4 (÷10.000, por artículo) | 6 |
| 2 | Abonos: el Excel los informa netos de bonificación; cuotas migradas infladas en `CUOTAS` | `ABONOS_*`, `IVA_ANT/ANIO_ACT` | Corrección 01 (datos) + SP v5 | 7–8 |
| 3 | Abonos asignados a otro año (JK por `FECHA_RENDICION`, Excel por fecha del movimiento de Intelisis) | `ABONOS_*` | SP v6 (cobros de Intelisis) | 9 |
| 4 | Bonificaciones por fecha de la Nota Crédito | `BONIFICACIONES_*` | SP v7 | 10 |
| 5 | Saldo: JK a hoy; el Excel ≈ al 18/01/2026 | `SALDO_TOTAL` | SP v8 (al corte) + ajustes del ejercicio (v9) | 11, 14 |
| 6 | 19 filas `SIN_PAR`: 15 duplicadas en el Excel (CFDI CXC + VTAS) y 4 de $1 | total/precio/IVA y nivel R | Emparejamiento v2; duplicados aceptados (error del Excel) | 13 |
| — | Cancelación/devolución ≤ 2025 informadas por el Excel solo en abonos (situaciones A/B) | cancelación/devolución | Ajustes del ejercicio (v9) | 14 |
| — | `FACTURA_CFDI` con folio CXC de 2018 | `FACTURA_CFDI` | SP v9 (`MODULO = 'VTAS'`) | 14 |
| — | 12 contratos puntuales (11 de abonos y PVA1896) | varias | Ajustes residuales (v10) | 15 |

### Correcciones y escrituras en producción

| Archivo | Qué | Rollback |
|---|---|---|
| `correcciones/01-cuotas-infladas-migracion.sql` | 5.459 cuotas migradas infladas (`MONTO`/`CAPITAL`), −$5.133.121,16 | `correcciones/01-cuotas-infladas-migracion-rollback.sql` (lee `TMP_CUOTAS_INFLADAS`: exportarla antes del `DROP`) |
| `06-mig-venta-comentarios.sql` | `COMMENT ON` de `MIG_VENTA` y 10 columnas (escala ×10.000) | `06-mig-venta-comentarios-rollback.sql` |
| `18-tmp-isr-ajustes.sql` + `20-tmp-isr-ajustes-residuales.sql` | `TMP_ISR_AJUSTES`, 3.444 filas del ejercicio 2025 (solo `TMP_`; se exporta como insumo de la tabla permanente) | — (se borra con `99`) |

Heredadas del change anterior (ya aplicadas, en `archive/2026-11-20-apt-isr-intelsis-cruce-cobros-act/sql-prod/correcciones/`):
`01-estado-contratos-null`, `02-mig-contrato-ma9593`, `03-condicion-venta-1-mes`, cada una con su
rollback.

### Ajustes de la copia del SP para el change definitivo de `PROC_COBROS_ACT`

Todos limitados a ventas migradas (< 01/01/2026). Versión final de la copia:
`21-tmp-proc-cobros-act-v10.sql`.

Heredados de `apt-isr-intelsis-cruce-cobros-act` (`07-tmp-proc-cobros-act-v3.sql`):

- **a)** Factura JDSJ (1022) excluida (grupo A).
- **b)** Contado: se excluye si `PLAZO = '0'` y el crédito tiene 3 cuotas activas o menos (grupo B1).
- **c)** Necesidad Inmediata (1013) sigue excluida, salvo las propuestas 121641, 122710, 122913,
  124303 y 126413 (decisión de Contabilidad).
- **d)** Se excluyen las propuestas 94493, 95277, 95504, 99451, 104314, 107243, 115412 y 116913
  (omitidas por Intelisis; decisión de Contabilidad).

De este change: los 6 listados en "Estado para retomar" (v4 a v10): cancelación/devolución ÷10.000
por artículo; abonos desde los cobros de Intelisis (requiere fuente permanente); bonificaciones desde
las NC; saldo al corte redondeado; `FACTURA_CFDI` de `VTAS`; tabla permanente de ajustes por contrato y
ejercicio (con el descuento de los ajustes de saldo de E en los abonos de E+1).

### Residuales aceptados (corrida 15)

24 contratos en nivel C (15 filas repetidas del Excel, 7 de la situación C, 2 filas de $1) y 11 pares
PVA solo en nivel R. Detalle y aceptación de cada grupo en "Corrida 15".

## Estado para retomar (al cierre de la sesión del 2026-11-21)

**Tasks:** 1.1 a 5.1 hechas. Faltan 5.2 (`99-tmp-drop.sql`, previa exportación de
`TMP_CUOTAS_INFLADAS` y `TMP_ISR_AJUSTES`), 6.1 y 6.2.

**5.2 postergada (decisión del desarrollador, 2026-11-21):** los `TMP_` quedan una semana más
(hasta ≈ 2026-11-28) por si los reportes gerenciales y los cruces con otros informes muestran
inconsistencias. Mientras tanto, la v10 se copia a un SP permanente, `PROC_CONSULTA_ISR_TEPIC`, con
tablas `ISR_AJUSTES` e `ISR_ABONOS_MIG` (change nuevo), y `PROC_COBROS_ACT` se va a eliminar.

**v10 como objeto permanente (`apt-proc-consulta-isr-tepic`, aplicado en tepic-prod el 2026-11-21):**
la v10 quedó como `PROC_CONSULTA_ISR_TEPIC`, que lee de dos tablas permanentes:

- `ISR_AJUSTES`: 3.444 filas del ejercicio 2025, copiadas de `TMP_ISR_AJUSTES`.
- `ISR_ABONOS_MIG`: 1.252.761 filas, foto de `TMP_ABONOS_MIG_MOV` con 4 índices.

En `RDB$DEPENDENCIES` el SP no depende de ningún `TMP_`. Comparación con la v10 para
`('2025-12-31', '2024-12-31')`, sobre `PROC_CONSULTA_ISR_TEPIC` y `TMP_PROC_COBROS_ACT`, corrida por MCP
el 2026-11-22: los dos devuelven 21.363 filas, y el `COUNT(*)` y la suma de las 16 columnas de importe
más `NETO` y `EXENTO` coinciden exactamente (diferencia 0). Por ejemplo, `SALDO_TOTAL` da
147.982.798,96, `ABONOS_TOTAL_ANT` 284.859.233,02 y `ABONOS_TOTAL_ANIO_ACT` 128.320.785,80. Los casos
testigo también coinciden: BR2013, CEN6475 y MA9946.

**Objetos `TMP_` en tepic-prod (18):** 5 procedures (`TMP_REGENERAR_COBROS_ACT`,
`TMP_CRUCE_IMPORTES`, `TMP_EMPAREJAR_ISR`, `TMP_PROC_COBROS_ACT`, `TMP_CRUCE_ISR`) y 13 tablas
(`TMP_ISR_AJUSTES`, `TMP_ABONOS_MIG_MOV`, `TMP_ABONOS_MIG_DELTA`, `TMP_ABONOS_MIG_CUOTA`,
`TMP_ABONOS_MIG_CONTRATO`, `TMP_ABONOS_MIG_ANIO`, `TMP_CUOTAS_INFLADAS`, `TMP_CRUCE_IMP_HIST`,
`TMP_ISR_PAR`, `TMP_CRUCE_ISR_HIST`, `TMP_CRUCE_ISR_CORRIDAS`, `TMP_COBROS_ACT_RES`,
`TMP_ISR_INTELSIS`). Todos están en `99-tmp-drop.sql`, sin aplicar. Desde el 2026-11-22 ese script
tiene 19 sentencias: suma `DROP PROCEDURE PROC_COBROS_ACT`, que reemplaza `PROC_CONSULTA_ISR_TEPIC`.
El respaldo de `PROC_COBROS_ACT` está en `99-rollback-proc-cobros-act.sql`.

**Versiones vigentes:**

| Objeto | Versión | Script | Verificación |
|---|---|---|---|
| `TMP_PROC_COBROS_ACT` | v10 (depende de `TMP_ABONOS_MIG_MOV` y `TMP_ISR_AJUSTES`) | `21-tmp-proc-cobros-act-v10.sql` | fuente 24.557, BLR válido |
| `TMP_ISR_AJUSTES` | 3.444 filas, ejercicio 2025 | `18-tmp-isr-ajustes.sql` + `20-tmp-isr-ajustes-residuales.sql` | conteo por concepto |
| `TMP_ABONOS_MIG_MOV` | v2, 1.252.761 filas | `13-tmp-abonos-mig-mov.sql` | sin duplicados |
| `TMP_EMPAREJAR_ISR` | v2, dos pasadas | `17-tmp-emparejar-isr-v2.sql` | BLR válido |
| `TMP_CRUCE_IMPORTES` | tolerancia `>=`, por defecto 1 | `03-tmp-cruce-importes.sql` | BLR válido |
| `TMP_REGENERAR_COBROS_ACT` | v2, por defecto 1 | `04-tmp-regenerar-cobros-act-v2.sql` | BLR válido |
| `TMP_ABONOS_MIG_ANIO/CONTRATO/CUOTA/DELTA` | superadas por `TMP_ABONOS_MIG_MOV` | `09`–`12` | — |

**Escrituras fuera de `TMP_` aplicadas en producción:** `06-mig-venta-comentarios.sql` (comentarios
en `MIG_VENTA`) y `correcciones/01-cuotas-infladas-migracion.sql` (5.459 cuotas). Ambas con rollback.

**Ajustes para el change definitivo de `PROC_COBROS_ACT`** (ventas migradas, < 01/01/2026):

1. Cancelación/devolución: `MIG_VENTA` ÷10.000 y por artículo del contrato (v4).
2. Abonos: lo cobrado en Intelisis (Cobro + Aplicación − Nota Crédito, `CONCLUIDO`) sobre los
   documentos tipo `Documento` de la propuesta, por `FECHAEMISION` del movimiento (v6). Necesita una
   fuente permanente (índice en `MIG_CXCD (APLICA, APLICAID)` o tabla de abonos migrados).
3. Bonificaciones: Notas Crédito de Intelisis por fecha de la NC (v7).
4. Saldo al corte: total − abonos − bonificaciones (v8), redondeado.
5. `FACTURA_CFDI`: `MIG_CFD.MODULO = 'VTAS'` (v9).
6. Tabla permanente de ajustes por contrato y ejercicio (estructura de `TMP_ISR_AJUSTES`), cargada
   una sola vez por script con los 3.444 ajustes de 2025; el SP resta cada concepto de su columna en
   el ejercicio, y los ajustes de `SALDO_TOTAL` del ejercicio E se descuentan de los abonos del
   ejercicio E+1 (ya se informaron en E).
7. Los heredados de `apt-isr-intelsis-cruce-cobros-act` (grupos A, B1, 1013 incluidas y omitidas).
8. Emparejamiento: no aplica al SP (es solo del cruce).

**Fuera de alcance, a reportar aparte:** ≈16.600 cuotas infladas en créditos que no están en el
reporte ($38,4 M en total en la base); las variantes 3a/3b del caso 3 afectan cualquier reporte de
cobranza de JK sobre ventas migradas.

**Ticket 72215:** mensaje de avance al cliente publicado el 2026-11-21 (mensaje 23857).

**Entregado a Contabilidad:** `isr-intelsis-saldo-pregunta-contabilidad.md` y
`isr-intelsis-cancelaciones-duplicados-pregunta-contabilidad.md` (con la lista de los 15 folios a
quitar del Excel).

**Cómo se trabajó (para mantener el criterio):** consultas de solo lectura con `firebird-clientes`
(`base: "tepic-prod"`). Toda escritura, con un script en `sql-prod/` mostrado antes: los cortos los
aplica el agente con ok, una sentencia por `execute-query` con
`change: "apt-isr-intelsis-cruce-importes"`; los pesados los corre el desarrollador en SQLHammer. El
filtro `validateSql` rechaza `UNION`. Nada de consultas largas por MCP: materializar en `TMP_` con
índice y cruzar por índice.

**Prompt para retomar:**

```
/jkmate-apply apt-isr-intelsis-cruce-importes
Retomamos el cierre (tasks 5.x y 6.x). Antes de nada leé "Corrida 15" y "Estado para retomar"
de docs/explorations/isr-intelsis-cruce-importes-diferencias.md. El ciclo 4 está cerrado (corrida
15, 24 contratos con diferencias aceptadas). Seguí con la 5.1 (resumen final con la copia de
TMP_CRUCE_ISR_CORRIDAS), después exporto TMP_CUOTAS_INFLADAS y TMP_ISR_AJUSTES y vemos la 5.2
(99-tmp-drop.sql, 18 sentencias). Los scripts pesados los corro yo en SQLHammer.
```