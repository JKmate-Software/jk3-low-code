# Reporte ISR al 31/12/2025: contratos que no coinciden entre Intelisis y JakeMate

**Para:** Contabilidad
**Fecha:** 20/11/2026
**Qué te pedimos:** que revises 15 contratos (7 + 8) y nos digas, para cada uno, en qué sistema está
bien.

## Contexto

Comparamos, contrato por contrato, el archivo de Intelisis **"ISR INTELSIS AL 31 DIC 2025.xlsx"**
(hoja *BD COBROS actual*) contra el reporte de cobros que arma JakeMate para el mismo período (ventas
del 01/01/2021 al 31/12/2025, corte del año anterior al 31/12/2024).

Al principio no coincidían 810 contratos. Ya encontramos y corregimos la causa de casi todos: las
Facturas JDSJ, las ventas de contado y algunos datos mal migrados. Hoy coinciden **14.578
contratos** y quedan **15 diferencias** en las que no encontramos la causa en los datos. Para eso
necesitamos tu criterio.

## Cómo encontrar cada contrato

- **En Intelisis:** por el **contrato** (por ejemplo "Servicios Funerarios CEN6859"), el **cliente**
  (CTE…) o el **UUID de la factura (CFDI)**. Para los 7 primeros también va el número de **fila del
  Excel**.
- **En JakeMate:** por el **número de propuesta**, el **número de contrato** o el **comprobante**
  (talonario y número, por ejemplo P-0001-00115042).

Los importes son el total del producto con IVA. Las fechas van en formato día/mes/año.

---

## Grupo 1 — Están en el Excel de Intelisis pero JakeMate no los incluye (5 contratos)

**Diferencia encontrada:** en JakeMate estas ventas están registradas como **"Necesidad Inmediata"**.
El reporte de JakeMate no incluye ese tipo de venta, y en general coincide con Intelisis: de 307
ventas de Necesidad Inmediata del período, Intelisis no incluye 302. Estas 5 son la excepción: son
ventas financiadas (12 a 36 meses) y en JakeMate no encontramos nada que las distinga de las otras
302.

**Pregunta:** ¿estas 5 ventas van en el reporte de ISR? Si van, ¿por qué se distinguen del resto de
Necesidad Inmediata? Por ejemplo, ¿están mal clasificadas en JakeMate?

| # | Contrato en Intelisis | Cliente | Fila Excel | Fecha venta | Artículos (Excel) | Total Excel | Propuesta JakeMate | Contrato(s) JakeMate | Comprobante(s) JakeMate |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Servicios Funerarios CEN6859 | CTE0047390 | 18.592 | 04/04/2025 | ATAU-4600 (féretros) | $50.017,50 | 121641 | 137712 | C-0001-00137712 |
| 2 | Servicios Funerarios CEN6866 | CTE0026829 | 18.650 | 11/04/2025 | SERV-0007 (servicio funerario) | $15.580,00 | 122710 | 137826 | C-0001-00137826 |
| 3 | Servicios Funerarios CEN6894 | CTE0053780 | 18.859 y 18.860 | 30/04/2025 | ATAU-4200 + SERV-0007 | $14.250,00 + $16.400,00 | 122913 | 138155, 138156 | C-0001-00138155, C-0001-00138156 |
| 4 | Servicios Funerarios CEN6946 | CTE0057213 | 19.251 y 19.252 | 10/06/2025 | ATAU-4600 + SERV-0007 | $50.017,50 + $15.580,00 | 124303 | 138787, 138788 | C-0001-00138787, C-0001-00138788 |
| 5 | Servicios Funerarios PVA2426 | CTE0062180 | 20.359 y 20.360 | 07/10/2025 | SERV-0031 (cremación) + SERV-0010 | $19.090,00 + $19.090,00 | 126413 | 140586, 140587, 140588 | P-0001-00140586, P-0001-00140587, P-0001-00140588 |

Notas:

- Plazo en el Excel: 12 meses (casos 1 a 4) y 36 meses (caso 5). En JakeMate los créditos tienen el
  mismo plazo.
- En JakeMate la fecha del contrato es 1 a 3 días anterior a la fecha de venta del Excel. Es lo mismo
  que pasa en los contratos que sí coinciden.
- Caso 5: JakeMate tiene un tercer contrato (140588) por $1,00, sin crédito, que no aparece en el
  Excel.

UUID de las facturas (CFDI) en Intelisis:

| Contrato | CFDI |
|---|---|
| CEN6859 | 170ECD50-7DC8-4E06-A597-1BD213929E18 |
| CEN6866 | A981AD7A-EBF1-42D1-81DF-A7644DEFB558 |
| CEN6894 | CD576409-CD10-4E27-BB96-6C9E882D4967 / 4E2D6EC6-1B6A-466E-972A-0756D48F1DE4 |
| CEN6946 | A0DD87C4-C1D8-4C47-9166-311B7993BF49 / 38AAD6D2-EF73-45AB-A9E5-5AF35F524BB4 |
| PVA2426 | 30DB283E-9AE8-4C6E-B87E-084F0037CA9A / 273BEF2F-304C-41FB-B0EC-8F9735DFA2E9 |

---

## Grupo 2 — Están en el Excel de Intelisis pero JakeMate los trata como venta de contado (2 contratos)

**Diferencia encontrada:** Intelisis no incluye en el reporte de ISR las ventas de contado (hay 173
en el período, y ninguna figura en el Excel). En JakeMate estas 2 tienen la misma forma que esas
ventas de contado: condición de venta de contado, 1 o 2 cuotas, pagadas a los pocos días. Pero el
Excel las incluye, con **plazo 1 mes**.

**Pregunta:** ¿una venta a 1 mes cuenta como venta a plazo para el ISR, o es de contado y no debería
estar en el Excel?

| # | Contrato en Intelisis | Cliente | Filas Excel | Fecha venta | Artículos (Excel) | Total Excel | Propuesta JakeMate | Contratos JakeMate | Comprobantes JakeMate | Cuotas en JakeMate | Último pago |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 6 | Servicios Funerarios PVA900 | CTE0020905 | 805 y 806 | 30/03/2021 | ATAU-4820 (urna) + SERV-0005 (cremación) | $3.594,24 + $8.386,56 | 93985 | 115042, 115043 | P-0001-00115042, P-0001-00115043 | 2 | 06/04/2021 |
| 7 | Servicios Funerarios PVA1275 | CTE0051415 | 5.828 y 5.829 | 27/04/2022 | ATAU-4401 (féretro) + SERV-0023 | $10.300,00 + $8.950,00 | 99745 | 120818, 120819 | P-0001-00120818, P-0001-00120819 | 1 | 28/04/2022 |

UUID de las facturas (CFDI) en Intelisis:

| Contrato | CFDI |
|---|---|
| PVA900 | EF317C3D-B646-438A-829C-8B5947AC20BF / 196097D0-958A-498B-946E-849553358632 |
| PVA1275 | 3460E117-2CE9-4E3F-B18E-CE5263BB7722 / E7961442-0423-4F56-BECA-E12CB2F2D296 |

---

## Grupo 3 — Están en JakeMate pero no en el Excel de Intelisis (8 contratos)

**Diferencia encontrada:** son ventas a crédito migradas de Intelisis (2021–2024), con financiamiento
y de 12 a 78 cuotas, y tienen su factura (CFDI) en Intelisis. El Excel no tiene esos contratos. En
algunos casos el mismo cliente aparece en el Excel, pero con otro contrato. No encontramos ningún
motivo común entre ellas: no son contado, ni Necesidad Inmediata, ni Factura JDSJ.

**Pregunta:** buscando cada contrato en Intelisis, ¿por qué no está en el reporte de ISR? ¿Debería
estar?

| # | Contrato en Intelisis | Cliente | Fecha venta | Artículo | Total | Plazo | Estatus | CFDI | Propuesta JakeMate | Contrato(s) JakeMate | Comprobante(s) JakeMate |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 8 | Servicios Funerarios MA5459 | CTE0021290 | 28/05/2021 | LOCAL-0036 | $49.660,00 | 12 quincenal | Vigente | 4EDBE180-DFAC-45F3-98D2-3AD21D4AE8CD | 94493 | 115818 | M-0001-00115818 |
| 9 | Servicios Funerarios MA5748 | CTE0022079 | 23/08/2021 | LOCAL-0036 | $50.160,00 | 12 mensual | Concluido | 47EFC0FE-2D5A-4D07-832B-F25626655326 | 95277 | 116996 | M-0001-00116996 |
| 10 | Servicios Funerarios MA5828 | CTE0022270 | 14/09/2021 | LOCAL-0026 | $83.135,12 | 36 mensual | Vigente | C6DAC8BE-384C-43CE-B72F-03555454D551 | 95504 | 117314 | M-0001-00117314 |
| 11 | Servicios Funerarios CEN4518 | CTE0042158 | 12/03/2022 | SERV-0007 + ATAU-4200 | $10.250,00 + $8.650,00 | 12 mensual | Cancelado el 20/06/2022 | CEA0F9AC-BBC6-4BD5-A296-54B9CFCA43DB | 99451 | 120359, 120360 | C-0001-00120359, C-0001-00120360 |
| 12 | Servicios Funerarios PVA1438 | CTE0052779 | 12/10/2022 | SERV-0009 + ATAU-4100 | $8.034,00 + $8.058,80 | 18 semanal | Cancelado el 31/10/2023 | 9695EC67-56B2-47E4-AD55-EB73B465A30F | 104314 | 123268, 123269 | P-0001-00123268, P-0001-00123269 |
| 13 | Servicios Funerarios MA7947 | CTE0054352 | 31/03/2023 | LOCAL-0100 | $83.028,20 | 48 mensual | Vigente | E204017A-DDE6-47EA-93D8-E66D5628B30A | 107243 | 126193 | M-0001-00126193 |
| 14 | Servicios Funerarios MA9401 | CTE0057883 | 01/06/2024 | SERV-0027 | $10.782,00 | 12 quincenal | Vigente | 75EE473E-2FF9-4B57-A44C-153C7867EBE3 | 115412 | 132619 | M-0001-00132619 |
| 15 | Servicios Funerarios CEN6404 | CTE0055052 | 30/07/2024 | SERV-0007 | $13.899,41 | 12 mensual | Vigente | 6E76BCCC-3649-4998-B4D8-144D23376FAE | 116913 | 133445 | C-0001-00133445 |

Notas:

- **Caso 9 (MA5748):** tiene una cesión de derechos a otro contrato, CEN1052 (2024), que tampoco
  está en el Excel.
- **Casos 10, 14 y 15:** el mismo cliente está en el Excel con otros contratos. El cliente del caso
  10 tiene FRE870, el del caso 14 tiene CEN6938 y el del caso 15 tiene MA8257 y MA8361. Puede ser que
  Intelisis haya reemplazado un contrato por otro.
- **Casos 11 y 12:** están cancelados, pero dentro del período. El Excel sí incluye otros contratos
  cancelados.

---

## Qué necesitamos de vuelta

Para cada uno de los 15 casos, una de estas respuestas:

1. **Está bien Intelisis.** Corregimos JakeMate para que coincida.
2. **Está bien JakeMate.** Lo dejamos como diferencia aceptada y documentada.
3. **No corresponde a ninguno de los dos.** Indicanos cómo debería quedar.

Si en algún grupo la respuesta es la misma para todos los casos (por ejemplo, "las ventas a 1 mes
son de contado"), alcanza con una sola respuesta para el grupo.
