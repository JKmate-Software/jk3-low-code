-- Change: fl-ticket-72649-estados-deuda-por-dias | Task: 1.6 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-16
-- Recalculo masivo del estado de deuda por dias de atraso, para una tarea programada:
--   EXECUTE PROCEDURE PROC_ACT_EST_DEU_X_DIAS;
-- Inverso: DROP PROCEDURE PROC_ACT_EST_DEU_X_DIAS;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_ACT_EST_DEU_X_DIAS
RETURNS (
    CANT_ACTUALIZADAS INTEGER,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_ACT_EST_DEU_X_DIAS
  Descripcion: Recorre las solicitudes vigentes (FECHA_BAJA vacia) cuyo estado de deuda es
               automatico (ESTADOS_DEUDAS.DIAS_VENCIDOS_DESDE cargado) y recalcula su estado
               con PRV_ACT_EST_DEU_CONFIG_DIAS. Sin estados automaticos no hace nada.
               Ejecutable (sin SUSPEND) para correrlo con EXECUTE PROCEDURE desde una tarea
               programada. CANT_ACTUALIZADAS = solicitudes cuyo estado cambio.
               Las excepciones de la base se propagan (sin WHEN): la corrida se deshace entera.
  Ultima modificacion: 2026-12-16
*/
DECLARE VARIABLE V_COD_CONFIGURACION INTEGER;
DECLARE VARIABLE V_ACTUALIZADA SMALLINT;
BEGIN
  CANT_ACTUALIZADAS = 0;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  FOR
    SELECT CO.COD_CONFIGURACION
    FROM ESTADOS_DEUDAS E
    INNER JOIN CONFIG_CUOTAS_PERIODICAS CO ON CO.COD_ESTADO_DEUDA = E.COD_ESTADO_DEUDA
    WHERE E.DIAS_VENCIDOS_DESDE IS NOT NULL
      AND CO.FECHA_BAJA IS NULL
    INTO :V_COD_CONFIGURACION
  DO
  BEGIN
    V_ACTUALIZADA = 0;

    SELECT P.ACTUALIZADA
    FROM PRV_ACT_EST_DEU_CONFIG_DIAS (:V_COD_CONFIGURACION) P
    INTO :V_ACTUALIZADA;

    CANT_ACTUALIZADAS = CANT_ACTUALIZADAS + COALESCE(V_ACTUALIZADA, 0);
  END
END^

SET TERM ; ^
