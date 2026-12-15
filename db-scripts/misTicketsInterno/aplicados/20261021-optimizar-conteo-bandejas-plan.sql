-- Change: flcd-reorganizar-mis-tickets-interno | Task: (optimización conteo general, pedido 2026-10-21) | Server: manual | Aplicado: 2026-10-21
-- Rollback: db-scripts/misTicketsInterno/rollback/20261021-conteo-bandejas-trabajo-tickets-plan-rollback.sql
-- (DDL actual del procedure, extraído antes de este ALTER)
--
-- Change: flcd-reorganizar-mis-tickets-interno
-- Motivo: PROC_GET_CONTEO_BANDEJAS (aplicado 2026-10-21) queda colgado/muy lento en uso real --
-- confirmado en vivo: 5 llamadas consecutivas quedaron en estado "pending" sin resolver tras 20+
-- segundos. A diferencia de PROC_GET_TICKETS_ADMIN_PORTAL (mismo patrón NOT EXISTS correlacionado
-- sobre DET_RECLAMOS_CLIENTES), este procedure no especificaba ningún PLAN, dejando que el
-- optimizador decida -- probablemente escaneando toda la tabla en el NOT EXISTS, una vez por cada
-- fila. Se agrega el mismo PLAN que ya usa PROC_GET_TICKETS_ADMIN_PORTAL para ese sub-SELECT.
--
-- Único cambio respecto a la versión aplicada: el PLAN (D2 INDEX (PK_DET_RECLAMOS_CLIENTES)) dentro
-- del NOT EXISTS. La query externa no lleva PLAN propio (a diferencia del NOT EXISTS, de todos modos
-- tiene que recorrer toda DET_RECLAMOS_CLIENTES para el COUNT/GROUP BY -- forzar un índice ahí
-- podría ser contraproducente frente a un scan secuencial). El resto del cuerpo queda igual.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_CONTEO_BANDEJAS (
    P_MOSTRAR_CERRADOS SMALLINT
)
RETURNS (
    COD_RESULTADO_RECLAMO INTEGER,
    CANTIDAD INTEGER,
    CANTIDAD_SIN_MOVIMIENTO INTEGER
)
AS
BEGIN
  FOR
    SELECT
      D.COD_RESULTADO_RECLAMO,
      COUNT(*),
      SUM(IIF(D.FECHA_ORDEN < CURRENT_TIMESTAMP - 7, 1, 0))
    FROM DET_RECLAMOS_CLIENTES D
    JOIN RESULTADOS_RECLAMOS RR
      ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
    JOIN ESTADOS_RECLAMOS ER
      ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
    WHERE NOT EXISTS (
        SELECT 1
        FROM DET_RECLAMOS_CLIENTES D2
        WHERE D2.COD_RECLAMO = D.COD_RECLAMO
          AND (
               D2.FECHA_ORDEN > D.FECHA_ORDEN
            OR (D2.FECHA_ORDEN = D.FECHA_ORDEN AND D2.COD_MENSAJE_CLIENTE > D.COD_MENSAJE_CLIENTE)
          )
        PLAN (D2 INDEX (PK_DET_RECLAMOS_CLIENTES))
      )
      AND (
        (COALESCE(:P_MOSTRAR_CERRADOS, 0) = 1 AND ER.ESTADO IN ('FINALIZADO', 'CANCELADO'))
        OR
        (COALESCE(:P_MOSTRAR_CERRADOS, 0) = 0 AND ER.ESTADO NOT IN ('FINALIZADO', 'CANCELADO'))
      )
    GROUP BY D.COD_RESULTADO_RECLAMO
    INTO :COD_RESULTADO_RECLAMO, :CANTIDAD, :CANTIDAD_SIN_MOVIMIENTO
  DO
    SUSPEND;
END
^

SET TERM ; ^
