-- Change: ap-ticket-73822-centro-costo-al-cambiar-cuenta | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-15
-- Change: ap-ticket-73822-centro-costo-al-cambiar-cuenta (tarea #7257, ticket #73822)
-- Cambio: el renglon se busca por (COD_ASIENTO, ITEM), sin exigir que la cuenta recibida sea la grabada.
-- Misma firma. Rollback: db-scripts/asientos_modulos/rollback/PROC_GET_RESULTO_IMP_CC-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_RESULTO_IMP_CC (
    COD_ASIENTO_MODULO INTEGER,
    COD_CUENTA_ING INTEGER,
    ITEM_ING INTEGER
)
RETURNS (
    CON_CENTRO_COSTO INTEGER,
    RESUELTO INTEGER
)
AS
/*
  Nombre: PROC_GET_RESULTO_IMP_CC
  Descripcion: Indica si el renglon del asiento lleva centro de costo con la cuenta recibida
               (CON_CENTRO_COSTO) y si su distribucion esta completa (RESUELTO). La cuenta recibida puede
               ser distinta de la grabada: el renglon se busca por asiento e item.
  Ultima modificacion: 2026-12-15
*/
DECLARE VARIABLE EXISTE INTEGER;
  DECLARE VARIABLE MONTO DOUBLE PRECISION;
  DECLARE VARIABLE SUMA_CENTRO DOUBLE PRECISION;

BEGIN
  EXISTE = NULL;
  RESUELTO  =0;
  SELECT C.ASIGNA_CENTRO_COSTO FROM CUENTAS C
  WHERE C.COD_CUENTA=:COD_CUENTA_ING
  INTO :CON_CENTRO_COSTO;
  IF (:CON_CENTRO_COSTO IS NULL) THEN
      CON_CENTRO_COSTO=0;

  SELECT MAX(1)
  FROM ASIGNACION_CENTROS_CUENTAS A
  WHERE A.COD_CUENTA = :COD_CUENTA_ING
  INTO :EXISTE ;
  IF (:EXISTE IS NULL ) THEN
  BEGIN
    RESUELTO = 0;

    SUSPEND;
  END
  ELSE
  BEGIN
    CON_CENTRO_COSTO = 1;
    MONTO = NULL;

    SELECT CASE WHEN D.DEBE >  0 THEN D.DEBE ELSE D.HABER END
    FROM DET_ASIENTOS_MODULOS D
    WHERE D.COD_ASIENTO = :COD_ASIENTO_MODULO AND D.ITEM = :ITEM_ING
    INTO :MONTO;

    IF (:MONTO IS NULL) THEN
    BEGIN
         MONTO = 0;
    END

    IF (:MONTO >0) THEN
    BEGIN
      SELECT SUM(A.MONTO)
      FROM IMPUTACIONES_DET_MOD A
      WHERE A.COD_CUENTA = :COD_CUENTA_ING
          AND A.COD_ASIENTO = :COD_ASIENTO_MODULO
          AND A.ITEM = :ITEM_ING
      INTO :SUMA_CENTRO;
      IF (:SUMA_CENTRO IS NULL) THEN
      BEGIN
        SUMA_CENTRO = 0;
      END

      IF (ABS(:MONTO - :SUMA_CENTRO) >0.1) THEN
      BEGIN
        RESUELTO = 0;
      END
      ELSE
      BEGIN
        RESUELTO = 1;
      END
      SUSPEND;
    END
    ELSE
    BEGIN
      CON_CENTRO_COSTO = 0;
      RESUELTO = 0;
      SUSPEND;
    END
  END
END^

SET TERM ; ^
