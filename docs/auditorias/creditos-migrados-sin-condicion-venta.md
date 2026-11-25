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

Los créditos que figuraban en la migración de Intelisis ya se corrigieron (ver "Historia"). Los que
quedan en la lista no tienen ese dato y los tiene que configurar IT.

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

## Resultado al 2026-11-24 (tepic-prod)

**1.154 créditos**, uno por fila, todos de la sucursal PARQUE (`COD_CREDITO` 143578 a 144783, casi todos
del talonario 10406). Por cantidad de cuotas no anuladas: 106 sin cuotas, 884 con una sola, 163 con 2 a
12 y 1 con más de 12 (143631). Ejemplos: 143657 (contrato 130757, 1 cuota), 143754 (130854, 2 cuotas),
143851 (130951, sin cuotas), 143631.

Exportado para IT: `workspace/ISR/creditos-migrados-sin-condicion-venta-20261124.csv` (separador `;`,
fuera de git porque tiene datos de clientes).

### Historia

- 2026-11-23: 1.581 créditos.
- 2026-11-24: 427 se corrigieron con la condición de la migración de Intelisis
  (`MIG_VICSFCONTRATOD.VICSFCONDICIONSALDO`, script
  `db-scripts/PROC_LIST_RECUPERO_IVA/aplicados/20261124-04-creditos-migrados-condicion-desde-intelisis.sql`):
  349 de contado a la condición 68, y el resto a su plazo (por ejemplo, 139881 a 189 "52 Meses" y 139401 a
  292). Los 1.154 que quedan no están en la migración.

## Qué hace IT con la lista

Asignarle a cada crédito la condición de venta (`CONDICIONES_VENTAS`) que corresponde a su plan real,
desde el circuito habitual de la aplicación. Antes de cambiar la condición, que IT confirme con
contabilidad si la condición de la factura (que define los condicionales contables y la columna
`CONDICION_VENTA` del reporte) también se tiene que actualizar. Eso queda fuera de este change.
