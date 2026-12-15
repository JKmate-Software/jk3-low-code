-- Change: ap-tarea-7131-devoluciones-masivas-saldos-favor | Task: 1.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-07
/*
  Change:      ap-tarea-7131-devoluciones-masivas-saldos-favor (Tarea JKmate #7131)
  Formulario:  abm/devolucion_masiva_saldos_favor
  Objeto:      PROC_SEL_SEMI_DEV_SALDOS_FAV (procedure NUEVO, webservice homonimo; design D1)
  Requiere:    02-semi_dev_saldos_favor.sql
  Inverso:     DROP PROCEDURE PROC_SEL_SEMI_DEV_SALDOS_FAV;
  Base ISO8859_1: sin literales acentuados.
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SEL_SEMI_DEV_SALDOS_FAV (
    P_FILTRO INTEGER,
    P_COD_SALDO_A_FAVOR INTEGER,
    P_SELECCION SMALLINT
)
RETURNS (
    CANTIDAD_SEL INTEGER,
    TOTAL_SEL DECIMAL(18, 3),
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_SEL_SEMI_DEV_SALDOS_FAV
  Descripcion: Fija SELECCION = P_SELECCION (0/1, no alterna) en el saldo P_COD_SALDO_A_FAVOR del
    lote, o en todo el lote si P_COD_SALDO_A_FAVOR es NULL. Devuelve la cantidad y el total
    (SALDO del lote) de los seleccionados.
  Ultima modificacion: 2026-12-07
*/
BEGIN
  CANTIDAD_SEL = 0;
  TOTAL_SEL = 0;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (:P_FILTRO IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta el lote (P_FILTRO).';
    SUSPEND;
    EXIT;
  END

  IF (:P_SELECCION IS NULL OR :P_SELECCION NOT IN (0, 1)) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'P_SELECCION debe ser 0 o 1.';
    SUSPEND;
    EXIT;
  END

  UPDATE SEMI_DEV_SALDOS_FAVOR X
  SET X.SELECCION = :P_SELECCION
  WHERE X.FILTRO = :P_FILTRO
  AND (:P_COD_SALDO_A_FAVOR IS NULL OR X.COD_SALDO_A_FAVOR = :P_COD_SALDO_A_FAVOR);

  SELECT COUNT(*), COALESCE(SUM(X.SALDO), 0)
  FROM SEMI_DEV_SALDOS_FAVOR X
  WHERE X.FILTRO = :P_FILTRO
  AND X.SELECCION = 1
  INTO :CANTIDAD_SEL, :TOTAL_SEL;

  SUSPEND;
END^

SET TERM ; ^
