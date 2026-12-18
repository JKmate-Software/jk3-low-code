-- Change: dreg-ticket-75786-excepciones-visacion | Task: 1.6 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-17
-- Change: dreg-ticket-75786-excepciones-visacion | Ticket JKmate #75786
-- Destino: base promed-test (lo aplica el desarrollador a mano, despues de 01-alter-visaciones-es-excepcion.sql).
-- Inverso: DROP PROCEDURE PROC_LIST_EXCEPCIONES_VISACION;
--
-- Detalle de las excepciones por orden incompleta de un cliente: una fila por visacion y articulo, de la mas
-- reciente a la mas vieja. Mismo criterio de conteo que PROC_GET_CANT_EXCEPC_VISACION (COD_CLIENTE, sin anuladas).
-- OBS_INTERNA es BLOB: se devuelve como VARCHAR (primeros 1000 caracteres) porque un BLOB grande devuelto por un
-- procedure puede llegar nulo al webservice (ver BD-02 de docs/convenciones/preferencias-formularios.md).
-- La visacion sin detalle de articulos igual aparece (LEFT JOIN), con articulo vacio.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_EXCEPCIONES_VISACION (
    P_COD_CLIENTE INTEGER
)
RETURNS (
    COD_VISACION INTEGER,
    FECHA DATE,
    COD_PROVEEDOR INTEGER,
    PRESTADOR VARCHAR(250),
    COD_ARTICULO VARCHAR(50),
    ARTICULO VARCHAR(250),
    OBS_INTERNA VARCHAR(1000),
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_LIST_EXCEPCIONES_VISACION
  Descripcion: Lista las excepciones por orden incompleta (VISACIONES.ES_EXCEPCION = 1) de un cliente, sin las
               visaciones anuladas (COMPROBANTES.ANULADO = 1), con prestador, articulo y observacion interna.
  Ultima modificacion: 2026-12-17
*/
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (P_COD_CLIENTE IS NULL) THEN
  BEGIN
    COD_VISACION = NULL;
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta el parametro P_COD_CLIENTE.';
    SUSPEND;
    EXIT;
  END

  FOR
    SELECT V.COD_VISACION,
           V.FECHA,
           V.COD_PROVEEDOR,
           P.RAZON_SOCIAL,
           D.COD_ARTICULO,
           A.DESCRIPCION,
           CAST(SUBSTRING(V.OBS_INTERNA FROM 1 FOR 1000) AS VARCHAR(1000))
    FROM VISACIONES V
    INNER JOIN COMPROBANTES CC ON CC.COD_TALONARIO = V.COD_TALONARIO
                              AND CC.NRO_COMPROBANTE = V.NRO_COMPROBANTE
    LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = V.COD_PROVEEDOR
    LEFT JOIN DET_COMPROBANTES D ON D.COD_TALONARIO = V.COD_TALONARIO
                                AND D.NRO_COMPROBANTE = V.NRO_COMPROBANTE
    LEFT JOIN ARTICULOS A ON A.COD_ARTICULO = D.COD_ARTICULO
    WHERE V.COD_CLIENTE = :P_COD_CLIENTE
      AND COALESCE(V.ES_EXCEPCION, 0) = 1
      AND COALESCE(CC.ANULADO, 0) <> 1
    ORDER BY V.FECHA DESC, V.COD_VISACION DESC
    INTO :COD_VISACION, :FECHA, :COD_PROVEEDOR, :PRESTADOR, :COD_ARTICULO, :ARTICULO, :OBS_INTERNA
  DO
    SUSPEND;
END^

SET TERM ; ^
