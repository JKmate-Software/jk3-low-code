-- Change: ap-tarea-7131-devoluciones-masivas-saldos-favor | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-07
/*
  Change:      ap-tarea-7131-devoluciones-masivas-saldos-favor (Tarea JKmate #7131)
  Formulario:  abm/devolucion_masiva_saldos_favor
  Objeto:      PRV_GET_CTAS_DEBE_DEV_SALDO (procedure NUEVO, privado; design D3)
  Requiere:    01-ex_dev_saldos_favor.sql
  Inverso:     DROP PROCEDURE PRV_GET_CTAS_DEBE_DEV_SALDO;
               (despues de borrar PROC_GET_SEMI_DEV_SAL_PREVIEW y PROC_UPD_SEMI_DEV_SALDOS_FAV)
  Base ISO8859_1: sin literales acentuados.
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_CTAS_DEBE_DEV_SALDO (
    P_COD_SALDO_A_FAVOR INTEGER
)
RETURNS (
    COD_CUENTA_DEBE INTEGER,
    IMPORTE DECIMAL(18, 3)
)
AS
/*
  Nombre: PRV_GET_CTAS_DEBE_DEV_SALDO
  Descripcion: Lineas al debe de la devolucion de un saldo a favor: las cuentas con HABER > 0 del
    pago original del saldo (SALDOS_A_FAVOR.COD_MOVIMIENTO_FONDO), con el SALDO actual prorrateado
    por HABER de cada cuenta / suma de HABER, redondeado a 2 decimales; la ultima cuenta (por
    COD_CUENTA) lleva la diferencia, asi la suma da exactamente el saldo. Mismo criterio que
    PROC_CUENTAS_DEBE_DEV_SALFAVOR (formulario individual), con redondeo y por saldo.
  Precondiciones: el saldo existe y tiene SALDO > 0 (lo valida el llamador).
  Postcondiciones: no modifica nada. Lanza EX_DEV_SALDOS_FAVOR si el pago original no tiene
    lineas al haber.
  Ultima modificacion: 2026-12-07
*/
DECLARE VARIABLE COD_MOV_ORIGEN INTEGER;
DECLARE VARIABLE SALDO DECIMAL(18, 3);
DECLARE VARIABLE TOTAL_HABER DOUBLE PRECISION;
DECLARE VARIABLE HABER_CTA DOUBLE PRECISION;
DECLARE VARIABLE CANT_CTAS INTEGER;
DECLARE VARIABLE I INTEGER;
DECLARE VARIABLE ACUM DECIMAL(18, 3);
BEGIN
  SELECT S.COD_MOVIMIENTO_FONDO, S.SALDO
  FROM SALDOS_A_FAVOR S
  WHERE S.COD_SALDO_A_FAVOR = :P_COD_SALDO_A_FAVOR
  INTO :COD_MOV_ORIGEN, :SALDO;

  SELECT SUM(D.HABER), COUNT(DISTINCT D.COD_CUENTA)
  FROM DET_MOVIMIENTOS_FONDOS D
  WHERE D.COD_MOVIMIENTO_FONDO = :COD_MOV_ORIGEN
  AND D.HABER > 0
  INTO :TOTAL_HABER, :CANT_CTAS;

  IF (COALESCE(:TOTAL_HABER, 0) = 0) THEN
    EXCEPTION EX_DEV_SALDOS_FAVOR 'El pago original (mov. ' || COALESCE(:COD_MOV_ORIGEN, 'sin movimiento')
      || ') del saldo ' || :P_COD_SALDO_A_FAVOR || ' no tiene cuentas al haber.';

  I = 0;
  ACUM = 0;
  FOR
    SELECT D.COD_CUENTA, SUM(D.HABER)
    FROM DET_MOVIMIENTOS_FONDOS D
    WHERE D.COD_MOVIMIENTO_FONDO = :COD_MOV_ORIGEN
    AND D.HABER > 0
    GROUP BY D.COD_CUENTA
    ORDER BY D.COD_CUENTA
    INTO :COD_CUENTA_DEBE, :HABER_CTA
  DO
  BEGIN
    I = :I + 1;
    IF (:I < :CANT_CTAS) THEN
      IMPORTE = ROUND(CAST(:SALDO AS DOUBLE PRECISION) * :HABER_CTA / :TOTAL_HABER, 2);
    ELSE
      IMPORTE = :SALDO - :ACUM;

    ACUM = :ACUM + :IMPORTE;

    IF (:IMPORTE <> 0) THEN
      SUSPEND;
  END
END^

SET TERM ; ^
