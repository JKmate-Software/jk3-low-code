-- Change: rg-articulos-bienes-uso-comprobantes-compra | Task: 1.6 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-30
-- Change: rg-articulos-bienes-uso-comprobantes-compra | Task: 1.6 | Tarea D-6396 / Ticket #74905
-- SP nuevo (no existe en DESARROLLO al proponer): CREATE OR ALTER no pisa nada existente.
-- Inverso: DROP PROCEDURE PROC_LIST_FACT_COMPRA;  (antes, dar de baja los browsers
--          BROW_PROC_LIST_FACT_COMPRA y BROW_PROC_LIST_FACT_COMPRA_LIN)

SET TERM ^ ;

/*
  Nombre: PROC_LIST_FACT_COMPRA
  Descripcion: Facturas de proveedor no anuladas (COMPROBANTES_PROVEEDORES con ANULADO = 0 y
               TIPOS_COMPROBANTES.TIPO_COMPROBANTE = 'Factura') para los buscadores de abm/articulos
               (bienes de uso). Por cada comprobante devuelve una fila con ORDEN NULL ("Comprobante
               completo", TOTAL del comprobante); con P_CON_LINEAS = 1 agrega a continuacion una fila
               por cada linea de DET_COMPROBANTES_PROVEEDORES (articulo o concepto, TOTAL de la linea).
               P_CON_LINEAS = 0: buscador de la factura de compra del bien (BROW_PROC_LIST_FACT_COMPRA).
               P_CON_LINEAS = 1: buscador de comprobantes asociados (BROW_PROC_LIST_FACT_COMPRA_LIN).
               Filtros opcionales (NULL o vacio = sin filtro): proveedor, numero de comprobante
               (contiene) y rango de fechas. Orden: fecha descendente.
               Solo lectura: no lleva el contrato RESULTADO/MENSAJE_ERROR.
  Ultima modificacion: 2026-10-30 - Tarea D-6396 (ticket #74905)
*/
CREATE OR ALTER PROCEDURE PROC_LIST_FACT_COMPRA (
    P_COD_PROVEEDOR INTEGER,
    P_NRO_COMPROBANTE VARCHAR(60),
    P_FECHA_DESDE DATE,
    P_FECHA_HASTA DATE,
    P_CON_LINEAS SMALLINT
)
RETURNS (
    CLAVE_LINEA VARCHAR(30),
    COD_COMPROBANTE_PROVEEDOR INTEGER,
    ORDEN INTEGER,
    NRO_COMPROBANTE VARCHAR(60),
    PROVEEDOR VARCHAR(100),
    FECHA_COMPROBANTE DATE,
    DETALLE VARCHAR(200),
    TOTAL NUMERIC(18, 2)
)
AS
BEGIN
  IF (TRIM(COALESCE(:P_NRO_COMPROBANTE, '')) = '') THEN
    P_NRO_COMPROBANTE = NULL;

  FOR
    SELECT
      P.COD_COMPROBANTE_PROVEEDOR,
      TRIM(P.NRO_COMPROBANTE),
      PR.RAZON_SOCIAL,
      P.FECHA,
      P.TOTAL
    FROM COMPROBANTES_PROVEEDORES P
    INNER JOIN TIPOS_COMPROBANTES TC
      ON TC.COD_TIPO_COMPROBANTE = P.COD_TIPO_COMPROBANTE
    LEFT JOIN PROVEEDORES PR
      ON PR.COD_PROVEEDOR = P.COD_PROVEEDOR
    WHERE P.ANULADO = 0
      AND TC.TIPO_COMPROBANTE = 'Factura'
      AND (:P_COD_PROVEEDOR IS NULL OR P.COD_PROVEEDOR = :P_COD_PROVEEDOR)
      AND (:P_NRO_COMPROBANTE IS NULL OR P.NRO_COMPROBANTE CONTAINING :P_NRO_COMPROBANTE)
      AND (:P_FECHA_DESDE IS NULL OR P.FECHA >= :P_FECHA_DESDE)
      AND (:P_FECHA_HASTA IS NULL OR P.FECHA <= :P_FECHA_HASTA)
    ORDER BY P.FECHA DESC, P.COD_COMPROBANTE_PROVEEDOR DESC
    INTO :COD_COMPROBANTE_PROVEEDOR, :NRO_COMPROBANTE, :PROVEEDOR, :FECHA_COMPROBANTE, :TOTAL
  DO
  BEGIN
    /* Fila del comprobante completo */
    ORDEN = NULL;
    DETALLE = 'Comprobante completo';
    CLAVE_LINEA = :COD_COMPROBANTE_PROVEEDOR || '-';
    SUSPEND;

    IF (COALESCE(:P_CON_LINEAS, 0) = 1) THEN
    BEGIN
      FOR
        SELECT
          D.ORDEN,
          COALESCE(A.DESCRIPCION, CC.DESCRIPCION, D.DETALLE),
          D.TOTAL
        FROM DET_COMPROBANTES_PROVEEDORES D
        LEFT JOIN ARTICULOS A
          ON A.COD_ARTICULO = D.COD_ARTICULO
        LEFT JOIN CONCEPTOS_COMPRAS CC
          ON CC.COD_CONCEPTO_COMPRA = D.COD_CONCEPTO_COMPRA
        WHERE D.COD_COMPROBANTE_PROVEEDOR = :COD_COMPROBANTE_PROVEEDOR
        ORDER BY D.ORDEN
        INTO :ORDEN, :DETALLE, :TOTAL
      DO
      BEGIN
        CLAVE_LINEA = :COD_COMPROBANTE_PROVEEDOR || '-' || :ORDEN;
        SUSPEND;
      END
    END
  END
END^

SET TERM ; ^
