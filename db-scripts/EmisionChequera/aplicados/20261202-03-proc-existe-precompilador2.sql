-- Change: fl-emision-chequera-vencimientos-datagrid | Task: 2.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-02
-- Change: fl-emision-chequera-vencimientos-datagrid | Task: 2.3 | Destino: DESARROLLO
-- Modifica PROC_EXISTE_PRECOMPILADOR2 para dejarlo igual a la base de Zunda.
-- En DESARROLLO hoy falla siempre ("Conversion error from string """): inicializa EXISTE (INTEGER) con ''.
-- La version de Zunda inicializa en 0 y busca en TABLA_PRECOMPILADORES.PRECOMPILADOR2.
-- Rollback: rollback/03-proc-existe-precompilador2-rollback.sql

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
  EXISTE = 0;

  SELECT FIRST 1 1
  FROM  TABLA_PRECOMPILADORES T
  WHERE T.PRECOMPILADOR2 = :PRECOMPILADOR
  INTO :EXISTE;


  IF((:EXISTE IS NULL) OR (:EXISTE = 0)) THEN
  BEGIN
    EXISTE = 0;
  END

  SUSPEND;

END^

SET TERM ; ^
