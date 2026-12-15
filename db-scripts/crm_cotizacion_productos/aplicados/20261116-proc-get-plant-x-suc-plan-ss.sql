-- Change: dm-ticket-74459-plantilla-por-plan-sucursal | Task: 1.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-16
-- Change: dm-ticket-74459-plantilla-por-plan-sucursal | Ticket JKmate #74459
-- SP nuevo. Requiere aplicado antes: db-scripts/plan_servicios_sociales/pendientes/plan-serv-soc-sucursales-plantilla.sql
-- Inverso: DROP PROCEDURE PROC_GET_PLANT_X_SUC_PLAN_SS;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_PLANT_X_SUC_PLAN_SS (
  P_COD_SUCURSAL INTEGER
)
RETURNS (
  COD_PLANTILLA_CUOTA_PERIODICA INTEGER,
  NOMBRE VARCHAR(50),
  RESULTADO SMALLINT,
  MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_GET_PLANT_X_SUC_PLAN_SS
  Descripcion: Devuelve las plantillas de cuota periodica distintas configuradas en
    PLAN_SERV_SOC_SUCURSALES para la sucursal indicada, en planes de servicios sociales
    vigentes a la fecha y no institucionales. Sin filas: la sucursal no tiene plantilla
    configurada. Mas de una fila: mala configuracion (la resuelve quien llama).
    Usado por la cotizacion del CRM (abm/crm_cotizacion_productos).
  Ultima modificacion: 2026-11-16 - change dm-ticket-74459-plantilla-por-plan-sucursal
*/
BEGIN
  IF (:P_COD_SUCURSAL IS NULL) THEN
  BEGIN
    COD_PLANTILLA_CUOTA_PERIODICA = NULL;
    NOMBRE = NULL;
    RESULTADO = 0;
    MENSAJE_ERROR = 'Debe indicar la sucursal.';
    SUSPEND;
    EXIT;
  END

  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  FOR
    SELECT DISTINCT PL.COD_PLANTILLA_CUOTA_PERIODICA, PL.NOMBRE
    FROM PLAN_SERV_SOC_SUCURSALES PS
    INNER JOIN PLAN_SERVICIOS_SOCIALES P
      ON P.COD_PLAN_SERVICIO_SOCIAL = PS.COD_PLAN_SERVICIO_SOCIAL
    INNER JOIN PLANTILLAS_CUOTAS_PERIODICAS PL
      ON PL.COD_PLANTILLA_CUOTA_PERIODICA = PS.COD_PLANTILLA_CUOTA_PERIODICA
    WHERE PS.COD_SUCURSAL = :P_COD_SUCURSAL
      AND P.ES_INSTITUCIONAL = 0
      AND CURRENT_DATE BETWEEN P.FECHA_VIGENCIA_DESDE AND P.FECHA_VIGENCIA_HASTA
    INTO :COD_PLANTILLA_CUOTA_PERIODICA, :NOMBRE
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
