# Tarea 6979: NC por descuento sin prorrateo — relevamiento y validación

Change: `apt-tarea-6979-refacturar-nc-desc-sin-prorrateo`.

## Relevamiento en tepic-prod (2026-11-26)

- **Cómo se corrió:** `TMP_NCP_RELEVAR` mes por mes, de 2025-01 a 2026-11. Solo escribe en las tablas
  `TMP_NCP_*`. Cada mes tardó pocos segundos.
- **Qué entra:** todo comprobante no anulado con al menos una fila de descuento de `CUOTAS` apuntando a él.

| Categoría | NC | Total | Se refactura |
|---|---:|---:|---|
| `MAL_REPARTO` | 1.759 | 657.349,97 | Sí |
| `MAL_IVA` | 23 | 6.112,88 | Sí |
| `OK` | 8.249 | — | No |
| `EXCL_NCDOBLES` (reemitidas de la #6957, fechadas en nov/2026) | 1.774 | 598.114,44 | No |
| `TOTAL_DISTINTO` | 23 | — | No |
| `SIN_ORIGEN` / `ORIGEN_AMBIGUO` / `DOBLE_DESC` / `EXCL_CANCELADA` | 0 | — | — |

**A refacturar: 1.782 NC, todas timbradas** (todas van por sustitución). Por período:

| Período | `MAL_REPARTO` | `MAL_IVA` |
|---|---:|---:|
| 2026-01 | 219 | 8 |
| 2026-02 | 28 | 1 |
| 2026-03 | 78 | 1 |
| 2026-04 | 78 | 1 |
| 2026-05 | 109 | 1 |
| 2026-06 | 153 | 1 |
| 2026-07 | 171 | 1 |
| 2026-08 | 225 | 1 |
| 2026-09 | 271 | 4 |
| 2026-10 | 305 | 3 |
| 2026-11 (hasta el 12/11) | 122 | 1 |

- **Corte:** la última NC mal repartida es del 12/11/2026. Desde el 13/11 no hay ninguna, lo que confirma
  que el circuito corregido (#6768/#6788) está en uso.
- **2025:** no hay NC por descuento enlazadas por `CUOTAS`. Ver "Diferencias con lo esperado".

### Formas del error (1.782 NC)

| Facturas de origen | Líneas actuales | Líneas esperadas | NC |
|---:|---:|---:|---:|
| 1 | 1 | 2 | 1.327 |
| 2 | 1 | 2 | 189 |
| 1 | 1 | 3 a 7 | 123 |
| 2 a 5 | 2 a 5 | más que las actuales, o el mismo número con importes distintos | 117 |
| 3 a 6 | 1 | 3 a 6 | 16 |
| 1 | 1 | 1 (artículo equivocado) | 12 |

- **El caso típico:** el descuento quedó entero en el primer artículo de la factura (por ejemplo
  ATAU-4200) y no se repartió con el servicio (SERV-0007).
- **NC con varias facturas:** también hay casos en los que la NC repartió el descuento en partes iguales
  entre las facturas y no según el descuento de cada cuota. Ejemplo: N-0001-00001839 tiene 58,58 + 58,58,
  y debía ser 62,83 + 54,33.

### Muestra `MAL_REPARTO`

| NC | Total | Actual | Esperado |
|---|---:|---|---|
| 10280 N-0001-00006499 | 125,27 | ATAU-4200 125,27 | ATAU-4200 59,38 + SERV-0007 65,89 (F-0001-90003103) |
| 10280 N-0001-00006501 | 626,35 | ATAU-4200 626,35 | ATAU-4200 296,89 + SERV-0007 329,46 |
| 10280 N-0001-00006507 | 198,00 | ATAU-4400 198,00 | ATAU-4400 136,22 + SERV-0018 61,78 |
| 10281 N-0002-00000673 | 91,67 | SERV-0009 91,67 | SERV-0009 39,27 (C-0001-00138506) + ATAU-4200 52,40 (C-0001-00138507) |
| 10280 N-0001-00001839 | 117,16 | SERV-0007 58,58 + ATAU-4200 58,58 | SERV-0007 62,83 + ATAU-4200 54,33 (una factura cada uno) |

### `MAL_IVA` (23 NC)

En todos los casos la factura de origen mezcla un concepto exento (LOCAL-xxxx, IVA 0) con conceptos
gravados. Hay tres patrones:

- **8 NC de ene/2026** (N-0002-00000835, N-0002-00000863, N-0001-00001038, N-0001-00001151,
  N-0001-00001082, N-0001-00001150, N-0002-00000820, N-0001-00000923):
  - todo el descuento quedó en un SERV gravado;
  - según el reparto, la mayor parte va al LOCAL exento;
  - **el IVA de la NC está de más.**
- **6 NC mensuales de un mismo contrato** (N-0002-00004470/4473/4475/4476/4480/4481, feb–jul/2026):
  - el descuento quedó en tres partes iguales (SERV-0018, ATAU-4200, LOCAL-0109);
  - según el reparto, al LOCAL exento le corresponde ~75 %;
  - **el IVA de la NC está de más.**
- **9 NC de ago–nov/2026**:
  - LOCAL exento + un ATAU gravado; el ATAU se llevó la parte del SERV que no aparece en la NC;
  - **el total gravado es el mismo y cambia solo el reparto entre los conceptos gravados**, así que el
    IVA prácticamente no cambia.
  - Son: N-0000-00000902, N-0002-00004279, N-0001-00004435, N-0002-00004537, N-0000-00001002,
    N-0002-00004705, N-0001-00006315, N-0002-00006391, N-0001-00006516.

### Diferencias con lo esperado (task 2.1)

- **1.782 NC contra las "1.176 facturas" estimadas en la #6768.**
  - Aquella estimación contaba facturas de origen con más de un concepto. Acá se cuentan NC, y entran
    también las que tienen varias facturas, el reparto entre facturas y las de artículo equivocado.
  - El universo de la #6957 está excluido: sus originales están anuladas y sus reemisiones caen en
    `EXCL_NCDOBLES`.
- **23 `MAL_IVA` contra las 4 estimadas.** El criterio de "mezcla de tasas" marca toda factura de origen
  con un concepto exento y otro gravado. En 9 de las 23 el IVA no cambia, porque el reparto solo se mueve
  entre conceptos gravados.
- **`DOBLE_DESC` = 0 contra los 12 casos de ene–sep/2025.**
  - Las 12 NC de la #6768 no aparecen enlazadas por `CUOTAS`: en 2025 no hay ninguna NC con filas de
    descuento.
  - Lo que aparece en 2025 son 13 **facturas** (series F/P/C/M, talonarios 10403–10407) con filas de
    descuento que apuntan a ellas (descuento dentro de la factura). El relevamiento las marca
    `TOTAL_DISTINTO` y no se tocan.
  - Las 12 NC de doble descuento quedan fuera de este universo. Como el change ya las dejaba fuera de
    alcance, no se buscan por otra vía.

### `TOTAL_DISTINTO` de 2026 (10 NC, no se refacturan)

| NC | Total | Descuento de cuotas | Lectura |
|---|---:|---:|---|
| 10280 N-0001-00003820 | 90,32 | 45,16 | doble |
| 10283 N-0004-00001265 | 54,70 | 27,35 | doble |
| 10279 N-0000-00000839 | 102,80 | 51,40 | doble |
| 10279 N-0000-00000840 | 105,38 | 52,69 | doble |
| 10280 N-0001-00003824 | 563,36 | 140,84 | cuádruple |
| 10280 N-0001-00003828 | 73.082,88 | 36.541,44 | doble |
| 10283 N-0004-00001271 | 575,68 | 287,84 | doble |
| 10280 N-0001-00003829 | 515,54 | 257,77 | doble |
| 10279 N-0000-00001047 | 20.506,94 | 20.506,93 | diferencia de 0,01 |
| 10283 N-0004-00001424 | 163,90 | 163,89 | diferencia de 0,01 |

- **8 NC de agosto/2026 parecen NC dobles que no están en `TEPIC_NCDOBLES_REHACER`.** Quedaron fuera de
  la reemisión del 19/10: hay que revisarlas aparte. N-0001-00003828 sola es de 36.541,44 de más.
- **Las 2 de 0,01 son de redondeo.** Se podrían refacturar si se acepta que el total cambie 0,01, pero
  quedan afuera para no cambiar totales.

## Validación (tasks 2.2 y 2.3)

El desarrollador decidió el 2026-11-26:

- **Universo validado:** 1.782 NC (1.759 `MAL_REPARTO` + 23 `MAL_IVA`).
- **D2 no cambia:** no hay `SIN_ORIGEN` ni `ORIGEN_AMBIGUO`.
- **Las 23 `TOTAL_DISTINTO` quedan afuera:**
  - las 8 NC dobles de agosto/2026 van en una tarea aparte;
  - las 2 de 0,01 y las 13 facturas de 2025 no se tocan.
- **Excepción `WHEN ANY DO` de `TMP_NCP_REGENERAR`:** confirmada para este change. Corre solo en la copia
  (task 4.2).
- **Usuario de las NC nuevas:** 1698.
- **Copia para el ensayo:** `tepic-test` (`jardinestepictest.fdb`), con datos hasta el 26/11/2026 10:22.
  Tiene los `TMP_NCD_*` de la #6957 y todavía no los `TMP_NCP_*`.

## Ensayo en tepic-test (2026-11-26)

- **Objetos:** se crearon los de los scripts 01 y 02, y el relevamiento dio lo mismo que en prod (1.759
  `MAL_REPARTO` y 23 `MAL_IVA`).
- **Ajuste agregado a `TMP_NCP_REFACTURAR`** (design D5): el primer intento con la NC testigo se frenó por
  el control de alícuotas con 3 decimales.
  - **Causa:** `PRV_INS_DET_NC_DESC_PRORR`, vía el cálculo de impuestos por renglón, graba la alícuota sin
    redondear.
  - **Ajuste:** después de rearmar el detalle, cada alícuota de IVA toma el `IVA_DISCRIMINADO` de su
    renglón, con el mismo criterio que la corrección de la #6957.
  - **No es solo de este change:** el circuito vigente hace lo mismo. Hay 8 NC del 26/11 con 3 decimales en
    prod: 7 ya timbradas y N-0004-00002435 sin timbrar, que no cuadraba (9,384 contra 9,39). Cuando se fue a
    corregir, alguien ya la había dejado en 2 decimales. Queda como tema aparte del circuito.
- **Testigo:**
  - N-0001-00006499 pasa a ATAU-4200 59,38 (IVA 8,19) + SERV-0007 65,89 (IVA 9,09), con total 125,27 y
    fecha contable 11/11;
  - la original queda cancelada con motivo 01 y reemplazo;
  - el asiento de módulo 430401 y la cuota apuntan a la nueva;
  - el rollback con `TMP_NCP_REVERTIR` dejó todo como estaba, y se volvió a refacturar.
- **Refacturación completa:** 1.782 NC en tandas de 50, 200, 400, 600 y 531, sin errores ni exclusiones.
  - **Totales:** 663.462,85 antes y después.
  - **IVA de las `MAL_IVA`:** 537,52 → 279,22 (−258,30).
  - **IVA de las `MAL_REPARTO`:** +0,74, por el redondeo de cada renglón.
  - **NC nuevas:** 0 alícuotas con 3 decimales, 0 sumas de alícuotas distintas del IVA y 0 NC con líneas
    distintas de las esperadas. Ninguna original sigue enlazada a cuotas o asientos.
  - **Numeración:** en la copia arranca en N-0001-00006771, porque el contador de la copia es del 26/11 a
    las 10:22. En prod el SP toma el próximo número real.

## Comparación de asientos (tepic-test, 2026-11-26)

- **Excel para la contadora:** [6979-ajuste-asientos-nc-desc-prorrateo.xlsx](6979-ajuste-asientos-nc-desc-prorrateo.xlsx),
  con las hojas Ajuste mensual, Detalle, Controles y Notas.
  - Lo generó un script de Python en el scratchpad (`gen_excel_6979.py`) que lee `tepic-test` con
    `firebird-driver`.
  - Al releerlo: 1.782 NC y 9.410 filas de detalle. El ajuste por período y cuenta del "Detalle" coincide con
    "Ajuste mensual" (0 diferencias).
- **Regeneración:** `TMP_NCP_REGENERAR` corrió en tandas de 5, 400, 700 y 677. Dio 1.782 `OK`, sin errores,
  todas balanceadas y con el total sin cambios.
- **Ajuste por período** (neto por cuenta; el debe es igual al haber en todos):

| Período | NC | Ajuste debe = haber |
|---|---:|---:|
| 2026-01 | 226 | 19.326,54 |
| 2026-02 | 30 | 14.041,99 |
| 2026-03 | 79 | 41.576,90 |
| 2026-04 | 79 | 15.439,60 |
| 2026-05 | 110 | 25.074,06 |
| 2026-06 | 154 | 21.948,94 |
| 2026-07 | 172 | 28.424,94 |
| 2026-08 | 226 | 15.288,11 |
| 2026-09 | 275 | 31.308,88 |
| 2026-10 | 308 | 16.435,70 |
| 2026-11 | 123 | 8.268,70 |
| **Total** | **1.782** | **237.134,36** |

- **Qué mueve:** importes entre las cuentas de bonificación por concepto. Sube la bonificación de servicios
  funerarios (797, 825, 784, 802) y de orden de servicios (841, 842), y baja la de ataúdes y urnas (800,
  785, 813, 827, 803, 799, 791). Además se ajusta el IVA por concepto (por ejemplo, 234 FERETROS).
- **Cuadre de la cuenta 4104:** 666.238,11 en los asientos vigentes contra 663.022,14 en los regenerados.
  El total de las NC es 663.462,85.

### Controles (12 NC, hoja "Controles")

- **9 asientos vigentes con la 4104 duplicada o triplicada**, que suman 2.775,26 de más. Por ejemplo:
  - N-0001-00001839: 234,32 contra un total de 117,16;
  - N-0002-00004470/4473/4475/4476/4480/4481: el triple del total;
  - N-0001-00001860 y N-0000-00000857: el doble.

  El asiento regenerado queda bien, así que el ajuste corrige también ese exceso. Conviene que la contadora
  lo sepa: no es solo un reparto entre cuentas.
- **2 NC que al regenerarse mandan el total a 3974 DEVOLUCIONES A CLIENTES y no a 4104:** N-0002-00000679
  (314,78) y N-0000-00000259 (125,93). Se explica por las reglas contables vigentes, igual que
  N-0001-00005591 en la #6957. Hay que revisarlas con la contadora.
- **2 NC con otra fecha en el asiento regenerado:** N-0002-00004470 y N-0001-00001881. No afectan, porque el
  período sale del asiento vigente.

## Preparación en tepic-prod (2026-11-26)

- **Task 5.1:** se crearon `TEPIC_NCDESC_REHACER`, `TMP_EX_NCP_CONTROL`, `TMP_NCP_REFACTURAR` (con el ajuste
  de alícuotas) y `TMP_NCP_REVERTIR`. Pasaron por el MCP, con `change`, y quedaron todos con
  `RDB$VALID_BLR = 1`.
- **Task 5.2:** el relevamiento repetido en prod da lo mismo que el validado (1.759 `MAL_REPARTO` + 23
  `MAL_IVA`). Las 1.782 NC quedaron cargadas en `TEPIC_NCDESC_REHACER` como `PENDIENTE`, con fechas del
  14/01/2026 al 12/11/2026.

## Refacturación en tepic-prod (task 5.3)

- **Testigo (2026-11-26):** N-0001-00006499 → **N-0001-00006775**.
  - Detalle: ATAU-4200 59,38 (IVA 8,19) + SERV-0007 65,89 (IVA 9,09). Total 125,27 e IVA 17,28, igual que la
    original.
  - `FECHA` 26/11/2026, `FECHA_CONTABLE` 11/11/2026 y usuario 1698.
  - La original queda con `ANULADO = 1` y en `COMPROBANTES_CANCELADOS` con motivo 1, `UUID_ANT` y reemplazo
    N-0001-00006775, sin procesar.
  - La cuota y el asiento de módulo 430401 pasan a la nueva. K3 da 0 (corrido en dos consultas porque el
    `UNION` dispara el filtro del MCP).
  - Pendiente: el timbrado de la nueva (K2) y la verificación manual en el formulario.
- **Cambio de procedimiento (decisión del desarrollador, 2026-11-26):** como la persona encargada de
  timbrar no estaba, se generaron todas las NC el mismo día, sin el corte por período ni K2 entre períodos.
  - Plan: mañana se timbra una NC de prueba y, si sale bien, el resto.
  - Mientras las nuevas no estén timbradas, el rollback sigue disponible con `TMP_NCP_REVERTIR`.
- **Refacturación completa (2026-11-26):** testigo más 9 tandas de 200, con `TMP_NCP_REFACTURAR(200, 1698,
  '2026-01-01', '2026-11-30')`, sin errores ni exclusiones.
  - K1: 1.782 en `OK`/`SUSTITUCION` (1.759 `MAL_REPARTO` + 23 `MAL_IVA`).
  - Totales: 663.462,85 antes y después.
  - IVA de las `MAL_IVA`: 537,52 → 279,22 (−258,30). IVA de las `MAL_REPARTO`: 89.678,26 → 89.679,00
    (+0,74). Coincide exactamente con el ensayo en tepic-test.
  - K3: 0 en `CUOTAS` y 0 en `ASIENTOS_MODULOS`.
  - Cancelaciones de las originales: 1.782 filas en `COMPROBANTES_CANCELADOS`, todas sin procesar.
- **Avance del timbrado (K2, 2026-11-27 ~19:30):** 253 de 1.782 NC nuevas timbradas (de 18:32 a 19:29) y
  128 cancelaciones de originales procesadas y canceladas, sin errores. Ninguna cancelación se procesó antes
  de timbrar su reemplazo. Los rechazos del PAC no quedan en `TIMBRADOS_XML_WS`: se confirman con quien
  timbra.

## Cierre en tepic-prod (tasks 5.3 y 5.4, 2026-12-03)

El desarrollador confirma que se timbró todo. Controles en tepic-prod:

- **K1:** 1.782 en `OK`/`SUSTITUCION` (1.759 `MAL_REPARTO` + 23 `MAL_IVA`), 0 excluidas. Totales
  663.462,85 originales y nuevos. Igual que el ensayo en tepic-test (1.782).
- **K2:** las 1.782 NC nuevas timbradas (último timbrado 01/12/2026 17:52) y las 1.782 originales con
  `CANCELADO = 1`, sin errores. No quedan cancelaciones pendientes de aceptación del receptor.
- **K3:** 0 en `CUOTAS` y 0 en `ASIENTOS_MODULOS`.
- **Observaciones, sin bloquear:**
  - N-0001-00006897 (reemplazo de N-0001-00001740) tiene en `TIMBRADOS_XML_WS` una sola fila con
    `FECHA_TIMBRADO` = 31/12/2025, sin hora: no puede ser la fecha real, porque la NC se creó el 26/11/2026.
    Tiene UUID y la original está cancelada. Conviene revisarla con quien timbra.
  - N-0004-00000135 (talonario 10283, reemplazo N-0004-00002446) quedó con `CANCELADO = 1` pero
    `PROCESADO = 0` en `COMPROBANTES_CANCELADOS`.
- **Validación de contabilidad (2026-12-03):** el desarrollador confirma que contabilidad validó todo,
  incluido el Excel del ajuste de asientos.
- **Verificación manual del testigo (2026-12-03):** el desarrollador confirma que verificó N-0001-00006775
  en el formulario de comprobantes y su CFDI.
