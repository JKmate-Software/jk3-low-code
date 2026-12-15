# Tarea 7112: IVA de NC de bonificación en cuentas de ingreso (casos T7013)

Tarea JKmate #7112, ticket #72215. Análisis del 2026-12-03 sobre tepic-prod y tepic-test (solo lectura).

## Resumen

Los asientos de módulo regenerados en tepic-test para las NC refacturadas (#6957 y #6979) imputan parte del
IVA a las cuentas de **ingreso** 543 y 573 en vez de a las cuentas de **IVA** 235 y 225. Con esos asientos se
calcularon los 19 asientos de ajuste de la T7013 cargados en prod, así que el error quedó en los ajustes y en
sus pólizas (`MOVIMIENTOS_FONDOS`).

La causa es de **configuración**: en `ARTICULOS_REGLAS_CONDICIONALES`, las reglas de IVA de bonificación de
dos artículos apuntan a la cuenta de ingreso. El generador de asientos (`GENERAR_ASIENTO_COMPROBANTE`) hace lo
que la configuración le indica.

## Rango de asientos

Ninguna NC nueva tiene líneas de descuento: el descuento quedó prorrateado en las líneas de artículos. Por eso
el "IVA del descuento" es el IVA de la NC de bonificación (condicional 20).

### tepic-test (asientos de módulo regenerados el 26/11, base del cálculo de la T7013)

| Origen | Universo | Asientos de módulo | Cantidad |
|---|---|---|---:|
| #6957 NC dobles | `TMP_NCD_UNIVERSO` | 434579 – 436365 | 1.787 |
| #6979 NC por descuento | `TMP_NCP_ASI_UNIVERSO` | 436366 – 438147 | 1.782 |

### tepic-prod (asientos contables vigentes; no son continuos)

| Origen | Traza | COD_ASIENTO | Nº (CODIGO) | Fechas |
|---|---|---|---|---|
| #6957 | `TEPIC_NCDOBLES_REHACER` (1.787 con asiento de 1.802) | 483350 – 737549 | 175281 – 425624 | 12/01 – 06/08/2026 |
| #6979 | `TEPIC_NCDESC_REHACER` (1.782) | 483302 – 788151 | 175233 – 476193 | 02/01 – 12/11/2026 |

En prod, la sustitución renumeró el asiento de módulo a la NC nueva sin regenerarlo (conserva el detalle de la
NC original). Las NC nuevas no tienen filas en `COMPROBANTES_CONDICIONALES`: los condicionales siguen en el
número viejo.

## Cómo se resuelve la cuenta

Asiento modelo 87 "N/CTO VENTAS":

| Orden | Lado | Variable | Resuelve condicional |
|---:|---|---|---|
| 1 | Debe | 43 `CP_DARTNET` neto de artículos | sí |
| 2 | Haber | 22 `CP_DDESNET` neto de descuentos | no |
| 3 | Debe | 40 `CP_DCONNET` neto de conceptos | no |
| 4 | Debe | 45 `CP_DETIMPU` detalle de impuestos | sí |
| 5 | Haber | 19 `CP_TOTAL` → 4104 CLIENTES CONTADO | no |

En `CP_DETIMPU`, cada línea de `DET_COMPROBANTES_ALICUOTAS` con `ES_IVA = 1` busca el artículo de su línea y
llama `PROC_GET_CUENTA_X_COND_REGLA(artículo, alícuota, ES_IVA = 1)`. Ese SP recorre las reglas de IVA del
artículo (o de su subgrupo) por `ORDEN` y devuelve la cuenta de la **primera** regla cuyos condicionales estén
todos en el comprobante.

Descartado: que el IVA del descuento tome un artículo equivocado por cruzar `ORDEN_DETALLE` contra
`DET_COMPROBANTES.ORDEN`. En las 211 líneas de IVA de descuento de 2026 (prod) el artículo coincide.

## Causa: reglas de IVA mal configuradas

| Artículo | Regla (ES_IVA = 1) | Cuenta configurada | Cuenta correcta |
|---|---|---|---|
| SERV-0005 SERVICIO DE CREMACION | 28 CORTO PLAZO IVA PRE BONIF | 4496 · 543 SERVICIO DE CREMACIÓN (CP PREV) | 4188 · 235 SERVICIOS CREMACIÓN (IVA CP) |
| SERV-0005 | 32 LARGO PLAZO IVA PRE BONIF | 4526 · 573 SERVICIO DE CREMACIÓN (LP PREV) | 4178 · 225 SERVICIO DE CREMACIÓN (IVA LP) |
| SERV-0031 PLAN DE CREMACION DIAMANTE C/ SF (VALLARTA) | 28 | 4496 · 543 | 4188 · 235 |
| SERV-0031 | 32 | 4526 · 573 | 4178 · 225 |

La cuenta correcta es la que esos mismos artículos usan en las reglas de IVA de cancelación (44/59) y en las
genéricas (8/9). Las cuentas 543/573 son las de ingreso de las reglas sin IVA 2/3: se copió la cuenta
equivocada al configurar. Igual en prod y en test.

Diferencia contable adicional: 543/573 asignan centro de costo (`ASIGNA_CENTRO_COSTO = 1`); 235/225 no.

### Otras reglas de IVA que apuntan a cuentas que no son de IVA (prod, sin confirmar)

- SERV-0004, regla 29 CP IVA UI BONIF → 558 SERVICIO DE CREMACIÓN (CP UI).
- LOCAL-0044 y subgrupo 11019, regla 24 CONTADO IVA PRE BONIF → 780 BONIFICACION TERRENO CRIPTAS.
- SERVADD-0054, regla 15 CP IVA UI → 1397 INTERESES MORATORIOS EXENTOS (posiblemente intencional, exento).
- Rarezas: SERV-0005 regla 29 IVA → 233 (servicios funerarios, no cremación); regla 35 LP UI BONIF → 818 (CP UI).

Quedan para revisar con la contadora: no forman parte del error de los ajustes.

## Impacto en los asientos regenerados de test (= error dentro de los ajustes T7013)

Período = mes de `FECHA_ASIENTO_CONTABLE`, igual que el cálculo de la T7013. Importe = IVA imputado a la cuenta
de ingreso (debe).

| Período | #6957 543 | #6957 573 | #6979 543 | #6979 573 |
|---|---:|---:|---:|---:|
| 2026-01 | 7,46 | 1,44 | 16,36 | 6,65 |
| 2026-02 | 47,33 | 3,56 | 260,65 | 9,58 |
| 2026-03 | 66,70 | 9,43 | 308,75 | 30,54 |
| 2026-04 | 84,54 | 7,24 | 119,54 | 29,59 |
| 2026-05 | 68,99 | 9,24 | 82,57 | 17,22 |
| 2026-06 | 107,90 | 12,18 | 118,86 | 31,69 |
| 2026-07 | 125,22 | 25,60 | 201,00 | 24,58 |
| 2026-08 | 66,99 | 8,12 | 539,60 | 47,60 |
| 2026-09 | | | 428,75 | 62,05 |
| 2026-10 | | | 364,63 | 56,30 |
| 2026-11 | | | 124,47 | 15,18 |
| **Total** | **575,13** | **76,81** | **2.565,18** | **330,98** |

Total 3.548,10. En #6979 el importe coincide exacto con la línea 543/573 de cada ajuste (el asiento vigente no
tenía IVA en esas cuentas).

**Asientos vigentes con el mismo error (#6957):** 10 líneas de IVA en 543/573 por 84,48 (2026-01: 573 2,04;
2026-03: 543 33,66 y 573 9,16; 2026-04: 543 30,46 y 573 9,16). El ajuste las tomó como "cómo está". En
#6979 no hay.

## El error sigue activo en prod

Asientos de módulo del modelo 87 con IVA en 543/573: enero (1), marzo (6), abril (5) y **diciembre 2026
(10 asientos, 436932–437441, 240,98)**. Toda NC de bonificación nueva con SERV-0005 o SERV-0031 lo repite hasta
corregir la configuración.

## Alcance acordado (2026-12-03)

- Corregir la configuración (las 4 reglas de la tabla "Causa") en tepic-test y tepic-prod.
- Corregir los 19 asientos de ajuste de la T7013 (795969–795987) en `ASIENTOS`/`DET_ASIENTOS`/imputaciones y
  sus pólizas en `MOVIMIENTOS_FONDOS` (detalle e imputaciones).
- No se tocan otros asientos: ni los vigentes de las NC, ni los de módulo, ni los de diciembre.
