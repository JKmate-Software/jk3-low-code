# Tarea #6768 — Recibos "Con Dif" en Generar facturas hijas (análisis de datos, tepic-prod)

Fecha: 2026-11-17. Base consultada: tepic-prod (solo `SELECT`).
Origen: `openspec/changes/archive/2026-11-17-ap-tarea-6768-pago-parcial-descuento` corrigió
`PROC_PROCESAR_PAGOS_YF` (pago parcial con descuento). Su design dejó como *Non-Goal* corregir las cuotas ya
partidas mal. Este análisis es la base de ese change aparte.

Estado de prod: `PROC_PROCESAR_PAGOS_YF` en tepic-prod tiene el mismo hash que en tepic-dev (versión corregida,
verificado el 2026-11-17 después de la actualización). No deberían generarse casos nuevos.

## Cómo marca "Con Dif" el formulario

`abm/generar_facturas_hijas` (proceso 111741444) lista con `LIST_FACTHIJAS_A_GENERAR`. Por cada recibo compara
`MOVIMIENTOS_FONDOS.TOTAL` contra:

    SUM(CUOTAS.TOTAL del movimiento, sin factura hija) + SUM(SALDOS_A_FAVOR.SALDO) + SUM(CUOTAS_PERIODICAS.TOTAL)
    + SUM(CUOTAS.TOTAL del movimiento con factura hija)

Si difiere en más de ±0,5, devuelve la fila como "Con Dif" sin `COD_MOVIMIENTO_FONDO`, y no se puede facturar.
El pago de la NC por descuento (`MONTO = 0`, `DESCUENTO = D`, `TOTAL = -D`) lleva el mismo
`COD_MOVIMIENTO_FONDO` que el recibo, así que entra en la suma.

## Causa en los datos

Pago parcial con descuento en un crédito (`TABLA = 'CUOTAS'`) con `GENERA_NOTA_CRED = 0`, con la versión vieja
del SP: `PROP_PAGO = C / (T - D)`. El pago saldado quedó en `C·T/(T−D)` cuando debía ser `C + D`, y el pago
pendiente quedó largo en la misma cantidad:

    X = C + D − pago_saldado,   con C = pago_saldado · (T − D) / T,   T = pago_saldado + pago_pendiente

En todos los recibos analizados, la diferencia del recibo coincide con X con un error menor a 0,005. No apareció
ningún caso de `GENERA_NOTA_CRED = 1` (X = D).

Hay dos formas de numerar los pagos de la cuota:
- Hasta ~2026-11-12 (versión del SP anterior al script 18 de 6768): saldado (n), NC (n+1), pendiente (n+2).
- Desde 2026-11-13: saldado (n), pendiente (n+1), NC (n+2).

Por eso el pago pendiente se ubica como "el siguiente pago de la cuota con `MONTO > 0`", no como `PAGO + 1`.

## Resultado (tepic-prod, 2026-11-17)

Recibos "Con Dif" desde el 2026-11-06 (primer caso): 93.

| Grupo | Recibos | Suma de diferencias | Tratamiento |
|---|---|---|---|
| 0 — Simple: una cuota mal partida, el pendiente sigue impago (sin movimiento, sin rendición, sin factura hija), diferencia del recibo = X (±0,01), sin interés/punitorio/gastos | 85 | 2.175,16 | **Este change** |
| 1 — El pendiente ya se cobró con otro recibo (716974→720564, 719395→720514, 719397→720522, 720026→720032, 720761→720767) | 5 | 78,47 | Fuera: lo analiza otra persona |
| 2 — El pendiente ya se cobró y tiene factura hija (718753→719401 `H-0009-00089221`, 721271→721285 `H-0009-00089759`) | 2 | 7,85 | Fuera: lo analiza otra persona |
| 3 — Cuota mal partida pero el recibo cuadra (718267, 718269, 718370, 718506; y 720105, 720127, 720139, 720146, 720148, a revisar) | — | 0 | Fuera: no salen como "Con Dif" |
| 4 — Diferencia al revés: 718011 (R-0000-00006062, imputado 10.512,93 contra 10.000) | 1 | — | Fuera: otra causa |

Notas:
- Los recibos 720514, 720522, 720032, 720564 y 720767 están en el grupo 0 por su propia cuota partida, pero
  también contienen el pendiente cobrado de un caso del grupo 1. Corregirlos ahora no impide tratar después el
  grupo 1, pero quien lo analice tiene que tener en cuenta que esos recibos ya cuadrarán.
- Las cuotas periódicas con `GENERA_NOTA_CRED = 1` (pendiente inflado en D) no generan "Con Dif" y no se
  revisaron.
- Plenitud no se revisó.

## Corrección para el grupo 0

Por cada caso, con X = diferencia del recibo (redondeada a 3 decimales; así el recibo cuadra exacto):
- Pago saldado: `MONTO`, `CAPITAL` y `TOTAL` + X.
- Pago pendiente: `MONTO`, `CAPITAL` y `TOTAL` − X.

La cuota sigue sumando lo mismo, el recibo cuadra y el cliente pasa a deber X menos en esa cuota. En todos los
casos del grupo, `INTERES`, `PUNITORIO` y `GASTOS` son 0 (condición del filtro), así que X va completo a `CAPITAL`.

Los triggers de `CUOTAS` (`TR_CUOTAS_UPD`, `TR_CUOTAS_UPD_FHAPLIC`) no reaccionan a cambios de importes: solo
registran historial ante cambios de comprobantes o de movimiento, o ponen `FH_APLICACION` ante una rendición
nueva.

## Consulta de detección (grupo 0)

```sql
WITH BASE AS (
  SELECT P1.COD_MOVIMIENTO_FONDO AS MOV, P1.COD_CREDITO, P1.CUOTA, P1.PAGO AS P1_PAGO, P1.MONTO AS P1M,
         P1.INTERES + P1.PUNITORIO + P1.GASTOS AS P1_OTROS, NC.DESCUENTO AS D,
         (SELECT MIN(Q.PAGO) FROM CUOTAS Q
           WHERE Q.COD_CREDITO = P1.COD_CREDITO AND Q.CUOTA = P1.CUOTA AND Q.PAGO > P1.PAGO
             AND Q.MONTO > 0 AND Q.ANULADO = 0) AS P2_PAGO
  FROM CUOTAS P1
  JOIN CUOTAS NC ON NC.COD_CREDITO = P1.COD_CREDITO AND NC.CUOTA = P1.CUOTA
       AND NC.COD_MOVIMIENTO_FONDO = P1.COD_MOVIMIENTO_FONDO AND NC.MONTO = 0 AND NC.DESCUENTO > 0
       AND NC.ANULADO = 0 AND NC.PAGO > P1.PAGO
  JOIN CREDITOS CR ON CR.COD_CREDITO = P1.COD_CREDITO
  WHERE P1.MONTO > 0 AND P1.ANULADO = 0 AND P1.FECHA_RENDICION >= '2026-11-06'
    AND CR.GENERA_FACTURA_HIJA = 1 AND P1.NRO_COMPROBANTE_FACTURA_HIJA IS NULL
), C AS (
  SELECT B.*, P2.MONTO AS P2M, P2.INTERES + P2.PUNITORIO + P2.GASTOS AS P2_OTROS,
         P2.COD_MOVIMIENTO_FONDO AS P2_MOV, P2.FECHA_RENDICION AS P2_REND, P2.NRO_COMPROBANTE_FACTURA_HIJA AS P2_FH,
         CAST(B.P1M * (B.P1M + P2.MONTO - B.D) / (B.P1M + P2.MONTO) + B.D - B.P1M AS NUMERIC(15,3)) AS X,
         M.TOTAL
         - (SELECT COALESCE(SUM(U.TOTAL),0) FROM CUOTAS U
             WHERE U.COD_MOVIMIENTO_FONDO = M.COD_MOVIMIENTO_FONDO AND U.ANULADO = 0 AND U.FECHA_RENDICION IS NOT NULL)
         - (SELECT COALESCE(SUM(S.SALDO),0) FROM SALDOS_A_FAVOR S WHERE S.COD_MOVIMIENTO_FONDO = M.COD_MOVIMIENTO_FONDO)
         - (SELECT COALESCE(SUM(P.TOTAL),0) FROM CUOTAS_PERIODICAS P WHERE P.COD_MOVIMIENTO_FONDO = M.COD_MOVIMIENTO_FONDO) AS DIF
  FROM BASE B
  JOIN CUOTAS P2 ON P2.COD_CREDITO = B.COD_CREDITO AND P2.CUOTA = B.CUOTA AND P2.PAGO = B.P2_PAGO
  JOIN MOVIMIENTOS_FONDOS M ON M.COD_MOVIMIENTO_FONDO = B.MOV
)
SELECT * FROM C
WHERE DIF > 0.5 AND P2_FH IS NULL AND P2_MOV IS NULL AND P2_REND IS NULL
  AND ABS(DIF - X) <= 0.01 AND P1_OTROS = 0 AND P2_OTROS = 0
ORDER BY MOV
```
