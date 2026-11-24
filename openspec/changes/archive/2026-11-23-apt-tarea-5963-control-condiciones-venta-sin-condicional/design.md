# Design

## Context

Ver proposal.md (Why). Relevado en tepic-prod el 2026-11-23:

- `PROC_LIST_RECUPERO_IVA` arma `CONDICION_VENTA` con
  `SELECT FIRST 1 CONDICIONAL FROM PROC_GET_COND_COMPROBANTES(...) WHERE COD_CONDICIONAL IN (1,2,3)`.
  `PROC_GET_COND_COMPROBANTES` lee `COMPROBANTES_CONDICIONALES` y `DET_COMPROBANTES_COND_CC`.
- `PROC_ACT_CONDICIONAL_COMP` carga los condicionales de la factura de un contrato desde
  `COND_VENTAS_CONDICIONALES` según `COD_CONDICION_VENTA`. Si la condición no está mapeada a 1/2/3, la
  factura queda sin condicional de plazo.
- Condicionales: 1 COND VTA CONTADO, 2 COND VTA CORTO PLAZO, 3 COND VTA LARGO PLAZO.
- Antes de la corrección manual, la 349 era la única condición usada en 2026 sin mapeo. Hay 46 contratos
  de 2026 cuya factura no tiene condicional 1/2/3 aunque su condición sí está mapeada (casi todos con
  condición 68 CONTADO CTTO, cesiones 1016 y contratos del 23/11).
- El filtro `validateSql` de `firebird-clientes` rechaza el `SELECT` con `UNION ALL` ("Potentially
  unsafe SQL query"). Cada sección por separado sí corre.

## Goals / Non-Goals

**Goals:**
- Un `SELECT` que el desarrollador corra en su cliente SQL y devuelva las dos listas en un solo
  resultado.

**Non-Goals:**
- Corregir datos o configuración (mapear condiciones, recalcular condicionales de facturas).
- Explicar por qué las 46 facturas no tienen condicional: se analiza aparte con la lista.
- Publicarla como panel del exportador o crear un SP: el desarrollador eligió solo un `SELECT`.

## Decisions

**D1. Un `SELECT` con `UNION ALL` y columna `TIPO`.** Las dos secciones comparten columnas (las que no
aplican van en `NULL`), así se lee de una sola corrida. Alternativa descartada: dos consultas sueltas.
Pierde la vista única que pidió el desarrollador. Como el MCP rechaza el `UNION`, la verificación del
agente corre cada sección por separado. La consulta completa la corre el desarrollador en su cliente. No
se reescribe para esquivar el filtro.

**D2. Joins con derived tables en vez de `EXISTS`.** En tepic-prod los `EXISTS` correlacionados son muy
lentos. Se usan `LEFT JOIN` / `INNER JOIN` contra `SELECT DISTINCT` de `COND_VENTAS_CONDICIONALES` y
`COMPROBANTES_CONDICIONALES` filtrados por `COD_CONDICIONAL IN (1, 2, 3)`.

**D3. Fecha de corte literal.** `'01/01/2026'` en dos lugares (una por sección), marcada con un
comentario. Antes de 2026 las ventas son migradas de Intelisis y tienen otra lógica. Alternativa
descartada: sin filtro de fecha. Lista migración histórica que no afecta al reporte vigente.

**D4. Solo `COMPROBANTES_CONDICIONALES` para la sección 2.** El condicional de plazo lo carga
`PROC_ACT_CONDICIONAL_COMP` en esa tabla. `DET_COMPROBANTES_COND_CC` lo replica por renglón. Supuesto:
si falta en la cabecera, falta en el detalle (en el caso 134064 faltaba en las dos).

**D5. Consulta final (a copiar en `docs/auditorias/control-condiciones-venta-sin-condicional.md`):**

```sql
-- Control: condiciones de venta y facturas de contratos sin condicional de plazo (1/2/3).
-- Causa de CONDICION_VENTA vacia en PROC_LIST_RECUPERO_IVA. Base: tepic-prod. Solo lectura.
-- Fecha de corte: editar '01/01/2026' en las dos secciones.
SELECT 'CONDICION_SIN_CONFIGURAR' AS TIPO, CV.COD_CONDICION_VENTA, CV.DESCRIPCION, CV.CANT_PERIODOS_EN_MESES,
  COUNT(CC.COD_CONTRATO) AS CONTRATOS, COUNT(DISTINCT CC.NRO_COMPROBANTE) AS FACTURAS,
  CAST(NULL AS INTEGER) AS NRO_CONTRATO, CAST(NULL AS DATE) AS FECHA_CONTRATO,
  CAST(NULL AS INTEGER) AS COD_TALONARIO, CAST(NULL AS VARCHAR(15)) AS NRO_COMPROBANTE,
  CAST(NULL AS INTEGER) AS COD_TIPO_PROPUESTA
FROM CONDICIONES_VENTAS CV
INNER JOIN CONTRATOS CC ON CC.COD_CONDICION_VENTA = CV.COD_CONDICION_VENTA
  AND CC.FECHA >= '01/01/2026' -- fecha de corte
LEFT JOIN (SELECT DISTINCT T.COD_CONDICION_VENTA FROM COND_VENTAS_CONDICIONALES T
           WHERE T.COD_CONDICIONAL IN (1, 2, 3)) M ON M.COD_CONDICION_VENTA = CV.COD_CONDICION_VENTA
WHERE M.COD_CONDICION_VENTA IS NULL
GROUP BY CV.COD_CONDICION_VENTA, CV.DESCRIPCION, CV.CANT_PERIODOS_EN_MESES
UNION ALL
SELECT 'FACTURA_SIN_CONDICIONAL', C.COD_CONDICION_VENTA, CV.DESCRIPCION, CV.CANT_PERIODOS_EN_MESES,
  1, 1, P.LEGAJO, CC.FECHA, CC.COD_TALONARIO, CC.NRO_COMPROBANTE, P.COD_TIPO_PROPUESTA
FROM CONTRATOS CC
INNER JOIN PROPUESTA P ON P.COD_PROPUESTA = CC.COD_PROPUESTA
INNER JOIN COMPROBANTES C ON C.COD_TALONARIO = CC.COD_TALONARIO AND C.NRO_COMPROBANTE = CC.NRO_COMPROBANTE
LEFT JOIN CONDICIONES_VENTAS CV ON CV.COD_CONDICION_VENTA = C.COD_CONDICION_VENTA
INNER JOIN (SELECT DISTINCT T.COD_CONDICION_VENTA FROM COND_VENTAS_CONDICIONALES T
            WHERE T.COD_CONDICIONAL IN (1, 2, 3)) M ON M.COD_CONDICION_VENTA = C.COD_CONDICION_VENTA
LEFT JOIN (SELECT DISTINCT K.COD_TALONARIO, K.NRO_COMPROBANTE FROM COMPROBANTES_CONDICIONALES K
           WHERE K.COD_CONDICIONAL IN (1, 2, 3)) X
  ON X.COD_TALONARIO = CC.COD_TALONARIO AND X.NRO_COMPROBANTE = CC.NRO_COMPROBANTE
WHERE CC.FECHA >= '01/01/2026' -- fecha de corte
  AND X.COD_TALONARIO IS NULL
ORDER BY 1, 8
```

## Risks / Trade-offs

- [La sección 2 incluye contratos recién cargados] Si los condicionales se calculan después del alta,
  los contratos del día pueden aparecer sin que haya un problema. → Leer `FECHA_CONTRATO`; repetir la
  consulta al día siguiente antes de tratarlos como error.
- [Mapeo en `COND_VENTAS_CONDICIONALES` no garantiza el condicional] Si la factura ya tenía otro
  condicional 1/2/3 (p. ej. por cuota periódica), `PROC_ACT_CONDICIONAL_COMP` no agrega el de la
  condición. → No afecta a la consulta: la factura tiene condicional y el reporte no sale vacío.
