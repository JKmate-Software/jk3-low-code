-- Change: dm-ticket-75712-base-descuento-solo-personas | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-11
-- =====================================================================================================
-- Change OpenSpec: dm-ticket-75712-base-descuento-solo-personas | Ticket JKmate #75712 (Plenitud)
-- Objeto NUEVO: PROC_GET_BASE_DESC_PERSONAS (público; lo invoca el webservice homónimo desde
-- abm/generacion_servicios_sociales, ActualizarRegistroSolicitud). Requiere PRV_GET_BASE_DESC_PERSONAS.
-- Inverso (después de quitar el webservice del formulario):
--   DROP PROCEDURE PROC_GET_BASE_DESC_PERSONAS;
-- =====================================================================================================

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_BASE_DESC_PERSONAS (
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    BASE_PERSONAS DECIMAL(18,3),
    TOTAL_CONFIG DECIMAL(18,3),
    FACTOR_BASE DOUBLE PRECISION,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_GET_BASE_DESC_PERSONAS
  Descripción: devuelve la base de personas, el total y el factor de base de una solicitud para
    calcular los descuentos fijos porcentuales (ticket 75712). Delega en PRV_GET_BASE_DESC_PERSONAS.
    Sin PRJ_PLENITUD devuelve FACTOR_BASE = 1.
  Última modificación: 2026-12-11 - DMEDINA - creación (ticket 75712).
*/
BEGIN
  BASE_PERSONAS = 0;
  TOTAL_CONFIG = 0;
  FACTOR_BASE = 1;
  RESULTADO = 1;
  MENSAJE_ERROR = '';

  IF (:P_COD_CONFIGURACION IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Debe indicar el código de configuración.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1
                  FROM CONFIG_CUOTAS_PERIODICAS C
                  WHERE C.COD_CONFIGURACION = :P_COD_CONFIGURACION)) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'No existe la configuración ' || :P_COD_CONFIGURACION || '.';
    SUSPEND;
    EXIT;
  END

  SELECT B.BASE_PERSONAS, B.TOTAL_CONFIG, B.FACTOR_BASE
  FROM PRV_GET_BASE_DESC_PERSONAS(:P_COD_CONFIGURACION) B
  INTO :BASE_PERSONAS, :TOTAL_CONFIG, :FACTOR_BASE;

  FACTOR_BASE = COALESCE(:FACTOR_BASE, 1);

  SUSPEND;
END^

SET TERM ; ^

COMMIT;
