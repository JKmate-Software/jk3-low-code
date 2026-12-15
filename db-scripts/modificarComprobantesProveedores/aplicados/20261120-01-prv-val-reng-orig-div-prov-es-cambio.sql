-- Change: apt-tarea-6892-cambio-art-contabilizado-mantiene-cc | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Modifica PRV_VAL_RENG_ORIG_DIV_PROV: agrega P_ES_CAMBIO_ART (al final, obligatorio, sin DEFAULT).
-- Con 1 (cambio de artículo), DET_COMPRO_PROV_COND_CC no bloquea nunca; con 0 (división), bloquea si el
-- comprobante está contabilizado, como hoy. Mensajes según la operación. Ver design.md Decisión 1.
-- Dependientes que se recompilan a continuación: 02 (PRV_CALC_DIV_RENGLON_PROV) y 04
-- (PROC_INS_SEMI_DIV_RENG_PROV). Respaldo: rollback/01-prv-val-reng-orig-div-prov-es-cambio-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_VAL_RENG_ORIG_DIV_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN                     INTEGER,
    P_ES_CAMBIO_ART             SMALLINT)
RETURNS (
    MENSAJE_ERROR VARCHAR(500))
AS
/*
  Nombre: PRV_VAL_RENG_ORIG_DIV_PROV
  Descripción: valida que un renglón de artículo de un comprobante de proveedor pueda dividirse
    (tarea JKmate 6854) o cambiarse de artículo (6886): comprobante existente y no anulado, renglón
    de artículo con total, y sin dependencias (sectores, relaciones de costos, cotizaciones,
    circuito de compras, movimientos de stock, descuentos o recargos). Los centros de costo por
    condición (DET_COMPRO_PROV_COND_CC) no bloquean el cambio de artículo (lo trasladan o los borra
    la cascada, tarea 6892) y bloquean la división solo si el comprobante está contabilizado.
    No escribe nada.
  Parámetros: P_ES_CAMBIO_ART = 1 para el cambio de artículo, 0 (o NULL) para la división. Solo
    cambia el bloqueo por condicionales y el texto de los mensajes.
  Postcondiciones: una sola fila; MENSAJE_ERROR nulo = puede dividirse o cambiarse.
  Nota: no usa una excepción EX_ porque Firebird 3 no permite leer el texto de una excepción
    atrapada, y los públicos necesitan devolverlo en MENSAJE_ERROR.
  Ultima modificación: 2026-11-20 - P_ES_CAMBIO_ART: el cambio de artículo no se bloquea por
    condicionales de centro de costo (tarea 6892, ajuste)
*/
DECLARE VARIABLE V_EXISTE        SMALLINT;
DECLARE VARIABLE V_COD_PROVEEDOR INTEGER;
DECLARE VARIABLE V_ANULADO       SMALLINT;
DECLARE VARIABLE V_ART_ORIG      VARCHAR(50);
DECLARE VARIABLE V_CONCEPTO      INTEGER;
DECLARE VARIABLE V_TOTAL_ORIG    NUMERIC(18,3);
DECLARE VARIABLE V_CIRCUITO      INTEGER;
DECLARE VARIABLE V_DESCUENTO     NUMERIC(18,3);
DECLARE VARIABLE V_RECARGO       NUMERIC(18,3);
DECLARE VARIABLE V_ES_CONTAB     SMALLINT;
DECLARE VARIABLE V_ES_CAMBIO     SMALLINT;
DECLARE VARIABLE V_NO_PUEDE      VARCHAR(40);
BEGIN
  MENSAJE_ERROR = NULL;
  V_EXISTE = 0;
  V_ES_CAMBIO = COALESCE(P_ES_CAMBIO_ART, 0);
  IF (V_ES_CAMBIO = 1) THEN
    V_NO_PUEDE = 'no puede cambiarse de artículo';
  ELSE
    V_NO_PUEDE = 'no puede dividirse';

  /* 1. Comprobante y renglón */
  SELECT 1, C.COD_PROVEEDOR, C.ANULADO
  FROM COMPROBANTES_PROVEEDORES C
  WHERE C.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
  INTO :V_EXISTE, :V_COD_PROVEEDOR, :V_ANULADO;

  IF (V_EXISTE = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El comprobante no existe.';
    SUSPEND;
    EXIT;
  END
  IF (V_COD_PROVEEDOR IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'El comprobante no tiene proveedor y ' || :V_NO_PUEDE || '.';
    SUSPEND;
    EXIT;
  END
  IF (COALESCE(V_ANULADO, 0) <> 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El comprobante está anulado.';
    SUSPEND;
    EXIT;
  END

  SELECT D.COD_ARTICULO, D.COD_CONCEPTO_COMPRA, D.TOTAL,
         D.COD_CIRCUITO, COALESCE(D.DESCUENTO, 0), COALESCE(D.RECARGO, 0)
  FROM DET_COMPROBANTES_PROVEEDORES D
  WHERE D.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND D.ORDEN = :P_ORDEN
  INTO :V_ART_ORIG, :V_CONCEPTO, :V_TOTAL_ORIG,
       :V_CIRCUITO, :V_DESCUENTO, :V_RECARGO;

  IF (V_ART_ORIG IS NULL OR V_CONCEPTO IS NOT NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'El renglón no existe o no es un renglón de artículo.';
    SUSPEND;
    EXIT;
  END
  IF (COALESCE(V_TOTAL_ORIG, 0) <= 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El renglón no tiene un total mayor a 0 y ' || :V_NO_PUEDE || '.';
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 G.ES_CONTABILIZADO
  FROM PRV_GET_CONTAB_COMP_PROV(:P_COD_COMPROBANTE_PROVEEDOR) G
  INTO :V_ES_CONTAB;

  /* 2. Dependencias que bloquean. Los centros de costo por condición solo en la división de un
     comprobante contabilizado (tarea 6892) */
  IF ((V_ES_CAMBIO = 0 AND V_ES_CONTAB = 1 AND
       EXISTS (SELECT 1 FROM DET_COMPRO_PROV_COND_CC X
               WHERE X.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR AND X.ORDEN = :P_ORDEN))
   OR EXISTS (SELECT 1 FROM CUENTAS_SECTORES X
              WHERE X.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR AND X.ORDEN = :P_ORDEN)
   OR EXISTS (SELECT 1 FROM RELACIONES_COSTOS X
              WHERE (X.COD_COMPROBANTE_PROVEEDOR_DIST = :P_COD_COMPROBANTE_PROVEEDOR AND X.ORDEN_DIST = :P_ORDEN)
                 OR (X.COD_COMPROBANTE_PROVEEDOR_RDIST = :P_COD_COMPROBANTE_PROVEEDOR AND X.ORDEN_RDIST = :P_ORDEN))
   OR EXISTS (SELECT 1 FROM DET_COTIZACIONES_COMPRAS X
              WHERE X.COD_COMPROBANTE_PROVEEDOR_NP = :P_COD_COMPROBANTE_PROVEEDOR AND X.ORDEN = :P_ORDEN)
   OR EXISTS (SELECT 1 FROM ATRIBUTOS_DET_COTIZ_COMPRAS X
              WHERE X.COD_COMPROBANTE_PROVEEDOR_NP = :P_COD_COMPROBANTE_PROVEEDOR AND X.ORDEN = :P_ORDEN)) THEN
  BEGIN
    MENSAJE_ERROR = 'El renglón tiene dependencias (centros de costo, sectores, relaciones de costos o cotizaciones) y ' || :V_NO_PUEDE || '.';
    SUSPEND;
    EXIT;
  END
  IF (V_CIRCUITO IS NOT NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'El renglón pasó por el circuito de compras y ' || :V_NO_PUEDE || '.';
    SUSPEND;
    EXIT;
  END
  IF (EXISTS (SELECT 1 FROM HIST_MOVIMIENTOS_ARTICULOS H
              WHERE H.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
                AND H.COD_ARTICULO = :V_ART_ORIG)) THEN
  BEGIN
    MENSAJE_ERROR = 'El artículo ' || :V_ART_ORIG || ' tiene movimientos de stock en este comprobante y ' || :V_NO_PUEDE || '.';
    SUSPEND;
    EXIT;
  END
  IF (V_DESCUENTO <> 0 OR V_RECARGO <> 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El renglón tiene descuentos o recargos y ' || :V_NO_PUEDE || '.';
    SUSPEND;
    EXIT;
  END

  SUSPEND;
END^

SET TERM ; ^
