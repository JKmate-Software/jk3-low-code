-- Change: sync-futuro64-conciliacion (sin change de OpenSpec) | Task: 15 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 15 - PROC_CONCILIACION_PENDIENTES
-- Motivo: Nuevo: pendientes de DET_CONCILIACIONES_PENDIENTES (decision del desarrollador; ningun formulario del circuito lo llama).
-- Origen: sincronizacion de FUTURO64 (192.168.101.85:C:\JAKEMATE\BASE\FUTURO64.FDB) a pedido del desarrollador, 2026-11-18. Sin change de OpenSpec.
-- Base destino: DESARROLLO (firebird-desarrollo). Ver docs/auditorias/conciliacion-bancaria/auditoria-conciliacion-bancaria.md.
-- Inverso (no existe en DESARROLLO): DROP PROCEDURE PROC_CONCILIACION_PENDIENTES;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_CONCILIACION_PENDIENTES (
    COD_CUENTA INTEGER,
    FECHA_DESDE DATE
)
RETURNS (
    COD_CONCILIACION_BANCARIA INTEGER,
    ORDEN INTEGER,
    FECHA DATE,
    CONCEPTO VARCHAR(50),
    TIPO_SALDO VARCHAR(5),
    IMPORTE DOUBLE PRECISION
)
AS
BEGIN

  select first 1 C.COD_CONCILIACION_BANCARIA
  from CONCILIACIONES_BANCARIAS c
  where c.COD_CUENTA_FONDO=:cod_cuenta
  and c.FECHA_EXTRACTO_HASTA <=:fecha_desde
  ORDER BY C.COD_CONCILIACION_BANCARIA DESC
  INTO :COD_CONCILIACION_BANCARIA;

  FOR
     SELECT  COALESCE(ORDEN, -1) , FECHA ,  CONCEPTO ,  TIPO_SALDO  ,   IMPORTE
     FROM DET_CONCILIACIONES_PENDIENTES C
     WHERE C.COD_CONCILIACION_BANCARIA=:COD_CONCILIACION_BANCARIA
     INTO  :ORDEN , :FECHA ,  :CONCEPTO ,  :TIPO_SALDO  ,   :IMPORTE
  DO
  BEGIN

     SUSPEND;
  END

END^

SET TERM ; ^
