-- Change: rg-inventario-libres-fecha-corte | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-12
-- Change OpenSpec: rg-inventario-libres-fecha-corte
-- Ticket JKmate: #75347 -- Error en reporte de Inventario de criptas por jardines
-- Tipo: destructivo sobre objeto existente (CREATE OR ALTER de PROC_GET_INVENTARIO_MANZANA).
-- Respaldo: db-scripts/inventario_jardines/rollback/inventario-libres-fecha-corte-rollback.sql
-- Firma sin cambios: mismos parametros de entrada y mismos campos de salida.

SET TERM ^ ;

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
/*
  Nombre: PROC_GET_INVENTARIO_MANZANA
  Descripcion: Inventario de criptas por jardin (manzana) a una fecha de corte: capacidad,
    vendidas, libres y construidas. Lo usan el reporte reporteInventarioCriptasJardines y el
    evento BTNEXPORTAR_CLICK de abm/inventario_jardines.
  Ultima modificacion: 2026-11-12 - rg-inventario-libres-fecha-corte (ticket #75347).
    Libres a la fecha de corte: sin contrato vigente al corte y con estado disponible, estado
    temporal (PERMANENTE = 0) o contrato posterior al corte. Se siguen excluyendo los estados
    permanentes no vendibles sin contrato (change rg-fix-calculo-libres-inventario-manzana).
*/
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

    -- Vendidas al corte: contrato vigente a la fecha de corte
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

    VENDIDAS_CONSTRUIDAS = COALESCE(VENDIDAS_CONSTRUIDAS, 0);
    VENDIDAS_SIN_CONSTRUIR = VENDIDAS_TOTAL - VENDIDAS_CONSTRUIDAS;

    SELECT COUNT(DISTINCT P.COD_PARCELA) FROM COSTOS_PARCELAS CCP
    INNER JOIN PARCELA P ON P.COD_PARCELA = CCP.COD_PARCELA
    WHERE CCP.OBRA_FINALIZADA = 1 AND CCP.FECHA_DESDE < :P_FECHA_CORTE AND P.COD_MANZANA = :COD_MANZANA
    INTO :CONSTRUIDAS_TOTAL;

    -- Libres al corte: sin contrato vigente al corte y con un estado que no la excluye al corte
    -- (disponible, temporal o explicado por un contrato posterior al corte).
    SELECT COUNT(*),
           SUM (IIF(EXISTS (SELECT 1 FROM COSTOS_PARCELAS CCP WHERE CCP.COD_PARCELA = P.COD_PARCELA AND CCP.OBRA_FINALIZADA = 1 AND CCP.FECHA_DESDE < :P_FECHA_CORTE), 1, 0))
    FROM PARCELA P
    INNER JOIN ESTADOS_PARCELA EP ON EP.COD_ESTADO_PARCELA = P.COD_ESTADO
    WHERE P.COD_MANZANA = :COD_MANZANA
      AND NOT EXISTS (
          SELECT 1
          FROM CONTRATOS_PARCELAS CP
          INNER JOIN CONTRATOS C
                  ON C.COD_CONTRATO = CP.COD_CONTRATO_PARCELA
          WHERE CP.COD_PARCELA = P.COD_PARCELA
            AND CP.IMPORTE_PARCELA IS NOT NULL
            AND C.FECHA <= :P_FECHA_CORTE
            AND (C.FECHA_BAJA IS NULL OR C.FECHA_BAJA > :P_FECHA_CORTE)
      )
      AND (    EP.DISPONIBLE_VENTA = 1
            OR EP.PERMANENTE = 0
            OR EXISTS (
                 SELECT 1
                 FROM CONTRATOS_PARCELAS CP
                 INNER JOIN CONTRATOS C
                         ON C.COD_CONTRATO = CP.COD_CONTRATO_PARCELA
                 WHERE CP.COD_PARCELA = P.COD_PARCELA
                   AND C.FECHA > :P_FECHA_CORTE
               )
          )
    INTO :LIBRES_TOTAL, :LIBRES_CONSTRUIDAS;

    LIBRES_CONSTRUIDAS = COALESCE(LIBRES_CONSTRUIDAS, 0);
    LIBRES_SIN_CONSTRUIR = LIBRES_TOTAL - LIBRES_CONSTRUIDAS;

    SELECT FECHA_SALIDA
    FROM FORMATO_FECHA_COMP(:P_FECHA_CORTE, 'DDMMAAAA', '/')
    INTO :FECHA_CORTE;

    SUSPEND;
  END
END^

SET TERM ; ^
