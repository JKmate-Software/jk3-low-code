-- Change: dm-ticket-74498-fechas-plan-individual-ss | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-17
-- Change: dm-ticket-74498-fechas-plan-individual-ss
-- Ticket JKmate: #74498
-- Objetivo: que los planes individuales (CONFIG_CLIENTE_SERV_ADIC_TEMP) nunca queden sin
-- FECHA_ALTA / FECHA_HABILITACION cuando el formulario abm/generacion_servicios_sociales no las envía.
--   FECHA_ALTA         = la enviada; si no, la que ya tenía la fila TEMP; si no, CURRENT_DATE si el
--                        integrante ya existe en CONFIG_CUOTA_PER_CLIENTES, o su FECHA_INGRESO en
--                        CONFIG_CUOTA_PER_CLI_TEMP si es nuevo (sin ingreso: CURRENT_DATE).
--   FECHA_HABILITACION = la enviada; si no, la que ya tenía la fila TEMP; si no, FECHA_ALTA.
--   FECHA_BAJA / FECHA_VENCIMIENTO_PLAN: tal cual llegan.
-- Firma: FECHA_ALTA, FECHA_BAJA, FECHA_HABILITACION y FECHA_VENCIMIENTO_PLAN pasan de VARCHAR(15) a
-- DATE (resto sin cambios). Consumidores (JKMT_DONDE_SE_USA, DESARROLLO y plenitud-prod): solo el
-- webservice PROC_SET_CONFIG_CLI_SERV_ADIC, usado por abm/generacion_servicios_sociales.
-- Requiere, en el mismo despliegue: parámetros de fecha del webservice 111121370 como Date.
-- Rollback: rollback/alter-proc-set-config-cli-serv-adic-fechas-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_CONFIG_CLI_SERV_ADIC (
    COD_CONFIGURACION INTEGER,
    ORDEN INTEGER,
    COD_CLIENTE INTEGER,
    FECHA_ALTA DATE,
    FECHA_BAJA DATE,
    COD_PLAN_SERVICIO_SOCIAL INTEGER,
    FECHA_HABILITACION DATE,
    IMPORTE NUMERIC(13, 3),
    ORDEN_DET_CFG INTEGER,
    COD_PRODUCTO INTEGER,
    COD_VENDEDOR INTEGER,
    COD_MOTIVO_SALIDA INTEGER,
    MONTO_SEGURO_VIDA NUMERIC(13, 3),
    PRECIO_FIJO INTEGER,
    IMPORTE_ORIGINAL NUMERIC(13, 3),
    ORDEN_FILA_REMPLAZA INTEGER,
    FECHA_VENCIMIENTO_PLAN DATE,
    COD_GRUPO_PLAN INTEGER
)
AS
/*
  Nombre: PROC_SET_CONFIG_CLI_SERV_ADIC
  Descripción: agrega o modifica un plan individual (servicio adicional de un integrante) en la
               configuración temporal CONFIG_CLIENTE_SERV_ADIC_TEMP. Si no recibe FECHA_ALTA conserva
               la de la fila; si no la hay, usa la fecha del día para un integrante ya guardado
               (CONFIG_CUOTA_PER_CLIENTES) o su FECHA_INGRESO para un integrante nuevo. Si no recibe
               FECHA_HABILITACION conserva la de la fila o usa FECHA_ALTA.
  Última modificación: 2026-12-17 - DM - Ticket #74498 (fechas DATE y valores por defecto)
*/
DECLARE VARIABLE FECHA_ALTA_ACTUAL DATE;
DECLARE VARIABLE FECHA_HAB_ACTUAL DATE;
DECLARE VARIABLE FECHA_INGRESO_INTEGRANTE DATE;
DECLARE VARIABLE INTEGRANTE_EXISTE SMALLINT;
BEGIN
  FECHA_ALTA_ACTUAL = NULL;
  FECHA_HAB_ACTUAL = NULL;

  -- Fechas que ya tenía la fila (edición desde la grilla de servicios)
  SELECT T.FECHA_ALTA, T.FECHA_HABILITACION
  FROM CONFIG_CLIENTE_SERV_ADIC_TEMP T
  WHERE T.COD_CONFIGURACION = :COD_CONFIGURACION
    AND T.COD_CLIENTE = :COD_CLIENTE
    AND T.ORDEN = :ORDEN
    AND T.ORDEN_DET_CFG = :ORDEN_DET_CFG
  INTO :FECHA_ALTA_ACTUAL, :FECHA_HAB_ACTUAL;

  IF (:FECHA_ALTA IS NULL) THEN
    FECHA_ALTA = :FECHA_ALTA_ACTUAL;

  IF (:FECHA_ALTA IS NULL) THEN
  BEGIN
    INTEGRANTE_EXISTE = 0;

    SELECT FIRST 1 1
    FROM CONFIG_CUOTA_PER_CLIENTES C
    WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION
      AND C.COD_CLIENTE = :COD_CLIENTE
      AND C.ORDEN = :ORDEN
    INTO :INTEGRANTE_EXISTE;

    IF (:INTEGRANTE_EXISTE = 1) THEN
      -- Integrante ya guardado: el plan se contrata hoy
      FECHA_ALTA = CURRENT_DATE;
    ELSE
    BEGIN
      -- Integrante nuevo: el plan nace con el integrante
      FECHA_INGRESO_INTEGRANTE = NULL;

      SELECT T.FECHA_INGRESO
      FROM CONFIG_CUOTA_PER_CLI_TEMP T
      WHERE T.COD_CONFIGURACION = :COD_CONFIGURACION
        AND T.COD_CLIENTE = :COD_CLIENTE
        AND T.ORDEN = :ORDEN
      INTO :FECHA_INGRESO_INTEGRANTE;

      FECHA_ALTA = COALESCE(:FECHA_INGRESO_INTEGRANTE, CURRENT_DATE);
    END
  END

  IF (:FECHA_HABILITACION IS NULL) THEN
    FECHA_HABILITACION = COALESCE(:FECHA_HAB_ACTUAL, :FECHA_ALTA);

  UPDATE OR INSERT INTO CONFIG_CLIENTE_SERV_ADIC_TEMP(
    COD_CONFIGURACION        ,  ORDEN                    ,
    COD_CLIENTE              ,  FECHA_ALTA               ,
    FECHA_BAJA               ,  COD_PLAN_SERVICIO_SOCIAL ,
    FECHA_HABILITACION       ,  IMPORTE                  ,
    ORDEN_DET_CFG            ,  COD_PRODUCTO             ,
    COD_VENDEDOR             ,  COD_MOTIVO_SALIDA        ,
    MONTO_SEGURO_VIDA        ,  PRECIO_FIJO              ,
    IMPORTE_ORIGINAL         ,  ORDEN_FILA_REMPLAZA      ,
    FECHA_VENCIMIENTO_PLAN   ,  COD_GRUPO_PLAN )
  VALUES (
    :COD_CONFIGURACION        ,  :ORDEN                    ,
    :COD_CLIENTE              ,  :FECHA_ALTA               ,
    :FECHA_BAJA               ,  :COD_PLAN_SERVICIO_SOCIAL ,
    :FECHA_HABILITACION       ,  :IMPORTE                  ,
    :ORDEN_DET_CFG            ,  :COD_PRODUCTO             ,
    :COD_VENDEDOR             ,  :COD_MOTIVO_SALIDA        ,
    :MONTO_SEGURO_VIDA        ,  :PRECIO_FIJO              ,
    :IMPORTE_ORIGINAL         ,  :ORDEN_FILA_REMPLAZA      ,
    :FECHA_VENCIMIENTO_PLAN   ,  :COD_GRUPO_PLAN );
END^

SET TERM ; ^
