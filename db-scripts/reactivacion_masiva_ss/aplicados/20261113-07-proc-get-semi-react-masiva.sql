-- Change: dm-ticket-75335-reactivacion-masiva-solicitudes | Task: 2.7 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
-- Filas analizadas de un FILTRO para la grilla GRILLAREACTIVACION del formulario abm/reactivacion_masiva_ss.
-- Requiere 03 aplicado.
-- Inverso: DROP PROCEDURE PROC_GET_SEMI_REACT_MASIVA;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_SEMI_REACT_MASIVA (
    P_FILTRO INTEGER
)
RETURNS (
    NRO_FILA INTEGER,
    VALOR VARCHAR(50),
    COD_CONFIGURACION INTEGER,
    NRO_DOCUMENTO VARCHAR(30),
    TITULAR VARCHAR(100),
    ESTADO VARCHAR(50),
    FECHA_BAJA DATE,
    CANT_INTEGRANTES INTEGER,
    ERRORES VARCHAR(1000),
    PROCESADO SMALLINT
)
AS
/*
  Nombre: PROC_GET_SEMI_REACT_MASIVA
  Descripcion: devuelve las filas del CSV analizadas para el filtro indicado, en el orden del archivo.
  Ultima modificacion: 2026-11-13 - ticket 75335.
*/
BEGIN
  FOR
    SELECT S.NRO_FILA, S.VALOR, S.COD_CONFIGURACION, S.NRO_DOCUMENTO, S.TITULAR, S.ESTADO, S.FECHA_BAJA,
           S.CANT_INTEGRANTES, COALESCE(S.ERRORES, ''), S.PROCESADO
    FROM SEMI_REACTIVACION_MASIVA S
    WHERE S.FILTRO = :P_FILTRO
    ORDER BY S.NRO_FILA
    INTO :NRO_FILA, :VALOR, :COD_CONFIGURACION, :NRO_DOCUMENTO, :TITULAR, :ESTADO, :FECHA_BAJA,
         :CANT_INTEGRANTES, :ERRORES, :PROCESADO
  DO
    SUSPEND;
END^

SET TERM ; ^
