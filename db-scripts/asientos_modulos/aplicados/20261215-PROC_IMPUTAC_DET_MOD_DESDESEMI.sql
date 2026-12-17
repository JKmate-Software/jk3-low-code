-- Change: ap-ticket-73822-centro-costo-al-cambiar-cuenta | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-15
-- Change: ap-ticket-73822-centro-costo-al-cambiar-cuenta (tarea #7257, ticket #73822)
-- Cambio: no se restaura la distribucion de un renglon eliminado ni la de la cuenta anterior
--   de un renglon cuya cuenta cambio (quedaba huerfana en IMPUTACIONES_DET_MOD).
-- Misma firma. Rollback: db-scripts/asientos_modulos/rollback/PROC_IMPUTAC_DET_MOD_DESDESEMI-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_IMPUTAC_DET_MOD_DESDESEMI (
    COD_ASIENTO_MODULO INTEGER
)
RETURNS (
    RESULTADO INTEGER
)
AS
/*
  Nombre: PROC_IMPUTAC_DET_MOD_DESDESEMI
  Descripcion: Restaura la distribucion por centro de costo del asiento despues de grabarlo.
               Solo restaura la de los renglones que siguen existiendo con la misma cuenta.
  Ultima modificacion: 2026-12-15
*/
BEGIN
  DELETE FROM IMPUTACIONES_DET_MOD S
  WHERE S.COD_ASIENTO =:COD_ASIENTO_MODULO;

  INSERT INTO IMPUTACIONES_DET_MOD (
      COD_ASIENTO      ,        ITEM             ,
      COD_CUENTA       ,        COD_CENTRO_COSTO ,
      PORCENTAJE       ,        MONTO            ,
      ITEMDIST         ,        COD_SUCURSAL     ,
      DEBE
  )
  SELECT
      I.COD_ASIENTO    ,        I.ITEM           ,
      I.COD_CUENTA     ,        I.COD_CENTRO_COSTO ,
      I.PORCENTAJE     ,        I.MONTO          ,
      I.ITEMDIST       ,        I.COD_SUCURSAL   ,
      IIF(D.DEBE > 0, 1, 0)
  FROM SEMITMP_IMPUTACIONES_DET_MOD I
  INNER JOIN DET_ASIENTOS_MODULOS D ON D.COD_ASIENTO = I.COD_ASIENTO
    AND D.ITEM = I.ITEM AND D.COD_CUENTA = I.COD_CUENTA
  WHERE I.COD_ASIENTO = :COD_ASIENTO_MODULO;

  RESULTADO = 0;

  SUSPEND;
END^

SET TERM ; ^
