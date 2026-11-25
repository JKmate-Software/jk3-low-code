-- Change: jr-rep-depreciacion-bienes-xfecha | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-23
-- Crea PROC_GET_AGRUP_BIENES_USO: lista para el combo Agrupacion de rep_depreciacion_bienes_xfecha
-- (112335185). Primera fila COD_AGRUPACION 0 'CUALQUIERA' (= todas) y despues las agrupaciones que
-- tienen subgrupos de bienes de uso (prefijo BU / SEBU, el mismo criterio de
-- PROC_GET_AMORTIZACION_X_FECHA), ordenadas por descripcion.
-- Objeto nuevo (no existe en DESARROLLO al 2026-11-23).
-- Inverso: DROP PROCEDURE PROC_GET_AGRUP_BIENES_USO;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_AGRUP_BIENES_USO
RETURNS (
    COD_AGRUPACION INTEGER,
    DESCRIPCION VARCHAR(100)
)
AS
BEGIN
  COD_AGRUPACION = 0;
  DESCRIPCION = 'CUALQUIERA';
  SUSPEND;

  FOR
    SELECT DISTINCT AG.COD_AGRUPACION, AG.DESCRIPCION
    FROM AGRUPACIONES AG
    INNER JOIN SUBGRUPOS S ON S.COD_AGRUPACION = AG.COD_AGRUPACION
    WHERE S.PREFIJO = 'BU' OR S.PREFIJO = 'SEBU'
    ORDER BY AG.DESCRIPCION
    INTO :COD_AGRUPACION, :DESCRIPCION
  DO
    SUSPEND;
END^

SET TERM ; ^
