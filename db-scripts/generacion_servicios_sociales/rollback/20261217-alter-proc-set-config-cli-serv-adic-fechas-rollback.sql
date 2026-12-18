-- Change: dm-ticket-74498-fechas-plan-individual-ss (ticket JKmate #74498) | Task: 1.3 (respaldo de 2.1)
-- Respaldo de PROC_SET_CONFIG_CLI_SERV_ADIC tal como estaba en DESARROLLO el 2026-12-17, antes del
-- cambio a DATE de las fechas y de los valores por defecto. Extraído con extract_ddl de jk3-DESARROLLO
-- (igual al de plenitud-prod). Para revertir, además del SP: volver a VarChar(15) los parámetros
-- FECHA_ALTA, FECHA_BAJA, FECHA_HABILITACION y FECHA_VENCIMIENTO_PLAN del webservice 111121370.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_CONFIG_CLI_SERV_ADIC (
    COD_CONFIGURACION INTEGER,
    ORDEN INTEGER,
    COD_CLIENTE INTEGER,
    FECHA_ALTA VARCHAR(15),
    FECHA_BAJA VARCHAR(15),
    COD_PLAN_SERVICIO_SOCIAL INTEGER,
    FECHA_HABILITACION VARCHAR(15),
    IMPORTE NUMERIC(13, 3),
    ORDEN_DET_CFG INTEGER,
    COD_PRODUCTO INTEGER,
    COD_VENDEDOR INTEGER,
    COD_MOTIVO_SALIDA INTEGER,
    MONTO_SEGURO_VIDA NUMERIC(13, 3),
    PRECIO_FIJO INTEGER,
    IMPORTE_ORIGINAL NUMERIC(13, 3),
    ORDEN_FILA_REMPLAZA INTEGER,
    FECHA_VENCIMIENTO_PLAN VARCHAR(15),
    COD_GRUPO_PLAN INTEGER
)
AS
BEGIN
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
