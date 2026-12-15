-- Change: flc-estados-accionables-tickets | Task: 6.x (badges dinámicos de misTicketsInterno) | Server: manual | Aplicado: 2026-10-20
-- Nueva SP: devuelve los ESTADOS_RECLAMOS visibles como badge de filtro (VISIBLE_FILTRO=1),
-- ordenados por ORDEN_FILTRO -- debe correr después de alta-columnas-filtro-estados-reclamos.sql.
-- No es destructivo (CREATE nuevo) -> no lleva rollback aparte; el DROP inverso:
--   DROP PROCEDURE PROC_GET_ESTADOS_FILTRO;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_ESTADOS_FILTRO
RETURNS (
    COD_ESTADO_RECLAMO INTEGER,
    ESTADO VARCHAR(50)
)
AS
-- Nombre: PROC_GET_ESTADOS_FILTRO
-- Descripción: lista los estados de reclamo que misTicketsInterno debe mostrar como badge de
--   filtro, en el orden en que deben aparecer.
-- Última modificación: 2026-10-20
BEGIN
  FOR
    SELECT COD_ESTADO_RECLAMO, ESTADO
    FROM ESTADOS_RECLAMOS
    WHERE VISIBLE_FILTRO = 1
    ORDER BY ORDEN_FILTRO
    INTO :COD_ESTADO_RECLAMO, :ESTADO
  DO
  BEGIN
    SUSPEND;
  END
END
^

SET TERM ; ^
