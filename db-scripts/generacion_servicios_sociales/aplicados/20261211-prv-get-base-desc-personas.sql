-- Change: dm-ticket-75712-base-descuento-solo-personas | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-11
-- =====================================================================================================
-- Change OpenSpec: dm-ticket-75712-base-descuento-solo-personas | Ticket JKmate #75712 (Plenitud)
-- Objeto NUEVO: PRV_GET_BASE_DESC_PERSONAS (privado, lo usan PROC_GENERAR_GASTO_DESCUENTO_CP y
-- PROC_GET_BASE_DESC_PERSONAS). Correr ANTES de proc-get-base-desc-personas.sql y de
-- proc-generar-gasto-descuento-cp-base-personas.sql.
-- Inverso (solo después de restaurar PROC_GENERAR_GASTO_DESCUENTO_CP y borrar el público):
--   DROP PROCEDURE PRV_GET_BASE_DESC_PERSONAS;
-- =====================================================================================================

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_BASE_DESC_PERSONAS (
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    BASE_PERSONAS DECIMAL(18,3),
    TOTAL_CONFIG DECIMAL(18,3),
    FACTOR_BASE DOUBLE PRECISION
)
AS
/*
  Nombre: PRV_GET_BASE_DESC_PERSONAS
  Descripción: base de personas de una solicitud para los descuentos fijos porcentuales (ticket 75712).
    BASE_PERSONAS = suma de CONFIG_CUOTA_PER_CLIENTES.IMPORTE de los integrantes activos cuyo plan no
    es de mascota (descripción sin 'mascot' ni 'plenipet', mismo criterio que PROC_ANAL_CERT_PLENITUD).
    TOTAL_CONFIG = TOTAL_IMPORTE_CONFIG (integrantes + adicionales individuales + adicionales grupales).
    FACTOR_BASE = BASE_PERSONAS / TOTAL_CONFIG, acotado a [0, 1].
    Sin PRJ_PLENITUD, o con TOTAL_CONFIG <= 0, FACTOR_BASE = 1 (el descuento se calcula sobre el total).
  Precondiciones: P_COD_CONFIGURACION existe (lo valida el llamador).
  Postcondiciones: una sola fila; no modifica datos.
  Última modificación: 2026-12-11 - DMEDINA - creación (ticket 75712).
*/
DECLARE VARIABLE ES_PLENITUD SMALLINT;
BEGIN
  BASE_PERSONAS = 0;
  TOTAL_CONFIG = 0;
  FACTOR_BASE = 1;
  ES_PLENITUD = 0;

  SELECT FIRST 1 1
  FROM TABLA_PRECOMPILADORES T
  WHERE T.PRECOMPILADOR = 'PRJ_PLENITUD'
  INTO :ES_PLENITUD;

  ES_PLENITUD = COALESCE(:ES_PLENITUD, 0);

  IF (:ES_PLENITUD = 1) THEN
  BEGIN
    SELECT TC.TOTAL
    FROM TOTAL_IMPORTE_CONFIG(:P_COD_CONFIGURACION) TC
    INTO :TOTAL_CONFIG;

    -- Integrante sin plan: cuenta como persona
    SELECT COALESCE(SUM(C.IMPORTE), 0)
    FROM CONFIG_CUOTA_PER_CLIENTES C
    LEFT JOIN PLAN_SERVICIOS_SOCIALES P ON P.COD_PLAN_SERVICIO_SOCIAL = C.COD_PLAN_SERVICIO
    WHERE C.COD_CONFIGURACION = :P_COD_CONFIGURACION
      AND C.FECHA_SALIDA IS NULL
      AND COALESCE(P.DESCRIPCION, '') NOT CONTAINING 'mascot'
      AND COALESCE(P.DESCRIPCION, '') NOT CONTAINING 'plenipet'
    INTO :BASE_PERSONAS;

    TOTAL_CONFIG = COALESCE(:TOTAL_CONFIG, 0);
    BASE_PERSONAS = COALESCE(:BASE_PERSONAS, 0);

    IF (:TOTAL_CONFIG > 0) THEN
    BEGIN
      FACTOR_BASE = CAST(:BASE_PERSONAS AS DOUBLE PRECISION) / :TOTAL_CONFIG;
      IF (:FACTOR_BASE > 1) THEN
        FACTOR_BASE = 1;
      IF (:FACTOR_BASE < 0) THEN
        FACTOR_BASE = 0;
    END
  END

  SUSPEND;
END^

SET TERM ; ^

COMMIT;
