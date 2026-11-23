-- Change: sync-futuro64-conciliacion (sin change de OpenSpec) | Task: 09 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 09 - PROC_SET_SEMI_CONCILI_BANCARIA
-- Motivo: Nuevo: marca SELECCION en SEMI_CONCILIACIONES_BANCARIAS (conciliacion manual, PC-01).
-- Origen: sincronizacion de FUTURO64 (192.168.101.85:C:\JAKEMATE\BASE\FUTURO64.FDB) a pedido del desarrollador, 2026-11-18. Sin change de OpenSpec.
-- Base destino: DESARROLLO (firebird-desarrollo). Ver docs/auditorias/conciliacion-bancaria/auditoria-conciliacion-bancaria.md.
-- Inverso (no existe en DESARROLLO): DROP PROCEDURE PROC_SET_SEMI_CONCILI_BANCARIA;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_SEMI_CONCILI_BANCARIA (
    COD_SEMI_CONCILIACION_BANCARTIA INTEGER,
    ESTADO INTEGER
)
RETURNS (
    RESULTADO INTEGER
)
AS
DECLARE VARIABLE VAR_PARAM INTEGER;
BEGIN
  UPDATE SEMI_CONCILIACIONES_BANCARIAS S
  SET S.SELECCION = :ESTADO
  WHERE S.COD_SEMI_CONCILIACION_BANCARTIA= :COD_SEMI_CONCILIACION_BANCARTIA;

  RESULTADO = ROW_COUNT;
  SUSPEND;
END^

SET TERM ; ^
