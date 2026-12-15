# Ticket 73822 — Validación de la planilla "Correcion Articulos No Deducibles" contra tepic-prod

Change: `apt-ticket-73822-iva-facturas-art-no-computable` (tasks 5.1–5.3, design D11/D12). Relevado el 2026-11-24.

- Fuente: `workspace/Diot/Correcion Articulos No Deducibles.xlsx`, hoja COME-004: 69 comprobantes (sin la fila TOTALES), 47 de tipo 10940 y 22 de 10731, enero a noviembre de 2026.
- tepic-prod: `SELECT` por `firebird-clientes` sobre `COMPROBANTES_PROVEEDORES`, `DET_COMPROBANTES_PROVEEDORES`, `DET_COMPROBANTES_PROV_ALICUOTAS` y `ASIENTOS_MODULOS`/`DET_ASIENTOS_MODULOS`. Comparación local con tolerancia ±0.05.
- Mapeo (D11): Tasa 0% = `NETO` de renglones con fila 102 (COME-0003); Gravado = `NETO` de renglones con fila 77 (COME-0004); IVA = `SUM(IVA)`; Otros = filas `ES_IVA` = 0; Total = `COMPROBANTES_PROVEEDORES.TOTAL`. La planilla no tiene columna de No gravado: en tepic-prod se muestra aparte.

## Hallazgos generales

- Los 69 existen, ninguno anulado. Todos tienen un solo asiento de módulo y su único artículo es COME-0003 o COME-0004 (cuenta 5123). En los 69 el saldo de 5123 en el asiento es igual a `T` del comprobante: **el criterio de cuenta (D5) se cumple en todos**.
- Los 49 DESGLOSE son comprobantes de enero a septiembre cargados con todo el importe en `NO_GRAVADO` y sin filas de IVA. El bloque C del SP no los tocó porque la corrida fue desde 2026-10-01. Los de octubre y noviembre que corrigió el SP coinciden con la planilla (OK), salvo 21972 (redondeo).
- Ninguno tiene más de un renglón por categoría. 8810 y 17563 tienen un renglón COME-0003 y uno COME-0004.

## Resumen por clasificación

| Clasificación | Comprobantes | ¿Se corrige? (D12) |
|---|---|---|
| OK | 9 | No hace falta |
| REDONDEO | 1 | Sí |
| DESGLOSE | 49 | Sí (salvo los 2 marcados para revisar) |
| A CONFIRMAR | 8 | No |
| TIPO | 1 | No |
| TOTAL | 1 | No |

## Para revisar antes de corregir

Dos DESGLOSE cuya fila de la planilla cierra con el total pero el IVA no es el 16% del Gravado. Se proponen fuera de la corrección hasta que la contadora confirme:

- **8806**: Gravado 92 con IVA 0: no es 16% (¿tasa 0%?).
- **19127**: IVA 8.83 sobre Gravado 174.17 (5%): no es 16% ni separa Tasa 0%.

## Fuera de la corrección (para la contadora)

| Comprobante | Tipo | Clasificación | Detalle |
|---|---|---|---|
| 8771 | 10731 | TIPO | Planilla: Comprobacion No Deducible (10940); tepic-prod: Cajas Chicas No Deducible (10731). |
| 8854 | 10731 | A CONFIRMAR | Planilla: 230.18 + 36.82 = 267 (total impreso) ≠ Total 80. |
| 9127 | 10940 | A CONFIRMAR | Planilla: Gravado 71.81 + IVA 6.69 = 78.50 ≠ Total 48.50. |
| 9751 | 10731 | A CONFIRMAR | Planilla: 230.18 + 36.82 = 267 (total impreso) ≠ Total 80. |
| 10782 | 10731 | A CONFIRMAR | Planilla: 307.76 + 49.24 = 357 (total impreso) ≠ Total 80. |
| 14587 | 10940 | A CONFIRMAR | Planilla: Gravado 277.59 + IVA 44.41 = 322 (total impreso) ≠ Total 332. |
| 14675 | 10940 | A CONFIRMAR | Planilla: Gravado 3111.11 + IVA 497.78 − 38.89 = 3570 (total impreso) ≠ Total 3000. |
| 21977 | 10731 | A CONFIRMAR | Planilla: Gravado 430 + IVA 68.80 = 498.80 ≠ Total 493.42. tepic-prod: 425.36 + 68.06 = 493.42 (16% exacto sobre el total). |
| 22555 | 10940 | A CONFIRMAR | Planilla: Tasa 0% 2000, Total 1174 (total impreso 2000). tepic-prod: 1174. |
| 22562 | 10731 | TOTAL | Planilla: Gravado 350, IVA 56, Otros -4.38 (retención ISR). tepic-prod: sin retención, NETO 346.22 + IVA 55.40 = 401.62. Agregar la retención cambia el importe del renglón (406 vs 401.62). |

## Detalle de diferencias corregibles (planilla vs tepic-prod)

Valores de tepic-prod: NETO / NO_GRAVADO / IVA por renglón. "Queda" es lo que dejaría la corrección (D12): `T`, `TOTAL`, artículo, tipo y asiento sin cambios.

| Comprobante | Tipo | Fecha | Clase | Renglón | Art. | tepic-prod (NETO / NG / IVA) | Planilla | Queda |
|---|---|---|---|---|---|---|---|---|
| 8761 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 1,102.00 / 0.00 | Grav. 950.00 / IVA 152.00 | NETO 950.00, IVA 152.00, fila 77 |
| 8762 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 1,055.00 / 0.00 | Grav. 909.48 / IVA 145.52 | NETO 909.48, IVA 145.52, fila 77 |
| 8764 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 800.40 / 0.00 | Grav. 690.00 / IVA 110.40 | NETO 690.00, IVA 110.40, fila 77 |
| 8766 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 1,002.44 / 0.00 | Grav. 864.17 / IVA 138.26 | NETO 864.17, IVA 138.26, fila 77 |
| 8772 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 1,192.85 / 0.00 | Grav. 1,028.32 / IVA 164.53 | NETO 1,028.32, IVA 164.53, fila 77 |
| 8773 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 385.00 / 0.00 | Grav. 331.90 / IVA 53.10 | NETO 331.90, IVA 53.10, fila 77 |
| 8774 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 462.00 / 0.00 | Grav. 398.28 / IVA 63.72 | NETO 398.28, IVA 63.72, fila 77 |
| 8806 | 10940 | 2026-01-31 | DESGLOSE (revisar) | 1 | COME-0004 | 0.00 / 92.00 / 0.00 | Grav. 92.00 / IVA 0.00 | NETO 92.00, IVA 0.00, fila 77 |
| 8807 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 910.00 / 0.00 | Grav. 784.48 / IVA 125.52 | NETO 784.48, IVA 125.52, fila 77 |
| 8808 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 937.28 / 0.00 | Grav. 808.00 / IVA 129.28 | NETO 808.00, IVA 129.28, fila 77 |
| 8810 | 10940 | 2026-01-31 | DESGLOSE | 2 | COME-0003 | 0.00 / 76.50 / 0.00 | Tasa 0% 76.50 | NETO 76.50, fila 102 |
| 8810 | 10940 | 2026-01-31 | DESGLOSE | 3 | COME-0004 | 0.00 / 110.50 / 0.00 | Grav. 95.26 / IVA 15.24 | NETO 95.26, IVA 15.24, fila 77 |
| 8811 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 1,048.00 / 0.00 | Grav. 903.45 / IVA 144.55 | NETO 903.45, IVA 144.55, fila 77 |
| 8815 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 946.56 / 0.00 | Grav. 816.00 / IVA 130.56 | NETO 816.00, IVA 130.56, fila 77 |
| 8818 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 1,032.40 / 0.00 | Grav. 890.00 / IVA 142.40 | NETO 890.00, IVA 142.40, fila 77 |
| 8819 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 721.52 / 0.00 | Grav. 622.00 / IVA 99.52 | NETO 622.00, IVA 99.52, fila 77 |
| 8820 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 662.36 / 0.00 | Grav. 571.00 / IVA 91.36 | NETO 571.00, IVA 91.36, fila 77 |
| 8821 | 10940 | 2026-01-31 | DESGLOSE | 2 | COME-0003 | 0.00 / 19.50 / 0.00 | Tasa 0% 19.50 | NETO 19.50, fila 102 |
| 8822 | 10940 | 2026-01-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 1,038.20 / 0.00 | Grav. 895.00 / IVA 143.20 | NETO 895.00, IVA 143.20, fila 77 |
| 9113 | 10940 | 2026-02-17 | DESGLOSE | 1 | COME-0004 | 0.00 / 930.02 / 0.00 | Grav. 801.74 / IVA 128.28 | NETO 801.74, IVA 128.28, fila 77 |
| 9126 | 10940 | 2026-02-17 | DESGLOSE | 1 | COME-0004 | 0.00 / 46.50 / 0.00 | Grav. 40.09 / IVA 6.41 | NETO 40.09, IVA 6.41, fila 77 |
| 9128 | 10940 | 2026-02-17 | DESGLOSE | 1 | COME-0004 | 0.00 / 46.50 / 0.00 | Grav. 40.09 / IVA 6.41 | NETO 40.09, IVA 6.41, fila 77 |
| 9129 | 10940 | 2026-02-17 | DESGLOSE | 1 | COME-0004 | 0.00 / 46.50 / 0.00 | Grav. 40.09 / IVA 6.41 | NETO 40.09, IVA 6.41, fila 77 |
| 9130 | 10940 | 2026-02-17 | DESGLOSE | 1 | COME-0004 | 0.00 / 734.00 / 0.00 | Grav. 632.76 / IVA 101.24 | NETO 632.76, IVA 101.24, fila 77 |
| 9133 | 10940 | 2026-02-17 | DESGLOSE | 1 | COME-0004 | 0.00 / 562.00 / 0.00 | Grav. 484.48 / IVA 77.52 | NETO 484.48, IVA 77.52, fila 77 |
| 9135 | 10940 | 2026-02-17 | DESGLOSE | 1 | COME-0004 | 0.00 / 894.64 / 0.00 | Grav. 771.24 / IVA 123.40 | NETO 771.24, IVA 123.40, fila 77 |
| 9978 | 10940 | 2026-02-28 | DESGLOSE | 1 | COME-0004 | 0.00 / 48.50 / 0.00 | Grav. 41.81 / IVA 6.69 | NETO 41.81, IVA 6.69, fila 77 |
| 9979 | 10940 | 2026-02-28 | DESGLOSE | 1 | COME-0004 | 0.00 / 560.00 / 0.00 | Grav. 482.76 / IVA 77.24 | NETO 482.76, IVA 77.24, fila 77 |
| 9981 | 10940 | 2026-02-28 | DESGLOSE | 1 | COME-0004 | 0.00 / 725.00 / 0.00 | Grav. 625.00 / IVA 100.00 | NETO 625.00, IVA 100.00, fila 77 |
| 9982 | 10940 | 2026-02-28 | DESGLOSE | 1 | COME-0004 | 0.00 / 238.00 / 0.00 | Grav. 205.17 / IVA 32.83 | NETO 205.17, IVA 32.83, fila 77 |
| 12901 | 10731 | 2026-04-30 | DESGLOSE | 1 | COME-0004 | 0.00 / 330.00 / 0.00 | Grav. 284.49 / IVA 45.51 | NETO 284.49, IVA 45.51, fila 77 |
| 12905 | 10731 | 2026-04-30 | DESGLOSE | 2 | COME-0003 | 0.00 / 300.00 / 0.00 | Tasa 0% 300.00 | NETO 300.00, fila 102 |
| 13952 | 10940 | 2026-05-28 | DESGLOSE | 1 | COME-0004 | 0.00 / 1,180.00 / 0.00 | Grav. 1,017.25 / IVA 162.75 | NETO 1,017.25, IVA 162.75, fila 77 |
| 14590 | 10940 | 2026-05-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 337.00 / 0.00 | Grav. 290.52 / IVA 46.48 | NETO 290.52, IVA 46.48, fila 77 |
| 14591 | 10940 | 2026-05-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 1,369.00 / 0.00 | Grav. 1,180.17 / IVA 188.83 | NETO 1,180.17, IVA 188.83, fila 77 |
| 15288 | 10731 | 2026-06-17 | DESGLOSE | 1 | COME-0004 | 0.00 / 354.00 / 0.00 | Grav. 305.17 / IVA 48.83 | NETO 305.17, IVA 48.83, fila 77 |
| 17457 | 10731 | 2026-07-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 298.00 / 0.00 | Grav. 256.90 / IVA 41.10 | NETO 256.90, IVA 41.10, fila 77 |
| 17563 | 10731 | 2026-07-31 | DESGLOSE | 2 | COME-0003 | 0.00 / 28.00 / 0.00 | Tasa 0% 28.00 | NETO 28.00, fila 102 |
| 17563 | 10731 | 2026-07-31 | DESGLOSE | 3 | COME-0004 | 0.00 / 28.00 / 0.00 | Grav. 24.14 / IVA 3.86 | NETO 24.14, IVA 3.86, fila 77 |
| 17618 | 10940 | 2026-07-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 385.00 / 0.00 | Grav. 331.90 / IVA 53.10 | NETO 331.90, IVA 53.10, fila 77 |
| 17619 | 10940 | 2026-07-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 644.00 / 0.00 | Grav. 555.17 / IVA 88.85 | NETO 555.17, IVA 88.85, fila 77 |
| 17620 | 10940 | 2026-07-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 348.77 / 0.00 | Grav. 300.66 / IVA 48.11 | NETO 300.66, IVA 48.11, fila 77 |
| 17622 | 10731 | 2026-07-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 361.00 / 0.00 | Grav. 311.21 / IVA 49.79 | NETO 311.21, IVA 49.79, fila 77 |
| 18507 | 10940 | 2026-08-25 | DESGLOSE | 1 | COME-0004 | 0.00 / 1,180.72 / 0.00 | Grav. 1,017.86 / IVA 162.86 | NETO 1,017.86, IVA 162.86, fila 77 |
| 18508 | 10940 | 2026-08-25 | DESGLOSE | 1 | COME-0004 | 0.00 / 1,420.00 / 0.00 | Grav. 1,224.14 / IVA 195.86 | NETO 1,224.14, IVA 195.86, fila 77 |
| 18515 | 10940 | 2026-08-25 | DESGLOSE | 1 | COME-0004 | 0.00 / 1,513.00 / 0.00 | Grav. 1,304.31 / IVA 208.69 | NETO 1,304.31, IVA 208.69, fila 77 |
| 19127 | 10731 | 2026-08-31 | DESGLOSE (revisar) | 1 | COME-0004 | 0.00 / 183.00 / 0.00 | Grav. 174.17 / IVA 8.83 | NETO 174.17, IVA 8.83, fila 77 |
| 19130 | 10731 | 2026-08-31 | DESGLOSE | 1 | COME-0004 | 0.00 / 344.00 / 0.00 | Grav. 296.56 / IVA 47.44 | NETO 296.56, IVA 47.44, fila 77 |
| 19154 | 10731 | 2026-09-04 | DESGLOSE | 2 | COME-0003 | 0.00 / 248.00 / 0.00 | Tasa 0% 248.00 | NETO 248.00, fila 102 |
| 19155 | 10731 | 2026-09-04 | DESGLOSE | 2 | COME-0003 | 0.00 / 238.00 / 0.00 | Tasa 0% 238.00 | NETO 238.00, fila 102 |
| 20562 | 10731 | 2026-09-30 | DESGLOSE | 2 | COME-0003 | 0.00 / 270.00 / 0.00 | Tasa 0% 270.00 | NETO 270.00, fila 102 |
| 21972 | 10731 | 2026-10-31 | REDONDEO | 1 | COME-0004 | 498.41 / 0.00 / 79.75 | Grav. 498.42 / IVA 79.74 | NETO 498.42, IVA 79.74, fila 77 |

## OK

22009, 22010, 22011, 22012, 22013, 22554, 22558, 22561, 22565.

## Puntos a confirmar con el desarrollador (5.4)

1. Los DESGLOSE son de enero a septiembre: cambiar su desglose modifica el borrador de DIOT de meses que pueden estar ya presentados.
2. Si los renglones pasan a 16% o 0%, el proveedor puede no tener el tipo de alícuota 1 o 55 en `PROVEEDORES_TIPOS_ALICUOTAS` (el bloque C lo asocia, D6). D12 no lo menciona: confirmar si el script de corrección también lo asocia. Relevado: 3 proveedores no tienen el tipo 1 (ni el 55): 13040 (8764, 8815, 8819, 8820), 13491 (9113, 9135) y 13492 (9133). Los demás tienen 1 y 55.
3. 8806 y 19127: incluir o no.

## Resultado de la corrección (2026-11-24)

Se aplicó `db-scripts/exportar_diot/otras-bases/tepic-prod-correccion-planilla-no-deducibles.sql` en tepic-prod: 151 sentencias sin errores (respaldo: `rollback/tepic-prod-correccion-planilla-no-deducibles-20261124-rollback.sql`). Corrige todos los meses de enero a noviembre (decisión del desarrollador), deja afuera 8806 y 19127, y asocia el tipo 1 a los proveedores 13040, 13491 y 13492.

Nueva comparación sobre los 48 comprobantes corregidos:

| Resultado | Comprobantes |
|---|---|
| OK | 46 |
| REDONDEO | 2: 8766 (IVA 138.27 contra 138.26 de la planilla) y 17619 (88.83 contra 88.85). Se tomó IVA = T − Gravado para no cambiar el importe del renglón. |

En los 48:
- El `TOTAL` no cambió respecto del respaldo.
- El importe del renglón (T) no cambió.
- La cabecera es igual a la suma del detalle.
- El IVA del renglón es igual a la fila de alícuota.
- El saldo de la cuenta 5123 en el asiento sigue igual a T (criterio D5).

Los 21 restantes siguen como estaban:
- 9 OK.
- 8 A CONFIRMAR.
- 8806 y 19127, en revisión.
- 8771 (TIPO).
- 22562 (TOTAL).

Quedan para la contadora.
