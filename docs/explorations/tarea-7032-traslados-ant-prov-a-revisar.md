# Traslados de anticipos de proveedor a revisar (tepic-prod)

**Tarea JKmate:** #7032 · **Change:** `apt-tarea-7032-traslado-ant-prov-aplicaciones` · **Corte:** 01/12/2026
**Fuente:** base tepic-prod, solo consultas de lectura.

Este documento lista los traslados de anticipos de proveedor (comprobante `T-0000-…`, tipo 10884)
que no coinciden con las aplicaciones de los anticipos, para que contabilidad defina cómo corregirlos.
**No propone el arreglo de datos**: eso va en otro change, con lo que defina contabilidad.

Todos los traslados del listado tienen el mismo asiento: **Debe PROVEEDORES / Haber ANTICIPOS A
PROVEEDORES**, por el total del traslado.

## Cómo se comparó

Por cada anticipo (o pago con cuenta de activo, que el proceso trata igual) se compara:

- **Aplicado y marcado como trasladado:** suma de `MONTO_PAGADO` de sus aplicaciones a facturas
  (`CUOTAS_PROVEEDORES`, no anuladas) que tienen un traslado asignado.
- **Trasladado vigente:** suma de los traslados tipo 10884, no anulados, asociados al anticipo y **no
  revertidos** (reversión = comprobante `R-0001-…` tipo 10628 con concepto `REV - <nro de traslado>`,
  mismo proveedor y mismo importe).

### Diferencia con las cifras de la propuesta

La propuesta citaba **faltante $43.901,31 en 3 anticipos** y **de más $69.453,43 en 8**. Esas cifras
salen de comparar sin tener en cuenta las reversiones. Al cruzar con las reversiones:

- El **faltante** de $43.901,31 se mantiene, pero $35.387,31 están cubiertos por traslados del proceso
  anterior que quedaron **sin anticipo asociado** (ver `ORIGEN_SP_ANTERIOR`). El faltante sin cubrir
  es $8.514,00 (pago P-0000-00001663).
- Los **8 anticipos con traslado de más ($69.453,43) ya tienen el traslado duplicado revertido**: hoy
  el trasladado vigente coincide con lo aplicado. Además aparecen 3 traslados revertidos que la cifra
  original no contaba (anticipos sin aplicaciones vigentes): $2.391,92, $3.990,00 y $8.514,00.

## Clases

| Clase | Qué significa |
|---|---|
| `DUPLICADO_DOBLE_PROCESO` | El mismo traslado se generó dos veces el mismo día (doble clic en Procesar o reproceso del mismo lote). |
| `DUPLICADO_REAPLICACION` | Se trasladó una aplicación, después se desimputó la factura y se volvió a aplicar: el primer traslado quedó sin aplicaciones que lo referencien y se generó uno nuevo. |
| `VINCULO_PISADO` | El importe trasladado es correcto, pero las aplicaciones quedaron vinculadas a otro traslado (posterior, del mismo anticipo, o de otro anticipo), porque el proceso marcaba todas las aplicaciones del anticipo al procesar una parte. |
| `ORIGEN_SP_ANTERIOR` | Traslados del proceso anterior (concepto `FACTURA:`, ene–mar 2026), uno por factura, sin aplicaciones vinculadas y, en 11 casos, sin anticipo asociado. |
| `FALTANTE` | Aplicaciones marcadas como trasladadas sin un traslado vigente que las cubra. |
| `SIN_CLASIFICAR` | No encaja en las clases anteriores (se explica en el detalle). |

## Resumen por anticipo (diferencia aplicado − trasladado)

Antes de reversiones = criterio de la propuesta; vigente = descontando las reversiones.

| Anticipo | Proveedor | Clase | Dif. antes de reversiones | Dif. vigente | Observación |
|---|---|---|---:|---:|---|
| X-0000-00000081 | MUNICIPIO DE TEPIC NAYARIT | `ORIGEN_SP_ANTERIOR` | 31.748,66 | 31.748,66 | Cubierto por T-197 a T-201 (sin anticipo asociado), mismo importe. |
| A-P000-00000007 | INSTRUMENTACION Y CONTROL MARVIRJIM | `ORIGEN_SP_ANTERIOR` | 3.638,65 | 3.638,65 | Cubierto por T-203 a T-208 (sin anticipo asociado), mismo importe. |
| P-0000-00001663 (pago) | PRECIADO ECHEVARRIA MARTHA ELENA | `FALTANTE` | 8.514,00 | 8.514,00 | Aplicaciones vinculadas a T-424 (traslado de otro anticipo, X-420, revertido). |
| **Subtotal faltante** | | | **43.901,31** | **43.901,31** | 3 casos, igual a la propuesta. |
| X-0000-00000240 | MERCAFLASH | `DUPLICADO_DOBLE_PROCESO` | −20.064,52 | 0,00 | T-262 revertido (R-217). |
| X-0000-00000255 | EQUIPOS Y SOLUCIONES VP SA DE CV | `DUPLICADO_DOBLE_PROCESO` | −2.450,00 | 0,00 | T-263 revertido (R-216). |
| X-0000-00000364 | S. DE AGUA POT, DRENAJE Y ALCANTARILLADO DE PTO VTA | `DUPLICADO_DOBLE_PROCESO` | −3.995,00 | 0,00 | T-341 revertido (R-246). |
| X-0000-00000465 | AVELINO BAUTISTA JOSE ALEJANDRO | `DUPLICADO_DOBLE_PROCESO` | −4.408,00 | 0,00 | T-490 revertido (R-347). |
| X-0000-00000463 | HERNANDEZ CRUZ CIPRIANO | `DUPLICADO_DOBLE_PROCESO` | −11.600,00 | 0,00 | T-514 revertido (R-352). |
| X-0000-00000397 | IBARRA AMARILLAS MARTHA BEATRIZ | `DUPLICADO_REAPLICACION` | −9.976,00 | 0,00 | T-403 revertido (R-288). |
| X-0000-00000506 | CENTRO ALMACENES SAN LUIS SA DE CV | `DUPLICADO_REAPLICACION` | −14.269,00 | 0,00 | T-510 revertido (R-346). |
| X-0000-00000523 | MERCADO LIBRE | `DUPLICADO_REAPLICACION` | −2.690,91 | 0,00 | T-520 revertido (R-386). |
| **Subtotal de más (propuesta)** | | | **−69.453,43** | **0,00** | 8 anticipos, igual a la propuesta. |
| X-0000-00000522 | MERCADO LIBRE | `DUPLICADO_REAPLICACION` | −2.391,92 | 0,00 | Fuera de la cifra original. T-526 revertido (R-387); la factura 3801 hoy está aplicada al anticipo X-524. |
| X-0000-00000493 | SOLUCIONCP IDEAS EMPRESARIALES SAPI DE CV | `SIN_CLASIFICAR` | −3.990,00 | 0,00 | Fuera de la cifra original. El anticipo se revirtió (R-349, 23/09) y después se trasladó (T-511, 30/09); T-511 revertido (R-348). Sin aplicaciones vigentes. |
| X-0000-00000420 | PRECIADO ECHEVARRIA MARTHA ELENA | `FALTANTE` (contracara) | −8.514,00 | 0,00 | Fuera de la cifra original. Su traslado T-424 (revertido, R-320) es el que tiene vinculadas las aplicaciones del pago P-1663. |

**Control:** faltante 35.387,31 (`ORIGEN_SP_ANTERIOR`) + 8.514,00 (`FALTANTE`) = 43.901,31 ✓ ·
de más 42.517,52 (`DUPLICADO_DOBLE_PROCESO`) + 26.935,91 (`DUPLICADO_REAPLICACION`) = 69.453,43 ✓.

Los anticipos con `VINCULO_PISADO` no tienen diferencia de importes (aplicado = trasladado vigente);
solo el vínculo de las aplicaciones apunta a otro traslado.

## Resumen por clase y por mes del traslado

"Importe en discusión" = importe que contabilidad tiene que decidir cómo tratar (traslado duplicado,
traslado sin anticipo asociado o aplicación sin traslado). En `VINCULO_PISADO` es 0: el importe está
bien, solo el vínculo.

| Clase | Mes | Traslados | Importe en discusión | Ya revertido |
|---|---|---:|---:|---:|
| `DUPLICADO_DOBLE_PROCESO` | abr-2026 | 4 | 22.514,52 | 22.514,52 |
| | jun-2026 | 2 | 3.995,00 | 3.995,00 |
| | sep-2026 | 4 | 16.008,00 | 16.008,00 |
| | **Total** | **10** | **42.517,52** | **42.517,52** |
| `DUPLICADO_REAPLICACION` | jul-2026 | 1 | 9.976,00 | 9.976,00 |
| | ago-2026 | 1 | 0,00 | — |
| | sep-2026 | 1 | 14.269,00 | 14.269,00 |
| | oct-2026 | 4 | 5.082,83 | 5.082,83 |
| | **Total** | **7** | **29.327,83** | **29.327,83** |
| `VINCULO_PISADO` | abr-2026 | 3 | 0,00 | — |
| | may-2026 | 1 | 0,00 | — |
| | jun-2026 | 3 | 0,00 | — |
| | jul-2026 | 6 | 0,00 | — |
| | ago-2026 | 1 | 0,00 | — |
| | sep-2026 | 3 | 0,00 | — |
| | oct-2026 | 1 | 0,00 | — |
| | nov-2026 | 2 | 0,00 | — |
| | **Total** | **20** | **0,00** | — |
| `ORIGEN_SP_ANTERIOR` | ene-2026 | 8 | 3.638,65 | — |
| | feb-2026 | 8 | 31.748,66 | — |
| | mar-2026 | 1 | 0,00 | — |
| | **Total** | **17** | **35.387,31** | — |
| `FALTANTE` | ago-2026 | 1 | 8.514,00 | — |
| `SIN_CLASIFICAR` | sep-2026 | 1 | 3.990,00 | 3.990,00 |
| **Total** | | **56** | | |

## Detalle por traslado

Cada traslado aparece una sola vez. Fechas dd/mm/aaaa. "Vinculadas" = importe de las aplicaciones que
hoy apuntan a ese traslado.

### `DUPLICADO_DOBLE_PROCESO`

| Traslado | Fecha | Importe | Anticipo | Proveedor | Factura(s) | Vinculadas | Estado | En discusión |
|---|---|---:|---|---|---|---:|---|---:|
| T-0000-00000260 | 30/04/2026 | 20.064,52 | X-0000-00000240 | MERCAFLASH | 00007425 | 0,00 | Vigente | 0,00 |
| T-0000-00000262 | 30/04/2026 | 20.064,52 | X-0000-00000240 | MERCAFLASH | 00007425 | 20.064,52 | Revertido R-0001-00000217 | 20.064,52 |
| T-0000-00000261 | 30/04/2026 | 2.450,00 | X-0000-00000255 | EQUIPOS Y SOLUCIONES VP SA DE CV | 00023319 | 0,00 | Vigente | 0,00 |
| T-0000-00000263 | 30/04/2026 | 2.450,00 | X-0000-00000255 | EQUIPOS Y SOLUCIONES VP SA DE CV | 00023319 | 2.450,00 | Revertido R-0001-00000216 | 2.450,00 |
| T-0000-00000340 | 17/06/2026 | 3.995,00 | X-0000-00000364 | S. DE AGUA POT, DRENAJE Y ALCANTARILLADO DE PTO VTA | 00644838 | 0,00 | Vigente | 0,00 |
| T-0000-00000341 | 17/06/2026 | 3.995,00 | X-0000-00000364 | S. DE AGUA POT, DRENAJE Y ALCANTARILLADO DE PTO VTA | 00644838 | 3.995,00 | Revertido R-0001-00000246 | 3.995,00 |
| T-0000-00000489 | 30/09/2026 | 4.408,00 | X-0000-00000465 | AVELINO BAUTISTA JOSE ALEJANDRO | 0000910D | 0,00 | Vigente | 0,00 |
| T-0000-00000490 | 30/09/2026 | 4.408,00 | X-0000-00000465 | AVELINO BAUTISTA JOSE ALEJANDRO | 0000910D | 4.408,00 | Revertido R-0001-00000347 | 4.408,00 |
| T-0000-00000514 | 30/09/2026 | 11.600,00 | X-0000-00000463 | HERNANDEZ CRUZ CIPRIANO | 00000041 | 0,00 | Revertido R-0001-00000352 | 11.600,00 |
| T-0000-00000518 | 30/09/2026 | 11.600,00 | X-0000-00000463 | HERNANDEZ CRUZ CIPRIANO | 00000041 | 11.600,00 | Vigente | 0,00 |

Para revisar: en 4 de los 5 pares (T-262, T-263, T-341, T-490) se revirtió el traslado que tiene las
aplicaciones vinculadas, y quedó vigente el que no tiene ninguna. El importe neto está bien, pero las
aplicaciones apuntan a un traslado revertido.

### `DUPLICADO_REAPLICACION`

| Traslado | Fecha | Importe | Anticipo | Proveedor | Factura(s) | Vinculadas | Estado | En discusión |
|---|---|---:|---|---|---|---:|---|---:|
| T-0000-00000403 | 31/07/2026 | 9.976,00 | X-0000-00000397 | IBARRA AMARILLAS MARTHA BEATRIZ | 00000030 | 0,00 | Revertido R-0001-00000288 | 9.976,00 |
| T-0000-00000422 | 31/08/2026 | 9.976,00 | X-0000-00000397 | IBARRA AMARILLAS MARTHA BEATRIZ | 00000033 | 9.976,00 | Vigente | 0,00 |
| T-0000-00000510 | 30/09/2026 | 14.269,00 | X-0000-00000506 | CENTRO ALMACENES SAN LUIS SA DE CV | 00004255 | 0,00 | Revertido R-0001-00000346 | 14.269,00 |
| T-0000-00000557 | 31/10/2026 | 14.269,00 | X-0000-00000506 | CENTRO ALMACENES SAN LUIS SA DE CV | 00004255 | 14.269,00 | Vigente | 0,00 |
| T-0000-00000520 | 29/10/2026 | 2.690,91 | X-0000-00000523 | MERCADO LIBRE | 00011494 | 0,00 | Revertido R-0001-00000386 | 2.690,91 |
| T-0000-00000551 | 31/10/2026 | 2.690,91 | X-0000-00000523 | MERCADO LIBRE | 00011494 | 2.690,91 | Vigente | 0,00 |
| T-0000-00000526 | 31/10/2026 | 2.391,92 | X-0000-00000522 | MERCADO LIBRE | 00003801 | 0,00 | Revertido R-0001-00000387 | 2.391,92 |

En X-397 la factura original (00000030) se reemplazó por la 00000033 en la reaplicación. En X-522 la
factura 00003801 se reaplicó al anticipo X-0000-00000524 ($2.950,00, trasladada en otro comprobante).

### `VINCULO_PISADO`

Agrupado por anticipo: el traslado que perdió sus aplicaciones y el que se las quedó.

| Traslado | Fecha | Importe | Anticipo | Proveedor | Factura(s) | Vinculadas | Estado | En discusión |
|---|---|---:|---|---|---|---:|---|---:|
| T-0000-00000457 | 31/08/2026 | 2.340,00 | A-P000-00000002 | CABLEVISION RED SA DE CV | 00745220, 00047355 | 0,00 | Vigente | 0,00 |
| T-0000-00000462 | 08/09/2026 | 359,99 | A-P000-00000002 | CABLEVISION RED SA DE CV | FBI49176 | 0,00 | Vigente | 0,00 |
| T-0000-00000465 | 22/09/2026 | 106,74 | A-P000-00000002 | CABLEVISION RED SA DE CV | 00000A81 (concepto) | 2.806,73 | Vigente | 0,00 |
| T-0000-00000416 | 31/07/2026 | 0,01 | X-0000-00000078 | MUNICIPIO DE TEPIC NAYARIT | 10000000 | 4.192,41 | Vigente | 0,00 |
| T-0000-00000417 | 31/07/2026 | 0,01 | X-0000-00000079 | MUNICIPIO DE TEPIC NAYARIT | 10000000 | 20.769,73 | Vigente | 0,00 |
| T-0000-00000418 | 31/07/2026 | 0,07 | X-0000-00000081 | MUNICIPIO DE TEPIC NAYARIT | 10000000 | 38.440,47 | Vigente | 0,00 |
| T-0000-00000468 | 22/09/2026 | 2.248,26 | A-P000-00000007 | INSTRUMENTACION Y CONTROL MARVIRJIM | 00000001, 00000A80, 00000A81 | 6.111,91 | Vigente | 0,00 |
| T-0000-00000362 | 30/06/2026 | 62,77 | X-0000-00000184 | MERCADO LIBRE | 00009488 | 0,00 | Vigente | 0,00 |
| T-0000-00000548 | 31/10/2026 | 61,88 | X-0000-00000184 | MERCADO LIBRE | 000095AA | 124,65 | Vigente | 0,00 |
| T-0000-00000419 | 31/07/2026 | 0,01 | X-0000-00000195 | ALFOMBRAS AVENUE SA DE CV | 10000001 | 21.869,50 | Vigente | 0,00 |
| T-0000-00000236 | 28/04/2026 | 82.873,06 | X-0000-00000225 | LASERTIN S DE RL DE CV | 00015841 | 0,00 | Vigente | 0,00 |
| T-0000-00000420 | 31/07/2026 | 0,01 | X-0000-00000225 | LASERTIN S DE RL DE CV | 10000002 | 82.873,07 | Vigente | 0,00 |
| T-0000-00000211 | 17/04/2026 | 3.024,22 | X-0000-00000232 | MERCADO LIBRE | 00005781, 00005782 | 0,00 | Vigente | 0,00 |
| T-0000-00000230 | 25/04/2026 | 395,95 | X-0000-00000232 | MERCADO LIBRE | 00002526, 00000473 | 3.420,17 | Vigente | 0,00 |
| T-0000-00000274 | 30/05/2026 | 7.372,62 | X-0000-00000273 | VIRGEN RAMOS KARINA YANET | 00129064 | 0,00 | Vigente | 0,00 |
| T-0000-00000421 | 31/07/2026 | 0,01 | X-0000-00000273 | VIRGEN RAMOS KARINA YANET | 10000003 | 7.372,63 | Vigente | 0,00 |
| T-0000-00000336 | 17/06/2026 | 2.286,00 | X-0000-00000343 | MERCADO LIBRE | 00005312 | 0,00 | Vigente | 0,00 |
| T-0000-00000352 | 30/06/2026 | 725,17 | X-0000-00000343 | MERCADO LIBRE | 0000FE9A | 3.011,17 | Vigente | 0,00 |
| T-0000-00000580 | 30/11/2026 | 3.011,93 | X-0000-00000592 | DEREMATE.COM DE MEXICO | 17045612 | 0,00 | Vigente | 0,00 |
| T-0000-00000582 | 30/11/2026 | 2.746,07 | X-0000-00000592 | DEREMATE.COM DE MEXICO | 19831101 | 5.758,00 | Vigente | 0,00 |

Los traslados T-416 a T-421 (31/07/2026, $0,01–$0,07) son traslados de ajuste cuyas aplicaciones
anteriores (feb–may) quedaron vinculadas a ellos; el traslado original de esas aplicaciones es el de
la clase `ORIGEN_SP_ANTERIOR` (X-078, X-079, X-081, X-195) o el de esta tabla (X-225, X-273).
X-0000-00000592 es el caso que originó la tarea (dos facturas el mismo día procesadas por separado).

### `ORIGEN_SP_ANTERIOR`

| Traslado | Fecha | Importe | Anticipo | Proveedor | Factura | Vinculadas | Estado | En discusión |
|---|---|---:|---|---|---|---:|---|---:|
| T-0000-00000013 | 27/01/2026 | 2.912,40 | (sin asociar) | SERVICIO POSTAL MEXICANO | F-0000-00000041 | 0,00 | Revertido R-0001-00000018 | 0,00 |
| T-0000-00000203 | 31/01/2026 | 900,00 | (sin asociar; corresponde a A-P000-00000007) | INSTRUMENTACION Y CONTROL MARVIRJIM | 0-0000-842C0922 | 0,00 | Vigente | 900,00 |
| T-0000-00000204 | 31/01/2026 | 1.178,65 | (sin asociar; A-P000-00000007) | INSTRUMENTACION Y CONTROL MARVIRJIM | 0-0000-00B24988 | 0,00 | Vigente | 1.178,65 |
| T-0000-00000205 | 31/01/2026 | 1.273,00 | (sin asociar; A-P000-00000007) | INSTRUMENTACION Y CONTROL MARVIRJIM | 0-0000-000A5697 | 0,00 | Vigente | 1.273,00 |
| T-0000-00000206 | 31/01/2026 | 96,00 | (sin asociar; A-P000-00000007) | INSTRUMENTACION Y CONTROL MARVIRJIM | 0-0000-0BB23497 | 0,00 | Vigente | 96,00 |
| T-0000-00000207 | 31/01/2026 | 96,00 | (sin asociar; A-P000-00000007) | INSTRUMENTACION Y CONTROL MARVIRJIM | 0-0000-0BB23498 | 0,00 | Vigente | 96,00 |
| T-0000-00000208 | 31/01/2026 | 95,00 | (sin asociar; A-P000-00000007) | INSTRUMENTACION Y CONTROL MARVIRJIM | 0-00KC-HU632089 | 0,00 | Vigente | 95,00 |
| T-0000-00000209 | 31/01/2026 | 225,00 | A-P000-00000007 | INSTRUMENTACION Y CONTROL MARVIRJIM | 0-00KC-HU636525 | 0,00 | Vigente | 0,00 |
| T-0000-00000197 | 09/02/2026 | 4.320,92 | (sin asociar; corresponde a X-0000-00000081) | MUNICIPIO DE TEPIC NAYARIT | 0-0000-00001189 | 0,00 | Vigente | 4.320,92 |
| T-0000-00000198 | 09/02/2026 | 3.153,66 | (sin asociar; X-0000-00000081) | MUNICIPIO DE TEPIC NAYARIT | 0-0000-00001190 | 0,00 | Vigente | 3.153,66 |
| T-0000-00000199 | 09/02/2026 | 12.317,25 | (sin asociar; X-0000-00000081) | MUNICIPIO DE TEPIC NAYARIT | 0-0000-00001186 | 0,00 | Vigente | 12.317,25 |
| T-0000-00000200 | 09/02/2026 | 3.427,60 | (sin asociar; X-0000-00000081) | MUNICIPIO DE TEPIC NAYARIT | 0-0000-00001187 | 0,00 | Vigente | 3.427,60 |
| T-0000-00000201 | 09/02/2026 | 8.529,23 | (sin asociar; X-0000-00000081) | MUNICIPIO DE TEPIC NAYARIT | 0-0000-00001188 | 0,00 | Vigente | 8.529,23 |
| T-0000-00000202 | 09/02/2026 | 6.691,74 | X-0000-00000081 | MUNICIPIO DE TEPIC NAYARIT | 0-0000-00001191 | 0,00 | Vigente | 0,00 |
| T-0000-00000042 | 09/02/2026 | 4.192,40 | X-0000-00000078 | MUNICIPIO DE TEPIC NAYARIT | 0-0000-00001194 | 0,00 | Vigente | 0,00 |
| T-0000-00000044 | 09/02/2026 | 20.769,72 | X-0000-00000079 | MUNICIPIO DE TEPIC NAYARIT | 0-0000-00001195 | 0,00 | Vigente | 0,00 |
| T-0000-00000100 | 31/03/2026 | 21.869,49 | X-0000-00000195 | ALFOMBRAS AVENUE SA DE CV | 0-0000-00049218 | 0,00 | Vigente | 0,00 |

Los traslados "sin asociar" se atribuyen al anticipo por proveedor, factura y fecha de aplicación (la
factura del concepto coincide con una aplicación de ese anticipo, por el mismo importe). En la base no
tienen el anticipo cargado, por eso el anticipo figura con faltante.

### `FALTANTE`

| Traslado | Fecha | Importe | Anticipo del traslado | Proveedor | Factura(s) | Vinculadas | Estado | En discusión |
|---|---|---:|---|---|---|---:|---|---:|
| T-0000-00000424 | 06/08/2026 | 8.514,00 | X-0000-00000420 | PRECIADO ECHEVARRIA MARTHA ELENA | 00001539, 00001543 | 8.514,00 (del pago P-0000-00001663) | Revertido R-0001-00000320 | 8.514,00 |

Las facturas 00001539 ($4.230,00) y 00001543 ($4.284,00) hoy están aplicadas al pago
P-0000-00001663 (06/08/2026), no al anticipo X-420, que quedó sin aplicaciones. Las aplicaciones del
pago figuran como trasladadas con T-424, que es de otro anticipo y está revertido: el pago no tiene
traslado vigente por $8.514,00.

### `SIN_CLASIFICAR`

| Traslado | Fecha | Importe | Anticipo | Proveedor | Factura(s) | Vinculadas | Estado | En discusión |
|---|---|---:|---|---|---|---:|---|---:|
| T-0000-00000511 | 30/09/2026 | 3.990,00 | X-0000-00000493 | SOLUCIONCP IDEAS EMPRESARIALES SAPI DE CV | 00000442 | 0,00 | Revertido R-0001-00000348 | 3.990,00 |

El anticipo X-493 fue revertido (R-0001-00000349, 23/09/2026) antes de generarse el traslado
(30/09/2026). No hay aplicaciones vigentes de la factura 00000442. No es un duplicado ni una
reaplicación; queda para que contabilidad confirme que la reversión R-348 lo deja saldado.

## Control

- 56 traslados, cada uno en una sola clase (10 + 7 + 20 + 17 + 1 + 1).
- Faltante: 35.387,31 + 8.514,00 = **43.901,31** (3 casos), igual a la propuesta.
- De más: 42.517,52 + 26.935,91 = **69.453,43** (8 anticipos), igual a la propuesta; todo revertido.
- Fuera de la cifra original, revertidos: 2.391,92 (`DUPLICADO_REAPLICACION`), 3.990,00
  (`SIN_CLASIFICAR`) y 8.514,00 (contracara del `FALTANTE`).

## Anexo: consultas usadas (solo lectura, tepic-prod)

**1. Diferencia por anticipo, descontando reversiones**

```sql
SELECT COALESCE(A.ANT, T.ANT) ANT, COALESCE(A.APL_MARCADO,0) APL_MARCADO, COALESCE(A.APL_LIBRE,0) APL_LIBRE,
       COALESCE(T.TRAS,0) TRAS_VIG, COALESCE(T.N,0) N_VIG, COALESCE(T.TRAS_REV,0) TRAS_REV,
       COALESCE(A.APL_MARCADO,0) - COALESCE(T.TRAS,0) DIF
FROM (SELECT CC.COD_MOVIMIENTO_FONDO ANT,
        SUM(IIF(CC.COD_MOVIMIENTO_TRAS_ANT IS NOT NULL, CC.MONTO_PAGADO, 0)) APL_MARCADO,
        SUM(IIF(CC.COD_MOVIMIENTO_TRAS_ANT IS NULL, CC.MONTO_PAGADO, 0)) APL_LIBRE
      FROM CUOTAS_PROVEEDORES CC
      WHERE COALESCE(CC.ANULADO,0) = 0 AND CC.COD_MOVIMIENTO_FONDO IS NOT NULL
      GROUP BY 1
      HAVING SUM(IIF(CC.COD_MOVIMIENTO_TRAS_ANT IS NOT NULL, 1, 0)) > 0) A
FULL JOIN (SELECT M.COD_MOVIMIENTO_FONDO_ASOC ANT,
        SUM(IIF(R.COD_MOVIMIENTO_FONDO IS NULL, M.TOTAL, 0)) TRAS,
        SUM(IIF(R.COD_MOVIMIENTO_FONDO IS NULL, 1, 0)) N,
        SUM(IIF(R.COD_MOVIMIENTO_FONDO IS NULL, 0, M.TOTAL)) TRAS_REV
      FROM MOVIMIENTOS_FONDOS M
      LEFT JOIN MOVIMIENTOS_FONDOS R ON R.COD_TIPO_COMPROBANTE = 10628 AND R.ANULADO = 0
        AND R.CONCEPTO = 'REV - ' || TRIM(M.NRO_COMPROBANTE)
        AND R.COD_PROVEEDOR = M.COD_PROVEEDOR AND R.TOTAL = M.TOTAL
      WHERE M.COD_TIPO_COMPROBANTE = 10884 AND M.ANULADO = 0 AND M.COD_MOVIMIENTO_FONDO_ASOC IS NOT NULL
      GROUP BY 1) T ON T.ANT = A.ANT
WHERE ABS(COALESCE(A.APL_MARCADO,0) - COALESCE(T.TRAS,0)) > 0.01 OR COALESCE(T.TRAS_REV,0) <> 0
ORDER BY 7
```

Sin la columna de reversiones (`LEFT JOIN ... R` y filtro `R.COD_MOVIMIENTO_FONDO IS NULL`) da las
cifras de la propuesta.

**2. Traslados sin aplicaciones vinculadas**

```sql
SELECT M.COD_MOVIMIENTO_FONDO, TRIM(M.NRO_COMPROBANTE), M.FECHA, M.TOTAL, M.COD_MOVIMIENTO_FONDO_ASOC,
       TRIM(M.CONCEPTO), M.COD_PROVEEDOR, M.FECHA_HORA_CARGA
FROM MOVIMIENTOS_FONDOS M
LEFT JOIN (SELECT CC.COD_MOVIMIENTO_TRAS_ANT TR, COUNT(*) N FROM CUOTAS_PROVEEDORES CC
           WHERE CC.COD_MOVIMIENTO_TRAS_ANT IS NOT NULL GROUP BY 1) L ON L.TR = M.COD_MOVIMIENTO_FONDO
WHERE M.COD_TIPO_COMPROBANTE = 10884 AND M.ANULADO = 0 AND L.N IS NULL
ORDER BY M.COD_MOVIMIENTO_FONDO_ASOC, M.COD_MOVIMIENTO_FONDO
```

**3. Traslados con aplicaciones que no cuadran (importe, otro anticipo o revertido)**

```sql
SELECT M.COD_MOVIMIENTO_FONDO, TRIM(M.NRO_COMPROBANTE), M.FECHA, M.TOTAL, M.COD_MOVIMIENTO_FONDO_ASOC,
       L.N, L.MONTO, L.N_OTRO_ANT, L.FMIN, L.FMAX, IIF(R.COD_MOVIMIENTO_FONDO IS NULL, 0, 1) REVERTIDO
FROM MOVIMIENTOS_FONDOS M
INNER JOIN (SELECT CC.COD_MOVIMIENTO_TRAS_ANT TR, COUNT(*) N, SUM(CC.MONTO_PAGADO) MONTO,
              MIN(CC.FECHA_PAGO) FMIN, MAX(CC.FECHA_PAGO) FMAX,
              SUM(IIF(CC.COD_MOVIMIENTO_FONDO <> TM.COD_MOVIMIENTO_FONDO_ASOC, 1, 0)) N_OTRO_ANT
            FROM CUOTAS_PROVEEDORES CC
            INNER JOIN MOVIMIENTOS_FONDOS TM ON TM.COD_MOVIMIENTO_FONDO = CC.COD_MOVIMIENTO_TRAS_ANT
            WHERE COALESCE(CC.ANULADO,0) = 0 GROUP BY 1) L ON L.TR = M.COD_MOVIMIENTO_FONDO
LEFT JOIN MOVIMIENTOS_FONDOS R ON R.COD_TIPO_COMPROBANTE = 10628 AND R.ANULADO = 0
  AND R.CONCEPTO = 'REV - ' || TRIM(M.NRO_COMPROBANTE)
  AND R.COD_PROVEEDOR = M.COD_PROVEEDOR AND R.TOTAL = M.TOTAL
WHERE M.COD_TIPO_COMPROBANTE = 10884
AND (ABS(L.MONTO - M.TOTAL) > 0.01 OR L.N_OTRO_ANT > 0 OR R.COD_MOVIMIENTO_FONDO IS NOT NULL)
ORDER BY 1
```

**4. Reversiones de traslados**

```sql
SELECT M.COD_MOVIMIENTO_FONDO, TRIM(M.NRO_COMPROBANTE), M.TOTAL, M.COD_MOVIMIENTO_FONDO_ASOC,
       R.COD_MOVIMIENTO_FONDO, TRIM(R.NRO_COMPROBANTE), R.FECHA, R.TOTAL, R.COD_PROVEEDOR, M.COD_PROVEEDOR
FROM MOVIMIENTOS_FONDOS R
INNER JOIN MOVIMIENTOS_FONDOS M ON M.COD_TIPO_COMPROBANTE = 10884
  AND R.CONCEPTO = 'REV - ' || TRIM(M.NRO_COMPROBANTE)
WHERE R.COD_TIPO_COMPROBANTE = 10628 AND R.CONCEPTO STARTING WITH 'REV - T-0000-' AND R.ANULADO = 0
ORDER BY 1
```

Solo cuentan como reversión las filas con mismo proveedor y mismo importe: el resto son reversiones de
otros traslados con la misma numeración `T-0000-…` (otro tipo de comprobante).

**5. Detalle por traslado (anticipo, proveedor, cuentas)**

```sql
SELECT M.COD_MOVIMIENTO_FONDO, TRIM(M.NRO_COMPROBANTE), M.FECHA, M.TOTAL, M.COD_MOVIMIENTO_FONDO_ASOC,
       TRIM(A.NRO_COMPROBANTE) NRO_ANT, TRIM(P.RAZON_SOCIAL),
       (SELECT LIST(TRIM(CU.DESCRIPCION)) FROM DET_MOVIMIENTOS_FONDOS D
          INNER JOIN CUENTAS_FONDOS CF ON CF.COD_CUENTA = D.COD_CUENTA
          INNER JOIN CUENTAS CU ON CU.COD_CUENTA = CF.COD_CUENTA_CONTABLE
        WHERE D.COD_MOVIMIENTO_FONDO = M.COD_MOVIMIENTO_FONDO AND D.DEBE > 0) CTA_DEBE,
       (SELECT LIST(TRIM(CU.DESCRIPCION)) FROM DET_MOVIMIENTOS_FONDOS D
          INNER JOIN CUENTAS_FONDOS CF ON CF.COD_CUENTA = D.COD_CUENTA
          INNER JOIN CUENTAS CU ON CU.COD_CUENTA = CF.COD_CUENTA_CONTABLE
        WHERE D.COD_MOVIMIENTO_FONDO = M.COD_MOVIMIENTO_FONDO AND D.HABER > 0) CTA_HABER
FROM MOVIMIENTOS_FONDOS M
LEFT JOIN MOVIMIENTOS_FONDOS A ON A.COD_MOVIMIENTO_FONDO = M.COD_MOVIMIENTO_FONDO_ASOC
LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = M.COD_PROVEEDOR
WHERE M.COD_MOVIMIENTO_FONDO IN (/* los 56 traslados del detalle */)
```

**6. Aplicaciones de los anticipos del listado**

```sql
SELECT CC.COD_MOVIMIENTO_FONDO, CC.COD_CREDITO_PROVEEDOR, CC.CUOTA, CC.PAGO, CC.FECHA_PAGO, CC.MONTO_PAGADO,
       CC.ANULADO, CC.COD_MOVIMIENTO_TRAS_ANT, TM.FECHA, TM.TOTAL, TRIM(TM.NRO_COMPROBANTE),
       TM.COD_MOVIMIENTO_FONDO_ASOC, TRIM(CP.NRO_COMPROBANTE)
FROM CUOTAS_PROVEEDORES CC
LEFT JOIN MOVIMIENTOS_FONDOS TM ON TM.COD_MOVIMIENTO_FONDO = CC.COD_MOVIMIENTO_TRAS_ANT
LEFT JOIN COMPROBANTES_PROVEEDORES CP ON CP.COD_CREDITO_PROVEEDOR = CC.COD_CREDITO_PROVEEDOR
WHERE CC.COD_MOVIMIENTO_FONDO IN (/* anticipos del listado */)
ORDER BY 1, CC.FECHA_PAGO
```
