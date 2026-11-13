-- Change: ap-tarea-6768-nc-descuento-prorrateo-conceptos | Task: 3.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-12
-- Change: ap-tarea-6768-nc-descuento-prorrateo-conceptos (Tarea JKmate #6768) | Task 3.1
-- Objetos NUEVOS:
--   * excepcion EX_NC_DESC_SIN_CONCEPTOS
--   * procedure privado PRV_INS_DET_NC_DESC_PRORR: reparte el descuento de UNA factura de origen entre sus
--     conceptos (DET_COMPROBANTES con TOTAL > 0, ORDER BY ORDEN) y agrega una linea por concepto a la NC.
-- Lo llama PROC_PROCESAR_PAGOS_YF_GENNC (script 17), dentro de la misma transaccion.
-- Inverso (en este orden):
--   DROP PROCEDURE PRV_INS_DET_NC_DESC_PRORR;
--   DROP EXCEPTION EX_NC_DESC_SIN_CONCEPTOS;

CREATE OR ALTER EXCEPTION EX_NC_DESC_SIN_CONCEPTOS 'La factura de origen no tiene conceptos para repartir el descuento y el perfil no tiene COD_ARTICULO_NOTA_CREDITO';

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_INS_DET_NC_DESC_PRORR (
    P_COD_TALONARIO_NC INTEGER,
    P_NRO_COMPROBANTE_NC VARCHAR(15),
    P_COD_TALONARIO_FAC INTEGER,
    P_NRO_COMPROBANTE_FAC VARCHAR(15),
    P_DESCUENTO DOUBLE PRECISION,
    P_COD_PROPUESTA INTEGER,
    P_COD_CAT_IVA INTEGER,
    P_COD_ARTICULO_DEFECTO VARCHAR(50)
)
AS
/* Nombre: PRV_INS_DET_NC_DESC_PRORR
     Descripcion: agrega a la NC (P_COD_TALONARIO_NC / P_NRO_COMPROBANTE_NC) el descuento P_DESCUENTO (importe
       con impuestos) repartido entre los conceptos de la factura de origen (P_COD_TALONARIO_FAC /
       P_NRO_COMPROBANTE_FAC), en proporcion al TOTAL de cada linea de DET_COMPROBANTES con TOTAL > 0.
       Cada linea se redondea a 2 decimales; la ultima (mayor ORDEN) toma la diferencia para que la suma sea
       exactamente P_DESCUENTO. Los impuestos de cada linea los calcula PROC_INSERT_DETALLE_COMPROBANTE
       (JKMT_TOTAL_IMP_ART) con el articulo del concepto y P_COD_CAT_IVA.
     Precondiciones: la NC ya existe en COMPROBANTES; P_DESCUENTO > 0.
     Postcondiciones: DET_COMPROBANTES / DET_COMPROBANTES_ALICUOTAS de la NC con una linea por concepto (las
       lineas de importe 0 no se insertan). No actualiza el total de la NC: lo hace el llamador con
       PROC_ACT_TOTAL_COMPRO_DE_DET. Si la factura no tiene conceptos con TOTAL > 0, una sola linea con
       P_COD_ARTICULO_DEFECTO; si ademas este es NULL, EXCEPTION EX_NC_DESC_SIN_CONCEPTOS.
     Ultima modificacion: 2026-11-11 -- change ap-tarea-6768-nc-descuento-prorrateo-conceptos (creacion). */
DECLARE VARIABLE BASE_TOTAL DOUBLE PRECISION;
DECLARE VARIABLE ULTIMO_ORDEN INTEGER;
DECLARE VARIABLE ORDEN_LINEA INTEGER;
DECLARE VARIABLE TOTAL_LINEA DOUBLE PRECISION;
DECLARE VARIABLE COD_ARTICULO_LINEA VARCHAR(50);
DECLARE VARIABLE IMPORTE_LINEA DOUBLE PRECISION;
DECLARE VARIABLE ACUMULADO DOUBLE PRECISION;
BEGIN
  SELECT SUM(D.TOTAL), MAX(D.ORDEN)
  FROM DET_COMPROBANTES D
  WHERE D.COD_TALONARIO = :P_COD_TALONARIO_FAC
    AND D.NRO_COMPROBANTE = :P_NRO_COMPROBANTE_FAC
    AND D.TOTAL > 0
  INTO :BASE_TOTAL, :ULTIMO_ORDEN;

  IF (COALESCE(:BASE_TOTAL, 0) <= 0) THEN
  BEGIN
    -- Resguardo: factura sin conceptos con importe positivo
    IF (:P_COD_ARTICULO_DEFECTO IS NULL) THEN
      EXCEPTION EX_NC_DESC_SIN_CONCEPTOS;

    EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE(:P_COD_TALONARIO_NC, :P_NRO_COMPROBANTE_NC,
      :P_COD_ARTICULO_DEFECTO, ROUND(:P_DESCUENTO, 2), :P_COD_PROPUESTA, 1, :P_COD_CAT_IVA);
    EXIT;
  END

  ACUMULADO = 0;

  FOR
    SELECT D.ORDEN, D.TOTAL, D.COD_ARTICULO
    FROM DET_COMPROBANTES D
    WHERE D.COD_TALONARIO = :P_COD_TALONARIO_FAC
      AND D.NRO_COMPROBANTE = :P_NRO_COMPROBANTE_FAC
      AND D.TOTAL > 0
    ORDER BY D.ORDEN
    INTO :ORDEN_LINEA, :TOTAL_LINEA, :COD_ARTICULO_LINEA
  DO
  BEGIN
    IF (:ORDEN_LINEA = :ULTIMO_ORDEN) THEN
      IMPORTE_LINEA = ROUND(:P_DESCUENTO, 2) - :ACUMULADO;
    ELSE
    BEGIN
      IMPORTE_LINEA = ROUND(:P_DESCUENTO * :TOTAL_LINEA / :BASE_TOTAL, 2);
      ACUMULADO = :ACUMULADO + :IMPORTE_LINEA;
    END

    IF (:IMPORTE_LINEA <> 0) THEN
      EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE(:P_COD_TALONARIO_NC, :P_NRO_COMPROBANTE_NC,
        :COD_ARTICULO_LINEA, :IMPORTE_LINEA, :P_COD_PROPUESTA, 1, :P_COD_CAT_IVA);
  END
END^

SET TERM ; ^
