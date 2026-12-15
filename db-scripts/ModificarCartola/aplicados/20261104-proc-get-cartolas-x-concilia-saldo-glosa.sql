-- Change: amo-modificar-cartola-columna-saldo | Task: 1.2 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-04
-- Change: amo-modificar-cartola-columna-saldo | Tarea JKmate #6616
-- Agrega SALDO y GLOSA (de CARTOLAS_BANCOS) como salidas de PROC_GET_CARTOLAS_X_CONCILIA,
-- al final de RETURNS. Entrada y campos actuales sin cambios.
-- Destructivo (CREATE OR ALTER de un SP existente): respaldo en
-- rollback/proc-get-cartolas-x-concilia-saldo-glosa-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_CARTOLAS_X_CONCILIA (
    COD_CONCILIACION_ENTRA INTEGER
)
RETURNS (
    COD_CARTOLA_BANCO INTEGER,
    COD_CONCILIACION_BANCARIA INTEGER,
    FECHA DATE,
    DEBE NUMERIC(18, 3),
    HABER NUMERIC(18, 3),
    CONCEPTO VARCHAR(100),
    NRO_COMPROBANTE VARCHAR(100),
    NRO_CHEQUE VARCHAR(50),
    NRO_CUPON VARCHAR(50),
    ESTADO VARCHAR(25),
    CUENTA_CORRIENTE VARCHAR(50),
    TIPO_MOVIMIENTO VARCHAR(25),
    SERIAL VARCHAR(20),
    NUMERO_FOLIO VARCHAR(10),
    COD_MOVIMIENTO_BANCO VARCHAR(20),
    PERMITE_EDITAR INTEGER,
    NRO_CARTOLA INTEGER,
    SALDO NUMERIC(18, 3),
    GLOSA VARCHAR(20)
)
AS
/*
  Nombre: PROC_GET_CARTOLAS_X_CONCILIA
  Descripción: Movimientos de cartola (CARTOLAS_BANCOS) de una conciliación bancaria, con
               PERMITE_EDITAR = 1 si el movimiento ya está conciliado
               (CARTOLAS_BANCOS_DET_CONCILIA). Alimenta GRILLA_CARATULA de abm/ModificarCartola.
  Última modificación: 2026-11-04 - se agregan SALDO y GLOSA (tarea #6616).
*/
BEGIN
  FOR
    SELECT C.COD_CARTOLA_BANCO         ,
           C.COD_CONCILIACION_BANCARIA ,
           C.FECHA                     ,
           C.DEBE                      ,
           C.HABER                     ,
           C.CONCEPTO                  ,
           C.NRO_COMPROBANTE           ,
           C.NRO_CHEQUE                ,
           C.NRO_CUPON                 ,
           C.ESTADO                    ,
           C.CUENTA_CORRIENTE          ,
           C.TIPO_MOVIMIENTO           ,
           C.SERIAL                    ,
           C.NUMERO_FOLIO              ,
           C.COD_MOVIMIENTO_BANCO      ,
           C.NRO_CARTOLA               ,
           C.SALDO                     ,
           C.GLOSA
    FROM CARTOLAS_BANCOS C
    WHERE C.COD_CONCILIACION_BANCARIA = :COD_CONCILIACION_ENTRA
    INTO :COD_CARTOLA_BANCO         ,
         :COD_CONCILIACION_BANCARIA ,
         :FECHA                     ,
         :DEBE                      ,
         :HABER                     ,
         :CONCEPTO                  ,
         :NRO_COMPROBANTE           ,
         :NRO_CHEQUE                ,
         :NRO_CUPON                 ,
         :ESTADO                    ,
         :CUENTA_CORRIENTE          ,
         :TIPO_MOVIMIENTO           ,
         :SERIAL                    ,
         :NUMERO_FOLIO              ,
         :COD_MOVIMIENTO_BANCO      ,
         :NRO_CARTOLA               ,
         :SALDO                     ,
         :GLOSA
  DO
  BEGIN
    SELECT FIRST 1 1
    FROM CARTOLAS_BANCOS_DET_CONCILIA CD
    WHERE CD.COD_CONCILIACION_BANCARIA = :COD_CONCILIACION_ENTRA
    AND CD.COD_CARTOLA_BANCO = :COD_CARTOLA_BANCO
    INTO :PERMITE_EDITAR;

    IF (:PERMITE_EDITAR IS NULL) THEN
      PERMITE_EDITAR = 0;

    SUSPEND;
  END
END^

SET TERM ; ^
