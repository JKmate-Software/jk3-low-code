-- Change: apt-tarea-6892-centro-costo-div-cambio-art-comp-prov | Task: 2b.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Modifica PRV_VAL_RENG_ORIG_DIV_PROV (misma firma): DET_COMPRO_PROV_COND_CC (condicionales de centro
-- de costo, dato derivado del asiento de módulo) bloquea el renglón solo si el comprobante está
-- contabilizado (PRV_GET_CONTAB_COMP_PROV). Las demás dependencias siguen bloqueando siempre.
-- Ver design.md Decisión 8.
-- Requiere: 02. Respaldo: rollback/13-prv-val-reng-orig-div-prov-cond-cc-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_VAL_RENG_ORIG_DIV_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN                     INTEGER)
RETURNS (
    MENSAJE_ERROR VARCHAR(500))
AS
/*
  Nombre: PRV_VAL_RENG_ORIG_DIV_PROV
  Descripción: valida que un renglón de artículo de un comprobante de proveedor pueda dividirse
    (tarea JKmate 6854) o cambiarse de artículo (6886): comprobante existente y no anulado, renglón
    de artículo con total, y sin dependencias (sectores, relaciones de costos, cotizaciones,
    circuito de compras, movimientos de stock, descuentos o recargos). Los centros de costo por
    condición (DET_COMPRO_PROV_COND_CC) bloquean solo si el comprobante está contabilizado: si no,
    son un dato derivado del asiento de módulo que se borra con el renglón (FK en cascada) y se
    regenera con el asiento (tarea 6892). No escribe nada.
  Postcondiciones: una sola fila; MENSAJE_ERROR nulo = puede dividirse.
  Nota: no usa una excepción EX_ porque Firebird 3 no permite leer el texto de una excepción
    atrapada, y los públicos necesitan devolverlo en MENSAJE_ERROR.
  Última modificación: 2026-11-20 - condicionales de centro de costo solo si está contabilizado
    (tarea 6892)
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
BEGIN
  MENSAJE_ERROR = NULL;
  V_EXISTE = 0;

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
    MENSAJE_ERROR = 'El comprobante no tiene proveedor y no puede dividirse.';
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
    MENSAJE_ERROR = 'El renglón no tiene un total para dividir.';
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 G.ES_CONTABILIZADO
  FROM PRV_GET_CONTAB_COMP_PROV(:P_COD_COMPROBANTE_PROVEEDOR) G
  INTO :V_ES_CONTAB;

  /* 2. Dependencias que bloquean la división. Los centros de costo por condición solo si el
     comprobante está contabilizado (tarea 6892) */
  IF ((V_ES_CONTAB = 1 AND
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
    MENSAJE_ERROR = 'El renglón tiene dependencias (centros de costo, sectores, relaciones de costos o cotizaciones) y no puede dividirse.';
    SUSPEND;
    EXIT;
  END
  IF (V_CIRCUITO IS NOT NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'El renglón pasó por el circuito de compras y no puede dividirse.';
    SUSPEND;
    EXIT;
  END
  IF (EXISTS (SELECT 1 FROM HIST_MOVIMIENTOS_ARTICULOS H
              WHERE H.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
                AND H.COD_ARTICULO = :V_ART_ORIG)) THEN
  BEGIN
    MENSAJE_ERROR = 'El artículo ' || :V_ART_ORIG || ' tiene movimientos de stock en este comprobante y no puede dividirse.';
    SUSPEND;
    EXIT;
  END
  IF (V_DESCUENTO <> 0 OR V_RECARGO <> 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El renglón tiene descuentos o recargos y no puede dividirse.';
    SUSPEND;
    EXIT;
  END

  SUSPEND;
END^

SET TERM ; ^
