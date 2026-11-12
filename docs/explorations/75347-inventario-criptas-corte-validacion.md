# Validación de ticket #75347 — Error en reporte de Inventario de criptas por jardines

**Veredicto:** Pedido bien planteado (con una decisión interna pendiente sobre el criterio de "libres")

Cliente: DESARROLLO URBANO DE TEPIC (contacto Mireya Córdova). Formulario `111741673-inventario_jardines`,
reporte `reporteInventarioCriptasJardines`, SP `PROC_GET_INVENTARIO_MANZANA(P_COD_MANZANA, P_FECHA_CORTE)`.

## Pedido literal
> Se generó el reporte con fecha al 31 de octubre, se puede observar que el jardín Eternidad tiene una
> capacidad total de 1349 y en libres para la venta me muestra 1346, debería de mostrar 1349 ya que al
> 31 de octubre no se habia vendido nada, esas 3 criptas que no muestra se refiere a 1 ingresada en
> noviembre y 2 capturadas en noviembre pero no están ingresadas; entonces al corte debe de mostrar como
> estaba esa información sin afectar en el reporte movimientos de fechas futuras.

## Descomposición

| Elemento | Contenido |
|---|---|
| Pedido literal | Que "libres para la venta" al 31/10 muestre 1349 y no 1346. |
| Solución implícita | Ninguna: reporta un problema, no impone una solución. |
| Objetivo / necesidad | Ver el inventario del jardín **tal como estaba a la fecha de corte** (foto histórica), sin que lo afecten ventas o capturas posteriores. |
| Contexto y motivo | Jardín Eternidad, nuevo: primeras ventas en noviembre. Corte al 31/10, reporte generado el 07/11. |
| Reglas citadas | "al corte debe de mostrar como estaba esa información sin afectar movimientos de fechas futuras". |
| Apertura | No. |

## Señales de alerta
- **Reporta un error que puede ser otra interpretación**: descartada. Se verificó el cálculo y el reclamo
  es correcto: el reporte tiene un parámetro de fecha de corte y la columna "libres" lo ignora.
- **Cambio de comportamiento para todos**: el SP de Tepic ya fue modificado antes (comentario "mismo
  criterio que LIST_CONSULTA_PARCELAS, no por resta aritmética"). Volver a una cuenta por fecha puede
  reabrir el problema que motivó ese cambio. No hay change ni nota en el repo que lo explique.

## Verificación en el sistema
Base `tepic-or-test` (copia de Tepic, más actualizada que la del cliente al 07/11):

- `PROC_GET_INVENTARIO_MANZANA(NULL, '2026-10-31')` para ETERNIDAD (COD_MANZANA 1000602): capacidad 1349,
  vendidas 0, **libres 1338** (en la copia hay 11 criptas no disponibles; el cliente vio 3 el día que lo
  generó → la diferencia crece cada día que se vende).
- Las 11 no disponibles hoy: 10 en estado PROPIEDAD VENDIDA con contrato entre el 06/11 y el 11/11
  (ninguno con fecha ≤ 31/10) y 1 RESERVADA VENTA sin contrato.
- **Causa**: en la versión de Tepic, `VENDIDAS_TOTAL` se filtra por `C.FECHA <= P_FECHA_CORTE` y baja
  posterior, pero `LIBRES_TOTAL` y `LIBRES_CONSTRUIDAS` se cuentan por el **estado actual** de la parcela
  (`ESTADOS_PARCELA.DISPONIBLE_VENTA = 1`), sin fecha. Por eso capacidad − vendidas ≠ libres y el
  reporte mezcla dos momentos.
- La versión de DESARROLLO del SP es distinta: calcula `LIBRES_TOTAL = CAPACIDAD_TOTAL - VENDIDAS_TOTAL`
  (respeta el corte). La de Tepic es una variante de cliente.
- `HIST_ESTADOS_PARCELAS` existe pero es escaso (311 filas en toda la base, ninguna de Eternidad): no
  sirve para reconstruir el estado de cada parcela a una fecha.
- `CAPACIDAD_TOTAL` y `CONSTRUIDAS_TOTAL` no muestran problema en este caso.

Sin verificar: el motivo del cambio al criterio por estado (qué casos daban mal con la resta: ¿reservas,
inhabilitadas, ventas sin contrato o sin `IMPORTE_PARCELA`?) y la base productiva del cliente.

### Análisis del SP en tepic-or-test (2026-11-12)

**Por qué se pasó "libres" a contar por estado.** Con corte a hoy, `capacidad − vendidas` y el conteo por
estado difieren mucho en algunos jardines: ROBLE +157, TULIPAN +138, JAZMIN +133, ALCATRAZ +19, y
negativos chicos en GALILEA (−7), JORDAN (−2) y NOGAL (−1). Las criptas no disponibles **sin contrato
vigente** explican la diferencia (toda la base):

| Estado | Permanente | Sin contrato vigente | Con contrato vigente |
|---|---|---|---|
| LIBRE (disponible) | 1 | 2276 | **15** (inconsistencia: libre con contrato) |
| PROPIEDAD VENDIDA | 1 | 3 | 16729 |
| PROPIEDAD OCUPADA | 1 | 196 | 11700 |
| VENDEIDA A VERIFICAR MIG | 1 | 252 | 0 |
| JURIDICO-OCUPADA | 1 | 11 | 0 |
| RESERVAS ESPECIALES | 1 | 4 | 0 |
| RESERVADA VENTA (3 días) | **0** | 5 | 0 |

Es decir, hay unas 470 criptas que no están a la venta (migradas sin contrato, ocupadas sin contrato,
jurídicas, reservas especiales) y que la resta contaba como libres. El cambio al estado actual fue
correcto para eso, pero perdió la fecha de corte. Volver a la resta pura reabre ese problema.

`LIST_CONSULTA_PARCELAS` (la consulta de parcelas que se usó de referencia) también trabaja solo con el
estado actual. Además, una cripta LIBRE con `BLOQUEADO = 1` y `PRE_CONTRATOS` sin posteo es un
precontrato: probablemente son las "capturadas pero no ingresadas" que menciona el cliente.

**Regla propuesta para "libres al corte"**: una cripta es libre al corte si
1. no tiene contrato vigente al corte (misma condición que `VENDIDAS_TOTAL`), **y**
2. su estado actual es disponible (`DISPONIBLE_VENTA = 1`), **o** es temporal (`PERMANENTE = 0`, reservas
   de 3 días), **o** tiene un contrato con `FECHA > corte` (el estado se lo dio una venta posterior).

Con esto se siguen excluyendo los estados permanentes no vendibles que no tienen contrato, y se ignoran
las ventas, reservas y capturas posteriores al corte. `LIBRES_CONSTRUIDAS` usa la misma condición más
la obra finalizada antes del corte.

Verificación de la regla, a mano con los datos de arriba (la consulta de validación que la aplicaba a
varios jardines a la vez fue rechazada por el filtro de seguridad de `firebird-clientes`; no se
reescribió para esquivarlo):
- ETERNIDAD al 31/10: las 10 vendidas tienen contrato del 06/11 al 11/11 (cumplen la condición 2c) y la
  reservada es temporal (2b) → **1349 libres**, lo que espera el cliente.
- Corte a hoy en los demás jardines: da el conteo actual por estado menos las 15 LIBRES con contrato
  vigente, que pasan a vendidas. Así capacidad = vendidas + libres + no disponibles, y se cuadra.

Fuera de alcance, pero conviene decidirlo: el reporte no muestra las criptas "no disponibles por otro
motivo" (ROBLE 157 hoy), así que capacidad − vendidas − libres no cierra a la vista del usuario. Se
podría agregar una columna. Las 15 LIBRES con contrato y las 3 VENDIDAS sin contrato son datos para que
revise soporte.

## Alternativas

| Alternativa | Resuelve | Riesgo | Afecta |
|---|---|---|---|
| Lo pedido tal cual: volver a `libres = capacidad − vendidas al corte` (como DESARROLLO) | Foto al corte coherente | Puede reabrir el problema que motivó el cambio por estado (parcelas no vendibles contadas como libres) | Todos los usuarios de Tepic del reporte |
| Sin desarrollo | — | No existe: el SP ignora el corte en "libres" | — |
| **Recomendada (confirmada por el análisis)**: la regla de "libres al corte" de arriba (sin contrato vigente al corte y [disponible, temporal o con contrato posterior al corte]) | Foto al corte y sigue excluyendo los ~470 no vendibles sin contrato | Un estado permanente no vendible asignado después del corte sin contrato (p. ej., ocupada o jurídica) igual se excluye: no hay historial para saberlo. Es marginal | Solo el SP de Tepic |

## Mensaje al cliente
No aplica (pedido bien planteado). Opcional, para acusar recibo:

> Hola Mireya, revisamos el reporte y tienen razón: la columna de libres para la venta está tomando la
> situación actual de cada cripta y no la que tenía a la fecha de corte, por eso en Eternidad aparecen
> como no disponibles criptas vendidas o capturadas en noviembre. Vamos a corregirlo para que todo el
> reporte refleje la situación a la fecha elegida. Les avisamos cuando esté disponible.

## Pendiente
- ~~(Desarrollo) Averiguar por qué se cambió "libres" al criterio por estado~~: resuelto. Excluía unas 470
  criptas no vendibles sin contrato (migradas, ocupadas, jurídicas, reservas especiales).
- (Desarrollo) Decidir si se agrega la columna "no disponibles por otro motivo" para que el reporte cuadre.
- (Soporte) Revisar las 15 criptas LIBRE con contrato vigente y las 3 VENDIDA sin contrato.
- ~~Confirmar que las "2 capturadas no ingresadas" son precontratos~~: confirmado el 2026-11-12. En
  Eternidad hay 11 `PRE_CONTRATOS`, todos capturados en noviembre. Los 10 posteados (06/11 a 11/11) son
  los contratos vendidos. El precontrato 147408, sin posteo, deja la cripta 1246518 en RESERVADA VENTA
  (estado 8, `PERMANENTE = 0`) con `BLOQUEADO = 0`. Cuando el cliente generó el reporte (07/11 17:36),
  el 147376 todavía no estaba posteado (se posteó a las 18:00): 1 ingresada (147359) + 2 capturadas
  reservadas = las 3 del reclamo. La regla recomendada trata las reservas temporales como libres al
  corte, que es lo que espera el cliente.
- ~~Decidir si la corrección queda solo en Tepic o se unifica con DESARROLLO~~: se unifica. El
  2026-11-12 el desarrollador copió la versión de Tepic producción a DESARROLLO; el change
  `rg-inventario-libres-fecha-corte` parte de ahí.
