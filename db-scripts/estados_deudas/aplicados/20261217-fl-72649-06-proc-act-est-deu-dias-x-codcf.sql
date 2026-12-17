-- Change: fl-ticket-72649-tarea-programada-estados-deuda | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-17
-- Recalculo del estado de deuda de UNA solicitud, invocable desde afuera (isql / tarea programada):
--   EXECUTE PROCEDURE PROC_ACT_EST_DEU_DIAS_X_CODCF(<COD_CONFIGURACION>); COMMIT;
-- Requiere PRV_ACT_EST_DEU_CONFIG_DIAS (change fl-ticket-72649-estados-deuda-por-dias).
-- Inverso: DROP PROCEDURE PROC_ACT_EST_DEU_DIAS_X_CODCF;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_ACT_EST_DEU_DIAS_X_CODCF (
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    ACTUALIZADA SMALLINT,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_ACT_EST_DEU_DIAS_X_CODCF
  Descripcion: Recalcula el estado de deuda de una solicitud de cuotas periodicas por dias
               de atraso, delegando en PRV_ACT_EST_DEU_CONFIG_DIAS. Pensado para la tarea
               programada que ejecuta una linea con COMMIT por solicitud.
               Ejecutable (sin SUSPEND). ACTUALIZADA = 1 si cambio el estado, 0 si no.
               RESULTADO = 0 solo si falta el parametro o la solicitud no existe; las
               excepciones de la base se propagan (sin WHEN).
  Ultima modificacion: 2026-12-17
*/
BEGIN
  ACTUALIZADA = 0;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (P_COD_CONFIGURACION IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta el parametro P_COD_CONFIGURACION.';
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1 FROM CONFIG_CUOTAS_PERIODICAS CO
                  WHERE CO.COD_CONFIGURACION = :P_COD_CONFIGURACION)) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'No existe la solicitud ' || P_COD_CONFIGURACION || ' en CONFIG_CUOTAS_PERIODICAS.';
    EXIT;
  END

  SELECT P.ACTUALIZADA
  FROM PRV_ACT_EST_DEU_CONFIG_DIAS (:P_COD_CONFIGURACION) P
  INTO :ACTUALIZADA;

  ACTUALIZADA = COALESCE(ACTUALIZADA, 0);
END^

SET TERM ; ^
