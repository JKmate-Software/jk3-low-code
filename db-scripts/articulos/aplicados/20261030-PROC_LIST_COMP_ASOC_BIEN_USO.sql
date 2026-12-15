-- Change: rg-articulos-bienes-uso-comprobantes-compra | Task: 1.7 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-30
-- Change: rg-articulos-bienes-uso-comprobantes-compra | Task: 1.7 | Tarea D-6396 / Ticket #74905
-- SP nuevo (no existe en DESARROLLO al proponer): CREATE OR ALTER no pisa nada existente.
-- Requiere 1.3 (tabla BIENES_USO_COMP_ASOCIADOS).
-- Inverso: DROP PROCEDURE PROC_LIST_COMP_ASOC_BIEN_USO;  (antes, dar de baja el webservice homonimo)

SET TERM ^ ;

/*
  Nombre: PROC_LIST_COMP_ASOC_BIEN_USO
  Descripcion: Lista los comprobantes asociados a la compra de un bien de uso
               (BIENES_USO_COMP_ASOCIADOS) para la grilla grillaComprobantesAsociados de abm/articulos.
               Una fila por comprobante completo (ORDEN NULL, DETALLE 'Comprobante completo', TOTAL
               del comprobante) o por linea (articulo o concepto, TOTAL de la linea).
               Solo lectura: no lleva el contrato RESULTADO/MENSAJE_ERROR.
  Ultima modificacion: 2026-10-30 - Tarea D-6396 (ticket #74905)
*/
CREATE OR ALTER PROCEDURE PROC_LIST_COMP_ASOC_BIEN_USO (
    P_COD_BIEN_USO VARCHAR(50)
)
RETURNS (
    CLAVE_LINEA VARCHAR(30),
    COD_COMPROBANTE_PROVEEDOR INTEGER,
    ORDEN INTEGER,
    NRO_COMPROBANTE VARCHAR(60),
    PROVEEDOR VARCHAR(100),
    FECHA_COMPROBANTE DATE,
    DETALLE VARCHAR(200),
    TOTAL NUMERIC(18, 2),
    MONTO NUMERIC(18, 2),
    OBSERVACIONES VARCHAR(1000)
)
AS
BEGIN
  FOR
    SELECT
      BA.COD_COMPROBANTE_PROVEEDOR,
      BA.ORDEN,
      TRIM(P.NRO_COMPROBANTE),
      PR.RAZON_SOCIAL,
      P.FECHA,
      CASE WHEN BA.ORDEN IS NULL THEN 'Comprobante completo'
           ELSE COALESCE(A.DESCRIPCION, CC.DESCRIPCION, D.DETALLE) END,
      CASE WHEN BA.ORDEN IS NULL THEN P.TOTAL ELSE D.TOTAL END,
      BA.MONTO,
      BA.OBSERVACIONES
    FROM BIENES_USO_COMP_ASOCIADOS BA
    INNER JOIN COMPROBANTES_PROVEEDORES P
      ON P.COD_COMPROBANTE_PROVEEDOR = BA.COD_COMPROBANTE_PROVEEDOR
    LEFT JOIN PROVEEDORES PR
      ON PR.COD_PROVEEDOR = P.COD_PROVEEDOR
    LEFT JOIN DET_COMPROBANTES_PROVEEDORES D
      ON D.COD_COMPROBANTE_PROVEEDOR = BA.COD_COMPROBANTE_PROVEEDOR
     AND D.ORDEN = BA.ORDEN
    LEFT JOIN ARTICULOS A
      ON A.COD_ARTICULO = D.COD_ARTICULO
    LEFT JOIN CONCEPTOS_COMPRAS CC
      ON CC.COD_CONCEPTO_COMPRA = D.COD_CONCEPTO_COMPRA
    WHERE BA.COD_BIEN_USO = :P_COD_BIEN_USO
    ORDER BY P.FECHA, BA.COD_COMPROBANTE_PROVEEDOR, BA.ORDEN
    INTO :COD_COMPROBANTE_PROVEEDOR, :ORDEN, :NRO_COMPROBANTE, :PROVEEDOR, :FECHA_COMPROBANTE,
         :DETALLE, :TOTAL, :MONTO, :OBSERVACIONES
  DO
  BEGIN
    CLAVE_LINEA = :COD_COMPROBANTE_PROVEEDOR || '-' || COALESCE(:ORDEN, '');
    SUSPEND;
  END
END^

SET TERM ; ^
