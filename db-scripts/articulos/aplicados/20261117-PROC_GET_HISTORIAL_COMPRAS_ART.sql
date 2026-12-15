-- Change: pg-articulos-historial-precios-nro-comprobante | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-17
-- Change: pg-articulos-historial-precios-nro-comprobante
-- Modifica PROC_GET_HISTORIAL_COMPRAS_ART (existente, usado por el webservice getHistorialComprasArt
-- de abm/articulos): agrega la salida NRO_COMPROBANTE, filtra por el parametro :COD_ARTICULO
-- (antes comparaba la columna consigo misma) y trata FECHA_DESDE NULL como sin limite de fecha.
-- Firma de entrada sin cambios.
-- Inverso: rollback/PROC_GET_HISTORIAL_COMPRAS_ART-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_HISTORIAL_COMPRAS_ART (
    COD_ARTICULO VARCHAR(50),
    FECHA_DESDE DATE
)
RETURNS (
    PROVEEDOR VARCHAR(100),
    FECHA TIMESTAMP,
    PRECIO NUMERIC(12, 3),
    CANTIDAD DOUBLE PRECISION,
    TOTAL DOUBLE PRECISION,
    NRO_COMPROBANTE VARCHAR(15)
)
AS
/*
  Nombre: PROC_GET_HISTORIAL_COMPRAS_ART
  Descripcion: Ultimas 10 compras a proveedores de un articulo (mas recientes primero), con el
               numero de comprobante. FECHA_DESDE NULL = sin limite de fecha.
  Ultima modificacion: 2026-11-16 - historial de precios en navegacion y Nro. comprobante
*/
BEGIN
  FOR
    SELECT FIRST 10
        P.RAZON_SOCIAL, C.FECHA, D.IMPORTE, D.CANTIDAD, D.TOTAL, TRIM(C.NRO_COMPROBANTE)
    FROM COMPROBANTES_PROVEEDORES C
    INNER JOIN DET_COMPROBANTES_PROVEEDORES D ON D.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR
    INNER JOIN PROVEEDORES P ON P.COD_PROVEEDOR = C.COD_PROVEEDOR
    WHERE D.COD_ARTICULO = :COD_ARTICULO
      AND (:FECHA_DESDE IS NULL OR C.FECHA >= :FECHA_DESDE)
    ORDER BY C.FECHA DESC
    INTO :PROVEEDOR, :FECHA, :PRECIO, :CANTIDAD, :TOTAL, :NRO_COMPROBANTE
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
