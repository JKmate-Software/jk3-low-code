# Design

## Context

`PROC_PROCESAR_PAGOS_YF` (versión del script 18 de `ap-tarea-6768-nc-descuento-prorrateo-conceptos`, igual en
tepic-dev (DESARROLLO de la instancia TEPIC), tepic-test y tepic-prod) parte la cuota en el bloque `IF (:PAGO_PARCIAL = 1)`, antes de emitir la factura y la NC.
Por cada fila de `SEMI_PAGOS_MOSTRADOR` con `CANCELA < TOTAL` calcula:

| Rama | `GENERA_NOTA_CRED` | Hoy | Resultado con T = total, C = cancela, D = descuento |
|---|---|---|---|
| `CUOTAS_PERIODICAS` | 0 | `SALDO = T - D - C`; pago saldado `MONTO = C + D` | correcto |
| `CUOTAS_PERIODICAS` | 1 | `SALDO = T - C`; pago saldado `MONTO = C + D` | los dos pagos suman T + D |
| `CUOTAS` | 0 | `PROP_PAGO = C / (T - D)`; saldado = `MONTO * PROP`, nuevo = `MONTO * (1 - PROP)` | saldado = C + D·C/(T-D), y el descuento queda prorrateado |
| `CUOTAS` | 1 | `PROP_PAGO = C / T` | saldado = C, y la cuota no absorbe el descuento |

(T, C y D sin punitorio ni gastos, para simplificar.) El caso real de `CUOTAS` con 0 es la prueba 4.6 de 6768: crédito
131442, cuota 32, 534,56 → saldado 315,791 y pendiente 218,769, cuando lo esperado era 207,83.

Desde 6768 el descuento siempre baja la cuota:
- Cuota sin factura y `GENERA_NOTA_CRED = 0`: va en `DET_COMPROBANTES_DESCUENTOS` de la factura, y el pago saldado
  conserva `DESCUENTO`.
- Cuota facturada, o `DESCUENTO_EN_NC = 1`: va en la NC (`PROC_PROCESAR_PAGOS_YF_GENNC`). El pago saldado queda con
  `DESCUENTO = 0` y hay un pago aparte de la NC con el descuento.

En una cancelación total, la convención ya vigente (pruebas 4.1 a 4.4 de 6768) es que el pago saldado lleva el monto
completo de la cuota. Con pago parcial, lo coherente es que el saldado lleve `C + D` y el pendiente `T - C - D`.

## Goals / Non-Goals

**Goals:**
- Medir primero el comportamiento real de cada combinación (matriz de pruebas) para confirmar o descartar las filas
  de la tabla.
- Que el saldo pendiente sea `T - C - D` en las dos ramas y con cualquier `GENERA_NOTA_CRED`.
- No cambiar nada cuando D = 0.

**Non-Goals:**
- Corregir las cuotas que ya quedaron mal partidas en tepic-prod o en otras bases. Eso va en un change aparte, si
  hace falta: incluye analizar los datos y armar scripts de corrección por cliente.
- Tocar el reparto de la NC (`PRV_INS_DET_NC_DESC_PRORR`), el cálculo de punitorio y gastos del pago parcial, o la
  rama `DOCUMENTOS_FONDOS` (que no está implementada).
- Cambiar la detección de pago parcial (`PAGO_PARCIAL`) ni el JS del formulario.

## Decisions

1. **Una sola fórmula, sin ramas por `GENERA_NOTA_CRED`.**
   - `SALDO = CAPITAL + INTERES + GASTOS + PUNITORIO - DESCUENTO - CANCELA`.
   - `PROP_PAGO = (CANCELA - PUNITORIO - GASTOS + DESCUENTO) / (CAPITAL + INTERES)`.

   La distinción por `GENERA_NOTA_CRED` venía de cuando ese flag decidía si el descuento bajaba la cuota. Con 6768,
   donde vaya el descuento (factura o NC) no cambia cuánto baja la cuota. Alternativa descartada: condicionar por
   `DESCUENTO_EN_NC` o por factura existente. Agrega ramas para llegar al mismo número.

2. **Con D = 0 las dos fórmulas nuevas coinciden con las de antes**: las dos ramas viejas dan
   `(C - P - G) / (CAPITAL + INTERES)` y `SALDO = T - C`. No hay regresión para pagos parciales sin descuento.

3. **Probar antes y después en tepic-dev** (`JARDINESTEPICDEV`, DESARROLLO de la instancia TEPIC), desde la app web
   `http://192.168.70.19:7200`. Se eligió sobre tepic-test (donde corrió la prueba 4.6 de 6768) porque tepic-dev está
   más actualizada: tiene todo el circuito igual a tepic-prod, y tepic-test conserva `PRV_INS_DET_NC_DESC_PRORR`
   anterior a 6788. La matriz antes del cambio documenta el error. Si alguna combinación no da lo que predice la
   tabla, se para y se revisa la Decisión 1 con `jkmate-update` antes de aplicar.

4. **Partir del script 18 de 6768**, no de un `extract_ddl` nuevo: el hash de tepic-dev coincide con el de tepic-prod
   (verificado el 2026-11-17). El respaldo igual se extrae de tepic-dev al aplicar (task 2.1).

5. **Checkbox de NC: renombrar y ocultar, no intercambiar.** El control 11228 (`chkGeneraNotaCredito`, hoy
   "Generar nota de débito") es el único que el JS lee para `GENERA_NOTA_CRED` (`FORM_SCRIPTS.js`, líneas 2582 y
   2705). Pasa a "Generar nota de crédito" y conserva su ID, porque el JS lo usa. El control 11230
   (`CONTROL_FORM_11231`, "Generar nota de credito") queda con `ACTIVO = 0`. Alternativa descartada: intercambiar los
   títulos, que dejaría un "Generar nota de débito" sin ningún efecto.

## Risks / Trade-offs

- [Algún cliente dependía del comportamiento viejo con `GENERA_NOTA_CRED = 1` en periódicas] → Ese comportamiento
  hace que los pagos de la cuota sumen más que su total, así que no puede ser una regla de negocio válida. Igual,
  la prueba lo documenta antes de cambiarlo.
- [Los cajeros tildan hoy "Generar nota de débito" para obtener la NC] → Al renombrarlo cambia el texto que
  conocen. Se les avisa antes de llevar el cambio a tepic-prod.
- [Archivar este change antes que 6768 subiría las versiones al repositorio de migraciones en desorden] → Archivar
  después de 6768, o en la misma sesión y en orden.

## Migration Plan

1. Matriz de pruebas con la versión actual (tepic-dev).
2. Extraer el respaldo y aplicar el script en tepic-dev (`jkmate-apply`, con confirmación).
3. Corregir el checkbox de NC (`modificar_control` en 11228 y 11230), compilar y verificar.
4. Repetir la matriz en tepic-dev.
5. Rollback: reaplicar `rollback/pago-parcial-descuento-PROC_PROCESAR_PAGOS_YF-rollback.sql` (equivale al script 18
   de 6768).

## Open Questions

- Ninguna que bloquee. Si la matriz previa contradice la tabla de Context, se resuelve con el desarrollador antes de
  aplicar el script.
