-- Rollback de pendientes/proc-eliminar-cartola-banco-bloqueo.sql
-- Change: amo-modificar-cartola-columna-saldo | Tarea JKmate #6616
-- Estado previo de PROC_ELIMINAR_CARTOLA_BANCO, extraído con extract_ddl (jk3-DESARROLLO) el 2026-11-04.
-- Revalidar contra el DDL vigente antes de aplicar el pendiente (task 6.1).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_ELIMINAR_CARTOLA_BANCO (
    COD_CARTOLA_BANCO INTEGER
)
RETURNS (
    RESULTADO SMALLINT
)
AS
BEGIN
  DELETE FROM CARTOLAS_BANCOS WHERE COD_CARTOLA_BANCO =:COD_CARTOLA_BANCO ;
  RESULTADO=1;
END^

SET TERM ; ^
