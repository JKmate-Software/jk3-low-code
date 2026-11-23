-- Change: sync-futuro64-conciliacion (sin change de OpenSpec) | Task: 13 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 13 - PROC_ELIMINAR_CONCILIADOS
-- Motivo: Nuevo: boton Eliminar del modal. Borra TODO CARTOLAS_BANCOS_DET_CONCILIA y DET_CONCILIACIONES_BANCARIAS del periodo (decision del desarrollador).
-- Origen: sincronizacion de FUTURO64 (192.168.101.85:C:\JAKEMATE\BASE\FUTURO64.FDB) a pedido del desarrollador, 2026-11-18. Sin change de OpenSpec.
-- Base destino: DESARROLLO (firebird-desarrollo). Ver docs/auditorias/conciliacion-bancaria/auditoria-conciliacion-bancaria.md.
-- Inverso (no existe en DESARROLLO): DROP PROCEDURE PROC_ELIMINAR_CONCILIADOS;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_ELIMINAR_CONCILIADOS (
    COD_CONCILIACION_BANCARIA INTEGER
)
RETURNS (
    RESULTADO SMALLINT
)
AS
BEGIN

  DELETE FROM CARTOLAS_BANCOS_DET_CONCILIA CB
  WHERE CB.COD_CONCILIACION_BANCARIA = :COD_CONCILIACION_BANCARIA;

  DELETE FROM DET_CONCILIACIONES_BANCARIAS DC
  WHERE DC.COD_CONCILIACION_BANCARIA = :COD_CONCILIACION_BANCARIA ;

  RESULTADO=1;
  SUSPEND;
END^

SET TERM ; ^
