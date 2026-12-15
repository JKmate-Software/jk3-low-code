-- Change: dm-ticket-72610-adicional-cliente-plantilla | Task: 2.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-30
-- Change: dm-ticket-72610-adicional-cliente-plantilla (Ticket JKmate #72610)
-- Objeto: PROC_GET_ADIC_IND (existente, CREATE OR ALTER, misma firma)
-- Rollback: db-scripts/100841137-modificarcontratos/rollback/dm-ticket-72610-proc-get-adic-ind-cliente-temp-rollback.sql
-- Cambio: si no hay adicionales para (config, PCOD_CLIENTE, PORDEN), se usa el COD_CLIENTE del
-- integrante en CONFIG_CUOTA_PER_CLI_TEMP por (config, PORDEN). Con el cliente recibido con filas,
-- el resultado no cambia.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_ADIC_IND (
    PCOD_CONFIGURACION INTEGER,
    PCOD_CLIENTE INTEGER,
    PORDEN INTEGER
)
RETURNS (
    COD_CONFIGURACION INTEGER,
    COD_CLIENTE INTEGER,
    ORDEN INTEGER,
    ORDEN_PLAN INTEGER,
    COD_PLAN INTEGER,
    NOMBRE_PLAN VARCHAR(80),
    IMPORTE DOUBLE PRECISION,
    IMPORTE_ORIGINAL DOUBLE PRECISION,
    MONTO_SEGURO_VIDA DOUBLE PRECISION,
    FECHA_HABILITACION DATE
)
AS
/*
  Nombre: PROC_GET_ADIC_IND
  Descripción: Lista los planes adicionales individuales (CONFIG_CLIENTE_SERV_ADIC_TEMP) de un
               integrante de una configuración temporal. Si el cliente recibido no tiene adicionales
               para ese orden (la pantalla envía la persona real y el adicional está grabado con el
               cliente plantilla), usa el COD_CLIENTE del integrante en CONFIG_CUOTA_PER_CLI_TEMP.
  Última modificación: 2026-11-30 - DM - Ticket #72610 (resolución del cliente por orden)
*/
DECLARE VARIABLE VAR_PARAM INTEGER;
DECLARE VARIABLE COD_CLIENTE_TEMP INTEGER;
BEGIN
  IF (NOT EXISTS (SELECT 1
                  FROM CONFIG_CLIENTE_SERV_ADIC_TEMP C
                  WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
                  AND C.COD_CLIENTE = :PCOD_CLIENTE
                  AND C.ORDEN = :PORDEN)) THEN
  BEGIN
    COD_CLIENTE_TEMP = NULL;

    SELECT FIRST 1 T.COD_CLIENTE
    FROM CONFIG_CUOTA_PER_CLI_TEMP T
    WHERE T.COD_CONFIGURACION = :PCOD_CONFIGURACION
    AND T.ORDEN = :PORDEN
    INTO :COD_CLIENTE_TEMP;

    IF (:COD_CLIENTE_TEMP IS NOT NULL) THEN
      PCOD_CLIENTE = :COD_CLIENTE_TEMP;
  END

  FOR
    SELECT P.COD_PLAN_SERVICIO_SOCIAL, P.DESCRIPCION , C.COD_CLIENTE , C.COD_CONFIGURACION, C.ORDEN, C.ORDEN_DET_CFG,
           COALESCE(C.IMPORTE_ORIGINAL, 0), COALESCE(C.IMPORTE, 0), COALESCE(C.MONTO_SEGURO_VIDA, 0), C.FECHA_HABILITACION
    FROM CONFIG_CLIENTE_SERV_ADIC_TEMP C
    INNER JOIN CLIENTES CL ON CL.COD_CLIENTE = C.COD_CLIENTE
    INNER JOIN PLAN_SERVICIOS_SOCIALES P ON P.COD_PLAN_SERVICIO_SOCIAL = C.COD_PLAN_SERVICIO_SOCIAL
    WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
    AND C.COD_CLIENTE = :PCOD_CLIENTE
    AND C.ORDEN = :PORDEN
    INTO :COD_PLAN, :NOMBRE_PLAN,  :COD_CLIENTE, :COD_CONFIGURACION, :ORDEN, :ORDEN_PLAN,
    :IMPORTE_ORIGINAL, :IMPORTE, :MONTO_SEGURO_VIDA, :FECHA_HABILITACION
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
