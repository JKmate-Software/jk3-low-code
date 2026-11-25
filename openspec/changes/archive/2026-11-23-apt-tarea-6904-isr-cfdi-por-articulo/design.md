# Design

## Context

El motivo está en proposal.md, "Why". `PROC_CONSULTA_ISR_TEPIC`, para ventas migradas, arma
`FACTURA_CFDI` con:

```sql
SELECT FIRST 1 C.UUID, MV.FECHAEMISION
FROM MIG_CONTRATO MC
INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Financiamiento')
INNER JOIN MIG_CFD C ON C.MODULOID = MV.ID AND C.MODULO = 'VTAS' -- cambio k
WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
```

Una propuesta de Intelisis tiene una venta 'Financiamiento' por producto, cada una con su CFDI. En JK
hay un contrato por producto. Unas líneas antes, el SP ya calcula `ARTICULO_CONTRATO`: es el primer
`COD_ARTICULO` de `DET_COMPROBANTES` del comprobante del contrato, y lo usa para cancelaciones y
devoluciones (cambio e).

El análisis de la tarea 6904 está en `workspace/ISR/carga-v2/`:
- Excel nuevo cargado en `TMP_ISR_V2_EXCEL`.
- Salida actual del SP en `TMP_ISR_V2_JK`.
- Simulación del folio por artículo en `TMP_ISR_V2_JK.ARTICULO` / `CFDI_ART`, con
  `04-cfdi-por-articulo.sql`.

Resultados:
- 20.548 filas coinciden en contrato, artículo y folio.
- Las 815 restantes tienen en JK el artículo ATAU-5000. Cada una tiene exactamente un renglón
  ATAU-4820 en el Excel, en el mismo contrato.

## Goals / Non-Goals

**Goals:**
- Que `FACTURA_CFDI` sea el folio del producto de cada contrato, igual al Excel de Intelisis.

**Non-Goals:**
- Cambiar el artículo que informa el SP o la regla de `ARTICULO_CONTRATO`.
- Cambiar el folio de las ventas no migradas (desde el 01/01/2026), que salen de los comprobantes de
  JK.

## Decisions

- **D1. Filtrar por `ARTICULO_CONTRATO` en el mismo SELECT** (cambio m):
  `AND MV.VVICSFCONTRATODARTICULO = IIF(:ARTICULO_CONTRATO = 'ATAU-5000', 'ATAU-4820', :ARTICULO_CONTRATO)`.
  Se reutiliza la variable que ya existe, sin otra consulta.
  - Alternativa descartada: elegir "la venta de la propuesta que ningún otro contrato usó". Es más
    general, pero agrega una subconsulta correlacionada por fila y no tiene una regla de desempate
    clara.
- **D2. Equivalencia ATAU-5000 → ATAU-4820 dentro del SP, con `IIF`.** Es un solo par, confirmado por
  el desarrollador el 2026-11-23. Una tabla de equivalencias de artículos sería más de lo necesario
  para un solo caso. Si aparecen más pares, se pasa a tabla.
- **D3. Script desde la versión aplicada** (`aplicados/20261121-04-...`), con diff mínimo
  (encabezado, descripción y una línea). Antes de aplicar se extrae el fuente vigente en tepic-prod
  al rollback y se compara contra esa versión (task 1.2).
- **D4. Validación sobre las `TMP_` ya cargadas.** El desarrollador vuelve a cargar `TMP_ISR_V2_JK`
  con el SP corregido. El agente solo consulta las `TMP_`: nunca corre por MCP el SP completo ni
  consultas por fila contra tablas grandes (memoria `consultas-pesadas-firebird`).

- **D5. Cambio n: una excepción por `COD_CONTRATO` y no una regla general.** El desarrollador pidió
  limitarla a esos 4 contratos. Una regla del tipo "contratos sin crédito de propuestas financiadas"
  podría sumar contratos que Intelisis no informa. Hay tres cambios en el SP:
  - El bloque `IF (:COD_CREDITO IS NOT NULL)` también entra con esos 4 `COD_CONTRATO`.
  - `SALDO_TOTAL` = 0 cuando no hay crédito: el contado está pagado y el Excel no informa saldo.
  - El filtro final de contado (regla b) deja pasar las filas sin crédito. Solo llegan ahí esos 4
    contratos.

  Los abonos dan 0 porque no hay cuotas ni movimientos en `ISR_ABONOS_MIG` con crédito NULL, igual
  que en el Excel.

## Risks / Trade-offs

- [Contrato sin artículo en `DET_COMPROBANTES` o sin venta para su artículo → `FACTURA_CFDI` NULL,
  donde antes traía el folio de otro producto] → En 2025 no pasa: las 21.363 filas tienen artículo y
  folio. Para otros ejercicios, la validación de la task 2.3 cuenta los NULL.
- [El rollback no coincide con `aplicados/` porque el SP se modificó en tepic-prod fuera de un
  change] → La task 1.2 para y regenera el script sobre la versión vigente.
- [Paneles o planillas que usaban el folio repetido] → Solo lo consume el panel 913 y su webservice,
  que muestran la columna tal cual.

## Migration Plan

1. Extraer el rollback desde tepic-prod y compararlo contra `aplicados/`.
2. Aplicar el script (con ok).
3. El desarrollador vuelve a cargar `TMP_ISR_V2_JK` y se valida.
4. Borrar las `TMP_ISR_V2_*`.

Si sale mal, se aplica el rollback. La subida al repositorio de migraciones la hace el desarrollador
al terminar la excepción de tepic-prod.
