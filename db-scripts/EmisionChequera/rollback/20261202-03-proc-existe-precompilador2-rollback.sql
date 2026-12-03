-- Rollback de pendientes/03-proc-existe-precompilador2.sql
-- Version vigente en DESARROLLO al 2026-12-02 (fuente leido de RDB$PROCEDURE_SOURCE por firebird-desarrollo).
-- Nota: esta version falla siempre con "Conversion error from string """ (EXISTE = '' sobre un INTEGER).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_EXISTE_PRECOMPILADOR2 (
  PRECOMPILADOR VARCHAR(50)
)
RETURNS (
  EXISTE INTEGER
)
AS
DECLARE VARIABLE VAR_PARAM INTEGER;

BEGIN

  EXISTE = '';

  SELECT       FIRST 1 1
  FROM  TABLA_PRECOMPILADORES T
  WHERE T.PRECOMPILADOR = :PRECOMPILADOR
  INTO :EXISTE;


  IF((:EXISTE IS NULL) OR (:EXISTE = '')) THEN
  BEGIN
    EXISTE = 0;
  END

  SUSPEND;

END^

SET TERM ; ^
