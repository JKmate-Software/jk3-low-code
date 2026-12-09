-- Change: ap-tarea-7131-devoluciones-masivas-saldos-favor | Task: 1.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-07
/*
  Change:      ap-tarea-7131-devoluciones-masivas-saldos-favor (Tarea JKmate #7131)
  Formulario:  abm/devolucion_masiva_saldos_favor
  Objeto:      PROC_DEL_SEMI_DEV_SALDOS_FAV (procedure NUEVO, webservice homonimo; design D1)
  Requiere:    02-semi_dev_saldos_favor.sql
  Inverso:     DROP PROCEDURE PROC_DEL_SEMI_DEV_SALDOS_FAV;
  Base ISO8859_1: sin literales acentuados.
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_DEL_SEMI_DEV_SALDOS_FAV (
    P_FILTRO INTEGER,
    P_COD_SALDO_A_FAVOR INTEGER
)
RETURNS (
    CANTIDAD INTEGER,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_DEL_SEMI_DEV_SALDOS_FAV
  Descripcion: Borra del lote SEMI_DEV_SALDOS_FAVOR el saldo P_COD_SALDO_A_FAVOR o, si es NULL,
    el lote completo (Limpiar, y descarte del lote despues de generar). Devuelve la cantidad de
    filas borradas.
  Ultima modificacion: 2026-12-07
*/
BEGIN
  CANTIDAD = 0;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (:P_FILTRO IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta el lote (P_FILTRO).';
    SUSPEND;
    EXIT;
  END

  DELETE FROM SEMI_DEV_SALDOS_FAVOR X
  WHERE X.FILTRO = :P_FILTRO
  AND (:P_COD_SALDO_A_FAVOR IS NULL OR X.COD_SALDO_A_FAVOR = :P_COD_SALDO_A_FAVOR);

  CANTIDAD = ROW_COUNT;
  SUSPEND;
END^

SET TERM ; ^
