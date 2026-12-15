-- Change: ap-tarea-6788-nc-descuento-prorrateo-acumulado | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
-- Change: ap-tarea-6788-nc-descuento-prorrateo-acumulado (Tarea JKmate #6788) | Task 2.1
-- Objeto EXISTENTE modificado (misma firma, sin RETURNS):
--   * procedure privado PRV_INS_DET_NC_DESC_PRORR: el reparto pasa de redondeo por linea a acumulado ideal
--     redondeado, para que ninguna linea de la NC quede negativa; el filtro de insercion pasa de <> 0 a > 0.
-- Lo llama PROC_PROCESAR_PAGOS_YF_GENNC, dentro de la misma transaccion. Los errores se propagan al llamador.
-- Inverso: db-scripts/imputyfacturacion/rollback/prorrateo-acumulado-PRV_INS_DET_NC_DESC_PRORR-rollback.sql (task 1.1;
--   al registrarse como aplicado toma el prefijo de fecha AAAAMMDD-).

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
       Reparto por acumulado: cada linea es el acumulado exacto hasta ella redondeado a 2 decimales menos el
       acumulado redondeado de la linea anterior; la ultima (mayor ORDEN) toma la diferencia con
       ROUND(P_DESCUENTO, 2). Asi ninguna linea queda negativa y la suma es exactamente el descuento. Los
       impuestos de cada linea los calcula PROC_INSERT_DETALLE_COMPROBANTE (JKMT_TOTAL_IMP_ART) con el articulo
       del concepto y P_COD_CAT_IVA.
     Precondiciones: la NC ya existe en COMPROBANTES; P_DESCUENTO > 0.
     Postcondiciones: DET_COMPROBANTES / DET_COMPROBANTES_ALICUOTAS de la NC con una linea por concepto (solo
       las de importe > 0). No actualiza el total de la NC: lo hace el llamador con
       PROC_ACT_TOTAL_COMPRO_DE_DET. Si la factura no tiene conceptos con TOTAL > 0, una sola linea con
       P_COD_ARTICULO_DEFECTO; si ademas este es NULL, EXCEPTION EX_NC_DESC_SIN_CONCEPTOS. Sin RETURNS: los
       errores se propagan al llamador.
     Ultima modificacion: 2026-11-13 -- change ap-tarea-6788-nc-descuento-prorrateo-acumulado (reparto por
       acumulado, sin lineas negativas). */
DECLARE VARIABLE BASE_TOTAL DOUBLE PRECISION;
DECLARE VARIABLE ULTIMO_ORDEN INTEGER;
DECLARE VARIABLE ORDEN_LINEA INTEGER;
DECLARE VARIABLE TOTAL_LINEA DOUBLE PRECISION;
DECLARE VARIABLE COD_ARTICULO_LINEA VARCHAR(50);
DECLARE VARIABLE IMPORTE_LINEA DOUBLE PRECISION;
DECLARE VARIABLE ACUMULADO DOUBLE PRECISION;
DECLARE VARIABLE ACUM_IDEAL DOUBLE PRECISION;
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

  ACUMULADO = 0;   -- suma de los importes ya asignados (redondeados)
  ACUM_IDEAL = 0;  -- suma exacta de las partes, sin redondear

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
      IMPORTE_LINEA = ROUND(ROUND(:P_DESCUENTO, 2) - :ACUMULADO, 2);
    ELSE
    BEGIN
      ACUM_IDEAL = :ACUM_IDEAL + :P_DESCUENTO * :TOTAL_LINEA / :BASE_TOTAL;
      IMPORTE_LINEA = ROUND(ROUND(:ACUM_IDEAL, 2) - :ACUMULADO, 2);
      ACUMULADO = ROUND(:ACUM_IDEAL, 2);
    END

    -- Resguardo: con el acumulado no hay negativos; nunca se inserta una linea <= 0
    IF (:IMPORTE_LINEA > 0) THEN
      EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE(:P_COD_TALONARIO_NC, :P_NRO_COMPROBANTE_NC,
        :COD_ARTICULO_LINEA, :IMPORTE_LINEA, :P_COD_PROPUESTA, 1, :P_COD_CAT_IVA);
  END
END^

SET TERM ; ^
