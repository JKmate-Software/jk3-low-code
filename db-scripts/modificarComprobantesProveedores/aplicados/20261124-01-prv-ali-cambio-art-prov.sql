-- Change: apt-tarea-6935-iva-no-computable-cambio-art | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-24
-- Crea PRV_ALI_CAMBIO_ART_PROV (nuevo, privado): impuestos por alícuota del artículo nuevo del
-- cambio de artículo sobre la base del renglón (TOTAL - percepciones). Única definición del
-- cálculo para PRV_CALC_CAMBIO_ART_PROV y PROC_UPD_CAMBIO_ART_RENG_PROV en comprobantes de tipos
-- con IVA_NO_COMPUTABLE = 1. Ver design.md D1.
-- Inverso: DROP PROCEDURE PRV_ALI_CAMBIO_ART_PROV;  (antes, restaurar los rollback de 03 y 02)

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_ALI_CAMBIO_ART_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN INTEGER
)
RETURNS (
    COD_TIPO_ALICUOTA INTEGER,
    COD_ALICUOTA INTEGER,
    DESCRIPCION_ALICUOTA VARCHAR(60),
    ES_IVA SMALLINT,
    ES_PERCEPCION SMALLINT,
    IVA NUMERIC(18, 3),
    IMPUESTO NUMERIC(18, 3),
    EXENTO NUMERIC(18, 3),
    NO_GRAVADO NUMERIC(18, 3),
    PERCEPCION NUMERIC(18, 3),
    BASE NUMERIC(18, 3)
)
AS
/*
  Nombre: PRV_ALI_CAMBIO_ART_PROV
  Descripción: devuelve, por alícuota, los impuestos que da el artículo nuevo del cambio de
    artículo de un renglón (destino único de SEMI_DET_DIV_RENGLONES_PROV) sobre la base del
    renglón original, BASE = TOTAL - PERCEPCION_IVA - PERCEPCION_IMPUESTO, con
    JKMT_TOTAL_IMP_ART_PROV_INV a la fecha del comprobante y para su proveedor (tarea JKmate 6935,
    comprobantes de tipos con IVA_NO_COMPUTABLE = 1). No escribe nada.
  Precondiciones: el renglón existe y el destino está cargado en SEMI_DET_DIV_RENGLONES_PROV
    (lo validó PRV_CALC_DIV_RENGLON_PROV).
  Postcondiciones: una fila por fila de JKMT_TOTAL_IMP_ART_PROV_INV, con IVA, IMPUESTO, EXENTO,
    NO_GRAVADO y PERCEPCION (PERCEP_IVA + PERCEP_IMPUESTO) redondeados a 2 y la BASE usada. Sin
    filas si BASE <= 0 o si el artículo no devuelve nada.
  Última modificación: 2026-11-24 - creación (tarea 6935, IVA no computable)
*/
DECLARE VARIABLE V_ART_DEST      VARCHAR(50);
DECLARE VARIABLE V_COD_PROVEEDOR INTEGER;
DECLARE VARIABLE V_FECHA         VARCHAR(12);
BEGIN
  SELECT MAX(S.COD_ARTICULO)
  FROM SEMI_DET_DIV_RENGLONES_PROV S
  WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND S.ORDEN = :P_ORDEN
  INTO :V_ART_DEST;

  SELECT C.COD_PROVEEDOR, CAST(C.FECHA AS VARCHAR(12)),
         D.TOTAL - COALESCE(D.PERCEPCION_IVA, 0) - COALESCE(D.PERCEPCION_IMPUESTO, 0)
  FROM COMPROBANTES_PROVEEDORES C
  INNER JOIN DET_COMPROBANTES_PROVEEDORES D
    ON D.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR
  WHERE C.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND D.ORDEN = :P_ORDEN
  INTO :V_COD_PROVEEDOR, :V_FECHA, :BASE;

  IF (V_ART_DEST IS NULL OR COALESCE(BASE, 0) <= 0) THEN
    EXIT;

  FOR SELECT N.COD_TIPO_ALICUOTA, N.COD_ALICUOTA, N.DESCRIPCION_ALICUOTA,
             COALESCE(N.ES_IVA, 0), COALESCE(N.ES_PERCEPCION, 0),
             ROUND(COALESCE(N.IVA, 0), 2), ROUND(COALESCE(N.IMPUESTO, 0), 2),
             ROUND(COALESCE(N.EXENTO, 0), 2), ROUND(COALESCE(N.NO_GRAVADO, 0), 2),
             ROUND(COALESCE(N.PERCEP_IVA, 0) + COALESCE(N.PERCEP_IMPUESTO, 0), 2)
      FROM JKMT_TOTAL_IMP_ART_PROV_INV(:V_ART_DEST, :BASE, :V_COD_PROVEEDOR, :V_FECHA) N
      INTO :COD_TIPO_ALICUOTA, :COD_ALICUOTA, :DESCRIPCION_ALICUOTA,
           :ES_IVA, :ES_PERCEPCION,
           :IVA, :IMPUESTO,
           :EXENTO, :NO_GRAVADO,
           :PERCEPCION
  DO
    SUSPEND;
END^

SET TERM ; ^
