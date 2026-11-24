# Créditos migrados sin condición de venta

**Tarea JKmate:** #5963 | **Change:** `apt-tarea-5963-plazo-meses-credito` | **Base:** tepic-prod

## Para qué sirve

El reporte de recupero de IVA (`PROC_LIST_RECUPERO_IVA`, panel 914 del exportador) saca la columna
`PLAZO_MESES` de la condición de venta del crédito. Si el crédito no la tiene, la saca de la factura.
En los contratos migrados de Intelisis, la factura y el crédito tienen la condición 1 "MIGRACION"
(0 meses), así que el reporte muestra `PLAZO_MESES = 0`.

Esta consulta lista esos créditos para que el personal de IT les configure la condición de venta real.
Cuando un crédito tiene una condición distinta de 1, sale de la lista y el reporte le muestra el plazo
de esa condición.

La consulta **no calcula ni sugiere un plazo**. Las cuotas y los vencimientos son solo una referencia:
en muchos contratos las cuotas son semanales, así que la cantidad de cuotas no equivale a meses.

## Consulta (solo lectura)

```sql
SELECT CR.COD_CREDITO, P.LEGAJO, CC.FECHA AS FECHA_CONTRATO, S.NOMBRE AS SUCURSAL,
  CL.COD_CLIENTE, CL.NOMBRE AS CLIENTE,
  CR.COD_TALONARIO_FACTURA, TRIM(CR.NUMERO_FACTURA) AS NUMERO_FACTURA, C.TOTAL AS TOTAL_FACTURA,
  COUNT(DISTINCT CU.CUOTA) AS CANT_CUOTAS,
  MIN(CU.FECHA_VENCIMIENTO) AS PRIMER_VENCIMIENTO,
  MAX(CU.FECHA_VENCIMIENTO) AS ULTIMO_VENCIMIENTO
FROM CREDITOS CR
INNER JOIN COMPROBANTES C ON C.COD_TALONARIO = CR.COD_TALONARIO_FACTURA
  AND C.NRO_COMPROBANTE = CR.NUMERO_FACTURA
LEFT OUTER JOIN CLIENTES CL ON CL.COD_CLIENTE = CR.COD_CLIENTE
LEFT OUTER JOIN CONTRATOS CC ON CC.COD_TALONARIO = CR.COD_TALONARIO_FACTURA
  AND CC.NRO_COMPROBANTE = CR.NUMERO_FACTURA
LEFT OUTER JOIN PROPUESTA P ON P.COD_PROPUESTA = CC.COD_PROPUESTA
LEFT OUTER JOIN SUCURSALES S ON S.COD_SUCURSAL = CC.COD_SUCURSAL
LEFT OUTER JOIN CUOTAS CU ON CU.COD_CREDITO = CR.COD_CREDITO AND CU.ANULADO = 0
WHERE CR.COD_CONDICION_VENTA = 1
AND C.COD_CONDICION_VENTA = 1
GROUP BY CR.COD_CREDITO, P.LEGAJO, CC.FECHA, S.NOMBRE, CL.COD_CLIENTE, CL.NOMBRE,
  CR.COD_TALONARIO_FACTURA, CR.NUMERO_FACTURA, C.TOTAL
ORDER BY 4, 2
```

## Columnas

| Columna | Qué es |
|---|---|
| `COD_CREDITO` | Crédito al que hay que configurarle la condición de venta. |
| `LEGAJO` | Número de contrato (como aparece en `NRO_CONTRATO` del reporte). |
| `FECHA_CONTRATO`, `SUCURSAL` | Datos del contrato. |
| `COD_CLIENTE`, `CLIENTE` | Titular. |
| `COD_TALONARIO_FACTURA`, `NUMERO_FACTURA`, `TOTAL_FACTURA` | Factura origen del crédito. |
| `CANT_CUOTAS` | Números de cuota distintos no anulados (referencia). |
| `PRIMER_VENCIMIENTO`, `ULTIMO_VENCIMIENTO` | Rango de vencimientos de las cuotas no anuladas (referencia). |

## Resultado al 2026-11-23 (tepic-prod)

1.581 créditos, uno por fila. Ejemplos: 139881 (contrato 124983), 139401 (124686, 172 cuotas entre
31/07/2025 y 17/03/2029), 141740 (129140), 138676 (124227).

## Qué hace IT con la lista

Asignarle a cada crédito la condición de venta (`CONDICIONES_VENTAS`) que corresponde a su plan real,
desde el circuito habitual de la aplicación. Antes de cambiar la condición, que IT confirme con
contabilidad si la condición de la factura (que define los condicionales contables y la columna
`CONDICION_VENTA` del reporte) también se tiene que actualizar. Eso queda fuera de este change.
