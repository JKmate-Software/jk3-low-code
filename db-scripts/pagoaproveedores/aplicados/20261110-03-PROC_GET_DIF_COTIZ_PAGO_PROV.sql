-- Change: ap-ticket-74481-pago-proveedores-dif-cotizacion | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-10
-- Objeto nuevo. Inverso: DROP PROCEDURE PROC_GET_DIF_COTIZ_PAGO_PROV;
-- (antes borrar el webservice PROC_GET_DIF_COTIZ_PAGO_PROV)
-- Requiere: 02-PROC_GET_SEMI_PAGO_X_FILTRO.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_DIF_COTIZ_PAGO_PROV (
    P_COD_FILTRO INTEGER,
    P_COD_EMPRESA INTEGER
)
RETURNS (
    DIFERENCIA_COTIZACION DECIMAL(18,3),
    COD_CUENTA INTEGER,
    DESCRIPCION VARCHAR(50),
    ES_DEBE SMALLINT,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_GET_DIF_COTIZ_PAGO_PROV
  Descripcion: Diferencia de cotizacion total de un pago a proveedores (ticket 74481) y cuenta
    de fondos donde imputarla. Suma DIFERENCIA_COTIZACION de PROC_GET_SEMI_PAGO_X_FILTRO
    (misma formula que ve la grilla). Si la suma es > 0 usa la primera CUENTAS_FONDOS de la
    empresa con ES_DIF_COTIZACION_DEBE = 1 (ES_DEBE = 1); si es < 0, la primera con
    ES_DIF_COTIZACION_HABER = 1 (ES_DEBE = 0); si es 0 no devuelve cuenta. Error si hay
    diferencia y falta la cuenta.
  Ultima modificacion: 2026-10-23 - ticket 74481
*/
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  COD_CUENTA = NULL;
  DESCRIPCION = NULL;
  ES_DEBE = NULL;

  IF (:P_COD_FILTRO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta el filtro del pago.';
    SUSPEND;
    EXIT;
  END

  SELECT COALESCE(SUM(P.DIFERENCIA_COTIZACION), 0)
  FROM PROC_GET_SEMI_PAGO_X_FILTRO(:P_COD_FILTRO, NULL, NULL, NULL) P
  INTO :DIFERENCIA_COTIZACION;

  IF (:DIFERENCIA_COTIZACION <> 0) THEN
  BEGIN
    IF (:P_COD_EMPRESA IS NULL) THEN
    BEGIN
      MENSAJE_ERROR = 'Falta la empresa para imputar la diferencia de cotizacion.';
      SUSPEND;
      EXIT;
    END

    IF (:DIFERENCIA_COTIZACION > 0) THEN
    BEGIN
      ES_DEBE = 1;
      SELECT FIRST 1 C.COD_CUENTA, C.DESCRIPCION
      FROM CUENTAS_FONDOS C
      WHERE C.COD_EMPRESA = :P_COD_EMPRESA
      AND C.ES_DIF_COTIZACION_DEBE = 1
      ORDER BY C.COD_CUENTA
      INTO :COD_CUENTA, :DESCRIPCION;
    END
    ELSE
    BEGIN
      ES_DEBE = 0;
      SELECT FIRST 1 C.COD_CUENTA, C.DESCRIPCION
      FROM CUENTAS_FONDOS C
      WHERE C.COD_EMPRESA = :P_COD_EMPRESA
      AND C.ES_DIF_COTIZACION_HABER = 1
      ORDER BY C.COD_CUENTA
      INTO :COD_CUENTA, :DESCRIPCION;
    END

    IF (:COD_CUENTA IS NULL) THEN
    BEGIN
      MENSAJE_ERROR = 'El pago tiene una diferencia de cotizacion de ' || :DIFERENCIA_COTIZACION
        || ' y la empresa no tiene una cuenta de fondos marcada como diferencia de cotizacion '
        || IIF(:ES_DEBE = 1, 'al debe (ES_DIF_COTIZACION_DEBE).', 'al haber (ES_DIF_COTIZACION_HABER).');
      SUSPEND;
      EXIT;
    END
  END

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
