-- Change: apt-tarea-5963-plazo-meses-credito | Task: 2b.3 | Base: tepic-prod | Modo: firebird-clientes (execute-query) | Aplicado: 2026-11-24, con ok del desarrollador
-- Verificado: 427 creditos actualizados (349 a 68, 46 a 166, 24 a 189, 5 a 294, 2 a 293, 1 a 292); sus facturas siguen en 1.
--   Consulta de control (credito y factura en 1): 1.581 -> 1.154. Respaldo: rollback/20261124-tepic-prod-04-creditos-migrados-condicion-desde-intelisis-rollback.sql
-- Tarea 5963 | Change: apt-tarea-5963-plazo-meses-credito | Task: 2b.3
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok explicito del desarrollador.
-- Tipo: correccion de datos (MERGE sobre CREDITOS). Sin DDL.
-- Que hace: a los creditos con condicion 1 'MIGRACION' en el credito y en la factura, les asigna la
--   condicion de venta de Intelisis (MIG_VICSFCONTRATOD.VICSFCONDICIONSALDO), buscada por descripcion en
--   CONDICIONES_VENTAS. Union por factura: MIG.COD_TALONARIO/NRO_COMPROBANTE = CREDITOS.COD_TALONARIO_FACTURA/
--   NUMERO_FACTURA (equivale a MIG.COD_CONTRATO_JK = CONTRATOS.COD_CONTRATO; CONTRATOS.INTEL_ID_CONTRATO
--   esta vacio en estos casos).
-- Decisiones del desarrollador (2026-11-24):
--   - 'Contado' -> 68 'CONTADO CTTO' (no 77). Esos creditos pasan a la seccion CTA CTE CONTADO de
--     PROC_LIST_RECUPERO_IVA (el SP saca de CREDITOS/PUNITORIOS a los creditos con 295-299 y 68).
--   - '1 Mes' -> 166 (existen 166 '1 Mes' y 170 '1 MES'; MIN() elige 166).
--   - 293 '49 MESES 97 CATORCENAS' se usa aunque este deshabilitada.
--   - Solo CREDITOS.COD_CONDICION_VENTA. La factura (COMPROBANTES) no se toca.
-- Esperado (tepic-prod, 2026-11-24): 427 creditos -> 349 a 68, 46 a 166, 24 a 189, 5 a 294, 2 a 293, 1 a 292.
--   Los 1.154 creditos que no estan en la migracion quedan en 1 (siguen en la consulta de IT).
-- CREDITOS no tiene triggers de UPDATE (solo CRE_CREDITOS, BEFORE INSERT).
-- Respaldo: antes de aplicar, guardar la lista de COD_CREDITO afectados en
--   rollback/04-creditos-migrados-condicion-desde-intelisis-rollback.sql (task 2b.2). Como hoy todos estan en 1,
--   el rollback es volverlos a 1.

-- Consulta previa (task 2b.1, solo lectura; no forma parte de la aplicacion):
-- SELECT N.COD_CONDICION_NUEVA, COUNT(*) AS CREDITOS, MIN(N.COD_CREDITO), MAX(N.COD_CREDITO)
-- FROM (
--   SELECT CR.COD_CREDITO,
--     MIN(IIF(UPPER(TRIM(M.VICSFCONDICIONSALDO)) = 'CONTADO', 68, CV.COD_CONDICION_VENTA)) AS COD_CONDICION_NUEVA
--   FROM CREDITOS CR
--   INNER JOIN COMPROBANTES C ON C.COD_TALONARIO = CR.COD_TALONARIO_FACTURA
--     AND C.NRO_COMPROBANTE = CR.NUMERO_FACTURA
--   INNER JOIN MIG_VICSFCONTRATOD M ON M.COD_TALONARIO = CR.COD_TALONARIO_FACTURA
--     AND M.NRO_COMPROBANTE = CR.NUMERO_FACTURA
--   INNER JOIN CONDICIONES_VENTAS CV ON UPPER(TRIM(CV.DESCRIPCION)) = UPPER(TRIM(M.VICSFCONDICIONSALDO))
--   WHERE CR.COD_CONDICION_VENTA = 1 AND C.COD_CONDICION_VENTA = 1
--   GROUP BY CR.COD_CREDITO
--   HAVING COUNT(DISTINCT UPPER(TRIM(M.VICSFCONDICIONSALDO))) = 1
-- ) N
-- GROUP BY N.COD_CONDICION_NUEVA ORDER BY 1;

MERGE INTO CREDITOS CR
USING (
  SELECT CR2.COD_CREDITO,
    MIN(IIF(UPPER(TRIM(M.VICSFCONDICIONSALDO)) = 'CONTADO', 68, CV.COD_CONDICION_VENTA)) AS COD_CONDICION_NUEVA
  FROM CREDITOS CR2
  INNER JOIN COMPROBANTES C ON C.COD_TALONARIO = CR2.COD_TALONARIO_FACTURA
    AND C.NRO_COMPROBANTE = CR2.NUMERO_FACTURA
  INNER JOIN MIG_VICSFCONTRATOD M ON M.COD_TALONARIO = CR2.COD_TALONARIO_FACTURA
    AND M.NRO_COMPROBANTE = CR2.NUMERO_FACTURA
  INNER JOIN CONDICIONES_VENTAS CV ON UPPER(TRIM(CV.DESCRIPCION)) = UPPER(TRIM(M.VICSFCONDICIONSALDO))
  WHERE CR2.COD_CONDICION_VENTA = 1 AND C.COD_CONDICION_VENTA = 1
  GROUP BY CR2.COD_CREDITO
  HAVING COUNT(DISTINCT UPPER(TRIM(M.VICSFCONDICIONSALDO))) = 1
) N ON N.COD_CREDITO = CR.COD_CREDITO
WHEN MATCHED AND CR.COD_CONDICION_VENTA = 1 THEN
  UPDATE SET CR.COD_CONDICION_VENTA = N.COD_CONDICION_NUEVA;
