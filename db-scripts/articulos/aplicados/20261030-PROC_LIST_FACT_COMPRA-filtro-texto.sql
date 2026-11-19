-- Change: rg-articulos-bienes-uso-comprobantes-compra | Task: 1.9 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-30
-- Change: rg-articulos-bienes-uso-comprobantes-compra | Task: 1.9 | Tarea D-6396 / Ticket #74905
-- CREATE OR ALTER de un SP creado por este mismo change (task 1.6, aplicado 2026-10-30) que todavia
-- no tiene consumidores (los browsers se crean en la task 2.3). Cambia la firma: los filtros
-- proveedor / numero / fechas se reemplazan por un unico P_FILTRO de texto, porque los parametros de
-- un browser JK3 los carga el JS desde el texto tipeado en un INPUT SEARCH (no hay campos de filtro
-- en el modal).
-- Inverso: volver a correr aplicados/20261030-PROC_LIST_FACT_COMPRA.sql.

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
               P_FILTRO (NULL o vacio = sin filtro): texto contenido en el numero de comprobante o en
               la razon social del proveedor. Orden: fecha descendente.
               Solo lectura: no lleva el contrato RESULTADO/MENSAJE_ERROR.
  Ultima modificacion: 2026-10-30 - Tarea D-6396 (ticket #74905): filtro unico de texto.
*/
CREATE OR ALTER PROCEDURE PROC_LIST_FACT_COMPRA (
    P_FILTRO VARCHAR(100),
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
  P_FILTRO = NULLIF(TRIM(COALESCE(:P_FILTRO, '')), '');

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
      AND (:P_FILTRO IS NULL
           OR P.NRO_COMPROBANTE CONTAINING :P_FILTRO
           OR PR.RAZON_SOCIAL CONTAINING :P_FILTRO)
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
