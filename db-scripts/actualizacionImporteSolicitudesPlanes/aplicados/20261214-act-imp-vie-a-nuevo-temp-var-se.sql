-- Change: dm-ticket-75717-extension-descuentos-renovacion-masiva | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-14
-- =====================================================================================================
-- Change OpenSpec: dm-ticket-75717-extension-descuentos-renovacion-masiva | Tarea JKmate #7223 | Ticket JKmate #75717 (Plenitud)
-- Script 1 de 5. CREATE de objeto NUEVO en DESARROLLO: ACT_IMP_VIE_A_NUEVO_TEMP_VAR_SE.
-- Copia sin cambios de plenitud-test (fuente leído el 2026-12-14): sincroniza DESARROLLO con Plenitud.
-- Lo usa ACT_CONFIG_DESDE_TEMP_JK3 (script 2).
-- Inverso: DROP PROCEDURE ACT_IMP_VIE_A_NUEVO_TEMP_VAR_SE;  (después de borrar ACT_CONFIG_DESDE_TEMP_JK3)
-- =====================================================================================================

SET TERM ^ ;

CREATE OR ALTER PROCEDURE ACT_IMP_VIE_A_NUEVO_TEMP_VAR_SE (
    COD_CONFIGURACION INTEGER,
    COD_PLAN_SERVICIO INTEGER,
    ORDEN INTEGER,
    ORDEN_ORI INTEGER,
    COD_CLIENTE INTEGER,
    SESION INTEGER
)
AS
DECLARE VARIABLE IMPORTE NUMERIC(18,3);
  DECLARE VARIABLE CODIGO INTEGER;
BEGIN

  IF(:ORDEN IS NULL) THEN
  BEGIN
    FOR
      SELECT T.CODIGO , T.IMPORTE_NUEVO
      FROM TEMP_VARIABLES_SERV_SOC T
      WHERE T.COD_CONFIGURACION = :COD_CONFIGURACION
      AND T.IMPORTE <> T.IMPORTE_NUEVO
      AND T.COD_PLAN_SERVICIO = :COD_PLAN_SERVICIO
      AND T.ORDEN IS NULL
      AND T.ORDEN_ORI = :ORDEN_ORI
      AND T.COD_CLIENTE = :COD_CLIENTE
      AND T.SESION = :SESION
      INTO :CODIGO, :IMPORTE
    DO
    BEGIN
      UPDATE TEMP_VARIABLES_SERV_SOC T
      SET T.IMPORTE = :IMPORTE
      WHERE T.CODIGO = :CODIGO;
    END
  END
  ELSE
  BEGIN
    FOR
      SELECT T.CODIGO , T.IMPORTE_NUEVO
      FROM TEMP_VARIABLES_SERV_SOC T
      WHERE T.COD_CONFIGURACION = :COD_CONFIGURACION
      AND T.IMPORTE <> T.IMPORTE_NUEVO
      AND T.COD_PLAN_SERVICIO = :COD_PLAN_SERVICIO
      AND T.ORDEN = :ORDEN
      AND T.ORDEN_ORI = :ORDEN_ORI
      AND T.COD_CLIENTE = :COD_CLIENTE
      AND T.SESION = :SESION
      INTO :CODIGO, :IMPORTE
    DO
    BEGIN
      UPDATE TEMP_VARIABLES_SERV_SOC T
      SET T.IMPORTE = :IMPORTE
      WHERE T.CODIGO = :CODIGO;
    END
  END
END^

SET TERM ; ^
