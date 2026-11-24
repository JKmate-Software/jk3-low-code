-- Change: dm-ticket-75335-reactivacion-masiva-solicitudes | Rollback de 12-proc-get-semi-react-masiva.sql
-- Version vigente de PROC_GET_SEMI_REACT_MASIVA en DESARROLLO al 2026-11-13 (task 9.1): cuerpo identico al aplicado con 20261113-07-proc-get-semi-react-masiva.sql
-- (verificado: CHAR_LENGTH(RDB$PROCEDURE_SOURCE) igual al del archivo aplicado). Restaurarla devuelve el SP a su
-- estado previo a la anulacion de cuotas.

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
