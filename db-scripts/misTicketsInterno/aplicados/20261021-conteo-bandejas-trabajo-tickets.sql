-- Change: flcd-reorganizar-mis-tickets-interno | Task: (card general, pedido 2026-10-21) | Server: manual | Aplicado: 2026-10-21
-- Rollback: CREATE nuevo, no lleva archivo aparte (ver db-scripts/README.md) -- para revertir:
--   DROP PROCEDURE PROC_GET_CONTEO_BANDEJAS;
--
-- Change: flcd-reorganizar-mis-tickets-interno
-- Motivo: las cards de "Bandejas de trabajo" de abm/misTicketsInterno (CONTROL_FORM_17042217)
-- contaban sobre el mismo array que ya trae PROC_GET_TICKETS_ADMIN_PORTAL (tope P_CANTIDAD=1000),
-- lo que da conteos parciales/engañosos si hay más de 1000 tickets abiertos en el sistema (ej.
-- "En gestión: 1" cuando en realidad hay cientos). Este procedure devuelve el conteo real por
-- COD_RESULTADO_RECLAMO vía GROUP BY/COUNT en la base, sin traer ninguna fila de detalle.
--
-- Reusa exactamente la misma lógica de "último detalle por reclamo" (NOT EXISTS) y el mismo
-- criterio Abiertos/Cerrados (ESTADO IN ('FINALIZADO','CANCELADO')) que ya usan
-- PROC_GET_TICKETS_ADMIN_PORTAL y el JS de este formulario respectivamente -- sin filtro de
-- responsable/cliente/prioridad (las cards son generales, a pedido explícito del desarrollador:
-- "los cards deberían ser generales", 2026-10-21).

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
