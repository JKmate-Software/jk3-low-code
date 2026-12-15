-- Change: sync-futuro64-conciliacion (sin change de OpenSpec) | Task: 07 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 07 - PROC_GET_BANCOS
-- Motivo: Excluye bancos con ENTIDADES.FECHA_BAJA (procedimiento generico: afecta a todos los formularios que lo usan).
-- Origen: sincronizacion de FUTURO64 (192.168.101.85:C:\JAKEMATE\BASE\FUTURO64.FDB) a pedido del desarrollador, 2026-11-18. Sin change de OpenSpec.
-- Base destino: DESARROLLO (firebird-desarrollo). Ver docs/auditorias/conciliacion-bancaria/auditoria-conciliacion-bancaria.md.
-- Respaldo de la version actual de DESARROLLO: db-scripts/PreConciliaciones/rollback/07-PROC_GET_BANCOS-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_BANCOS
RETURNS (
    COD_BANCO INTEGER,
    BANCO VARCHAR(100)
)
AS
DECLARE VARIABLE VAR_PARAM INTEGER;
BEGIN
  FOR
    SELECT E.NOMBRE, B.COD_BANCO
    FROM ENTIDADES E
    INNER JOIN BANCOS B ON B.COD_BANCO = E.COD_ENTIDAD
    WHERE E.FECHA_BAJA IS NULL
    ORDER BY E.NOMBRE
    INTO :BANCO, :COD_BANCO

  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
