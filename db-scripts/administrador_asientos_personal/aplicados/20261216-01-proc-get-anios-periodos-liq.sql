-- Change: rg-ticket-75293-administrador-asientos-personal | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-16
-- Objeto nuevo. Inverso: DROP PROCEDURE PROC_GET_ANIOS_PERIODOS_LIQ;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_ANIOS_PERIODOS_LIQ (
    P_TIPO_LIQUIDACION VARCHAR(10)
)
RETURNS (
    ANIO SMALLINT
)
AS
/*
  Nombre: PROC_GET_ANIOS_PERIODOS_LIQ
  Descripcion: Años con períodos de liquidación del tipo indicado (combo selAnio de
               abm/administrador_asientos_personal). Misma consulta que LlenarAnio de
               modulopersonal\uGeneradorAsientosPersonal.pas.
  Ultima modificacion: 2026-12-16
*/
BEGIN
  FOR
    SELECT DISTINCT PL.ANIO
    FROM PERIODOS_LIQUIDACIONES PL
    WHERE PL.TIPO_LIQUIDACION = :P_TIPO_LIQUIDACION
      AND PL.ANIO IS NOT NULL
    ORDER BY PL.ANIO DESC
    INTO :ANIO
  DO
    SUSPEND;
END^

SET TERM ; ^
