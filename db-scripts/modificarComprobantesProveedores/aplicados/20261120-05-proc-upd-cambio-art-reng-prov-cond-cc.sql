-- Change: apt-tarea-6892-cambio-art-contabilizado-mantiene-cc | Task: 2.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Modifica PROC_UPD_CAMBIO_ART_RENG_PROV (misma firma): si el comprobante está contabilizado, pasa las
-- filas de DET_COMPRO_PROV_COND_CC del renglón original al renglón nuevo (UPDATE de ORDEN) antes de
-- borrar el original, así la FK en cascada no las borra. Los importes ya llegan del original desde
-- PRV_CALC_CAMBIO_ART_PROV (03). Ver design.md Decisión 3.
-- Requiere: 03. Respaldo: rollback/05-proc-upd-cambio-art-reng-prov-cond-cc-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_UPD_CAMBIO_ART_RENG_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_UPD_CAMBIO_ART_RENG_PROV
  Descripción: cambia el artículo de un renglón de un comprobante de proveedor por el destino
    elegido en SEMI_DET_DIV_RENGLONES_PROV (formulario modificarComprobantesProveedores, tarea
    JKmate 6886). Valida y calcula con PRV_CALC_CAMBIO_ART_PROV, inserta el renglón nuevo al final
    (ORDEN = MAX + 1) con la cantidad del original y el centro de costo efectivo, y borra el
    original. Si el comprobante no está contabilizado, borra su asiento de módulo sin regenerarlo
    (tarea 6892). Si está contabilizado, pasa las condicionales de centro de costo
    (DET_COMPRO_PROV_COND_CC) del original al renglón nuevo (tarea 6892, ajuste).
    No modifica la cabecera ni las cuotas: el TOTAL del renglón no cambia.
    Las validaciones devuelven RESULTADO 0; los errores de la base no se capturan (se propagan y
    Firebird deshace lo hecho por esta invocación).
    No vacía el staging (patrón SEMI: lo descarta PROC_INS_SEMI_DIV_RENG_PROV en la próxima
    apertura; la fila que queda no puede volver a aplicarse porque el ORDEN original ya no existe).
  Ultima modificación: 2026-11-20 - contabilizado: traslada las condicionales de centro de costo al
    renglón nuevo (tarea 6892, ajuste)
*/
DECLARE VARIABLE V_ERROR          VARCHAR(500);
DECLARE VARIABLE V_ES_CONTAB      SMALLINT;
DECLARE VARIABLE V_MAX_ORDEN      INTEGER;
DECLARE VARIABLE V_DEP_ING        INTEGER;
DECLARE VARIABLE V_DEP_EGR        INTEGER;
DECLARE VARIABLE V_SECTOR_APROP   INTEGER;
DECLARE VARIABLE V_PORC_APROP     NUMERIC(18,3);
DECLARE VARIABLE V_CENTRO_COSTO   INTEGER;
DECLARE VARIABLE V_COTIZACION     NUMERIC(18,3);
DECLARE VARIABLE V_LOTE           VARCHAR(50);
DECLARE VARIABLE V_FECHA_VENC     DATE;
DECLARE VARIABLE V_PENDIENTE      SMALLINT;
DECLARE VARIABLE V_CANT_REALIZADO NUMERIC(18,3);
DECLARE VARIABLE V_CANT_RECHAZADO NUMERIC(18,3);
DECLARE VARIABLE V_OBSERVACIONES  BLOB SUB_TYPE 1;
DECLARE VARIABLE V_COD_ARTICULO   VARCHAR(50);
DECLARE VARIABLE V_DETALLE        VARCHAR(100);
DECLARE VARIABLE V_CANTIDAD       NUMERIC(18,3);
DECLARE VARIABLE V_IMPORTE        NUMERIC(18,3);
DECLARE VARIABLE V_NETO           NUMERIC(18,3);
DECLARE VARIABLE V_IVA            NUMERIC(18,3);
DECLARE VARIABLE V_IMPUESTO       NUMERIC(18,3);
DECLARE VARIABLE V_NO_GRAVADO     NUMERIC(18,3);
DECLARE VARIABLE V_EXENTO         NUMERIC(18,3);
DECLARE VARIABLE V_PERC_IVA       NUMERIC(18,3);
DECLARE VARIABLE V_PERC_IMP       NUMERIC(18,3);
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF (P_COD_COMPROBANTE_PROVEEDOR IS NULL OR P_ORDEN IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar el comprobante y el renglón.';
    SUSPEND;
    EXIT;
  END

  /* Validación y cálculo antes de tocar nada */
  SELECT FIRST 1 C.COD_ARTICULO, C.DETALLE, C.CANTIDAD, C.IMPORTE, C.NETO, C.IVA, C.IMPUESTO,
         C.NO_GRAVADO, C.EXENTO, C.PERCEPCION_IVA, C.PERCEPCION_IMPUESTO, C.MENSAJE_ERROR,
         C.COD_CENTRO_COSTO
  FROM PRV_CALC_CAMBIO_ART_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN) C
  INTO :V_COD_ARTICULO, :V_DETALLE, :V_CANTIDAD, :V_IMPORTE, :V_NETO, :V_IVA, :V_IMPUESTO,
       :V_NO_GRAVADO, :V_EXENTO, :V_PERC_IVA, :V_PERC_IMP, :V_ERROR,
       :V_CENTRO_COSTO;
  IF (V_ERROR IS NOT NULL OR V_COD_ARTICULO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = COALESCE(V_ERROR, 'No se pudo calcular el cambio de artículo.');
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 G.ES_CONTABILIZADO
  FROM PRV_GET_CONTAB_COMP_PROV(:P_COD_COMPROBANTE_PROVEEDOR) G
  INTO :V_ES_CONTAB;

  /* Datos del renglón original que se copian al nuevo (mismos que la división, más las
     cantidades; el centro de costo sale del cálculo) */
  SELECT D.COD_DEPOSITO_INGRESO, D.COD_DEPOSITO_EGRESO, D.COD_SECTOR_APROPIACION,
         D.PORCENTAJE_APROPIACION, D.COTIZACION, D.LOTE,
         D.FECHA_VENCIMIENTO, D.PENDIENTE, D.CANTIDAD_REALIZADO, D.CANTIDAD_RECHAZADO,
         D.OBSERVACIONES
  FROM DET_COMPROBANTES_PROVEEDORES D
  WHERE D.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND D.ORDEN = :P_ORDEN
  INTO :V_DEP_ING, :V_DEP_EGR, :V_SECTOR_APROP,
       :V_PORC_APROP, :V_COTIZACION, :V_LOTE,
       :V_FECHA_VENC, :V_PENDIENTE, :V_CANT_REALIZADO, :V_CANT_RECHAZADO,
       :V_OBSERVACIONES;

  SELECT MAX(D.ORDEN) FROM DET_COMPROBANTES_PROVEEDORES D
  WHERE D.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
  INTO :V_MAX_ORDEN;

  /* TOTAL, NETO_CALC, IVA_CALC, DESCUENTO, RECARGO y CANTIDAD_PENDIENTE son COMPUTED BY: no se
     insertan. Con las mismas CANTIDAD/REALIZADO/RECHAZADO, el pendiente queda igual al original. */
  INSERT INTO DET_COMPROBANTES_PROVEEDORES (
    COD_COMPROBANTE_PROVEEDOR, ORDEN, COD_ARTICULO, COD_CONCEPTO_COMPRA,
    COD_DEPOSITO_INGRESO, COD_DEPOSITO_EGRESO, COD_SECTOR_APROPIACION, PORCENTAJE_APROPIACION,
    COD_CENTRO_COSTO, DETALLE, CANTIDAD, IMPORTE, NETO, IVA, IMPUESTO,
    NO_GRAVADO, EXENTO, PERCEPCION_IVA, PERCEPCION_IMPUESTO,
    COTIZACION, LOTE, FECHA_VENCIMIENTO, PENDIENTE,
    CANTIDAD_REALIZADO, CANTIDAD_RECHAZADO, OBSERVACIONES)
  VALUES (
    :P_COD_COMPROBANTE_PROVEEDOR, :V_MAX_ORDEN + 1, :V_COD_ARTICULO, NULL,
    :V_DEP_ING, :V_DEP_EGR, :V_SECTOR_APROP, :V_PORC_APROP,
    :V_CENTRO_COSTO, :V_DETALLE, :V_CANTIDAD, :V_IMPORTE, :V_NETO, :V_IVA, :V_IMPUESTO,
    :V_NO_GRAVADO, :V_EXENTO, :V_PERC_IVA, :V_PERC_IMP,
    :V_COTIZACION, :V_LOTE, :V_FECHA_VENC, :V_PENDIENTE,
    COALESCE(:V_CANT_REALIZADO, 0), COALESCE(:V_CANT_RECHAZADO, 0), :V_OBSERVACIONES);

  /* Comprobante contabilizado: las condicionales de centro de costo del original pasan al renglón
     nuevo (corresponden al asiento contable vigente) antes de que la cascada las borre */
  IF (V_ES_CONTAB = 1) THEN
    UPDATE DET_COMPRO_PROV_COND_CC X
    SET X.ORDEN = :V_MAX_ORDEN + 1
    WHERE X.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
      AND X.ORDEN = :P_ORDEN;

  DELETE FROM DET_COMPROBANTES_PROVEEDORES D
  WHERE D.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND D.ORDEN = :P_ORDEN;

  /* Comprobante no contabilizado: el asiento de módulo queda desactualizado y se borra siempre */
  IF (V_ES_CONTAB = 0) THEN
    EXECUTE PROCEDURE PRV_DEL_ASIENTO_MOD_COMP_PROV(:P_COD_COMPROBANTE_PROVEEDOR);

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
