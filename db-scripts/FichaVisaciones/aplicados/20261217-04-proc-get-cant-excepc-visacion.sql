-- Change: dreg-ticket-75786-excepciones-visacion | Task: 1.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-17
-- Change: dreg-ticket-75786-excepciones-visacion | Ticket JKmate #75786
-- Destino: base promed-test (lo aplica el desarrollador a mano, despues de 01-alter-visaciones-es-excepcion.sql).
-- Inverso: DROP PROCEDURE PROC_GET_CANT_EXCEPC_VISACION;
--
-- Resumen de excepciones por orden incompleta de un cliente: cantidad y fecha de la ultima. Se cuenta por
-- VISACIONES.COD_CLIENTE y sin visaciones anuladas (COMPROBANTES.ANULADO = 1). Sin excepciones: CANTIDAD 0 y
-- ULTIMA_FECHA NULL (el SELECT con funciones de agregado siempre devuelve una fila).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_CANT_EXCEPC_VISACION (
    P_COD_CLIENTE INTEGER
)
RETURNS (
    CANTIDAD INTEGER,
    ULTIMA_FECHA DATE,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_GET_CANT_EXCEPC_VISACION
  Descripcion: Cantidad de visaciones marcadas como excepcion por orden incompleta (VISACIONES.ES_EXCEPCION = 1)
               de un cliente y fecha de la ultima, sin contar las anuladas (COMPROBANTES.ANULADO = 1).
  Ultima modificacion: 2026-12-17
*/
BEGIN
  CANTIDAD = 0;
  ULTIMA_FECHA = NULL;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (P_COD_CLIENTE IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta el parametro P_COD_CLIENTE.';
    SUSPEND;
    EXIT;
  END

  SELECT COUNT(*), MAX(V.FECHA)
  FROM VISACIONES V
  INNER JOIN COMPROBANTES CC ON CC.COD_TALONARIO = V.COD_TALONARIO
                            AND CC.NRO_COMPROBANTE = V.NRO_COMPROBANTE
  WHERE V.COD_CLIENTE = :P_COD_CLIENTE
    AND COALESCE(V.ES_EXCEPCION, 0) = 1
    AND COALESCE(CC.ANULADO, 0) <> 1
  INTO :CANTIDAD, :ULTIMA_FECHA;

  SUSPEND;
END^

SET TERM ; ^
