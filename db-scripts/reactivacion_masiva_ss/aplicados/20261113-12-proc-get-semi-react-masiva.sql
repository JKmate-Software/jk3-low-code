-- Change: dm-ticket-75335-reactivacion-masiva-solicitudes | Task: 9.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
-- Nueva version de PROC_GET_SEMI_REACT_MASIVA (aplicada antes con 07): agrega CANT_CUOTAS_ANULAR al final de la salida.
-- Filas analizadas de un FILTRO para la grilla GRILLAREACTIVACION del formulario abm/reactivacion_masiva_ss.
-- Requiere 10 aplicado (columna CANT_CUOTAS_ANULAR).
-- Rollback: rollback/12-proc-get-semi-react-masiva-rollback.sql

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
    PROCESADO SMALLINT,
    CANT_CUOTAS_ANULAR INTEGER
)
AS
/*
  Nombre: PROC_GET_SEMI_REACT_MASIVA
  Descripcion: devuelve las filas del CSV analizadas para el filtro indicado, en el orden del archivo.
  Ultima modificacion: 2026-11-13 - ticket 75335 (CANT_CUOTAS_ANULAR).
*/
BEGIN
  FOR
    SELECT S.NRO_FILA, S.VALOR, S.COD_CONFIGURACION, S.NRO_DOCUMENTO, S.TITULAR, S.ESTADO, S.FECHA_BAJA,
           S.CANT_INTEGRANTES, COALESCE(S.ERRORES, ''), S.PROCESADO, S.CANT_CUOTAS_ANULAR
    FROM SEMI_REACTIVACION_MASIVA S
    WHERE S.FILTRO = :P_FILTRO
    ORDER BY S.NRO_FILA
    INTO :NRO_FILA, :VALOR, :COD_CONFIGURACION, :NRO_DOCUMENTO, :TITULAR, :ESTADO, :FECHA_BAJA,
         :CANT_INTEGRANTES, :ERRORES, :PROCESADO, :CANT_CUOTAS_ANULAR
  DO
    SUSPEND;
END^

SET TERM ; ^
