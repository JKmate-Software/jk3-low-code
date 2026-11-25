-- Change: dreg-preconciliacion-entendible | Task: 1.9 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- 08 - PROC_SET_TOLERANCIA_CUENTA (nuevo). Requiere 01. Base destino: DESARROLLO.
-- Inverso: DROP PROCEDURE PROC_SET_TOLERANCIA_CUENTA;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_TOLERANCIA_CUENTA (
    P_COD_CUENTA INTEGER,
    P_DIAS INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_SET_TOLERANCIA_CUENTA
  Descripción: Guarda en CUENTAS_FONDOS.DIAS_TOLERANCIA_CONCILIACION los días de diferencia que admite
    la conciliación automática para la cuenta (0 a 15). RESULTADO = 0 con MENSAJE_ERROR si la cuenta
    no existe o el valor está fuera de rango.
  Última modificación: 2026-11-20 dreg - change dreg-preconciliacion-entendible: creación.
*/
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF (:P_DIAS IS NULL OR :P_DIAS < 0 OR :P_DIAS > 15) THEN
  BEGIN
    MENSAJE_ERROR = 'La tolerancia tiene que ser un número de días entre 0 y 15.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS(SELECT 1 FROM CUENTAS_FONDOS CF WHERE CF.COD_CUENTA = :P_COD_CUENTA)) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe la cuenta elegida.';
    SUSPEND;
    EXIT;
  END

  UPDATE CUENTAS_FONDOS CF
  SET CF.DIAS_TOLERANCIA_CONCILIACION = :P_DIAS
  WHERE CF.COD_CUENTA = :P_COD_CUENTA;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
