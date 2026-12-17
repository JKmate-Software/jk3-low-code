-- Change: rg-ticket-75293-administrador-asientos-personal | Task: 1.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-16
-- Objeto nuevo. Inverso: DROP PROCEDURE PROC_GET_PERIODOS_LIQ_X_TIPO;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_PERIODOS_LIQ_X_TIPO (
    P_TIPO_LIQUIDACION VARCHAR(10),
    P_ANIO SMALLINT
)
RETURNS (
    COD_PERIODO INTEGER,
    ETIQUETA VARCHAR(50)
)
AS
/*
  Nombre: PROC_GET_PERIODOS_LIQ_X_TIPO
  Descripcion: Períodos de liquidación del tipo indicado y, si P_ANIO no es NULL, de ese año,
               ordenados por fecha de pago descendente (combo selPeriodo de
               abm/administrador_asientos_personal). Misma consulta que LlenarPeriodo de
               modulopersonal\uGeneradorAsientosPersonal.pas.
  Ultima modificacion: 2026-12-16
*/
BEGIN
  FOR
    SELECT PL.COD_PERIODO, PL.ETIQUETA
    FROM PERIODOS_LIQUIDACIONES PL
    WHERE PL.TIPO_LIQUIDACION = :P_TIPO_LIQUIDACION
      AND (:P_ANIO IS NULL OR PL.ANIO = :P_ANIO)
    ORDER BY PL.FECHA_PAGO DESC
    INTO :COD_PERIODO, :ETIQUETA
  DO
    SUSPEND;
END^

SET TERM ; ^
