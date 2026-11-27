# ISR al 31/12/2025: saldo, devoluciones, cancelaciones y estatus de otorgamiento (Excel Depurado vs JK)

**Tarea:** #6937 · **Ticket:** #72215 · **Change:** `apt-tarea-6937-isr-cruce-saldo-otorgamiento` · **Fecha:** 2026-11-24
**Base:** tepic-prod · **Tablas de trabajo:** `TMP_ISR_V2_EXCEL`, `TMP_ISR_V2_JK` (`workspace/ISR/carga-v2/`, scripts 06 a 09)

## Resumen

- Los dos lados tienen **21.367 renglones**, emparejados 1 a 1 por folio fiscal, con el mismo `MOVID`
  en todos los pares.
- **Importes:**
  - Las diferencias de los totales que informa la contadora son las de la **situación C**: 9
    renglones de 7 contratos cancelados en JK en enero de 2026. Contabilidad ya eligió la opción B:
    JK está bien.
  - Se suman 14 pares PVA con el saldo cruzado entre sus dos productos, que netean 0, y redondeos
    menores a $1.
  - No hay diferencias nuevas en devolución ni en cancelación.
- **Otorgamiento:** coinciden 21.076 renglones y difieren 291. La mayoría (250) son contratos que en
  JK se otorgaron **en 2026**: el SP informa el estatus de hoy, no el del 31/12/2025. Esto pide un
  cambio en el SP.
  - **Actualización 2026-11-25:** con el cambio o (`apt-tarea-6937-isr-otorgamiento-al-corte`,
    estatus a la fecha de corte) quedan **44 diferencias**. Ver la sección 4.1.
  - **Actualización 2026-11-27:** IT respondió que CEN6084, CEN6364 y CEN7134 quedan como Intelisis
    y que el resto está bien en JakeMate. Esos 3 contratos se corrigieron en JK
    (`apt-tarea-6982-isr-otorgados-sin-servicio-it`). Quedan **40 diferencias**, todas aceptadas.
    Ver la sección 4.2.

## 1. Conciliación de totales (Excel − JK)

Totales del Excel = los que informa la contadora (el Excel ya no tiene la copia CXC de CEN6267, que no
tenía saldo, devolución ni cancelación). JK = `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`.

| Columna | Excel | JK | Excel − JK | Situación C (9) | Pares PVA (28) | Redondeo < 1 (185 + resto) |
|---|---:|---:|---:|---:|---:|---:|
| `SALDO_TOTAL` | 147.583.361,91 | 147.982.798,96 | −399.437,05 | −399.423,14 | 0,00 | −13,91 |
| `DEVOLUCIONCONTRATOSINIVA` | 809.066,89 | 771.164,60 | +37.902,29 | +37.902,29 | 0 | 0 |
| `DEVOLUCIONCONTRATOIVA` | 35.521,14 | 35.521,14 | 0 | 0 | 0 | 0 |
| `IMPORTECANCELACIONSINIVA` | 98.148.073,70 | 97.745.860,65 | +402.213,05 | +402.213,04 | 0 | 0 |
| `IMPORTECANCELACIONIVA` | 6.223.530,11 | 6.201.420,02 | +22.110,09 | +22.110,10 | 0 | 0 |

**Para la contadora:** con la situación C informada como en JK (en 2025 queda el saldo; la cancelación
va al reporte de 2026), los totales de JK son los correctos. Los 9 renglones están en la sección 3.

## 2. Comparación por columna (21.367 pares)

| Columna | Difieren (tolerancia 1) | Difieren (tolerancia 0,01) |
|---|---:|---:|
| `SALDO_TOTAL` | 36 | 221 |
| `DEVOLUCIONCONTRATOSINIVA` | 1 | 1 |
| `DEVOLUCIONCONTRATOIVA` | 0 | 0 |
| `IMPORTECANCELACIONSINIVA` | 9 | 9 |
| `IMPORTECANCELACIONIVA` | 6 | 6 |

Las 185 filas de saldo que difieren entre 0,01 y 1 son redondeo (máximo 0,67; suman −7,84).

Consulta (emparejamiento y conteos):

```sql
SELECT SUM(IIF(ABS(COALESCE(E.SALDO_TOTAL,0)-COALESCE(J.SALDO_TOTAL,0)) >= 1, 1, 0)) AS SALDO_T1,
       SUM(IIF(ABS(COALESCE(E.SALDO_TOTAL,0)-COALESCE(J.SALDO_TOTAL,0)) > 0.01, 1, 0)) AS SALDO_T001,
       SUM(COALESCE(E.SALDO_TOTAL,0)-COALESCE(J.SALDO_TOTAL,0)) AS SALDO_DIF
       -- idem DEV_SIN_IVA, DEV_IVA, CANC_SIN_IVA, CANC_IVA
FROM TMP_ISR_V2_JK J INNER JOIN TMP_ISR_V2_EXCEL E ON E.FACTURA_CFDI = J.CFDI_SP_NUEVO;
```

Control del emparejamiento: 21.367 pares, 0 renglones sin par de cada lado y 0 con distinto `MOVID`.
Los 4 contratos de $1 que insertó el `09` quedaron con `ARTICULO` = tipo de contrato ("Servicios
Funerarios"). Sus artículos reales (ATAU-5000 y SERV-0030, según la 6904) coinciden con el Excel.

## 3. Diagnóstico de importes

### Situación C: cancelados en JK en enero de 2026 (aceptado, JK está bien)

| Contrato | Renglones | Baja en JK | Excel | JK |
|---|---:|---|---|---|
| BR4805 | 1 | 02/01/2026 | cancelación 21.465,52 + 3.434,48 **y** saldo 24.900,00 | saldo 24.900,00 |
| CEN7039 | 2 | 15/01/2026 | cancelación 23.161,81 + 3.705,89 / 19.921,98 + 3.187,52 | saldo 26.867,70 / 23.109,50 |
| CEN7163 | 1 | 15/01/2026 | cancelación 25.814,66 + 4.130,34 | saldo 29.945,00 |
| CEN7260 | 2 | 14/01/2026 | cancelación 25.617,24 + 4.098,76 / 22.206,90 + 3.553,10 | saldo 29.716,00 / 25.760,00 |
| MA11305 | 1 | 17/01/2026 | cancelación 131.052,00 | saldo 131.052,00 |
| MA8506 | 1 | 14/01/2026 | cancelación 24.360,94 **y devolución 37.902,29** | saldo 24.360,94 |
| MA9946 | 1 | 15/01/2026 | cancelación 108.612,00 | saldo 108.612,00 |

Es la situación C de la consulta a Contabilidad
([isr-intelsis-cancelaciones-duplicados-pregunta-contabilidad.md](isr-intelsis-cancelaciones-duplicados-pregunta-contabilidad.md)).
Contabilidad respondió **opción B**: JK está bien. La devolución sin IVA (+37.902,29) es toda de MA8506.
En BR4805 el Excel informa el importe dos veces: como saldo y como cancelación.

### Pares PVA con el saldo cruzado (neto 0)

Son 14 propuestas PVA de dos productos (SERV-0031 y SERV-0010). En cada una, el saldo de un producto
en JK es el del otro producto en el Excel, y al revés. La diferencia neta es 0.

- 11 ya estaban aceptadas en la corrida 15 (reparto entre artículos): PVA2225, 2263, 2265, 2268, 2272,
  2330, 2357, 2383, 2402, 2419 y 2531.
- **3 son nuevas: PVA2486, PVA2511 y PVA2560**, con diferencias de $1,67 a $104,88 por renglón. Antes no
  aparecían porque el emparejamiento era por contrato y artículo. Ahora se empareja por folio, que
  separa cada producto.
- Pendiente: aceptarlas como las 11 anteriores, o revisar el reparto del saldo entre los contratos.

## 4. Estatus de otorgamiento

Criterio confirmado por el desarrollador: un contrato cancelado se informa como "Otorgado".

Matriz Excel × JK (`ESTATUS_OTORGAMIENTO`, normalizado):

| Excel \ JK | No Otorgado | Otorgado | Parcialmente Otorgado |
|---|---:|---:|---:|
| No Otorgado (15.528) | **15.270** | 191 | 67 |
| Otorgado (5.738) | 21 | **5.705** | 12 |
| Parcialmente Otorgado (101) | 0 | 0 | **101** |

`ESTATUS_OTORGAMIENTO2` (Otorgado si hay fecha de otorgamiento) no sirve para el reporte: informa
"No Otorgado" en 4.565 contratos cancelados que el Excel y `ESTATUS_OTORGAMIENTO` dan como Otorgado.

### Grupos de diferencias (291)

| # | Excel → JK | Renglones | Causa | Ejemplos |
|---|---|---:|---|---|
| O1 | No Otorgado → Otorgado / Parcialmente | 183 + 67 = **250** | **SP**: informa el estatus actual del contrato; el primer servicio es de 2026 (20/01/2026 a 24/11/2026). Al 31/12/2025 no estaban otorgados. | (consulta de la sección 5) |
| O2 | Otorgado → No Otorgado, cancelados en enero 2026 | 9 | Situación C: al 31/12/2025 estaban vigentes. JK está bien (opción B). | BR4805, CEN7039, MA9946 |
| O3 | Otorgado → No Otorgado, cancelados sin servicio | 11 | **Dato JK / SP**: contrato cancelado con estado de otorgamiento "No Otorgado" y sin `FECHA_BAJA` (10), o baja al 31/12/2025 (MA7545). No se aplica el criterio cancelado = Otorgado. | MA10269, MA10326, MA11274, MA7545 |
| O4 | No Otorgado → Otorgado, sin servicio | 8 | **A revisar**: JK los da como otorgados sin ningún servicio. 4 son locales CONCLUIDOS y 4 están VIGENTES o ACTIVOS. ¿Dato de JK o del Excel? | CEN6084 (2), CEN6364, CEN7134, MA6637, MA6970, MA9796, MA9884 |
| O5 | Otorgado → Parcialmente | 10 | **Criterio**: locales con el primer servicio en 2025 o antes. JK los da como parcialmente otorgados (no se usaron todos los espacios); Intelisis, como otorgados. | MA5875, MA6197, MA6611, MA7458, MA9084 |
| O6 | Otorgado → Parcialmente, primer servicio en enero 2026 | 2 | **Excel y SP**: al 31/12/2025 no estaban otorgados. El Excel informa el estatus de cuando se emitió (enero 2026) y JK el de hoy. | MA6822 (17/01/2026), MA7962 (13/01/2026) |
| O7 | Otorgado → No Otorgado, primer servicio en enero 2026 | 1 | **Excel**: lo informa otorgado por un servicio del 19/01/2026. Al 31/12/2025, JK está bien. | MA5212 |

Los grupos suman 250 + 9 + 11 + 8 + 10 + 2 + 1 = **291**, las celdas fuera de la diagonal.

### 4.1 Con el estatus a la fecha de corte (cambio o, 2026-11-25)

`PROC_CONSULTA_ISR_TEPIC` con el cambio o (`apt-tarea-6937-isr-otorgamiento-al-corte`): cancelado con
baja hasta `FECHA_HASTA` = "Otorgado"; si no, primer servicio posterior a `FECHA_HASTA` = "No
Otorgado"; si no, la descripción sin CR/LF. Recarga en `TMP_ISR_V2_JK.ESTATUS_OTORG_CORTE`
(`workspace/ISR/carga-v2/10-jk-otorgamiento-al-corte.sql`): 21.367 filas, importes iguales fila por
fila a los del `09` (0 filas distintas) y ningún valor con CR/LF.

Matriz Excel × JK (`ESTATUS_OTORG_CORTE`):

| Excel \ JK | No Otorgado | Otorgado | Parcialmente Otorgado |
|---|---:|---:|---:|
| No Otorgado (15.528) | **15.520** | 8 | 0 |
| Otorgado (5.738) | 26 | **5.702** | 10 |
| Parcialmente Otorgado (101) | 0 | 0 | **101** |

Quedan **44 diferencias** (antes 291):

| Grupo | Renglones | Estado |
|---|---:|---|
| O2: cancelados en enero 2026 (situación C) | 9 | JK está bien (opción B). |
| Otorgado en el Excel por un servicio de enero 2026 | 17 | JK está bien (opción B). Son O6 (2), O7 (1) y **14 que antes coincidían** (ver abajo). |
| O5: locales "Parcialmente Otorgado" con servicio hasta 2025 | 10 | Pendiente de Contabilidad. |
| O4: otorgados sin servicio | 8 | Pendiente de revisión. |

Se corrigieron O1 (250) y O3 (11). Cambiaron 277 renglones respecto de `ESTATUS_OTORGAMIENTO`:
250 + 11 + 2 (O6) + 14, todos los esperados.

Los 17 renglones de enero de 2026 (Excel "Otorgado", JK "No Otorgado"), por fecha del primer
servicio. "(nuevo)" marca los 14 que con el estatus de hoy coincidían con el Excel:

| Contrato | Producto | Primer servicio | Antes |
|---|---|---|---|
| PVA2569 | SERV-0029 (nuevo) | 06/01/2026 | Otorgado |
| PVA2569 | ATAU-4438 (nuevo) | 06/01/2026 | Otorgado |
| BR4545 | ATAU-4437 (nuevo) | 07/01/2026 | Otorgado |
| PVA2513 | ATAU-4438 (nuevo) | 07/01/2026 | Otorgado |
| BR4529 | ATAU-4307 (nuevo) | 13/01/2026 | Otorgado |
| CEN6270 | SERV-0007 (nuevo) | 13/01/2026 | Otorgado |
| CEN6270 | ATAU-4200 (nuevo) | 13/01/2026 | Otorgado |
| CEN7027 | SERV-0007 (nuevo) | 13/01/2026 | Otorgado |
| CEN7027 | ATAU-4200 (nuevo) | 13/01/2026 | Otorgado |
| MA7962 | LOCAL-0100 (O6) | 13/01/2026 | Parcialmente Otorgado |
| MA10969 | SERV-0027 (nuevo) | 17/01/2026 | Otorgado |
| MA6822 | LOCAL-0061 (O6) | 17/01/2026 | Parcialmente Otorgado |
| MA5212 | SERV-0005 (nuevo) | 19/01/2026 | Otorgado |
| MA5212 | ATAU-4820 (O7) | 19/01/2026 | No Otorgado |
| CEN6923 | SERV-0007 (nuevo) | 20/01/2026 | Otorgado |
| FRE861 | SERV-0018 (nuevo) | 20/01/2026 | Otorgado |
| FRE861 | ATAU-4400 (nuevo) | 20/01/2026 | Otorgado |

### 4.2 Respuesta de IT y corrección de O4 (2026-11-26 / 2026-11-27)

IT revisó las 44 diferencias y respondió:

- CEN6084, CEN6364 y CEN7134 "deben quedar como Intelisis", es decir "No Otorgado".
- "El resto está bien en JakeMate".

Change `apt-tarea-6982-isr-otorgados-sin-servicio-it` (tarea #6982):

- `CONTRATOS.COD_ESTADO_OTORGAMIENTO` pasó de 3 (Otorgado) a 2 (No Otorgado) en tepic-prod, en
  130855 y 130856 (CEN6084), 132905 (CEN6364) y 140713 (CEN7134). Fue una corrección de datos; el SP
  no cambió.
- Recarga de `ESTATUS_OTORG_CORTE` (solo el `MERGE` del `10`): 21.367 filas, importes iguales al
  `09` y ningún valor con CR/LF.

Matriz Excel × JK después de la corrección:

| Excel \ JK | No Otorgado | Otorgado | Parcialmente Otorgado |
|---|---:|---:|---:|
| No Otorgado (15.528) | **15.524** | 4 | 0 |
| Otorgado (5.738) | 26 | **5.702** | 10 |
| Parcialmente Otorgado (101) | 0 | 0 | **101** |

Quedan **40 diferencias**, todas aceptadas por IT como están en JakeMate:

| Grupo | Renglones | Estado |
|---|---:|---|
| O2: cancelados en enero 2026 (situación C) | 9 | JK está bien (opción B, confirmado por IT). |
| Otorgado en el Excel por un servicio de enero 2026 | 17 | JK está bien (opción B, confirmado por IT). |
| O5: locales "Parcialmente Otorgado" con servicio hasta 2025 | 10 | JK está bien (IT). |
| O4: otorgados sin servicio, locales CONCLUIDOS (MA6637, MA6970, MA9796, MA9884) | 4 | JK está bien (IT). |

Detalle por renglón, con la columna `Respuesta_IT`:
`docs/explorations/isr-intelsis-v2-otorgamiento-44-diferencias.csv` / `.xlsx`.

## 5. Consultas

Matriz de otorgamiento:

```sql
SELECT E.ESTATUS_OTORGAMIENTO AS EXCEL,
       UPPER(TRIM(REPLACE(REPLACE(J.ESTATUS_OTORGAMIENTO, ASCII_CHAR(13), ''), ASCII_CHAR(10), ''))) AS JK1,
       J.ESTATUS_OTORGAMIENTO2 AS JK2, J.ESTADO, COUNT(*)
FROM TMP_ISR_V2_JK J INNER JOIN TMP_ISR_V2_EXCEL E ON E.FACTURA_CFDI = J.CFDI_SP_NUEVO
GROUP BY 1, 2, 3, 4;
```

Diferencias de otorgamiento con fecha del primer servicio (grupos O1 a O7):

```sql
SELECT J.MOVID, J.COD_CONTRATO, E.ESTATUS_OTORGAMIENTO AS EXCEL, J.ESTATUS_OTORGAMIENTO AS JK, J.ESTADO, K.FECHA_BAJA,
  (SELECT MIN(S.FECHA) FROM SERVICIOS_SEPELIOS_CONTRATOS C
     INNER JOIN SERVICIO_SEPELIO S ON S.COD_SERVICIO_SEPELIO = C.COD_SERVICIO_SEPELIO
    WHERE C.COD_CONTRATO = J.COD_CONTRATO) AS PRIMER_SERVICIO
FROM TMP_ISR_V2_JK J
INNER JOIN TMP_ISR_V2_EXCEL E ON E.FACTURA_CFDI = J.CFDI_SP_NUEVO
INNER JOIN CONTRATOS K ON K.COD_CONTRATO = J.COD_CONTRATO
WHERE UPPER(E.ESTATUS_OTORGAMIENTO)
   <> UPPER(TRIM(REPLACE(REPLACE(J.ESTATUS_OTORGAMIENTO, ASCII_CHAR(13), ''), ASCII_CHAR(10), '')));
```

## 6. Qué sigue

**Change aparte del SP (`PROC_CONSULTA_ISR_TEPIC`)** — hecho en
`apt-tarea-6937-isr-otorgamiento-al-corte`, aplicado en tepic-prod el 2026-11-25 (sección 4.1):
- Estatus de otorgamiento **al corte**: otorgado (o parcialmente) solo si el primer servicio es
  anterior o igual a `FECHA_HASTA` (O1, O6). Corrige 252 renglones.
- Contrato cancelado (con baja hasta `FECHA_HASTA`) = "Otorgado", aunque el estado de otorgamiento del
  contrato diga otra cosa (O3).
- Normalizar la descripción (`'Parcialmente Otorgado\r\n'`, código 5 de `ESTADOS_OTORGAMIENTOS`).

**Para Contabilidad:**
- Los totales de saldo, devolución y cancelación de JK son los correctos. La diferencia con su Excel
  son los 7 contratos de la situación C (cancelados en enero 2026), que ya aceptaron como opción B.
- Criterio O5: un local con algunos espacios usados, ¿se informa como "Parcialmente Otorgado" (JK) u
  "Otorgado" (Intelisis)?

**Para el desarrollador:**
- Aceptar o no los 3 pares PVA nuevos (PVA2486, PVA2511, PVA2560).
- Revisar los 8 contratos de O4 (otorgados en JK sin servicio).
