-- Change: apt-tarea-6953-form-correccion-iva-comprobantes | Task: 3.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
-- Change: apt-tarea-6953-form-correccion-iva-comprobantes | Tarea 6953 | Ticket 73822 | Task: 3.3
-- Modifica PROC_UPD_CAMBIO_ART_RENG_PROV (misma firma y salidas; formulario modificarComprobantesProveedores):
-- en un contabilizado de tipo IVA no computable (TIPO_RECLASIF 3) la escritura de las filas de IVA del
-- renglón nuevo y el ajuste de la cabecera pasan a PRV_APLICAR_DESGLOSE_RENG_PROV, compartido con la
-- corrección de IVA. Mismo resultado que la versión de la tarea 6935. Ver design.md D3. Requiere 02, 03 y 04.
-- Respaldo previo (task 3.1): rollback/05-proc-upd-cambio-art-reng-prov-prv-aplicar-rollback.sql
-- Partir de la versión vigente al aplicar: si la 6935 la cambió después de 2026-11-25, rehacer este script.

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
    (tarea 6892). Si está contabilizado, pasa al renglón nuevo las condicionales de centro de costo
    (DET_COMPRO_PROV_COND_CC, tarea 6892) y las filas de alícuota (DET_COMPROBANTES_PROV_ALICUOTAS,
    con sus condicionales); en el par Exento <-> IVA 0% (tarea 6935) agrega o borra la fila de
    alícuota 102 y ajusta NETO y EXENTO de la cabecera. En un contabilizado de tipo IVA no
    computable (TIPO_RECLASIF 3) escribe el desglose del artículo nuevo con
    PRV_APLICAR_DESGLOSE_RENG_PROV (filas de IVA del renglón y cabecera ajustada por diferencia).
    No modifica el TOTAL de la cabecera ni las cuotas: el TOTAL del renglón no cambia.
    Las validaciones devuelven RESULTADO 0; los errores de la base no se capturan (se propagan y
    Firebird deshace lo hecho por esta invocación).
    No vacía el staging (patrón SEMI: lo descarta PROC_INS_SEMI_DIV_RENG_PROV en la próxima
    apertura; la fila que queda no puede volver a aplicarse porque el ORDEN original ya no existe).
  Última modificación: 2026-11-25 - TIPO_RECLASIF 3 con PRV_APLICAR_DESGLOSE_RENG_PROV (tarea 6953)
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
DECLARE VARIABLE V_TOTAL          NUMERIC(18,3);
DECLARE VARIABLE V_NETO           NUMERIC(18,3);
DECLARE VARIABLE V_IVA            NUMERIC(18,3);
DECLARE VARIABLE V_IMPUESTO       NUMERIC(18,3);
DECLARE VARIABLE V_NO_GRAVADO     NUMERIC(18,3);
DECLARE VARIABLE V_EXENTO         NUMERIC(18,3);
DECLARE VARIABLE V_PERC_IVA       NUMERIC(18,3);
DECLARE VARIABLE V_PERC_IMP       NUMERIC(18,3);
DECLARE VARIABLE V_TIPO_RECLASIF  SMALLINT;
DECLARE VARIABLE V_DIF_NETO       NUMERIC(18,3);
DECLARE VARIABLE V_TIENE_102      SMALLINT;
DECLARE VARIABLE V_MAX_ALI        INTEGER;
DECLARE VARIABLE V_R_NETO         NUMERIC(18,3);
DECLARE VARIABLE V_R_IVA          NUMERIC(18,3);
DECLARE VARIABLE V_R_EXENTO       NUMERIC(18,3);
DECLARE VARIABLE V_R_NO_GRAV      NUMERIC(18,3);
DECLARE VARIABLE V_R_IMPORTE      NUMERIC(18,3);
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
  SELECT FIRST 1 C.COD_ARTICULO, C.DETALLE, C.CANTIDAD, C.IMPORTE, C.TOTAL, C.NETO, C.IVA,
         C.IMPUESTO, C.NO_GRAVADO, C.EXENTO, C.PERCEPCION_IVA, C.PERCEPCION_IMPUESTO,
         C.MENSAJE_ERROR, C.COD_CENTRO_COSTO, C.TIPO_RECLASIF
  FROM PRV_CALC_CAMBIO_ART_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN) C
  INTO :V_COD_ARTICULO, :V_DETALLE, :V_CANTIDAD, :V_IMPORTE, :V_TOTAL, :V_NETO, :V_IVA,
       :V_IMPUESTO, :V_NO_GRAVADO, :V_EXENTO, :V_PERC_IVA, :V_PERC_IMP,
       :V_ERROR, :V_CENTRO_COSTO, :V_TIPO_RECLASIF;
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

  IF (V_ES_CONTAB = 1) THEN
  BEGIN
    /* Las condicionales de centro de costo del original pasan al renglón nuevo (corresponden al
       asiento contable vigente) antes de que la cascada las borre */
    UPDATE DET_COMPRO_PROV_COND_CC X
    SET X.ORDEN = :V_MAX_ORDEN + 1
    WHERE X.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
      AND X.ORDEN = :P_ORDEN;

    /* Las filas de alícuota del renglón (ORDEN_DETALLE, sin FK) pasan al renglón nuevo; sus
       DET_COMPRO_PROV_ALI_COND_CC cuelgan del ORDEN de la fila de alícuota y no se tocan */
    UPDATE DET_COMPROBANTES_PROV_ALICUOTAS A
    SET A.ORDEN_DETALLE = :V_MAX_ORDEN + 1
    WHERE A.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
      AND A.ORDEN_DETALLE = :P_ORDEN;

    IF (V_TIPO_RECLASIF = 1) THEN
    BEGIN
      /* Exento -> IVA 0%: fila 102 / tipo 55 con IMPORTE 0 (mismo molde que la 6831) */
      SELECT MAX(1)
      FROM DET_COMPROBANTES_PROV_ALICUOTAS A
      WHERE A.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
        AND A.ORDEN_DETALLE = :V_MAX_ORDEN + 1
        AND A.COD_ALICUOTA = 102
      INTO :V_TIENE_102;

      IF (V_TIENE_102 IS NULL) THEN
      BEGIN
        SELECT COALESCE(MAX(A.ORDEN), 0)
        FROM DET_COMPROBANTES_PROV_ALICUOTAS A
        WHERE A.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
        INTO :V_MAX_ALI;

        INSERT INTO DET_COMPROBANTES_PROV_ALICUOTAS (
          COD_COMPROBANTE_PROVEEDOR, ORDEN, ORDEN_DETALLE, COD_ALICUOTA, COD_TIPO_ALICUOTA,
          IMPORTE, DETALLE, ES_IVA, ES_PERCEPCION, DESCUENTO_RECARGO,
          COD_CUENTA_TRASLADO_IVA_1, COD_CUENTA_TRASLADO_IVA_2)
        VALUES (
          :P_COD_COMPROBANTE_PROVEEDOR, :V_MAX_ALI + 1, :V_MAX_ORDEN + 1, 102, 55,
          0, 'IVA 0% T6935', 1, 0, NULL,
          NULL, NULL);
      END
    END
    ELSE IF (V_TIPO_RECLASIF = 2) THEN
      /* IVA 0% -> Exento: sin fila de alícuota 102 (sus condicionales se van por la cascada de
         FK_DET_COMPPRV_ALI_COND_CC2) */
      DELETE FROM DET_COMPROBANTES_PROV_ALICUOTAS A
      WHERE A.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
        AND A.ORDEN_DETALLE = :V_MAX_ORDEN + 1
        AND A.COD_ALICUOTA = 102;

    /* Par Exento <-> IVA 0%: la cabecera mueve el monto entre NETO y EXENTO por la diferencia (no
       se recalcula desde el detalle, para no pisar los conceptos); su TOTAL no cambia */
    IF (V_TIPO_RECLASIF IN (1, 2)) THEN
    BEGIN
      V_DIF_NETO = IIF(V_TIPO_RECLASIF = 1, V_TOTAL, -V_TOTAL);
      UPDATE COMPROBANTES_PROVEEDORES C
      SET C.NETO = COALESCE(C.NETO, 0) + :V_DIF_NETO,
          C.EXENTO = COALESCE(C.EXENTO, 0) - :V_DIF_NETO
      WHERE C.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR;
    END

    /* Tipo con IVA no computable (TIPO_RECLASIF 3): el desglose del artículo nuevo se escribe con el
       privado compartido con la corrección de IVA (tarea 6953). Calcula sobre el renglón original
       (P_ORDEN, todavía existe), escribe en el nuevo (mismos importes que ya tiene, de
       PRV_CALC_CAMBIO_ART_PROV), reemplaza sus filas ES_IVA = 1 y ajusta la cabecera por diferencia.
       Las filas ES_IVA = 0 (retenciones, percepciones) quedan trasladadas sin cambios. */
    IF (V_TIPO_RECLASIF = 3) THEN
      EXECUTE PROCEDURE PRV_APLICAR_DESGLOSE_RENG_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN,
        :V_MAX_ORDEN + 1, :V_COD_ARTICULO)
        RETURNING_VALUES :V_R_NETO, :V_R_IVA, :V_R_EXENTO, :V_R_NO_GRAV, :V_R_IMPORTE;
  END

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
