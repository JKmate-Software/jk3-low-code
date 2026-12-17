-- Change: fl-ticket-72649-estados-deuda-por-dias | Task: 1.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-16
-- Recalcula el estado de deuda de una solicitud de cuotas periodicas por dias de atraso.
-- Inverso: DROP PROCEDURE PRV_ACT_EST_DEU_CONFIG_DIAS; (despues de borrar PROC_ACT_EST_DEU_X_DIAS)

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_ACT_EST_DEU_CONFIG_DIAS (
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    ACTUALIZADA SMALLINT
)
AS
/*
  Nombre: PRV_ACT_EST_DEU_CONFIG_DIAS
  Descripcion: Asigna a la solicitud el estado automatico (ESTADOS_DEUDAS con
               DIAS_VENCIDOS_DESDE cargado) cuyo rango contiene sus dias de atraso a hoy,
               calculados con CANT_DIAS_VENCIDOS_CUO_PER. No toca solicitudes en estado
               manual, ni si ningun rango cubre los dias, ni si el estado no cambia.
               ACTUALIZADA = 1 si cambio el estado, 0 si no.
  Precondiciones: P_COD_CONFIGURACION existe en CONFIG_CUOTAS_PERIODICAS.
  Postcondiciones: CONFIG_CUOTAS_PERIODICAS.COD_ESTADO_DEUDA de la solicitud queda en el
                   estado automatico que corresponde, o sin cambios.
  Ultima modificacion: 2026-12-16
*/
DECLARE VARIABLE V_COD_ESTADO_ACTUAL INTEGER;
DECLARE VARIABLE V_CANT_DIAS INTEGER;
DECLARE VARIABLE V_COD_ESTADO_NUEVO INTEGER;
BEGIN
  ACTUALIZADA = 0;
  V_COD_ESTADO_ACTUAL = NULL;

  /* Solo solicitudes cuyo estado actual es automatico */
  SELECT CO.COD_ESTADO_DEUDA
  FROM CONFIG_CUOTAS_PERIODICAS CO
  INNER JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = CO.COD_ESTADO_DEUDA
  WHERE CO.COD_CONFIGURACION = :P_COD_CONFIGURACION
    AND E.DIAS_VENCIDOS_DESDE IS NOT NULL
  INTO :V_COD_ESTADO_ACTUAL;

  IF (V_COD_ESTADO_ACTUAL IS NULL) THEN
  BEGIN
    SUSPEND;
    EXIT;
  END

  EXECUTE PROCEDURE CANT_DIAS_VENCIDOS_CUO_PER (:P_COD_CONFIGURACION, CURRENT_DATE)
    RETURNING_VALUES :V_CANT_DIAS;

  V_COD_ESTADO_NUEVO = NULL;

  /* 2147483647 = sin tope (DIAS_VENCIDOS_HASTA vacio) */
  SELECT FIRST 1 E.COD_ESTADO_DEUDA
  FROM ESTADOS_DEUDAS E
  WHERE E.DIAS_VENCIDOS_DESDE IS NOT NULL
    AND E.DIAS_VENCIDOS_DESDE <= :V_CANT_DIAS
    AND COALESCE(E.DIAS_VENCIDOS_HASTA, 2147483647) >= :V_CANT_DIAS
  INTO :V_COD_ESTADO_NUEVO;

  IF (V_COD_ESTADO_NUEVO IS NOT NULL AND V_COD_ESTADO_NUEVO <> V_COD_ESTADO_ACTUAL) THEN
  BEGIN
    UPDATE CONFIG_CUOTAS_PERIODICAS C
    SET C.COD_ESTADO_DEUDA = :V_COD_ESTADO_NUEVO
    WHERE C.COD_CONFIGURACION = :P_COD_CONFIGURACION;

    ACTUALIZADA = 1;
  END

  SUSPEND;
END^

SET TERM ; ^
