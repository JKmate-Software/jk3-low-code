# ISR al 31/12/2025: versión "Depurado" del Excel de Intelisis y folio fiscal por artículo

**Tarea:** #6904 · **Ticket:** #72215 · **Change:** `apt-tarea-6904-isr-cfdi-por-articulo` · **Fecha:** 2026-11-23
**Base:** tepic-prod · **Tablas de trabajo:** `TMP_ISR_V2_EXCEL`, `TMP_ISR_V2_JK` (`workspace/ISR/carga-v2/`)

## 1. Diferencias entre las versiones del Excel

Se compararon "ISR INTELSIS AL 31 DIC 2025.xlsx" (la versión anterior) y "2026 Analisis Contratos al
31 de DIC Inicial (Depurado).xlsx", hoja `BD COBROS actual`. El encabezado de la versión nueva está en
la fila 5 y los datos empiezan en la fila 6.

| | Anterior | Depurado |
|---|---|---|
| Filas | 21.382 | 21.368 |
| Contratos | 14.585 | 14.585 |

- **14 filas menos:** las copias con el folio CXC de los duplicados informados a Contabilidad. Son
  BR5507, BR5510, BR5512, BR5521, BR5523, BR5525, CEN7290, CEN7292, CEN7298, FRE1359, MA11411, MA11428,
  MA8897 y PVA2579.
- **Sin otros cambios en los datos de 2025:**
  - No hay filas nuevas ni cambios de importe, estatus o fechas en las filas que coinciden.
  - Bonificaciones, devoluciones y cancelaciones suman exactamente lo mismo que antes.
  - Las bajas de precio, saldo y abonos se explican por las 14 copias quitadas.
- **Columnas nuevas:**
  - Columnas de cálculo contable: TASA, COBRADO EN 2021-24 / 2025, BONIF PRONTO PAG, IMPORTE A
    ACUMULAR 2021-2024 / 2025, SALDO PARA IMP DIFERIDOS, mes y año de otorgamiento y de cancelación, y
    columnas de validación.
  - Un bloque paralelo (columnas 64 a 121) con el reporte al 31/12/2024.
- **Columna quitada:** "Estatus de Otorgamiento 2".

## 2. Filas excluidas del cruce (`TMP_ISR_V2_EXCEL.EXCLUIR = 1`)

| Fila Excel | Contrato | Artículo | Total | Motivo |
|---|---|---|---|---|
| 14926 | CEN6267 | ATAU-4400 | 40.868,04 | Copia CXC (127CC5D5-AE1E-4A90-AFBD-51051A1C1561) que faltó quitar |
| 13233 | MA8796 | ATAU-4820 | 0,996 | Fila de $1 de otro artículo |
| 13353 | MA8824 | ATAU-4820 | 0,996 | Fila de $1 de otro artículo |
| 16224 | BR4273 | SERV-0030 | 1 | Fila de $1 de otro artículo |
| 18260 | BR4737 | SERV-0030 | 1 | Fila de $1 de otro artículo |

Sin esas 5 filas, el Excel tiene 21.363 filas, las mismas que devolvía `PROC_CONSULTA_ISR_TEPIC('2025-12-31',
'2024-12-31')`. Las 4 filas de $1 son las "4 diferencias" de cantidad que informó Intelisis.

**Corrección (2026-11-23, cambio n).** Las 4 filas de $1 no son duplicados. Son el segundo producto
de una venta de dos productos, cada uno con su folio y su importe. En JK existen como contratos de
contado sin crédito, y el SP los dejaba afuera porque solo informa contratos con crédito:

| Contrato | Contrato JK | Artículo JK |
|---|---|---|
| MA8796 | 129644 | ATAU-5000 |
| MA8824 | 129819 | ATAU-5000 |
| BR4273 | 134083 | SERV-0030 |
| BR4737 | 137194 | SERV-0030 |

El cambio n los incluye (excepción limitada a esos 4 `COD_CONTRATO`, con saldo 0). Resultado:
- El SP devuelve **21.367 filas**, igual que el Excel sin la copia de CEN6267.
- Los 4 contratos salen con el folio de su renglón del Excel, total 1, saldo 0 y abonos 0.
- BR4273 sale CANCELADO, con la cancelación de 8,6207 / 1,3793 que informa el Excel.
- Diferencia contra el Excel: el total de MA8796 y MA8824 es 1,00 en JK y 0,996 en el Excel
  ($0,004 por renglón, redondeo del sistema anterior).

Diferencias de los totales contra la línea de base 1.3: +4 filas, TOTAL +4,00, PRECIO y NETO +3,448,
IVA +0,552, cancelación +8,6207 / +1,3793. Saldo, abonos, bonificaciones y devoluciones no cambian.

## 3. Folio fiscal (CFDI): antes y después del cambio m

**Causa:** para ventas migradas, `PROC_CONSULTA_ISR_TEPIC` tomaba el folio con `SELECT FIRST 1`
sobre todas las ventas 'Financiamiento' de la propuesta, sin filtrar por artículo. Por eso:
- en las propuestas con varios productos, repetía el mismo folio en todos los contratos;
- en 512 propuestas, informaba el folio de la venta de contado de $1 (SERV-0008 / SERV-0030,
  "Condonación").

El Excel trae un folio por producto.

**Arreglo (cambio m):** filtrar la venta por el artículo del contrato (`ARTICULO_CONTRATO`, el
primer `COD_ARTICULO` de `DET_COMPROBANTES`). El artículo ATAU-5000 de JK es el ATAU-4820 de
Intelisis; el desarrollador confirmó la equivalencia el 2026-11-23.

| Medición (21.363 filas JK) | Antes | Después |
|---|---|---|
| Folio presente en el Excel del mismo contrato | 20.730 | **21.363** |
| Folio igual al del renglón del Excel del mismo artículo | 14.072 | **21.363** (20.548 por artículo exacto + 815 ATAU-5000 → ATAU-4820) |
| Folios repetidos entre contratos | 6.407 | **0** |
| Filas sin folio | 0 | 0 |

**Totales:** la suma de las 18 columnas de importe y la cantidad de filas del SP no cambiaron con el
cambio m (línea de base en `workspace/ISR/carga-v2/linea-base-1.3.txt`).

## Pendiente para Intelisis y Contabilidad

- Quitar del Excel la copia CXC de CEN6267. Es la única diferencia de cantidad que queda.
