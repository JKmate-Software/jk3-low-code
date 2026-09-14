-- Change OpenSpec: rg-fix-calculo-libres-inventario-manzana
-- Tarea JKmate: #5998 -- Corregir calculo de libres en reporte Inventario de Criptas por Jardines
--
-- Verificacion de objeto compartido (paso previo, tasks.md 1.1):
--   - get_dependencies('PROC_GET_INVENTARIO_MANZANA') sobre esta instancia (DESARROLLO):
--     usedBy = {} -- ningun otro procedure/trigger de esta base lo invoca (coincide con
--     JKMT_DONDE_SE_USA: solo lo consumen el evento BTNEXPORTAR_CLICK de
--     abm/inventario_jardines y el reporte reporteInventarioCriptasJardines).
--   - El cuerpo no usa el patron proxy multi-cliente (sin split PRV_*/TABLA_PRECOMPILADORES):
--     es una unica implementacion generica, no especifica de Tepic.
--   - No se pudo verificar si el mismo SP existe en otras instancias/clientes separados (fuera
--     del alcance de este MCP, que solo conecta contra la instancia DESARROLLO). Si existiera en
--     otra instancia con el mismo bug, este fix aplica igual: corrige un calculo objetivamente
--     incorrecto (ver proposal.md - Why), no un comportamiento especifico de un cliente.
--
-- DDL original (referencia de rollback -- tasks.md 1.2):
--
-- CREATE OR ALTER PROCEDURE PROC_GET_INVENTARIO_MANZANA (
--     P_COD_MANZANA INTEGER,
--     P_FECHA_CORTE DATE
-- )
-- RETURNS (
--     COD_MANZANA INTEGER,
--     JARDIN VARCHAR(40),
--     CAPACIDAD_TOTAL INTEGER,
--     VENDIDAS_CONSTRUIDAS INTEGER,
--     VENDIDAS_SIN_CONSTRUIR INTEGER,
--     VENDIDAS_TOTAL INTEGER,
--     LIBRES_CONSTRUIDAS INTEGER,
--     LIBRES_SIN_CONSTRUIR INTEGER,
--     LIBRES_TOTAL INTEGER,
--     CONSTRUIDAS_TOTAL INTEGER,
--     FECHA_CORTE VARCHAR(10)
-- )
-- AS
-- BEGIN
--   FOR
--     SELECT M.COD_MANZANA,
--            M.NOMBRE
--     FROM MANZANA M
--     WHERE (:P_COD_MANZANA IS NULL OR M.COD_MANZANA = :P_COD_MANZANA)
--     ORDER BY M.NOMBRE
--     INTO :COD_MANZANA, :JARDIN
--   DO
--   BEGIN
--     -- Capacidad total
--     SELECT COUNT(*)
--     FROM PARCELA P
--     WHERE P.COD_MANZANA = :COD_MANZANA
--     INTO :CAPACIDAD_TOTAL;
--
--     -- Vendidas al corte
--     SELECT COUNT(*), SUM (IIF(EXISTS (SELECT 1 FROM COSTOS_PARCELAS CCP WHERE CCP.COD_PARCELA = P.COD_PARCELA AND CCP.OBRA_FINALIZADA = 1 AND CCP.FECHA_DESDE < :P_FECHA_CORTE), 1, 0))
--     FROM PARCELA P
--     WHERE P.COD_MANZANA = :COD_MANZANA
--       AND EXISTS (
--           SELECT 1
--           FROM CONTRATOS_PARCELAS CP
--           INNER JOIN CONTRATOS C
--                   ON C.COD_CONTRATO = CP.COD_CONTRATO_PARCELA
--           WHERE CP.COD_PARCELA = P.COD_PARCELA
--             AND CP.IMPORTE_PARCELA IS NOT NULL
--             AND C.FECHA <= :P_FECHA_CORTE
--             AND (C.FECHA_BAJA IS NULL OR C.FECHA_BAJA > :P_FECHA_CORTE)
--       )
--     INTO :VENDIDAS_TOTAL, :VENDIDAS_CONSTRUIDAS;
--
--     VENDIDAS_SIN_CONSTRUIR = VENDIDAS_TOTAL - VENDIDAS_CONSTRUIDAS;
--
--     SELECT COUNT(DISTINCT P.COD_PARCELA) FROM COSTOS_PARCELAS CCP
--     INNER JOIN PARCELA P ON P.COD_PARCELA = CCP.COD_PARCELA
--     WHERE CCP.OBRA_FINALIZADA = 1 AND CCP.FECHA_DESDE < :P_FECHA_CORTE AND P.COD_MANZANA = :COD_MANZANA
--     INTO :CONSTRUIDAS_TOTAL;
--
--     LIBRES_TOTAL = CAPACIDAD_TOTAL - VENDIDAS_TOTAL;
--     LIBRES_CONSTRUIDAS = CONSTRUIDAS_TOTAL - VENDIDAS_CONSTRUIDAS;
--     LIBRES_SIN_CONSTRUIR = LIBRES_TOTAL - LIBRES_CONSTRUIDAS;
--
--     SELECT FECHA_SALIDA
--     FROM FORMATO_FECHA_COMP(:P_FECHA_CORTE, 'DDMMAAAA', '/')
--     INTO :FECHA_CORTE;
--
--     SUSPEND;
--   END
-- END

-- Script definitivo: mismos parametros de entrada y mismos campos de salida (sin cambio de
-- firma). Unico cambio: LIBRES_TOTAL / LIBRES_CONSTRUIDAS / LIBRES_SIN_CONSTRUIR se calculan
-- contando parcelas por su estado real (ESTADOS_PARCELA.DISPONIBLE_VENTA = 1), con el mismo
-- criterio que ya usa correctamente LIST_CONSULTA_PARCELAS, en vez de por resta aritmetica
-- contra VENDIDAS_TOTAL.
CREATE OR ALTER PROCEDURE PROC_GET_INVENTARIO_MANZANA (
    P_COD_MANZANA INTEGER,
    P_FECHA_CORTE DATE
)
RETURNS (
    COD_MANZANA INTEGER,
    JARDIN VARCHAR(40),
    CAPACIDAD_TOTAL INTEGER,
    VENDIDAS_CONSTRUIDAS INTEGER,
    VENDIDAS_SIN_CONSTRUIR INTEGER,
    VENDIDAS_TOTAL INTEGER,
    LIBRES_CONSTRUIDAS INTEGER,
    LIBRES_SIN_CONSTRUIR INTEGER,
    LIBRES_TOTAL INTEGER,
    CONSTRUIDAS_TOTAL INTEGER,
    FECHA_CORTE VARCHAR(10)
)
AS
BEGIN
  FOR
    SELECT M.COD_MANZANA,
           M.NOMBRE
    FROM MANZANA M
    WHERE (:P_COD_MANZANA IS NULL OR M.COD_MANZANA = :P_COD_MANZANA)
    ORDER BY M.NOMBRE
    INTO :COD_MANZANA, :JARDIN
  DO
  BEGIN
    -- Capacidad total
    SELECT COUNT(*)
    FROM PARCELA P
    WHERE P.COD_MANZANA = :COD_MANZANA
    INTO :CAPACIDAD_TOTAL;

    -- Vendidas al corte (sin cambios respecto al criterio original: contrato vigente)
    SELECT COUNT(*), SUM (IIF(EXISTS (SELECT 1 FROM COSTOS_PARCELAS CCP WHERE CCP.COD_PARCELA = P.COD_PARCELA AND CCP.OBRA_FINALIZADA = 1 AND CCP.FECHA_DESDE < :P_FECHA_CORTE), 1, 0))
    FROM PARCELA P
    WHERE P.COD_MANZANA = :COD_MANZANA
      AND EXISTS (
          SELECT 1
          FROM CONTRATOS_PARCELAS CP
          INNER JOIN CONTRATOS C
                  ON C.COD_CONTRATO = CP.COD_CONTRATO_PARCELA
          WHERE CP.COD_PARCELA = P.COD_PARCELA
            AND CP.IMPORTE_PARCELA IS NOT NULL
            AND C.FECHA <= :P_FECHA_CORTE
            AND (C.FECHA_BAJA IS NULL OR C.FECHA_BAJA > :P_FECHA_CORTE)
      )
    INTO :VENDIDAS_TOTAL, :VENDIDAS_CONSTRUIDAS;

    VENDIDAS_SIN_CONSTRUIR = VENDIDAS_TOTAL - VENDIDAS_CONSTRUIDAS;

    SELECT COUNT(DISTINCT P.COD_PARCELA) FROM COSTOS_PARCELAS CCP
    INNER JOIN PARCELA P ON P.COD_PARCELA = CCP.COD_PARCELA
    WHERE CCP.OBRA_FINALIZADA = 1 AND CCP.FECHA_DESDE < :P_FECHA_CORTE AND P.COD_MANZANA = :COD_MANZANA
    INTO :CONSTRUIDAS_TOTAL;

    -- Libres: se cuentan por estado real de la parcela (mismo criterio que
    -- LIST_CONSULTA_PARCELAS), no por resta aritmetica contra vendidas.
    SELECT COUNT(*)
    FROM PARCELA P
    INNER JOIN ESTADOS_PARCELA EP ON EP.COD_ESTADO_PARCELA = P.COD_ESTADO
    WHERE P.COD_MANZANA = :COD_MANZANA
      AND EP.DISPONIBLE_VENTA = 1
    INTO :LIBRES_TOTAL;

    SELECT COUNT(*)
    FROM PARCELA P
    INNER JOIN ESTADOS_PARCELA EP ON EP.COD_ESTADO_PARCELA = P.COD_ESTADO
    WHERE P.COD_MANZANA = :COD_MANZANA
      AND EP.DISPONIBLE_VENTA = 1
      AND EXISTS (
          SELECT 1 FROM COSTOS_PARCELAS CCP
          WHERE CCP.COD_PARCELA = P.COD_PARCELA
            AND CCP.OBRA_FINALIZADA = 1
            AND CCP.FECHA_DESDE < :P_FECHA_CORTE
      )
    INTO :LIBRES_CONSTRUIDAS;

    LIBRES_SIN_CONSTRUIR = LIBRES_TOTAL - LIBRES_CONSTRUIDAS;

    SELECT FECHA_SALIDA
    FROM FORMATO_FECHA_COMP(:P_FECHA_CORTE, 'DDMMAAAA', '/')
    INTO :FECHA_CORTE;

    SUSPEND;
  END
END
