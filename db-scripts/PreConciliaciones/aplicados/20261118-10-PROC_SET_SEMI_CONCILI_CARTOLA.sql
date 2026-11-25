-- Change: sync-futuro64-conciliacion (sin change de OpenSpec) | Task: 10 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 10 - PROC_SET_SEMI_CONCILI_CARTOLA
-- Motivo: Nuevo: marca SELECCION en SEMI_CONC_CARTOLAS_BANCOS (conciliacion manual, PC-01).
-- Origen: sincronizacion de FUTURO64 (192.168.101.85:C:\JAKEMATE\BASE\FUTURO64.FDB) a pedido del desarrollador, 2026-11-18. Sin change de OpenSpec.
-- Base destino: DESARROLLO (firebird-desarrollo). Ver docs/auditorias/conciliacion-bancaria/auditoria-conciliacion-bancaria.md.
-- Inverso (no existe en DESARROLLO): DROP PROCEDURE PROC_SET_SEMI_CONCILI_CARTOLA;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_SEMI_CONCILI_CARTOLA (
    COD_SEMI_CONC_CARTOLA_BANCO INTEGER,
    ESTADO INTEGER
)
RETURNS (
    RESULTADO INTEGER
)
AS
DECLARE VARIABLE VAR_PARAM INTEGER;
BEGIN
  UPDATE SEMI_CONC_CARTOLAS_BANCOS S
  SET S.SELECCION = :ESTADO
  WHERE S.COD_SEMI_CONC_CARTOLA_BANCO= :COD_SEMI_CONC_CARTOLA_BANCO;

  RESULTADO = ROW_COUNT;
  SUSPEND;
END^

SET TERM ; ^
