-- Change: dm-ticket-72610-adicional-cliente-plantilla | Task: 5.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-07
-- Change: dm-ticket-72610-adicional-cliente-plantilla (Ticket JKmate #72610)
-- Objeto: PROC_DELETE_ADIC_IND (existente, CREATE OR ALTER, misma firma)
-- Rollback DESARROLLO: rollback/dm-ticket-72610-proc-delete-adic-ind-base-prod-rollback.sql
-- Rollback Plenitud:   rollback/dm-ticket-72610-proc-delete-adic-ind-plenitud-prod-rollback.sql
-- Parte de la versión de plenitud-prod (borra y renumera también los beneficiarios de
-- CONFIG_CUOTA_PER_BENEF_TEMP). Reemplaza a aplicados/20261130-dm-ticket-72610-proc-delete-adic-ind-cliente-temp.sql,
-- que partía de DESARROLLO y no tocaba beneficiarios.
-- Cambios sobre prod:
--   1. Si no existe la fila (config, PCOD_CLIENTE, ORDEN_DET_CFG = PORDEN), se ubica el ORDEN del
--      integrante en PRE_CONFIG_CLIENTE por (config, PCOD_CLIENTE) y se usa el COD_CLIENTE de
--      CONFIG_CUOTA_PER_CLI_TEMP para ese orden (la pantalla envía la persona real y el adicional
--      está grabado con el cliente plantilla).
--   2. Los beneficiarios se borran y renumeran filtrando también por el integrante
--      (ORDEN_CONFCUOPERCLI = ORDEN de la fila del adicional), no solo por ORDEN_CONFCLISERVADIC.
--   Se mantiene la renumeración por cliente con el paso intermedio 1000000 + n y RESULTADO = 1.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_DELETE_ADIC_IND (
    PCOD_CONFIGURACION INTEGER,
    PCOD_CLIENTE INTEGER,
    PORDEN INTEGER
)
RETURNS (
    RESULTADO INTEGER,
    ERROR VARCHAR(50)
)
AS
/*
  Nombre: PROC_DELETE_ADIC_IND
  Descripción: Elimina un plan adicional individual (PORDEN = ORDEN_DET_CFG) de un integrante de una
               configuración temporal, junto con sus beneficiarios (CONFIG_CUOTA_PER_BENEF_TEMP), y
               renumera los adicionales restantes del cliente arrastrando a sus beneficiarios. Los
               beneficiarios se ubican por integrante (ORDEN_CONFCUOPERCLI) y número de adicional
               (ORDEN_CONFCLISERVADIC). Si el cliente recibido no tiene esa fila (la pantalla envía
               la persona real y el adicional está grabado con el cliente plantilla), resuelve el
               cliente del integrante: PRE_CONFIG_CLIENTE (cliente -> ORDEN) y
               CONFIG_CUOTA_PER_CLI_TEMP (ORDEN -> COD_CLIENTE).
  Última modificación: 2026-12-07 - DM - Ticket #72610 (base Plenitud prod, beneficiarios por integrante)
*/
DECLARE VARIABLE ORDEN INTEGER;
DECLARE VARIABLE ORDEN_FILA INTEGER;
DECLARE VARIABLE ORDEN_REMPLAZA INTEGER;
DECLARE VARIABLE ORDEN_INTEGRANTE INTEGER;
DECLARE VARIABLE COD_CLIENTE_TEMP INTEGER;
BEGIN
  IF (NOT EXISTS (SELECT 1
                  FROM CONFIG_CLIENTE_SERV_ADIC_TEMP C
                  WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
                  AND C.ORDEN_DET_CFG = :PORDEN
                  AND C.COD_CLIENTE = :PCOD_CLIENTE)) THEN
  BEGIN
    ORDEN_INTEGRANTE = NULL;
    COD_CLIENTE_TEMP = NULL;

    SELECT FIRST 1 P.ORDEN
    FROM PRE_CONFIG_CLIENTE P
    WHERE P.COD_CONFIGURACION = :PCOD_CONFIGURACION
    AND P.COD_CLIENTE = :PCOD_CLIENTE
    INTO :ORDEN_INTEGRANTE;

    IF (:ORDEN_INTEGRANTE IS NOT NULL) THEN
    BEGIN
      SELECT FIRST 1 T.COD_CLIENTE
      FROM CONFIG_CUOTA_PER_CLI_TEMP T
      WHERE T.COD_CONFIGURACION = :PCOD_CONFIGURACION
      AND T.ORDEN = :ORDEN_INTEGRANTE
      INTO :COD_CLIENTE_TEMP;
    END

    IF (:COD_CLIENTE_TEMP IS NOT NULL) THEN
      PCOD_CLIENTE = :COD_CLIENTE_TEMP;
  END

  -- BORRAR LOS BENEFICIARIOS DEL PLAN ADICIONAL SELECCIONADO (por integrante)
  FOR
    SELECT C.ORDEN
    FROM CONFIG_CLIENTE_SERV_ADIC_TEMP C
    WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
    AND C.ORDEN_DET_CFG = :PORDEN
    AND C.COD_CLIENTE = :PCOD_CLIENTE
    INTO :ORDEN_FILA
  DO
  BEGIN
    DELETE FROM CONFIG_CUOTA_PER_BENEF_TEMP B
    WHERE B.COD_CONFIGURACION = :PCOD_CONFIGURACION
    AND B.ORDEN_CONFCLISERVADIC = :PORDEN
    AND B.ORDEN_CONFCUOPERCLI = :ORDEN_FILA;
  END

  -- BORRAR EL PLAN ADICIONAL SELECCIONADO
  DELETE FROM CONFIG_CLIENTE_SERV_ADIC_TEMP C
  WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
  AND C.ORDEN_DET_CFG = :PORDEN
  AND C.COD_CLIENTE = :PCOD_CLIENTE;

  ORDEN_REMPLAZA = 0;
  -- REORDENAR LOS CAMPOS ORDEN (adicionales del cliente y sus beneficiarios)
  FOR
    SELECT C.ORDEN_DET_CFG, C.ORDEN
    FROM CONFIG_CLIENTE_SERV_ADIC_TEMP C
    WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
    AND C.COD_CLIENTE = :PCOD_CLIENTE
    ORDER BY C.ORDEN_DET_CFG ASC, C.ORDEN ASC
    INTO :ORDEN, :ORDEN_FILA
  DO
  BEGIN
    ORDEN_REMPLAZA = :ORDEN_REMPLAZA + 1;

    UPDATE CONFIG_CLIENTE_SERV_ADIC_TEMP C
    SET C.ORDEN_FILA_REMPLAZA = :ORDEN_REMPLAZA,
        C.ORDEN_DET_CFG = 1000000 + :ORDEN_REMPLAZA
    WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
    AND C.ORDEN_DET_CFG = :ORDEN
    AND C.ORDEN = :ORDEN_FILA
    AND C.COD_CLIENTE = :PCOD_CLIENTE;

    UPDATE CONFIG_CUOTA_PER_BENEF_TEMP B
    SET B.ORDEN_CONFCLISERVADIC = :ORDEN_REMPLAZA
    WHERE B.COD_CONFIGURACION = :PCOD_CONFIGURACION
    AND B.ORDEN_CONFCLISERVADIC = :ORDEN
    AND B.ORDEN_CONFCUOPERCLI = :ORDEN_FILA;
  END

  UPDATE CONFIG_CLIENTE_SERV_ADIC_TEMP C
  SET C.ORDEN_DET_CFG = C.ORDEN_FILA_REMPLAZA
  WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
  AND C.COD_CLIENTE = :PCOD_CLIENTE;

  RESULTADO = 1;

  SUSPEND;

END^

SET TERM ; ^
